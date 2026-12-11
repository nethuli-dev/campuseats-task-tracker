# Lab 06: Agentic Software Development, Part 2 ("A Grounded, Stateful Agent")

Labsheet: [`../labsheets/Lab06.pdf`](../labsheets/Lab06.pdf) · Evidence: [`lab6_evidence.txt`](lab6_evidence.txt) · Report: `Lab06_Report.pdf`

## Overview

A support agent for the fictional retailer Contoso Outdoor Gear. It answers only from a three-file handbook, grades its own retrieval and rewrites the query when it misses, remembers each conversation by `thread_id`, and pauses for a human before any refund. The same graph is then served over HTTP with FastAPI, including the `/ask` → `/resume` approval cycle.

`lab.ipynb` was **executed top to bottom against the live Gemini API** (chat `gemini-3.5-flash-lite`, embeddings `gemini-embedding-001`, 3072-dim). Its outputs are saved in the notebook. The key was supplied only as an environment variable; no `.env` is committed. Local file paths in the saved outputs were redacted to `<repo>` / `<venv>`.

> The labsheet's default chat model is `gemini-2.5-flash`. This run used `gemini-3.5-flash-lite` (set with `CHAT_MODEL`) because the free-tier quota for the full Flash model was used up during the run. Gemini 3.x returns message content as a **list of content blocks**, which is why some printed `FINAL:` lines show `[{'type': 'text', 'text': …}]`.

## What was built (task → file map)

| Part | What | Where |
|---|---|---|
| 0 | Kernel/package check, config, one chat + one embedding call | `lab.ipynb` cells 2–4 |
| 1 | Ingest (8 chunks into Chroma), inspect a chunk + its vector, plain vector search | cells 6–8 |
| 1 TODO | **`hybrid_search`**: BM25 + vector, fused with Reciprocal Rank Fusion `1/(60+rank)` | cell 10 |
| Ex 1.1 | Three retrieval probes + one observation each | cell 11 |
| 2 | Agentic RAG with `create_agent` + `search_handbook` tool: headlamp, trap question, kayak honesty test | cells 13–16 |
| Ex 2.1 | Vague trap question; compare typed text with the agent's search query | cell 17 |
| 3 TODO 1 | `State` with `messages: Annotated[list, add_messages]` (append reducer) | cell 20 |
| 3 TODO 2–4 | `retrieve`, `grade` (structured `Grade` output), `decide` (retry cap **in code**), `rewrite` | cell 22 |
| 3 TODO 5 | `build_graph()`: every node and edge, `rewrite → retrieve` loop, compiled with `InMemorySaver` | cell 24 |
| 3 | Grade/rewrite runs + mermaid diagram | cells 24–25 |
| 4 / Ex 4.1 | Two-turn memory on one thread; same follow-up on a fresh thread; thread snapshot | cells 28–30 |
| 5 TODO 6 | **`human_gate`** with `interrupt()` (no side effects before it) | cell 33 |
| 5 / Ex 5.1 | Approve on `refund-1`; deny on a new thread `refund-2` | cells 34–36 |
| 6 / Ex 6.1 | API started in-notebook: `/health`, `/search`, two-turn `/ask`, `/ask` → `/resume`, `GET /threads/{id}` + written answers | cells 39–43, `api/main.py` |

`api/main.py` got one robustness fix: a `text_of()` helper so `/ask` and `rewrite` work when Gemini 3.x returns content blocks instead of a plain string (otherwise `.strip()` on a list raises and the endpoint returns 500).

## How to run

```bash
cd lab06-agentic-ai-part2
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
python -m ipykernel install --user --name agentic-w6 --display-name "Agentic AI (week 6)"
cp .env.example .env            # paste your own Google AI Studio key; .env is git-ignored
jupyter lab lab.ipynb           # Kernel → Restart & Run All (about 45 requests)

# the service on its own:
uvicorn api.main:app --reload --port 8000     # then open http://127.0.0.1:8000/docs
```

`chroma_db/` is rebuilt by the ingest cell and is git-ignored.

## Results from the executed run (summary; full text in `lab6_evidence.txt`)

