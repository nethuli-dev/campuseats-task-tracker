# Lab 02: Advanced React Frontend Development

Labsheet: [`../labsheets/Lab02.pdf`](../labsheets/Lab02.pdf)

## Overview

**CampusEats Menu & Orders Dashboard**: a Vite + React (JavaScript) single-page app. Students browse a menu of dishes, search with a debounced search box, open a dish detail page (`/dish/:id`) and place an order through a validated form. Data is loaded from `public/menu.json` with explicit loading / success / error states.

## What was built (task → file map)

All paths are relative to `campuseats-dashboard/`.

| Task | What | Files |
|---|---|---|
| 01 | Vite scaffold, feature-based folders, `menu.json`, heading | `src/` tree below, `public/menu.json`, `src/App.jsx` |
| 02 | Reusable `DishCard` (props + "Sold out" conditional), `MenuList` (keys + empty state) | `src/features/menu/components/DishCard.jsx`, `MenuList.jsx` |
| 03 | Controlled search + `useDebounce` hook (with cleanup) | `src/features/menu/hooks/useDebounce.js`, `components/SearchBar.jsx`, `pages/MenuPage.jsx` |
| 04 | `useFetch` hook → `{ data, isLoading, error }`, three states rendered, data from `/menu.json` | `src/features/menu/hooks/useFetch.js`, `services/menuApi.js`, `pages/MenuPage.jsx` |
| 05A | React Router: `/`, `/dish/:id` (`useParams`), `/order`, `*` 404, `NavLink` nav bar | `src/main.jsx` (`BrowserRouter`), `src/App.jsx` (nav), `src/routes/AppRoutes.jsx`, `pages/DishDetailPage.jsx`, `src/components/NotFound.jsx` |
| 05B | Controlled order form, `validate()`, per-field errors, blocked submit, success message | `src/features/menu/pages/OrderPage.jsx` |
| 05C | State-justification table | [below](#part-c--state-justification-table-lo4) |
| Shared UI | `Button`, `Spinner` | `src/components/` |

Feature-based structure (grouped by domain, not by file type):

```
campuseats-dashboard/
├── public/
│   └── menu.json                 # 5 sample dishes, served at /menu.json
└── src/
    ├── components/               # shared, reusable UI
    │   ├── Button.jsx
    │   ├── Spinner.jsx
    │   └── NotFound.jsx          # 404 page
    ├── features/
    │   └── menu/
    │       ├── components/       # DishCard, MenuList, SearchBar
    │       ├── hooks/            # useDebounce, useFetch
    │       ├── services/         # menuApi (MENU_URL, helpers)
    │       └── pages/            # MenuPage, DishDetailPage, OrderPage
    ├── routes/
    │   └── AppRoutes.jsx
    ├── App.jsx                   # layout + NavLink nav bar
    └── main.jsx                  # <BrowserRouter> wrapper
```

Notes on small deviations from the sheet's listings:

- The routes from the sheet's `App.jsx` listing are in `src/routes/AppRoutes.jsx`, because the sheet's target structure has a `routes/` folder. `App.jsx` renders the nav bar plus `<AppRoutes />`.
- `useFetch` returns exactly `{ data, isLoading, error }`. Instead of calling `setIsLoading(true)` synchronously inside the effect (which the linter flags as `react(set-state-in-effect)`), it records which URL the stored result belongs to and derives `isLoading` from that. The behaviour and cleanup (`active = false`) are the same as in the sheet.
- Prices are shown as `Rs. 750` (UI styling choice) instead of the sheet's `toFixed(2)` (`Rs. 750.00`).
- Each `DishCard` is a link to `/dish/:id` so the detail route can be reached by clicking.

## How to run

Requires Node.js 20+ (tested with Node 24).

```bash
cd lab02-advanced-react/campuseats-dashboard
npm install          # or: npm ci
npm run dev          # http://localhost:5173
npm run lint         # oxlint (Vite's current React template linter)
npm run build        # production build → dist/
```

To test the error state (Task 04, step 4): in `src/features/menu/services/menuApi.js`, temporarily change `MENU_URL` to `"/wrong.json"`, check the red error banner, then change it back.

## Written answers

### Brief explanation per task (2–3 sentences each, for the Word doc)

- **Task 01:** I scaffolded the app with Vite's React template and organised `src/` by feature (`features/menu/...`) rather than by file type, so everything about the menu domain lives together and the codebase scales. Shared UI (`Button`, `Spinner`) lives in `src/components`.
- **Task 02:** `DishCard` is a pure presentational component that receives one `dish` through props and conditionally renders a "Sold out" badge. `MenuList` maps the array to cards with `key={dish.id}` and shows an empty-state message when the array is empty.
- **Task 03:** The search input is controlled: its `value` comes from `query` state, and `onChange` updates it. `useDebounce` delays the value by 400 ms and clears the timeout in its cleanup, so filtering only runs after the user stops typing.
- **Task 04:** `useFetch(url)` wraps `fetch` and returns `{ data, isLoading, error }`. `MenuPage` renders all three states (spinner, error banner, list). The cleanup flag ignores responses that arrive after unmount.
- **Task 05:** React Router provides `/`, `/dish/:id` (read with `useParams`), `/order` and a `*` 404 route, with `NavLink` highlighting the active page. The order form is controlled; `validate()` returns per-field errors, submission is blocked while any exist, and a success message is shown on valid input.

### Part C: State-justification table (LO4)

| Piece of state | Tool you would use | Why (one line) |
|---|---|---|
| Search box text | `useState` (local UI state) | Only `MenuPage` needs it and it changes on every keystroke, so it should stay local. |
| Menu data from the API | TanStack Query (`useQuery`), or the custom `useFetch` hook in this lab | It is **server state**: it needs caching, loading/error states, refetching and de-duplication. |
| Logged-in user (shared app-wide) | Context API (`AuthContext`) | Global, rarely-changing data needed by many components (nav, guards); Context avoids prop drilling. |
| A cart of selected dishes | Zustand (or Redux Toolkit / `useReducer` + Context) | Shared client state updated from many places (menu, detail, checkout) with clear actions (add/remove). |

Optional enhancement note (Task 04): a query library such as TanStack Query beats a hand-written `useFetch` at scale because it adds caching, background refetching, request de-duplication, retries and stale-while-revalidate without extra code.

### Quick Test

| Q | Answer |
|---|---|
| Q1 | **(b)** server state |
| Q2 | **(c)** TanStack Query |
| Q3 | **(b)** an unstable (newly created) prop |
| Q4 | **(c)** `useCallback` |
| Q5 | **(b)** only if the API enforces authorization |

**Q6.** Group files **by feature/domain** (e.g. `features/menu/` holds that feature's components, hooks, services and pages), not by file type. This avoids the "group by file type" anti-pattern (giant global `components/`, `hooks/`, `services/` folders), where related code is scattered and hard to maintain as the app grows.

**Q7.**

```jsx
const [query, setQuery] = useState("");
<input value={query} onChange={(e) => setQuery(e.target.value)} />
```

**Q8.**

- (a) Whether a modal is open → `useState` in the component that owns the modal: it is local UI state.
- (b) The product list returned by the API → TanStack Query (`useQuery`): it is server state that needs caching plus loading/error handling.
- (c) The logged-in user shared across the whole app → Context API (or Zustand): global client state read by many components.

## Screenshots / evidence checklist (for `IT24101574_Lab02.docx`)

- [x] Name and IT number: Dhanapala N.N, IT24101574, "Lab 02"
- [ ] TODO (student): Screenshot: `npm run dev` terminal + browser showing the app (Task 01)
- [x] Folder tree of `src/` (`Lab02_Report.pdf`)
- [x] Menu grid with 5 cards and "Veg Sub" **Sold out** (`Lab02_Report.pdf`)
- [ ] TODO (student): DevTools console showing no key warnings (Task 02)
- [x] Search filtering ("rice") and the empty state ("xyz") (Task 03, `Lab02_Report.pdf`)
- [x] Loading spinner, the error banner with `/wrong.json`, and the success list (Task 04, `Lab02_Report.pdf`)
- [x] `/dish/1` detail page, a 404 page (`/abc`), the order form with errors, and the success banner (Task 05, `Lab02_Report.pdf`)
- [ ] Code snippets: `DishCard`, `MenuList`, `useDebounce`, `useFetch`, `OrderPage`, `AppRoutes`
- [ ] Part C table + Quick Test Q1–Q8
- [ ] TODO (student): If the lecturer asks for it, zip `campuseats-dashboard/` **without `node_modules/`** as `IT24101574_Lab02_Project.zip`
