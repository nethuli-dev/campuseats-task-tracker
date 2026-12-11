# CampusEats: SE3090 Software Engineering Frameworks, Labs 01–11

One repository containing every SE3090 lab practical, built around a single running example: **CampusEats**, a campus food-ordering system. The same project grows lab by lab: a React dashboard (Lab 02), a C# REST API (Lab 03), PostgreSQL + JWT auth (Lab 04), CI/CD (Lab 08), Flutter mobile apps (Labs 09–10), and cloud deployment (Lab 11). Labs 05–07 build an agentic-AI service with LangChain/LangGraph and Gemini.

Every lab folder has its own `README.md` with these sections: overview, a task → file map, how to run, written answers including the Quick Test, and an evidence checklist. Each also contains `LabNN_Report.pdf`, with what was done and real screenshots or kernel outputs.

## Lab index

| Lab | Folder | Topic | Stack |
|---|---|---|---|
| 01 | [`lab01-framework-fundamentals`](lab01-framework-fundamentals/) | Framework fundamentals, selection & emerging trends (written) | — |
| 02 | [`lab02-advanced-react`](lab02-advanced-react/) | CampusEats dashboard: components, hooks, routing, forms | Vite 8, React 19, React Router 7 |
| 03 | [`lab03-csharp-rest-api`](lab03-csharp-rest-api/) | CampusEats.Api: layered REST API with DTOs + DI | .NET 8, ASP.NET Core, Swagger |
| 04 | [`lab04-database-auth`](lab04-database-auth/) | PostgreSQL via EF Core, BCrypt, JWT, role-based access | EF Core 8, Npgsql, JwtBearer |
| 05 | [`lab05-agentic-ai-part1`](lab05-agentic-ai-part1/) | Hello, Agent: the hand-rolled tool loop, `create_agent`, FastAPI | Python, LangChain, Gemini |
| 06 | [`lab06-agentic-ai-part2`](lab06-agentic-ai-part2/) | Grounded, stateful agent: hybrid RAG, LangGraph, checkpointing, human-in-the-loop | LangGraph, Chroma, BM25 |
| 07 | [`lab07-agentic-ai-part3`](lab07-agentic-ai-part3/) | Research Desk: supervisor + workers, evaluation, prompt-injection drill | LangGraph, FastAPI |
| 08 | [`lab08-git-cicd-security`](lab08-git-cicd-security/) | Git branching, PRs, issues, GitHub Actions CI, security review | Git, GitHub Actions |
| 09 | [`lab09-flutter-mobile-app`](lab09-flutter-mobile-app/) | Student Task Manager: first Flutter app | Flutter 3.47, Dart 3.13 |
| 10 | [`lab10-flutter-ui-data-api`](lab10-flutter-ui-data-api/) | Student Notes Manager: navigation, forms, local storage, REST API | Flutter, `http`, `shared_preferences`, `url_launcher` |
| 11 | [`lab11-devops-cloud-hosting`](lab11-devops-cloud-hosting/) | Deploy the full stack: Vercel + Render (Docker) + Neon | Docker, env-var configuration |

The original lab sheets are in [`labsheets/`](labsheets/) (`Lab01.pdf` … `Lab11.pdf`).

## Repository layout

```
campuseats-task-tracker/
├── .github/workflows/ci.yml        # Lab 08 CI: sheet job + React and .NET builds
├── labsheets/                      # Lab01.pdf … Lab11.pdf
├── lab01-framework-fundamentals/   # README (written answers) + report
├── lab02-advanced-react/campuseats-dashboard/
├── lab03-csharp-rest-api/CampusEats.Api/
├── lab04-database-auth/CampusEats.Api/
├── lab05-agentic-ai-part1/         # lab.ipynb, api/main.py
├── lab06-agentic-ai-part2/         # lab.ipynb, api/main.py, data/
├── lab07-agentic-ai-part3/         # lab.ipynb, api/main.py, data/, eval_dataset.json
├── lab08-git-cicd-security/src/tasks.js
├── lab09-flutter-mobile-app/student_task_manager/
├── lab10-flutter-ui-data-api/student_notes_manager/
├── lab11-devops-cloud-hosting/{frontend, backend/CampusEats.Api}
├── PUSH_GUIDE.md                   # how to push + the Lab 08 Git flow + Lab 11 deployment order
└── README.md
```