**Checkpoint 1: hybrid search.** Indexed **8 chunks**; vectors are 3072-dimensional. Probes:

- "can I get my money back" → returns-policy *Refund processing* first, with no shared keyword.
- "AquaPure cartridge litres" → the *AquaPure Trek filter* FAQ chunk first.
- "do you sell kayaks" → two unrelated chunks (warranty claim, refund processing) still come back.

**Checkpoint 2: agentic RAG.**

- Headlamp → 30-day window with a 15% restocking fee if opened.
- **Trap question** ("SummitPro tent 20 days ago, pole snapped"): *"…past the 14-day window for standard returns on tents [returns-policy], but a snapped tent pole within 3 years of purchase is fully covered under the SummitPro tent warranty [warranty-guide]"*. Both facts are found and cited.
- **Kayaks:** *"the provided handbook results do not contain information about whether we sell kayaks"*, an honest refusal.
- Ex 2.1: "my tent thing broke, what can I do?" was searched as **"tent warranty broken repair"**.

**Checkpoint 3: grade and self-correct.**

- "restocking fee on opened electronics" → `relevant = True` → **15%** [returns-policy].
- "whats the deal with wet tents lol" → `relevant = False` → rewrite → "tent condensation waterproofing care instructions" → `False` → rewrite → "tent condensation vs leak waterproof FAQ" → `False` → the retry cap stopped the loop at 2/2, and the answer **honestly said the handbook does not explain it**, citing only the waterproofing spec. In this run the rewrite **fired but the retry did not succeed**: the handbook has no condensation section, so the self-correction loop and the cap both worked, and the grader correctly refused to call the docs relevant.
- The mermaid diagram printed by `draw_mermaid()` matches the labsheet's graph (router → retrieve/human_gate, grade → answer/rewrite, `rewrite --> retrieve`).

**Checkpoint 4: memory.**

- Thread `customer-42`: "return window for tents?" → 14 days. Then "And how long do refunds take to arrive?" → 5–10 business days. The snapshot shows 4 messages.
- On a **fresh** thread the same follow-up was still answered correctly, because that follow-up is self-contained (see Ex 4.1 below). The sheet expected a failure here.

**Checkpoint 5: human in the loop.**

- `refund-1` paused with `{'ask': "Refund requested: 'I want a refund for my NightHawk headlamp, order #4417'. Approve?"}`. Resumed with approve: *"Refund approved and queued… Ref #R-2210."*
- `refund-2` (clearance jacket) was resumed with deny: *"A human reviewed this request and it was not approved. You can reply to escalate."*

**Checkpoint 6: over HTTP.**

- `/health` reports 8 chunks.
- Two-turn `/ask` on `web-user-7`: 14 days, then 5–10 business days. Nodes `['router','retrieve','grade','answer']` each turn.
- `/ask` on a refund → `status: awaiting_approval` with the payload. `/resume` → approved, nodes `['human_gate','process_refund']`.
- `GET /threads/web-user-7` returns the whole transcript.

## Written answers

**Checkpoint 1: why did "can I get my money back" match the refund chunk with no shared keywords?** Embeddings put text with the same *meaning* close together in vector space. "Money back" and "refund" mean the same thing, so the vector half of the hybrid search ranks the *Refund processing* chunk first, even though BM25 sees no overlap.

**Checkpoint 3: which line is the self-correction loop?** `g.add_edge("rewrite", "retrieve")` (mermaid: `rewrite --> retrieve`). Together with the conditional edge `grade → decide → rewrite` it forms the cycle. `decide` ends it with a comparison in code (`retries >= MAX_RETRIES`).

**Exercise 1.1: three probes.** (a) A pure semantic hit: "money back" ↔ "refund". (b) The exact product name "AquaPure" brings the AquaPure FAQ chunk to the top; that is the keyword half earning its place. (c) Kayaks are not in the corpus, yet chunks still come back: similarity is relative, never proof of relevance, so a grader is needed.

**Exercise 2.1: query rewriting.** I typed "my tent thing broke, what can I do?" and the agent searched "tent warranty broken repair". It translated slang into the handbook's vocabulary before retrieving.

