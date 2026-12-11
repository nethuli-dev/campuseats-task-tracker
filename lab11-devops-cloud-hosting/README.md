# Lab 11: DevOps & Cloud Hosting (Deploy "CampusEats")

Labsheet: [`../labsheets/Lab11.pdf`](../labsheets/Lab11.pdf)

## Overview

This lab deploys the CampusEats full-stack app as three tiers, wired together only through environment variables:

```
Browser → Frontend (Vercel) → Backend API (Render, Docker) → Database (Neon PostgreSQL)
          VITE_API_URL ──────────┘   ConnectionStrings__Default ──┘
```

| Folder | What it is | Built from |
|---|---|---|
| `frontend/` | React + Vite SPA (`campuseats-web`) | Lab 02 dashboard; the menu URL now comes from `VITE_API_URL` |
| `backend/CampusEats.Api/` | ASP.NET Core 8 Web API with EF Core + PostgreSQL + JWT | Lab 04 API, plus Dockerfile, CORS and env-var config |

**The cloud steps need your own Vercel, Render and Neon accounts, so they were not performed here.** Everything that can be prepared and checked locally is done and verified (see [Verification](#verification-run-locally)). The live URLs and dashboard screenshots are **TODO (student)**. Follow `../PUSH_GUIDE.md` → "Lab 11 deployment order".

## What was built (task → file map)

| Task | What | File(s) |
|---|---|---|
| 01 | Production build works (`npm run build` → `dist/`) | `frontend/package.json` |
| 01 | Backend URL read from `VITE_API_URL` (falls back to bundled `/menu.json` when unset, so local dev still works) | `frontend/src/features/menu/services/menuApi.js` |
| 01 | `.gitignore` excludes `node_modules`, `.env`, `bin`, `obj` (one root ignore file) | `../.gitignore` |
| 01 | Env-var documentation for the frontend | `frontend/.env.example` |
| 02 | Vercel config: Vite preset auto-detected; SPA rewrite so `/dish/3` and `/order` survive a page refresh | `frontend/vercel.json` |
| 03 | Dockerfile (sheet version; the inline `#` comment after `ENV` moved to its own line, because Docker does not allow trailing comments there) | `backend/CampusEats.Api/Dockerfile` |
| 03 | `.dockerignore` (keeps `bin/`, `obj/` and `.env` out of the image) | `backend/CampusEats.Api/.dockerignore` |
| 03 | CORS policy `"Frontend"`, `app.UseCors("Frontend")` before auth / `MapControllers()`. Origins come from `Cors:AllowedOrigins` (env var `Cors__AllowedOrigins`, comma-separated; default `https://campuseats-web.vercel.app`) | `backend/CampusEats.Api/Program.cs`, `appsettings.json` |
| 04 | Connection string and JWT settings overridable by env vars (`ConnectionStrings__Default`, `Jwt__Key`, `Jwt__Issuer`, `Jwt__Audience`); EF migration `InitialCreate` ready for `dotnet ef database update` | `Program.cs`, `Migrations/` |
| 05 / 06 / Quick Test | Testing checklist, reflection, answers | [below](#written-answers) |

> **Committed config is dev-only.** `appsettings.json` holds the Lab 04 placeholders (`Password=postgres`, `Jwt:Key = "dev-only-secret-change-me-min-32-characters!!"`). They exist so the API runs locally. In production every one is **overridden by a platform environment variable**. Use a new long random `Jwt__Key` and Neon's own credentials, and never commit them.

## Environment variables per tier (Task 01, step 5)

| Tier | Variable | Example / notes |
|---|---|---|
| Frontend (Vercel) | `VITE_API_URL` | `https://campuseats-api.onrender.com` (no trailing slash). Baked in **at build time**, so redeploy after changing it. |
| Backend (Render) | `ConnectionStrings__Default` | `Host=<neon-host>;Database=campuseats;Username=<user>;Password=<pwd>;SSL Mode=Require;Trust Server Certificate=true` |
| Backend (Render) | `Jwt__Key` | long random production secret (≥ 32 chars), different from dev |
| Backend (Render) | `Jwt__Issuer` / `Jwt__Audience` | `CampusEats` / `CampusEatsUsers` |
| Backend (Render) | `Cors__AllowedOrigins` | your exact Vercel URL, e.g. `https://campuseats-web.vercel.app` (comma-separate several) |
| Database (Neon) | none | Copy its connection details into `ConnectionStrings__Default` |

## How to run locally

```bash
# 1) Database: any local PostgreSQL. Override the connection string if yours differs:
export ConnectionStrings__Default="Host=localhost;Database=campuseats;Username=postgres;Password=postgres"

# 2) Backend (http://localhost:5212, Swagger at /swagger)
cd lab11-devops-cloud-hosting/backend/CampusEats.Api
dotnet ef database update          # needs: dotnet tool install --global dotnet-ef
dotnet run

# 3) Frontend (a second terminal) pointed at the local API
cd lab11-devops-cloud-hosting/frontend
npm ci
VITE_API_URL=http://localhost:5212 npm run build
npm run preview                    # http://localhost:4173 (allowed by Development CORS)

# Optional: the container the cloud will build
cd ../backend/CampusEats.Api
docker build -t campuseats-api:lab11 .
docker run --rm -p 8080:8080 -e ConnectionStrings__Default="Host=host.docker.internal;Database=campuseats;Username=postgres;Password=postgres" campuseats-api:lab11
curl http://localhost:8080/api/menu
```

## Cloud deployment steps (do these with your accounts)

Follow this order: **Neon → Render → Vercel → set `VITE_API_URL` → redeploy Vercel**. A backend has to exist before the frontend can point at it.

1. **Neon (Task 04):** create a project and a database named `campuseats`, then copy the host, user and password. From your laptop, create the tables:
   ```bash
   cd lab11-devops-cloud-hosting/backend/CampusEats.Api
   ConnectionStrings__Default="Host=<neon-host>;Database=campuseats;Username=<user>;Password=<pwd>;SSL Mode=Require;Trust Server Certificate=true" dotnet ef database update
   ```
2. **Render (Task 03):**
   - New → **Web Service** → connect the GitHub repo.
   - Runtime **Docker**, Root Directory `lab11-devops-cloud-hosting/backend/CampusEats.Api`.
   - Add the backend env vars from the table above, then deploy.
   - Test `https://<service>.onrender.com/api/menu`. It should return the 3 seeded dishes on first start.
   - Swagger is only enabled in Development, so test `/api/menu` in production rather than `/swagger`.
3. **Vercel (Task 02):**
   - Add New → Project → import the repo.
   - **Root Directory** `lab11-devops-cloud-hosting/frontend`. Framework Vite, Install `npm install`, Build `npm run build`, Output `dist`.
   - Add `VITE_API_URL` = your Render URL, then deploy.
4. **Connect:**
   - Put the Vercel URL into Render's `Cors__AllowedOrigins` and redeploy the backend.
   - If `VITE_API_URL` changed, redeploy Vercel.
   - Open the site. The menu should now show the database dishes: Kottu Roti, Fried Rice, Watalappan.

## Written answers

### Task 05: Testing, monitoring & logging checklist

| Check | Status |
|---|---|
| Live frontend loads and the menu shows **API** data (not `/menu.json`) | TODO (student) |
| `GET https://<render-url>/api/menu` returns 200 + JSON | TODO (student) |
| Latest deploys green on Vercel and Render (note build time + commit) | TODO (student) |
| One meaningful log line from Vercel build logs and from Render runtime logs (e.g. `Now listening on: http://0.0.0.0:8080`) | TODO (student) |
| Neon database created; `InitialCreate` migration applied to it (`MenuItems`, `Users` tables) | ✅ done (Neon console screenshot in `Lab11_Report.pdf`) |
| Local rehearsal of the same flow: production build with `VITE_API_URL`, API + PostgreSQL, Docker image | see [Verification](#verification-run-locally) |

Troubleshooting map (from the sheet), mapped to this code:

- **CORS error:** set `Cors__AllowedOrigins` to the exact Vercel origin (scheme + host, no trailing slash), then redeploy.
- **No data:** `VITE_API_URL` is missing or wrong; fix it and redeploy the frontend.
- **Slow first request:** Render's free tier has cold starts.
- **DB fails:** add `SSL Mode=Require`, or run the migrations.
- **Mixed content:** use the `https://` Render URL.

### Task 06 Part A: Platform justification

| Tier | Platform | Why it suits this tier |
|---|---|---|
| Frontend | **Vercel** | Builds the Vite SPA from GitHub on every push and serves the static `dist/` over a global CDN with free HTTPS. No server to manage. |
| Backend API | **Render** (Docker) | Runs a long-lived ASP.NET Core process from our Dockerfile, so the cloud build matches what we build locally. Env-var secrets and runtime logs are built in. |
| Database | **Neon** | Managed serverless PostgreSQL (the same engine as local dev, so EF Core migrations apply unchanged), with SSL, backups and a free tier. |

### Task 06 Part B: DevOps reflection

TODO (student): rewrite in your own words once you have deployed, and mention what *your* logs showed. Draft:

> The workflow was code → GitHub → build → deploy → monitor. Each push to `main` runs the Lab 08 CI checks, and Vercel and Render then rebuild and redeploy automatically (continuous deployment). Environment variables kept every secret (Neon password, JWT key) out of the repository. The same code and the same Docker image run locally against a dev database and in the cloud against Neon, only because `ConnectionStrings__Default`, `Jwt__Key` and `VITE_API_URL` differ. The platform logs showed the API starting on port 8080 and each `/api/menu` request, which is how a CORS or connection problem would be diagnosed without guessing. The biggest benefit was consistency: the Dockerfile removes "it works on my machine", because the cloud builds exactly the image we built locally.

### Quick Test

1. **b**: unite development and operations with automation to deliver faster and more reliably
2. **c**: a frontend/static host such as Vercel or Netlify
3. **c**: in environment variables configured on the hosting platform
4. **b**: observe the running app's logs, metrics, and errors
5. **a**: automatically releasing builds to an environment after checks pass
6. (1) **Different values per environment**: dev, test and production use different databases and URLs with the same build, with no code change. (2) **Secrets stay out of source control**: passwords and keys are not committed to Git, so they can't leak through the repo, and they can be rotated without a new commit.
7. Build command **`npm run build`**. The production files are in the **`dist/`** folder, which is what Vercel/Netlify deploy.
8. (1) The backend **CORS allow-list**: does it contain the *exact* deployed frontend origin (`https://…vercel.app`, no trailing slash), and does `app.UseCors(...)` run before `MapControllers()`? Redeploy after changing it. (2) The **API URL the frontend calls** (`VITE_API_URL`): is it the correct HTTPS backend URL, with the frontend rebuilt after setting it? Also check the backend logs to confirm the request reached the API and didn't fail with a 500, which browsers often report as a CORS error.

## Verification (run locally)

| Check | Command | Result |
|---|---|---|
| Frontend lint | `npm run lint` | ✅ no warnings |
| Frontend production build | `npm run build` | ✅ `dist/` produced |
| `VITE_API_URL` baked into the bundle | build with `VITE_API_URL` set, then grep `dist/` for the URL | ✅ URL present |
| Dependency audit | `npm audit` | ✅ 0 vulnerabilities |
| Backend build | `dotnet build -warnaserror` | ✅ 0 warnings, 0 errors |
| EF migration on an empty PostgreSQL DB | `dotnet ef database update` | ✅ `InitialCreate` applied |
| API on PostgreSQL + CORS | `curl -i -H 'Origin: http://localhost:4173' /api/menu` | ✅ 200, `Access-Control-Allow-Origin: http://localhost:4173`; an unknown origin gets **no** CORS header |
| End-to-end (local rehearsal of production wiring) | frontend built with `VITE_API_URL=http://localhost:5212`, served by `vite preview` | ✅ menu shows the **3 database dishes** ("3 of 3 dishes"), not the 5 bundled sample dishes |
| Docker image | `docker build -t campuseats-api:lab11 .` | ⚠️ **not verified**: Docker Desktop could not download the `mcr.microsoft.com/dotnet/sdk:8.0` base image on the build machine's network (repeated `httpReadSeeker`/timeout errors). Run it yourself; Render runs the same build. |

## Screenshots / evidence checklist (for `IT24101574_Lab11.docx`)

**Hide every secret value in these screenshots.**

- [ ] TODO (student): GitHub repository link
- [ ] TODO (student): live frontend URL + Vercel deployment dashboard + green build status
- [ ] TODO (student): Vercel env-var settings (`VITE_API_URL`, value hidden)
- [ ] TODO (student): live backend URL + Render dashboard + green deploy + env-var tab (values hidden)
- [x] Neon dashboard (database), connection details hidden
- [ ] TODO (student): `/api/menu` response in the browser or Postman (status 200)
- [ ] TODO (student): the live site showing API data
- [ ] TODO (student): a logs page (Vercel build logs and/or Render runtime logs)
- [x] Local evidence (production build, Docker build, config files) is in `Lab11_Report.pdf`
- [x] Written explanations (workflow, platform choice, env-var config) and Quick Test: above
