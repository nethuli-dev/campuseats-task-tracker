# Lab 08: Git, Collaborative Development, CI/CD, Security & Code Quality

Labsheet: [`../labsheets/Lab08.pdf`](../labsheets/Lab08.pdf)

## Overview

This whole repository **is** the `campuseats-task-tracker` repo the labsheet asks for. Lab 08's own files are:

| Sheet item | Location in this repo |
|---|---|
| `README.md` (project overview) | [`/README.md`](../README.md) at the repo root |
| `.gitignore` (node_modules, bin, obj, …) | [`/.gitignore`](../.gitignore) at the repo root |
| `src/tasks.js` | [`lab08-git-cicd-security/src/tasks.js`](src/tasks.js) |
| `.github/workflows/ci.yml` | [`/.github/workflows/ci.yml`](../.github/workflows/ci.yml): it **must** live at the repo root, otherwise GitHub Actions ignores it |

The Git/GitHub steps (repo, branches, PRs, review, issues, Actions run, Dependabot) are done by you on GitHub. Exact copy-paste commands are in [`/PUSH_GUIDE.md`](../PUSH_GUIDE.md) §3.

## What was built (task → file map)

| Task | What | Where |
|---|---|---|
| 01 | Public repo `campuseats-task-tracker`, cloned, `git status`, `git remote -v` | TODO (student): GitHub, see PUSH_GUIDE §1–2 |
| 02 | `feature/add-task-list` branch, `src/tasks.js` task list, conventional commit, `git push -u` | `src/tasks.js` (lines 1–7); PUSH_GUIDE §3a |
| 03 | PR → review comment → merge → delete branch → `git pull` | TODO (student): GitHub, PUSH_GUIDE §3a |
| 04 | 3 labelled issues, `Closes #1` | [issues list below](#task-04--issues-to-create); PUSH_GUIDE §3b |
| 05 | `ci.yml` on `chore/add-ci` → PR → green run → merge | `/.github/workflows/ci.yml`; PUSH_GUIDE §3c |
| 06 | Problem list, secure `calculateTotal`, `npm audit`, reflection | `src/tasks.js` (from line 9); [answers below](#task-06--code-quality-and-security-review) |

### The CI workflow

`ci.yml` contains:

1. **`build-and-check`**: the labsheet's workflow **verbatim**. Triggers: push to `main`, `feature/**`, `chore/**`; PRs to `main`. It checks out the repo, lists the files and checks that `README.md` exists.
2. **`build-react`** (from the sheet's "Extend the pipeline" box): Node 20, `npm ci` + `npm run build`, for `lab02-advanced-react/campuseats-dashboard` and `lab11-devops-cloud-hosting/frontend`.
3. **`build-dotnet`** (from the same box): .NET 8, `dotnet restore` + `dotnet build`, for the Lab 03, Lab 04 and Lab 11 APIs.

Jobs 2–3 use a matrix with `working-directory`, so every push proves that the web apps and APIs in the repo build. A red ❌ check on a PR marks it as failing. With branch protection ("Require status checks to pass") switched on, GitHub disables the Merge button until the check is green. **That is how a failing check blocks a merge.**

## How to run (local checks)

```bash
node --check lab08-git-cicd-security/src/tasks.js   # syntax check
node lab08-git-cicd-security/src/tasks.js           # → CampusEats has 3 open tasks
```

The workflow runs on GitHub after you push (Actions tab).

## Written answers

### Task 02: Branching strategy (one line)

I use **GitHub Flow**: `main` is always deployable. Each change gets its own short-lived branch named by type (`feature/…`, `fix/…`, `chore/…`), with Conventional Commit messages (`feat:`, `fix:`, `chore:`), and is merged into `main` only through a reviewed pull request with a green CI check.

### Task 04: Issues to create

| # | Title | Label | Description |
|---|---|---|---|
| 1 | Add due dates to tasks | `enhancement` | Each task in `src/tasks.js` should have an optional due date so the team can prioritise. |
| 2 | Fix typo in README | `documentation` (or `bug`) | Correct a spelling mistake in the root README overview. |
| 3 | Add CI workflow | `enhancement` | Add a GitHub Actions workflow that runs on every push and PR to `main`. |

**Linking work to issues:** if a commit message or PR description contains `Closes #3` (also `Fixes #n` / `Resolves #n`), GitHub links the PR to that issue and **closes the issue automatically when the PR is merged into the default branch**. In the push guide, the `chore/add-ci` PR body contains `Closes #3`, and a README-typo commit contains `Closes #2`.

### Task 06: Code quality and security review

**Step 1: problems in the "before" code**

```js
function calc(a, b, t) {
  var x = a * b;
  if (t == "vip") { x = x - x * 0.1 }
  console.log("API_KEY=sk_live_9f8a7b6c5d");  // !!
  return x
}
```

1. **Hard-coded secret**: a live API key is in the source and is even printed to the console. Anyone with repo or log access can steal it, and it stays in Git history forever.
2. **Unclear names**: `calc`, `a`, `b`, `t`, `x` say nothing about price, quantity, customer type or total.
3. **Magic number**: `0.1` has no name; it should be a named constant `VIP_DISCOUNT`.
4. **`var` instead of `const`/`let`**: function-scoped and re-assignable, which invites bugs. `x` is also mutated instead of computing a value.
5. **Loose equality `==`**: type coercion can give surprising matches; use `===`.
6. **No input validation**: negative price or quantity silently produces negative totals.
7. Minor style problems: missing semicolons and inconsistent formatting.

**Step 2: the improved code** is in [`src/tasks.js`](src/tasks.js): `VIP_DISCOUNT` constant, `calculateTotal(price, quantity, customerType)`, input validation that throws, `const`, `===`, and no secret (it comes from `process.env.API_KEY`). The "before" version with the fake key is deliberately **never committed**. GitHub push protection may also block `sk_live_…`-style strings.

**Step 3: dependency check (`npm audit`)**

`npm audit` was run in `lab02-advanced-react/campuseats-dashboard` (React 19, react-router-dom 7, Vite 8) and `lab11-devops-cloud-hosting/frontend` during preparation:

```
found 0 vulnerabilities
```

So no fix was needed. If audit reports a vulnerable package, `npm audit fix` upgrades it to the nearest safe version within the allowed semver range, and `npm audit fix --force` is used only after checking the breaking changes. TODO (student): also enable **Dependabot alerts** (Settings → Code security → Dependabot alerts) and screenshot the Security tab.

**Step 4: reflection**

Secrets must never be committed, because Git keeps every version forever and public repos are scanned by bots within minutes. A leaked key has to be treated as compromised: remove it, rotate it, and move it to an environment variable or secret store. Dependencies need regular checking (`npm audit`, Dependabot) because most of our shipped code is third-party, and known CVEs are exploited quickly. Code review and CI improve quality together: a reviewer catches unclear names, missing validation and leaked secrets, while CI automatically proves that every change still builds, and a failing check blocks the merge so broken code never reaches `main`.

### Quick Test

| Q | Answer |
|---|---|
| Q1 | **(c)** `git switch -c new` |
| Q2 | **(a)** propose changes and have them reviewed before merging |
| Q3 | **(d)** automatically build, test, and deploy changes |
| Q4 | **(b)** `.github/workflows/` as `.yml` files |
| Q5 | **(c)** store secrets in environment variables and never commit them |

**Q6.**

```bash
git add .
git commit -m "fix: correct total"
```

**Q7.** Commit → **Build** → **Test** → Package → **Deploy** → Monitor (any three in order, e.g. Build → Test → Deploy).

**Q8.** **Risk:** anyone who can see the repo or its history (or bots scanning public GitHub) can steal the key and use the service as us: data theft, abuse and unexpected bills. Deleting it in a later commit does not help, because it stays in Git history. **Three actions:**

1. **Revoke/rotate** the key immediately at the provider.
2. **Remove** it from the code (and purge it from history with `git filter-repo` / BFG if needed).
3. **Move** it to an environment variable or secret store (user-secrets, GitHub Secrets), and add `appsettings.*.local.json` / `.env` to `.gitignore` so it cannot happen again.

## Screenshots / evidence checklist (for `IT24101574_Lab08.docx`)

- [x] Name and IT number (Dhanapala N.N, IT24101574) · [ ] TODO (student): **GitHub repository link**
- [ ] TODO (student): GitHub repo page; terminal showing `git status` and `git remote -v` (Task 01)
- [ ] TODO (student): `git switch -c feature/add-task-list`, commit, push; branch list + commit history (Task 02)
- [ ] TODO (student): open PR with description, a review comment, the merged PR (Task 03)
- [ ] TODO (student): Issues list with 3 labelled issues; an issue auto-closed by `Closes #n` (Task 04)
- [ ] TODO (student): Actions tab green run + the passing check on the `chore/add-ci` PR; `ci.yml` snippet (Task 05)
- [ ] TODO (student): improved `tasks.js` commit; `npm audit` output and/or Dependabot alerts enabled (Task 06)
- [ ] Branching-strategy note, code-quality list, security reflection, Quick Test Q1–Q8