**Exercise 4.1: same follow-up, fresh thread.** In this run the fresh thread still answered "5–10 business days". The thread had no earlier messages, but "how long do refunds take to arrive?" doesn't need the tents question to make sense. A follow-up that depends on context (e.g. "and what's the window for those?") would lose its subject on a fresh thread. Memory is a checkpoint keyed by `thread_id`, not something the model has.

**Exercise 5.1: deny.** `process_refund` still ran, took the not-approved branch, and the customer got an honest message instead of a silent drop.

**Exercise 6.1.**

- (a) The other customer sees and continues `web-user-7`'s conversation, including everything in its transcript. `thread_id` therefore works as an authorization boundary: derive it from an authenticated session, never trust it verbatim from the client, and never make it guessable.
- (b) Everything in `InMemorySaver` is lost, including refunds frozen mid-approval. The fix is a durable checkpointer, e.g. `SqliteSaver.from_conn_string("checkpoints.sqlite")` passed to `compile()`.

## Evidence checklist (for the Lab 06 submission)

- [x] `lab6_evidence.txt` with the six checkpoints (copied from the real kernel outputs)
- [x] `lab.ipynb` with Parts 1, 3 and 5 completed, all cells run, outputs saved
- [x] `Lab06_Report.pdf` with the README, the evidence and the executed notebook
- [ ] TODO (student): paste the mermaid output into https://mermaid.live and screenshot the diagram if your lecturer wants an image
- [ ] TODO (student): rename and submit files as your lecturer specifies (e.g. `IT24101574_Lab06_notebook.ipynb`)

<details>
<summary>Original lab pack card (setup, timings, checkpoints, troubleshooting)</summary>

# Week 6 Lab — A Grounded, Stateful Agent

**Duration:** 2 hours · **Cost:** $0 (Gemini API free tier, ~45 requests) · **Self-contained:** this folder holds the corpus, the notebook, the API app and its own environment. Nothing outside it is required.

**Goal:** build a support agent for the fictional retailer **Contoso Outdoor Gear** that answers *only* from the company handbook, self-corrects a bad retrieval, remembers the conversation, and pauses for human approval before a refund — then serve that whole workflow, human gate included, over HTTP.

> **Reading order:** this page is the logistics card (setup, timings, checkpoints). [`labsheet.md`](labsheet.md) is the full walkthrough with all the code explained. [`lab.ipynb`](lab.ipynb) is where you type.

---

## What is in this folder

| Path | What it is |
|---|---|
| `labsheet.md` | **The full written walkthrough** — every concept and code component, explained. Read it before the lab and whenever a cell surprises you. |
| `lab.ipynb` | **The lab.** Six parts, six checkpoints, top to bottom. |
| `solutions.ipynb` | Reference implementations of every ✍️ cell. Open *after* a real attempt. |
| `demos.ipynb` | The lecture demo: embeddings, cosine ranking, and the negation blind spot. |
| `api/main.py` | The finished graph as a **FastAPI service**, including `/ask` → `/resume`. |
| `data/` | The corpus: returns policy, warranty guide, product FAQ (fictional). |
| `chroma_db/` | Created by the ingest step — your local vector database, as a folder. |
| `requirements.txt` · `.env.example` | Environment for this week. All free / open source. |

---

## §0 — Setup & environment

> Already did Week 5? You still need a **separate venv here** (Week 6 adds Chroma, BM25 and LangGraph) and a **separate `.env`** — this folder is designed to stand alone.

### 1. Environment and packages — run **from this folder**

```bash
cd week-6/lab
python3 -m venv .venv
source .venv/bin/activate                 # Windows: .venv\Scripts\activate
pip install -U pip
pip install -r requirements.txt
python -m ipykernel install --user --name agentic-w6 --display-name "Agentic AI (week 6)"
```

`chromadb` is the slow install (~2 minutes). Python 3.11+ required.

### 2. A free Google AI Studio API key

If you already made one in Week 5, reuse it — just copy it into this folder's `.env`. Otherwise: open <https://aistudio.google.com/apikey>, sign in with a Google account, click **Create API key**, and copy the `AIza…` value. Free, no credit card.

### 3. Secrets