## Prerequisites

| Tool | Used by | Version used to build/verify |
|---|---|---|
| Node.js + npm | Labs 02, 08, 11 | Node 24 (CI uses Node 20) |
| .NET SDK 8 | Labs 03, 04, 11 | 8.0.x, plus `dotnet tool install --global dotnet-ef` |
| PostgreSQL | Labs 04, 11 | 16 (any recent version) |
| Python 3.12 | Labs 05–07 | with a per-lab virtual environment |
| Google AI Studio API key | Labs 05–07 | free tier; `.env` file per lab (never committed) |
| Flutter SDK | Labs 09, 10 | 3.47.2 / Dart 3.13.2; Xcode for the iOS simulator, Android Studio for an emulator |
| Docker | Lab 11 (optional locally) | Docker Desktop |
| Git + GitHub account | Lab 08, everything else | see `PUSH_GUIDE.md` |

## How to run (quick reference)

```bash
# Lab 02: React dashboard            → http://localhost:5173
cd lab02-advanced-react/campuseats-dashboard && npm ci && npm run dev

# Lab 03: in-memory REST API         → http://localhost:5xxx/swagger
cd lab03-csharp-rest-api/CampusEats.Api && dotnet run

# Lab 04: API + PostgreSQL + JWT
cd lab04-database-auth/CampusEats.Api && dotnet ef database update && dotnet run

# Labs 05–07: notebooks (one venv per lab)
cd lab05-agentic-ai-part1 && python3 -m venv .venv && source .venv/bin/activate \
  && pip install -r requirements.txt && cp .env.example .env   # paste your key into .env
jupyter lab lab.ipynb

# Lab 08: the exercise file
node lab08-git-cicd-security/src/tasks.js

# Labs 09/10: Flutter (Android emulator, iPhone simulator or Chrome)
cd lab10-flutter-ui-data-api/student_notes_manager && flutter pub get && flutter run

# Lab 11: see lab11-devops-cloud-hosting/README.md
```

## Configuration and secrets

- No real secret is committed. The only credentials in the repository are **obvious development placeholders**:
  - `Password=postgres` in the Lab 04/11 `appsettings.json`
  - `Jwt:Key = "dev-only-secret-change-me-min-32-characters!!"`

  Both are overridden by environment variables in production (`ConnectionStrings__Default`, `Jwt__Key`; see Lab 11).
- Labs 05–07 read `GOOGLE_API_KEY` from a local `.env`. Only `.env.example` is committed, and `.env` is git-ignored.
- One root `.gitignore` covers Node (`node_modules/`, `dist/`), .NET (`bin/`, `obj/`), Flutter (`build/`, `.dart_tool/`, generated iOS/Android files), Python (`.venv/`, `__pycache__/`, `chroma_db/`) and OS junk.

## Continuous integration

`.github/workflows/ci.yml` runs on pushes to `main`, `feature/**` and `chore/**`, and on PRs into `main`:

- `build-and-check`: the Lab 08 sheet's job (checkout, list files, check `README.md` exists)
- `build-react`: `npm ci` + `npm run build` for both React apps
- `build-dotnet`: `dotnet restore` + `dotnet build` for all three APIs

## Pushing to GitHub and deploying

See **[`PUSH_GUIDE.md`](PUSH_GUIDE.md)**. It covers creating the repo, the initial commit, the Lab 08 branch/PR/issue/CI flow (in the order the lab asks for), and the Lab 11 deployment order: Neon → Render → Vercel → set `VITE_API_URL` → redeploy.
