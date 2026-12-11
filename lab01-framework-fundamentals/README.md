# Lab 01: Software Engineering Framework Fundamentals, Selection & Emerging Trends

Labsheet: [`../labsheets/Lab01.pdf`](../labsheets/Lab01.pdf)

## Overview

Lab 01 has no code. It is an evaluation lab: classify frameworks vs libraries (control-of-flow / Inversion of Control test), compare frameworks within one family, run the selection workflow with a weighted decision matrix for the **GreenCart** scenario, pick a stack for a real-world case and reflect on emerging trends. All answers are written below so you can study them and rewrite them in your own words for `IT24101574_Lab01.docx`.

## What was built (task → file map)

| Task | Where |
|---|---|
| Task 01: Framework or Library (10 rows + React grey zone) | [Task 01](#task-01--framework-or-library) |
| Task 02: Comparison table (Mobile family) + verdict | [Task 02](#task-02--framework-comparison-table-mobile-family) |
| Task 03: GreenCart weighted matrix, stack plan, architecture sketch | [Task 03](#task-03--selection-workflow-weighted-matrix--stack-plan) |
| Task 04: Real-world case (Option B) + trends table | [Task 04](#task-04--real-world-case--emerging-trends-reflection) |
| Quick Test Q1–Q8 | [Quick Test](#quick-test) |

## How to run

Nothing to run. Copy the answers into your Word document (rewrite them in your own words).

---

## Written answers

### Task 01: Framework or Library?

The test: **who controls the flow of execution?** If my code calls the tool whenever I choose, it is a library. If the tool runs the main loop and calls my code at its extension points (Inversion of Control, the "Hollywood Principle"), it is a framework.

| Technology | Framework / Library | Justification (who controls the flow?) |
|---|---|---|
| lodash | Library | My code calls `_.map`, `_.debounce` etc. whenever it wants; lodash never calls my code on its own. |
| ASP.NET Core | Framework | The ASP.NET Core host runs the request pipeline and calls my controllers/middleware when a request matches a route. |
| axios | Library | My code decides when to call `axios.get()`; axios just performs the HTTP request and returns a promise. |
| Flutter | Framework | The Flutter engine owns the app loop and calls my `build()` methods whenever it decides to re-render. |
| jQuery | Library | My script calls `$()` and its helpers on demand; jQuery has no lifecycle that calls into my code. |
| Angular | Framework | Angular bootstraps the app, creates components via DI and calls my lifecycle hooks (`ngOnInit`, etc.). |
| Express.js | Framework | Express runs the HTTP server loop and invokes my route handlers/middleware when a request arrives (a minimal framework). |
| NumPy | Library | My Python code calls NumPy functions to compute arrays; NumPy never calls back into my code. |
| React ★ | Library (grey zone) | I call `createRoot().render()`, but after that React calls my components and hooks when state changes. |
| Spring Boot | Framework | Spring Boot starts the application context, wires beans and calls my `@RestController` methods per request. |

**React grey-zone paragraph.** React describes itself as "a library for building user interfaces" because it only handles the view layer: routing, data fetching and project structure come from other libraries the developer chooses. However, once rendering starts, React controls *when* my components run (it calls them during reconciliation, and calls effects after commit), which is Inversion of Control within the UI layer. I classify React as a **library** because my code still decides the application's overall architecture and flow, and React only inverts control inside the rendering step; when combined with a meta-framework (e.g. Next.js), the result becomes a framework.

### Task 02: Framework Comparison Table (Mobile family)

| Criterion | Framework A: **Flutter** | Framework B: **React Native** | Framework C: **Native (SwiftUI / Jetpack Compose)** |
|---|---|---|---|
| Type | Cross-platform UI framework (own rendering engine) | Cross-platform framework (renders native components) | Platform-native UI frameworks (one per OS) |
| Language | Dart | JavaScript / TypeScript | Swift (iOS), Kotlin (Android) |
| Best fit / strengths | One codebase for iOS + Android (+ web); consistent pixel-perfect UI; hot reload; strong widget library | One codebase; reuses web/React skills and npm ecosystem; native look and feel | Best performance and first access to new OS features; best platform UX |
| Used by (industry) | Google (Google Pay), BMW, Alibaba, eBay Motors | Meta (Facebook, Instagram), Microsoft (Office/Teams parts), Shopify, Discord | Apple's own apps; most large banking/media apps (e.g. Uber, Airbnb native apps) |
| Main trade-off / cost | Dart is less common, so a smaller hiring pool; larger app size | Bridge/native-module complexity; performance tuning for heavy animations; dependency churn | Two codebases, two skill sets, roughly double the effort and cost |

**Verdict.** For a 3-developer student startup building its first product in 4 months, I would start with **Flutter**. One Dart codebase covers both iOS and Android, so the small team does not have to staff two native tracks (project fit + time to market). Hot reload and the large built-in Material widget set make the first working version fast, and Flutter's documentation and community are mature enough for beginners. React Native would be a close second only if the team already knew React well.

### Task 03: Selection Workflow, Weighted Matrix & Stack Plan

Workflow applied: **Requirements → Constraints → Shortlist → Prototype → Decide & record.**

- *Requirements:* iOS + Android student app, shop-owner web dashboard, order management, simple payments, must scale across faculties.
- *Constraints:* 3 developers, 4 months, small budget.
- *Shortlist (mobile layer):* Flutter, React Native, Native.
- *Prototype:* build the "browse shop → add to cart" screen in each shortlisted framework for 1–2 days.
- *Decide & record:* the weighted matrix below, recorded in the project's decision log.

#### Part A: Weighted decision matrix (layer evaluated: **Mobile app**)

Scores are 1–5; each cell shows `score (weighted = score × weight)`. The team has already used Flutter/Dart in SE3090 labs and knows some JavaScript.

| Criterion | Weight % | Candidate 1: Flutter | Candidate 2: React Native | Candidate 3: Native (Swift + Kotlin) |
|---|---|---|---|---|
| Team familiarity | 25% | 4 (1.00) | 3 (0.75) | 2 (0.50) |
| Time to first working version | 25% | 5 (1.25) | 4 (1.00) | 2 (0.50) |
| Hiring pool (if team grows) | 15% | 4 (0.60) | 5 (0.75) | 4 (0.60) |
| Ecosystem for our features | 20% | 4 (0.80) | 5 (1.00) | 4 (0.80) |
| Long-term maintainability | 15% | 4 (0.60) | 3 (0.45) | 4 (0.60) |
| **Weighted total** | **100%** | **4.25** | **3.95** | **3.00** |

Working: Flutter = 0.25·4 + 0.25·5 + 0.15·4 + 0.20·4 + 0.15·4 = 1.00 + 1.25 + 0.60 + 0.80 + 0.60 = **4.25**.

**Winner of this layer: Flutter (4.25 / 5)**, the highest weighted total.

#### Part B: GreenCart technology stack plan

| Layer | Your choice | Justification (cite one criterion) |
|---|---|---|
| Mobile app | Flutter | **Project fit / cost:** one codebase covers iOS + Android, and a 3-person team cannot staff two native tracks in 4 months (won the matrix). |
| Web dashboard | React (Vite) | **Community & ecosystem:** huge component/library ecosystem and documentation for forms, tables and charts in the shop-owner dashboard. |
| Backend API | ASP.NET Core Web API (C#) | **Performance & maturity:** fast, mature, with built-in DI, validation and JWT auth for orders and payments; one API serves both clients. |
| Database | PostgreSQL | **Integration / security:** relational data (students, shops, orders, payments) needs ACID transactions; integrates with EF Core and is free/open source (cost). |
| Delivery & hosting | GitHub Actions CI/CD → Vercel (dashboard), Render container (API), Neon managed PostgreSQL | **Cost & scalability:** free tiers fit the small budget, and managed services scale up if GreenCart spreads across faculties. |

#### Part C: Architecture sketch

```mermaid
flowchart LR
    subgraph Clients
        M["📱 Student mobile app<br/>Flutter (iOS + Android)"]
        W["🖥️ Shop-owner dashboard<br/>React (Vite)"]
    end
    subgraph Hosting["Delivery & hosting (GitHub Actions CI/CD)"]
        API["Backend REST API<br/>ASP.NET Core + JWT<br/>(Render container)"]
        DB[("PostgreSQL<br/>(Neon managed DB)")]
        PAY["Payment gateway<br/>(external)"]
    end
    M -- HTTPS / JSON --> API
    W -- HTTPS / JSON --> API
    API -- EF Core --> DB
    API -- HTTPS --> PAY
```

ASCII version (for Word):

```
 [Student Mobile App: Flutter] ─┐
                                ├─ HTTPS/JSON ─▶ [Backend API: ASP.NET Core + JWT] ─▶ [(PostgreSQL)]
 [Shop Dashboard: React/Vite] ──┘                        │
                                                         └─▶ [Payment gateway]
 Hosting: Vercel (dashboard) · Render (API container) · Neon (DB) · CI/CD: GitHub Actions
```

### Task 04: Real-World Case + Emerging-Trends Reflection

**Chosen scenario: Option B, a nationwide bus company: real-time seat booking and live tracking with heavy, spiky holiday traffic.**

#### Part A: Select and justify a stack

**Two most important NFRs:** (1) **Scalability / elasticity** under spiky holiday traffic; (2) **Consistency + real-time performance**: a seat must never be double-booked, and bus locations must update live.

**Top three selection criteria and why they matter here:**

1. **Performance & scalability:** holiday peaks can be 10× normal load; the stack must scale horizontally and handle many concurrent WebSocket connections for live tracking.
2. **Maturity & reliability (data integrity):** seat booking is a money transaction; we need proven transactional databases and frameworks, not experimental ones.
3. **Integration (real-time + cloud):** the stack must integrate with real-time messaging (WebSockets/SignalR), maps/GPS feeds and payment gateways.

| Layer | Choice | Criterion it reflects |
|---|---|---|
| Mobile / frontend | Flutter mobile app for passengers + React web booking site | Integration: both have mature maps and WebSocket packages; one mobile codebase |
| Backend | ASP.NET Core Web API + SignalR for live tracking | Performance & scalability: high-throughput, async, built-in real-time hub |
| Database | PostgreSQL (seat inventory with row-level locks/transactions) + Redis cache for seat-availability reads | Maturity & reliability: ACID transactions prevent double booking; cache absorbs read spikes |
| Hosting | Containers on a managed cloud (e.g. Azure App Service / AWS ECS) with auto-scaling + managed PostgreSQL | Performance & scalability: scale out for holidays, scale back in afterwards |

#### Part B: Emerging-trends table

| Trend | Apply? (Yes/No) | Where / why | One risk or cost |
|---|---|---|---|
| Microservices | Not now (partial) | Start as a modular monolith; split out only the **live-tracking service** because it scales differently from booking. | Distributed-system complexity: network failures, data consistency across services, more DevOps work. |
| Serverless functions | Yes (selectively) | Event-driven jobs with spiky load: sending e-tickets/SMS, processing GPS pings, nightly reports. | Cold starts and vendor lock-in; hard to debug and cost can grow at high sustained volume. |
| Cloud-native & DevOps (CI/CD) | Yes | Containers + auto-scaling + CI/CD pipelines let us deploy safely and scale for holiday peaks. | Learning curve and cloud cost; misconfigured pipelines or IaC can take production down. |
| AI-assisted / agentic development | Yes (with human review) | Use AI assistants to generate tests, boilerplate and documentation faster. | Generated code can be insecure or wrong; humans must review, test and take responsibility. |

**Reflection:** Frameworks and trends will keep changing, but the selection method (requirements → constraints → shortlist → prototype → decide & record) stays the same. **The options change; the method does not.**

---

## Quick Test

| Q | Answer |
|---|---|
| Q1 | **(c)** who controls the flow of execution |
| Q2 | **(b)** Inversion of Control |
| Q3 | **(b)** Flutter (cross-platform) |
| Q4 | **(c)** has the highest weighted score against your project's criteria |
| Q5 | **(b)** review, test and take responsibility for the output |

**Q6.** *Benefit:* a large framework gives structure, built-in features (routing, DI, security) and conventions, so the team builds faster and more consistently. *Cost:* a steep learning curve and heavy setup/boilerplate that can eat a short project's limited time.

**Q7.** Requirements → Constraints → Shortlist → Prototype → Decide & record.

**Q8.** No. axios is a **library**: the classmate's code decides when to call `axios.get()` and axios simply returns the result. Nothing inverts control; axios never calls the classmate's code at extension points, so it is not a framework.

---

## Screenshots / evidence checklist (for `IT24101574_Lab01.docx`)

- [ ] TODO (student): Student name, IT number, "Lab 01" on the first page
- [ ] Task 01 table + React grey-zone paragraph
- [ ] Task 02 comparison table + verdict
- [ ] Task 03 Part A matrix, Part B stack table, Part C diagram (render the Mermaid diagram on GitHub or redraw it in Word/SmartArt)
- [ ] Task 04 Part A stack + criteria, Part B trends table + reflection sentence
- [ ] Quick Test Q1–Q8 in a labelled "Quick Test" section
- [ ] TODO (student): rename the file `IT24101574_Lab01.docx` and upload it to CourseWeb