```bash
cp .env.example .env                      # Windows: copy .env.example .env
```

Paste the key into `GOOGLE_API_KEY`. This week uses **two** models, both free and both already configured:

| Purpose | Default | Notes |
|---|---|---|
| Chat / reasoning | `gemini-2.5-flash` | Router, grader, rewriter, answerer |
| Embeddings | `gemini-embedding-001` | Used at ingest and at every search |

Model IDs are plain names — no publisher prefix, no endpoint URL.

### 4. Launch — and pick the kernel

```bash
jupyter lab lab.ipynb
```

This notebook is bound to the **"Agentic AI (week 6)"** kernel. If the kernel indicator (top-right) shows anything else — usually plain *Python 3* — change it: **Kernel ▸ Change Kernel… ▸ Agentic AI (week 6)**.

> **Why this matters, and why "but I installed everything" does not help.** Activating `.venv` affects *that terminal*. JupyterLab does not run your cells in the terminal — it runs them in a **kernel**, a separate Python process that the notebook selects. On the default *Python 3* kernel your cells execute on system Python, where none of the lab packages exist, so you get `ModuleNotFoundError: No module named 'langchain'` even though `pip list` in your terminal looks perfect.

The notebook's **first cell is a kernel check**: it prints which interpreter is running, whether it is this folder's `.venv`, and which packages are missing — using only the standard library, so it works even when nothing else is installed. Run it first, then the environment cells. You should see `OK` plus the dimensionality of an embedding vector.

#### Still getting `ModuleNotFoundError`?

| What you see | What it means | Fix |
|---|---|---|
| Kernel check says `on this lab .venv: no` and lists missing packages | The notebook is on the wrong kernel | **Kernel ▸ Change Kernel… ▸ Agentic AI (week 6)** |
| No "Agentic AI (week 6)" entry in the kernel list | The kernel was never registered | With `.venv` active: `python -m ipykernel install --user --name agentic-w6 --display-name "Agentic AI (week 6)"`, then reload the browser tab |
| The kernel exists, but imports still fail on it | The packages went into a different environment | With `.venv` active: `pip install -r requirements.txt`, then confirm with `python -c "import langchain"` in that same terminal |
| You are using **VS Code**, not JupyterLab | VS Code has its own kernel picker | Click the kernel name at the notebook's top-right → **Select Kernel** → *Python Environments…* → the `.venv` in this folder |
| None of the above | — | In a notebook cell run `%pip install -r requirements.txt`, then **restart the kernel**. `%pip` installs into whichever kernel you are actually on. |

**The tip that avoids this whole class of problem:** launch Jupyter *from* the activated venv, so even its default kernel is the right interpreter:

```bash
source .venv/bin/activate                 # Windows: .venv\Scripts\activate
python -m jupyterlab lab.ipynb
```

### Fallback providers

Everything runs on the Gemini free tier, so the fix for rate limits is a model swap, not a provider swap: set `CHAT_MODEL=gemini-2.5-flash-lite` in `.env` (the most generous free limits; it runs every cell here). Leave `EMBEDDING_MODEL` alone — **if you do change it, delete `chroma_db/` and re-run the ingest cell**, because vectors from different models are not comparable.

---

## Run sheet (2 hours)

| Time | Part | You produce |
|---|---|---|
| 0:00–0:10 | **0. Setup & environment check** | `OK` + an embedding vector |
| 0:10–0:30 | **1. Ingest + hybrid search** — you implement RRF ✍️ | ✅ Checkpoint 1 |
| 0:30–0:50 | **2. Agentic RAG** with `create_agent` | ✅ Checkpoint 2 |
| 0:50–1:20 | **3. The explicit graph: grade & self-correct** ⭐ | ✅ Checkpoint 3 |
| 1:20–1:33 | **4. Memory via checkpointing** | ✅ Checkpoint 4 |
| 1:33–1:45 | **5. Human-in-the-loop refunds** | ✅ Checkpoint 5 |
| 1:45–1:55 | **6. The workflow behind FastAPI** | ✅ Checkpoint 6 |
| 1:55–2:00 | Wrap-up & stretch goals | |

### Checkpoints

