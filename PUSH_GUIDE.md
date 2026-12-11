# PUSH_GUIDE: putting this project on GitHub (and deploying Lab 11)

Nothing in this folder has been pushed, committed or deployed. These are the steps for **you** to run with your own GitHub, Vercel, Render and Neon accounts. Lab 08 is *about* the Git history itself (branches, PRs, issues, CI), so the order below recreates exactly the history that lab asks you to screenshot.

> Conventional commit prefixes used throughout: `feat:` new feature · `fix:` bug fix · `docs:` documentation · `chore:` tooling/config · `refactor:` restructure without behaviour change · `test:` tests · `ci:` pipeline changes.

---

## 0. Before you start

```bash
cd campuseats-task-tracker
git --version                                   # any recent Git
git config --global user.name  "Your Name"
git config --global user.email "you@example.com"
```

Check that nothing secret or heavy will be committed:

```bash
git init -b main                                 # if not already a repo
git status --porcelain --ignored | grep '^!!'    # node_modules, bin, obj, build, .env … must be listed as ignored
find . -name ".env" -not -path "*/node_modules/*" # should print nothing (only .env.example files exist)
du -sh .                                          # whole project size on disk (generated folders included)
```

If you ran any app locally, the generated folders (`node_modules/`, `dist/`, `bin/`, `obj/`, `build/`, `.dart_tool/`, `.venv/`, `chroma_db/`) are ignored by the root `.gitignore`, so they will not be committed even though they exist on disk.

## 1. Create the empty GitHub repository (Lab 08, Task 01)

1. On github.com: **New repository** → name `campuseats-task-tracker` → Public (or Private if your lecturer prefers) → **do NOT tick "Add a README", .gitignore or licence**. This repo already has them, and an auto-generated README creates a conflicting first commit.
2. Copy the HTTPS URL it shows, e.g. `https://github.com/<you>/campuseats-task-tracker.git`.

## 2. The initial commit (everything except the Lab 08 exercise files)

The Lab 08 exercise files (`lab08-git-cicd-security/src/tasks.js` and `.github/workflows/ci.yml`) must arrive on their own branches through PRs, so park them outside the repo first:

```bash
mkdir -p ~/lab08-parked
mv lab08-git-cicd-security/src/tasks.js ~/lab08-parked/tasks.full.js
mv .github/workflows/ci.yml            ~/lab08-parked/ci.yml

git add .
git status                      # review: no node_modules / bin / obj / .env in the list
git commit -m "chore: initial commit of SE3090 labs 01-11"
git remote add origin https://github.com/<you>/campuseats-task-tracker.git
git push -u origin main
git remote -v                   # screenshot for Lab 08 Task 01 (with git status)
```

## 3. Lab 08 Task 02: feature branch with the task list

```bash
git switch -c feature/add-task-list
mkdir -p lab08-git-cicd-security/src
sed -n '1,7p' ~/lab08-parked/tasks.full.js > lab08-git-cicd-security/src/tasks.js   # just the task list + console.log
node lab08-git-cicd-security/src/tasks.js         # → CampusEats has 3 open tasks
git add lab08-git-cicd-security/src/tasks.js
git commit -m "feat: add initial CampusEats task list"
git push -u origin feature/add-task-list
git branch -a && git log --oneline --graph --all  # screenshot
```

## 4. Lab 08 Task 03: pull request, review, merge

1. On GitHub: **Compare & pull request** → base `main` ← compare `feature/add-task-list`.
2. Title `feat: add initial CampusEats task list`; describe what and why.
3. Add a review comment on a line (Files changed → `+`), then **Merge pull request** → **Delete branch**.
4. Locally:
   ```bash
   git switch main && git pull
   ```

## 5. Lab 08 Task 04: three labelled issues

On GitHub → **Issues → New issue**:

| Title | Label |
|---|---|
| Add due dates to tasks | `enhancement` |
| Fix typo in README | `documentation` (or `bug`) |
| Add CI workflow | `enhancement` |

**Numbering note:** GitHub numbers issues and pull requests from one shared counter. Your PR from step 4 is probably **#1**, so these issues will be **#2, #3, #4**. Use the real number GitHub shows for "Add CI workflow" (called **#N** below).

## 6. Lab 08 Task 05: CI workflow through a PR that goes green

