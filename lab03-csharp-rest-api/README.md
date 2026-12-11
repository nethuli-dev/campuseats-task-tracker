# Lab 03: C#, .NET Fundamentals, ASP.NET Core & REST API Development

Labsheet: [`../labsheets/Lab03.pdf`](../labsheets/Lab03.pdf)

## Overview

**CampusEats Menu API**: a controller-based ASP.NET Core Web API (.NET 8) with full CRUD over an in-memory list of dishes, organised in the layered **controller → service → model** structure, with record DTOs, validation attributes, dependency injection and correct REST status codes. Swagger UI is at `/swagger`.

## What was built (task → file map)

All paths are relative to `CampusEats.Api/`.

| Task | What | Files |
|---|---|---|
| 01 | `dotnet new webapi --use-controllers -n CampusEats.Api -f net8.0`; WeatherForecast sample removed; `Models/`, `Dtos/`, `Services/` created | project root |
| 02 | Domain model (`decimal` price) + record DTOs with validation | `Models/MenuItem.cs`, `Dtos/CreateMenuItemDto.cs`, `Dtos/MenuItemDto.cs` |
| 03 | Service contract + in-memory implementation (3 seeded dishes), DI registration (`AddSingleton`) | `Services/IMenuService.cs`, `Services/MenuService.cs`, `Program.cs` |
| 04 | `MenuController`: GET all, GET by id (200/404), POST (`CreatedAtAction` → 201) | `Controllers/MenuController.cs` |
| 05 | PUT (204/404), DELETE (204/404), automatic 400 via `[ApiController]` | `Controllers/MenuController.cs` |
| extra | Ready-made requests for VS Code / Rider | `CampusEats.Api.http` |

```
CampusEats.Api/
├── Program.cs                 // startup, DI, middleware
├── appsettings.json           // configuration (no secrets!)
├── Controllers/MenuController.cs
├── Services/IMenuService.cs, MenuService.cs
├── Models/MenuItem.cs
└── Dtos/CreateMenuItemDto.cs, MenuItemDto.cs
```

| Method | Path | Success | Purpose |
|---|---|---|---|
| GET | `/api/menu` | 200 | List all dishes |
| GET | `/api/menu/{id}` | 200 / 404 | Get one dish |
| POST | `/api/menu` | 201 | Create a dish |
| PUT | `/api/menu/{id}` | 204 / 404 | Replace a dish |
| DELETE | `/api/menu/{id}` | 204 / 404 | Delete a dish |

## How to run

Requires the .NET 8 SDK (`dotnet --version` → 8.x).

```bash
cd lab03-csharp-rest-api/CampusEats.Api
dotnet restore
dotnet build
dotnet run --launch-profile https     # or: dotnet run  (http://localhost:5212)
# open https://localhost:7225/swagger  (or http://localhost:5212/swagger)
dotnet dev-certs https --trust        # once, if the browser complains about the certificate
```

Test sequence in Swagger: `GET /api/menu` (200, 3 dishes) → `GET /api/menu/99` (404) → `POST` `{"name":"Iced Milo","price":300,"category":"Drinks"}` (201, `id: 4`) → `PUT /api/menu/4` (204) → `DELETE /api/menu/4` (204) → `GET /api/menu/4` (404) → `POST` with `"name": ""` (400).

These were smoke-tested with `curl` during preparation and returned the expected codes: 200, 404, 201, 204, 204, 404, 400.

## Written answers

### Brief explanation per task (for the Word doc)