1. Ingest output, your working `hybrid_search`, and the three retrieval probes. *Why did "can I get my money back" match the refund chunk with no shared keywords?*
2. The trap-question trace with **both** facts (14-day tent return **and** 3-year pole warranty) found and cited, plus the kayak refusal.
3. A run where the grader said *irrelevant*, `rewrite` fired, and the retry succeeded — plus your mermaid diagram. *Which line is the self-correction loop?*
4. The follow-up question working on one thread and failing on a fresh one, plus a thread snapshot.
5. One approved and one denied refund, with the interrupt payloads.
6. Two-turn memory over HTTP and a full `/ask` → `/resume` refund cycle.

**Deliverables:** `lab6_evidence.txt` with the six checkpoints, plus this notebook with Parts 1, 3 and 5 completed.

---

## The API (Part 6)

Run it standalone from this folder, with the venv active:

```bash
uvicorn api.main:app --reload --port 8000        # http://127.0.0.1:8000/docs
```

| Endpoint | Purpose |
|---|---|
| `GET /health` | Service + index status; makes no model call |
| `POST /ingest` | Rebuild the index from `./data` |
| `GET /search?q=…&k=3` | Raw hybrid search, no agent involved |
| `POST /ask` | Run the graph on a thread; returns an answer **or** `awaiting_approval` |
| `POST /resume` | A human's decision; the graph continues from where it froze |
| `GET /threads/{id}` | What the checkpointer remembers for that thread |

The pause/resume pair is the part worth studying: between the two requests the workflow is *frozen state*, not a blocked thread. Nothing about the original question is resent.

```bash
curl -s -X POST localhost:8000/ask \
  -H 'content-type: application/json' \
  -d '{"question":"I want a refund for order #4417","thread_id":"demo"}'
# → {"status":"awaiting_approval","interrupt":{"ask":"Refund requested: …"} …}

curl -s -X POST localhost:8000/resume \
  -H 'content-type: application/json' \
  -d '{"thread_id":"demo","decision":"approve"}'
```

---

## 🎙 Demonstrator notes

- **Recurring blockers:** (a) "index is empty" — the student skipped the ingest cell or deleted `chroma_db/`; (b) daily-quota exhaustion — pair students up and alternate whose token is in `.env`; (c) in Part 3, forgetting the `add_messages` reducer and wondering where the history went; (d) forgetting to re-run `app = build_graph()` after implementing `human_gate`, so no interrupt fires.
- The corpus is deliberately tiny (3 files, ~8 chunks at the default 800-character split) so ingestion costs seconds and a single embedding request.
- **The trap is the teaching moment of the week**: tents return in 14 days, tent *poles* are covered for 3 years. An agent that finds only one fact gives a confidently wrong answer. Use it in Parts 2 and 3.
- Watch the clock at 0:50 — Part 3 needs its full 30 minutes. If the room is behind, cut Exercise 2.1 and Part 6's Exercise 6.1, never Part 3.
- If a student's grader always returns `relevant=True`, have them make the grading prompt identify the deciding passage first. Weak judges are a Week 7 topic arriving early.

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| `ModuleNotFoundError` on any lab package | Wrong kernel — run the notebook's first cell; see *Still getting ModuleNotFoundError?* above |
| "Index is empty" / no results | Ingest cell not run, or `chroma_db/` deleted — re-run Part 1 |
| Only 1–2 chunks ever returned | Check `k`, and that ingest reported ~8 chunks |
| History disappears between nodes | Missing `add_messages` reducer in `State` |
| `interrupt` raises about a checkpointer | Compiled without `checkpointer=` |
| Interrupt never fires | Graph not rebuilt after implementing `human_gate` |
| Grader always says relevant | Grading prompt too soft |
| Embedding call fails | Check `EMBEDDING_MODEL=gemini-embedding-001` and that the key is valid |
| Dimension-mismatch error from Chroma | You changed embedding models — delete `chroma_db/` and re-ingest |
| `429` / `ResourceExhausted` | Free-tier rate limit: wait ~60 s, or set `CHAT_MODEL=gemini-2.5-flash-lite` |
| Part 6 cell hangs | An old server thread is still bound — restart the kernel |

</details>