```bash
git switch -c chore/add-ci
mkdir -p .github/workflows
cp ~/lab08-parked/ci.yml .github/workflows/ci.yml
git add .github/workflows/ci.yml
git commit -m "chore: add GitHub Actions CI workflow" -m "Closes #N"
git push -u origin chore/add-ci
```

On GitHub, open a PR from `chore/add-ci`. Put **`Closes #N`** in the description too. Wait for the **Actions** checks to turn green:

- `build-and-check`: the sheet's job
- `build-react`: Lab 02 and Lab 11 frontends, `npm ci` + `npm run build`
- `build-dotnet`: the three APIs, `dotnet restore` + `dotnet build`

Screenshot the green checks, then merge. Issue #N closes automatically (screenshot it).

```bash
git switch main && git pull
```

## 7. Lab 08 Task 06: code-quality refactor + dependency security

Commit only the **clean** version. Never commit the sheet's "before" example: it contains a hard-coded `sk_live…` key, and anything pushed to GitHub stays in history.

```bash
git switch -c refactor/calculate-total
cp ~/lab08-parked/tasks.full.js lab08-git-cicd-security/src/tasks.js
node --check lab08-git-cicd-security/src/tasks.js
git add lab08-git-cicd-security/src/tasks.js
git commit -m "refactor: clear names and a named constant for the VIP discount; no secrets in code"
git push -u origin refactor/calculate-total      # open a PR, let CI pass, merge
```

Dependency check:

```bash
cd lab02-advanced-react/campuseats-dashboard && npm audit     # → found 0 vulnerabilities (screenshot)
```

On GitHub: **Settings → Code security → Dependabot alerts → Enable** (and optionally Dependabot security updates). Screenshot it.

Clean up: `rm -r ~/lab08-parked`.

## 8. Everyday commits after this

Work on a short-lived branch, commit with a conventional prefix, push, open a PR, let CI pass, then merge:

```bash
git switch -c docs/lab-reports
git add <files>
git commit -m "docs: add Lab 05 evidence"
git push -u origin docs/lab-reports
```

---

## 9. Lab 11: deployment order (Neon → Render → Vercel → `VITE_API_URL` → redeploy)

A tier can only point at something that already exists, so deploy from the bottom up. Full details are in `lab11-devops-cloud-hosting/README.md`. **Hide values in every screenshot.**

1. **Neon (database)**
   - Create a project, then a database named `campuseats`. Copy the host, user and password.
   - Create the tables from your laptop:
     ```bash
     cd lab11-devops-cloud-hosting/backend/CampusEats.Api
     ConnectionStrings__Default="Host=<neon-host>;Database=campuseats;Username=<user>;Password=<pwd>;SSL Mode=Require;Trust Server Certificate=true" \
       dotnet ef database update
     ```
2. **Render (backend API)**
   - New → **Web Service** → this GitHub repo → Runtime **Docker**.
   - Root Directory: `lab11-devops-cloud-hosting/backend/CampusEats.Api`.
   - Environment variables:
     - `ConnectionStrings__Default`: the Neon string above
     - `Jwt__Key`: a new long random secret
     - `Jwt__Issuer=CampusEats`
     - `Jwt__Audience=CampusEatsUsers`
     - `Cors__AllowedOrigins`: leave the default for now
   - Deploy, then open `https://<service>.onrender.com/api/menu`. It should return 200 and JSON.
3. **Vercel (frontend)**
   - Add New → Project → this repo.
   - Root Directory: `lab11-devops-cloud-hosting/frontend`. Framework: Vite (build `npm run build`, output `dist`).
   - Environment variable `VITE_API_URL` = `https://<service>.onrender.com` (no trailing slash). Deploy.
4. **Connect the tiers**
   - Set Render's `Cors__AllowedOrigins` to your exact Vercel URL (e.g. `https://campuseats-web.vercel.app`) → redeploy Render.
5. **Redeploy Vercel** whenever `VITE_API_URL` changes, because Vite bakes it in at build time.
   - Open the site: the menu should show the database dishes.
   - Check the logs on both dashboards (Lab 11 Task 05).

After this, every push to `main` runs CI (Lab 08), and Vercel and Render redeploy automatically (continuous deployment).