- **Task 01:** I created a controller-based Web API with the .NET 8 template, which includes Swagger UI for interactive testing. I removed the WeatherForecast sample and created `Models`, `Dtos` and `Services` folders to follow the layered structure.
- **Task 02 (model vs DTO):** **The create DTO has no `Id` because the server assigns identifiers**; letting clients send an Id would allow them to choose or overwrite keys. The model is the internal shape (it can later gain DB-only fields, navigation properties, audit columns), while the DTO is the public contract, so keeping them separate hides internal fields and lets the model change without breaking API clients. Validation attributes (`[Required]`, `[StringLength]`, `[Range]`) live on the input DTO because that is where untrusted data enters.
- **Task 03 (lifetime):** `MenuService` holds the business logic behind `IMenuService`, so the controller depends on an abstraction. It is registered with **`AddSingleton`** because here the service *is* the data store: a scoped or transient instance would be re-created per request and lose the list. With a real database (Lab 04) it switches back to `AddScoped`.
- **Task 04:** `MenuController` is thin: `[ApiController]` + attribute routing (`api/[controller]` → `/api/menu`), constructor injection of `IMenuService`, and `Ok` / `NotFound` / `CreatedAtAction` (201 + `Location` header) responses. JSON is camelCase by default.
- **Task 05:** PUT and DELETE return 204 No Content on success and 404 when the id does not exist. `[ApiController]` automatically returns 400 Bad Request with validation details when the body breaks the DTO's attributes (e.g. an empty name).

### Part B: REST-design table (LO4)

| Operation | Method | Path | Success status + why |
|---|---|---|---|
| List all dishes | GET | `/api/menu` | **200 OK**: safe, read-only request that returns the collection in the body. |
| Get one dish by id | GET | `/api/menu/{id}` | **200 OK** with the dish; **404 Not Found** if the id does not exist. |
| Add a new dish | POST | `/api/menu` | **201 Created**: a new resource was created; the response has its URL in the `Location` header and the dish in the body. |
| Replace a dish | PUT | `/api/menu/{id}` | **204 No Content**: idempotent full replacement succeeded and there is nothing new to return (404 if missing). |
| Remove a dish | DELETE | `/api/menu/{id}` | **204 No Content**: the resource is gone and no body is needed (404 if missing). |

**Why ASP.NET Core for this backend?** ASP.NET Core is one of the highest-performing mainstream web frameworks, so the API can handle lunchtime order peaks on modest hardware. It is **cross-platform and container-friendly** (runs on Linux/Docker, which Lab 11 relies on for cloud hosting), and it is **batteries-included** (built-in DI, model validation, routing, Swagger, JWT auth), with **LTS releases** backed by Microsoft for enterprise-grade maintainability.

### Quick Test

| Q | Answer |
|---|---|
| Q1 | **(c)** `decimal` |
| Q2 | **(b)** 400 Bad Request on an invalid model |
| Q3 | **(b)** constructor injection (DI) |
| Q4 | **(b)** 201 Created |
| Q5 | **(b)** to hide internal fields and decouple the API from the model |

**Q6.** Method **GET**, path **`/api/menu/{id}`** (e.g. `/api/menu/2`), success **200 OK**, and **404 Not Found** when the dish does not exist.

**Q7.**

```csharp
[HttpGet("{id}")]
public ActionResult<MenuItemDto> GetById(int id)
{
    var item = _svc.GetById(id);
    return item is null ? NotFound() : Ok(item);
}
```

**Q8.** PUT means **replace the whole resource**, so the body must be a complete `CreateMenuItemDto`. `{ "price": 900 }` has no `name` or `category`, which are `[Required]`, so `[ApiController]` model validation rejects it with 400. Partial updates are what **PATCH** is designed for (e.g. a JSON Patch document or a partial DTO that changes only the price).

## Screenshots / evidence checklist (for `IT24101574_Lab03.docx`)

- [x] Name and IT number: Dhanapala N.N, IT24101574, "Lab 03"
- [ ] TODO (student): Screenshot: `dotnet run` output + Swagger UI at `/swagger`
- [ ] TODO (student): Screenshot: project folder structure
- [x] Swagger screenshots (`Lab03_Report.pdf`): `GET /api/menu` **200**, `GET /api/menu/99` **404**, `POST` **201**, `PUT` **204**, `DELETE` **204**, GET of the deleted id **404**, POST with empty name **400**
- [ ] Code snippets: `MenuItem`, both DTOs, `IMenuService`, `MenuService`, `MenuController`, the `AddSingleton` line in `Program.cs` + lifetime note
- [ ] Part B table + ASP.NET Core justification + Quick Test Q1–Q8
- [ ] TODO (student): If required, zip `CampusEats.Api/` **without `bin/` and `obj/`** as `IT24101574_Lab03_Project.zip`
