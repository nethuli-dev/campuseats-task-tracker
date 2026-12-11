# Lab 04: Database Design, Authentication, Authorization & Secure Full-Stack Integration

Labsheet: [`../labsheets/Lab04.pdf`](../labsheets/Lab04.pdf)

## Overview

This lab extends the Lab 03 **CampusEats Menu API** (a copy of it; Lab 03's folder is unchanged):

- the menu moves from an in-memory list into **PostgreSQL via EF Core** (`AddScoped`, seeded once);
- users register with **BCrypt-hashed** passwords;
- login issues a **JWT** carrying a role claim;
- the menu's write endpoints are locked with **`[Authorize(Roles = "Admin")]`**, while `GET` stays public.

> **Dev placeholders only.** `appsettings.json` contains the labsheet's sample connection string (`Username=postgres;Password=postgres`) and the sample JWT key `dev-only-secret-change-me-min-32-characters!!`. They are obvious local-development placeholders, as the sheet's security note allows for this lab. Never put a real password or key in this file; in Lab 11 both values come from environment variables (`ConnectionStrings__Default`, `Jwt__Key`).

## What was built (task → file map)

All paths are relative to `CampusEats.Api/`.

| Task | What | Files |
|---|---|---|
| 01 | Schema / 3NF design | [answers below](#task-01--schema-design-3nf) |
| 02A | Npgsql + EF Core Design packages (8.\*), `User` model (unique email), `AppDbContext`, connection string, `AddDbContext`, `InitialCreate` migration | `CampusEats.Api.csproj`, `Models/User.cs`, `Data/AppDbContext.cs`, `appsettings.json`, `Program.cs`, `Migrations/` |
| 02B | `MenuService` rewritten on EF Core; `AddSingleton` → `AddScoped`; 3 dishes seeded once if the table is empty. `IMenuService` and `MenuController` logic unchanged | `Services/MenuService.cs`, `Program.cs` |
| 03 | BCrypt.Net-Next; `RegisterDto` / `LoginDto`; `POST /api/auth/register` → 201, duplicate email → **409 Conflict** | `Dtos/AuthDtos.cs`, `Controllers/AuthController.cs` |
| 04 | JwtBearer (8.\*), `Jwt` config, `AddAuthentication().AddJwtBearer(...)`, Swagger "Authorize" security definition, `UseAuthentication()` before `UseAuthorization()`, `POST /api/auth/login` → token with `NameIdentifier`, `Email`, `Role` claims | `appsettings.json`, `Program.cs`, `Controllers/AuthController.cs` |
| 05 | `[Authorize(Roles = "Admin")]` on POST / PUT / DELETE in `MenuController` (GET public) | `Controllers/MenuController.cs` |

| Method | Path | Access | Purpose |
|---|---|---|---|
| POST | `/api/auth/register` | Public | Create a Customer account |
| POST | `/api/auth/login` | Public | Log in, receive a JWT |
| GET | `/api/menu`, `/api/menu/{id}` | Public | Browse the menu |
| POST / PUT / DELETE | `/api/menu`, `/api/menu/{id}` | Admin only | Manage the menu |

## How to run

Prerequisites: .NET 8 SDK, PostgreSQL (with pgAdmin or `psql`), and the EF Core CLI: `dotnet tool install --global dotnet-ef --version 8.*`.

```bash
# 1. create an empty database
psql -U postgres -c "CREATE DATABASE campuseats;"

# 2. put YOUR local postgres password in appsettings.json → ConnectionStrings:Default
#    (or leave the file alone and override it for this terminal only:)
export ConnectionStrings__Default="Host=localhost;Database=campuseats;Username=postgres;Password=<your-password>"

# 3. restore, build, create the tables, run
cd lab04-database-auth/CampusEats.Api
dotnet restore
dotnet build
dotnet ef database update          # applies Migrations/…_InitialCreate
dotnet run --launch-profile http   # http://localhost:5212/swagger
```

The `InitialCreate` migration is already committed. If you want to recreate it yourself for the screenshot: delete `Migrations/`, then run `dotnet ef migrations add InitialCreate` and `dotnet ef database update`.

### Secure-flow test (Task 05)

1. `POST /api/auth/register` with `{"name":"Admin","email":"you@x.com","password":"Passw0rd!"}` → **201**. Repeat it → **409**.
2. Promote that user (RBAC has no self-service admin):

   ```sql
   UPDATE "Users" SET "Role" = 'Admin' WHERE "Email" = 'you@x.com';
   ```

3. `POST /api/auth/login` → copy `token` → Swagger **Authorize** → paste **only the token** (no `Bearer ` prefix).
4. Fill in the table below. Paste the token into [jwt.io](https://jwt.io) to see the decoded header, payload and signature.

Check the stored hash: `SELECT "Email", "PasswordHash", "Role" FROM "Users";` (the hash starts with `$2`). Check the menu: `SELECT * FROM "MenuItems";`.

#### 401 / 403 / 200 test table (fill in with your own screenshots)

| Request | Token used | Expected | Your result |
|---|---|---|---|
| `POST /api/menu` | no token | 401 Unauthorized | TODO (student) |
| `POST /api/menu` | Customer token | 403 Forbidden | TODO (student) |
| `POST /api/menu` | Admin token | 201 Created | TODO (student) |
| `GET /api/menu` | no token | 200 OK (public) | TODO (student) |

*Verification during preparation:* the full flow was smoke-tested with `curl` against a throwaway local PostgreSQL 16 database, with these results:

- register → 201;
- duplicate → 409;
- wrong password → 401;
- stored hash starts with `$2a$11$`;
- token payload contains `role: Admin`;
- POST with no token → 401, with a Customer token → 403, with an Admin token → 201;
- PUT with an Admin token → 204; DELETE with a Customer token → 403;
- GET with no token → 200;
- the new dish survived an API restart.

## Written answers

### Task 01: Schema design (3NF)

**Entities and primary keys**

- **User**: `Id` (PK), Name, Email (unique), PasswordHash, Role (Customer | Admin), CreatedAt
- **MenuItem**: `Id` (PK), Name, Price (decimal), Category, Available

**Relationship in the full system:** one **User places many Orders** (1 : N). Following the lecture's rule, the **foreign key goes on the "many" side**: `orders.user_id REFERENCES users(id)`. Likewise `order_items` would hold FKs to both `orders` and `menu_items`.

| Column | Type | Key / constraint |
|---|---|---|
| users.id | `SERIAL` / `integer IDENTITY` | **PRIMARY KEY** |
| users.email | `TEXT` | `NOT NULL`, **UNIQUE** (unique index `IX_Users_Email`) |
| users.password_hash | `TEXT` | `NOT NULL` (BCrypt hash, never plaintext) |
| users.role | `TEXT` | `NOT NULL DEFAULT 'Customer'` (Customer \| Admin) |
| menu_items.id | `SERIAL` / `integer IDENTITY` | **PRIMARY KEY** |
| menu_items.price | `NUMERIC(10,2)` (C# `decimal`) | `NOT NULL` (money is never float) |

**3NF justification**

- **users:** every column is atomic and depends only on the whole primary key `id` (single-column PK, so no partial dependency); no non-key column determines another (e.g. role does not depend on email), so there is no transitive dependency. It is in 3NF.
- **menu_items:** all columns are atomic and describe only the dish identified by `id`, with no column depending on another non-key column. It is in 3NF. (If categories gained their own attributes, such as a description, they would move to a `categories` table with an FK, to avoid a transitive dependency.)

ER sketch:

```mermaid
erDiagram
    USERS ||--o{ ORDERS : places
    ORDERS ||--|{ ORDER_ITEMS : contains
    MENU_ITEMS ||--o{ ORDER_ITEMS : "appears in"
    USERS {
        int id PK
        text name
        text email UK
        text password_hash
        text role
        timestamptz created_at
    }
    MENU_ITEMS {
        int id PK
        text name
        numeric price
        text category
        boolean available
    }
    ORDERS {
        int id PK
        int user_id FK
        timestamptz placed_at
    }
    ORDER_ITEMS {
        int order_id FK
        int menu_item_id FK
        int qty
    }
```

(`ORDERS` / `ORDER_ITEMS` show the full-system design only; this lab implements `Users` and `MenuItems`.)

### Brief explanation per task (for the Word doc)

- **Task 02:** I added Npgsql's EF Core provider and created `AppDbContext` with `DbSet`s for `MenuItems` and `Users` and a unique index on `Email`. `dotnet ef migrations add InitialCreate` plus `database update` created the tables. `MenuService` now uses the DbContext and is registered **Scoped** (a Scoped DbContext cannot be injected into a Singleton); the controller did not change because it depends on `IMenuService`.
- **Task 03:** `POST /api/auth/register` checks for a duplicate email (409 Conflict), hashes the password with `BCrypt.HashPassword` (salted, slow, one-way) and stores only the hash, then returns 201 with id/email/role and never the password.
- **Task 04:** `POST /api/auth/login` verifies the password with `BCrypt.Verify` and returns a signed HS256 JWT (2-hour expiry) whose claims include the user id, email and **role**. **The signature proves that our server issued the token and that nobody changed the payload** (e.g. editing `role` to Admin), because only the server knows the signing key.
- **Task 05:** POST/PUT/DELETE carry `[Authorize(Roles = "Admin")]`. With no token the JWT middleware cannot authenticate the user → **401**. A valid Customer token is authenticated but lacks the role → **403**. An Admin token → **201/204**. GET stays public.

### Part C: Justify the security design (LO4)

**(a) Why store a hash instead of the password?** A hash is one-way: if the database is leaked or read by an insider, attackers get only salted BCrypt hashes, not passwords they could reuse on other sites. BCrypt adds a per-user salt (identical passwords give different hashes) and is deliberately slow, which makes brute-force and rainbow-table attacks impractical, while login can still be checked with `Verify`.

**(b) Why a stateless JWT instead of a server-side session?** The JWT carries the user's identity and role and is verified by its signature alone, so the API keeps no session store and any instance can validate any request. This scales horizontally behind a load balancer or in containers (Lab 11), and the same token works for both the React web app and the Flutter mobile app. The trade-off is that tokens are hard to revoke early, so we keep the expiry short (2 h).

**(c) Why RBAC instead of checking individual users in every method?** Roles centralise permissions in one declarative attribute (`[Authorize(Roles = "Admin")]`), so the rule is consistent, easy to audit and default-deny. Adding a new admin is a data change (one `UPDATE`), not a code change. Per-user `if` checks scattered through methods are easy to forget or get wrong, which creates security holes.

### Quick Test

| Q | Answer |
|---|---|
| Q1 | **(c)** primary key |
| Q2 | **(b)** the Orders (many) side |
| Q3 | **(c)** 403 Forbidden |
| Q4 | **(b)** as a salted one-way hash |
| Q5 | **(c)** signature |

**Q6.** It breaks **First Normal Form (1NF)**: `course1, course2, course3` is a repeating group (non-atomic, fixed-size list). Redesign it into three tables:

- `students(id PK, …)`;
- `courses(id PK, …)`;
- an `enrolments(student_id FK, course_id FK, PRIMARY KEY(student_id, course_id))` junction table, so each enrolment is one row and a student can take any number of courses.

**Q7.**

1. The user submits email + password to `POST /api/auth/login`.
2. The server finds the user and checks the password with `BCrypt.Verify` against the stored hash (401 if it fails).
3. The server builds a JWT with claims (id, email, role), signs it with the secret key, and returns it. The client stores it and sends `Authorization: Bearer <token>` on later requests.

**Q8.** The Customer is **authenticated**: the token is valid, so the server knows who they are and the answer is not 401. But they are **not authorized**: the `DELETE` action has **`[Authorize(Roles = "Admin")]`**, and the token's role claim is `Customer`, so the authorization middleware returns **403 Forbidden** ("I know who you are, but you may not").

## Screenshots / evidence checklist (for `IT24101574_Lab04.docx`)

- [x] Name and IT number: Dhanapala N.N, IT24101574, "Lab 04"
- [ ] Task 01 table-design + FK answer + 3NF sentences (+ ER sketch)
- [ ] TODO (student): pgAdmin: `Users` and `MenuItems` tables in the `campuseats` database
- [x] `GET /api/menu` returning the seeded dishes; a POSTed dish still there after restarting `dotnet run` (`Lab04_Report.pdf`)
- [x] `SELECT … FROM "Users";` showing the `$2a$11$…` BCrypt hashes (psql, `Lab04_Report.pdf`)
- [x] Swagger: register **201**, duplicate **409**, login token, bad login **401** (`Lab04_Report.pdf`)
- [ ] TODO (student): jwt.io decoded token showing the role claim + one line on what the signature is for
- [x] The 401 / 403 / 201 / 200 tests with screenshots and a curl transcript (`Lab04_Report.pdf`)
- [ ] Code snippets: `User`, `AppDbContext`, `AuthController`, JWT setup + middleware order in `Program.cs`, `appsettings.json`
- [ ] Part C justification + Quick Test Q1–Q8
- [ ] TODO (student): If required, zip `CampusEats.Api/` **without `bin/` and `obj/`** as `IT24101574_Lab04_Project.zip`
