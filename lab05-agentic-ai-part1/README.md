# Lab 05: Agentic Software Development, Part 1 ("Hello, Agent")

Labsheet: [`../labsheets/Lab05.pdf`](../labsheets/Lab05.pdf) · Evidence: [`lab05_evidence.md`](lab05_evidence.md) · Report: `Lab05_Report.pdf`

## Overview

This lab builds an agent from first principles: a language model in a loop with tools and state. The work goes from raw stateless chat (Task 01) to a hand-rolled ReAct loop with three guardrails (Task 02), then the same loop via LangChain's `create_agent` (Task 03), a custom three-tool agent plus two deliberate break-it experiments (Task 04), and finally the agent served over HTTP with FastAPI (Task 05). The model is Gemini (`gemini-3.5-flash-lite`, free tier) through `langchain-google-genai`.

`lab.ipynb` was **executed top to bottom against the live Gemini API**, and its outputs are saved in the notebook. The key was supplied only as an environment variable; no `.env` file is committed, and the outputs print a masked key only.

## What was built (task → file map)

| Task | What | Where |
|---|---|---|
| 00 | Kernel/package check, config check, first model call | `lab.ipynb` cells 2–4 |
| 01 | One-shot call + `usage_metadata`, amnesia demo, memory by re-sending history, temperature | cells 7–11 |
| Ex 1.1 | Pirate persona as a `SystemMessage`, then deleted to show it only holds because it is re-sent | cell 12 |
| 02 TODO 1 | `llm.bind_tools([...])` and one raw `tool_calls` inspection | cell 17 |
| 02 TODO 2 | `run_agent()`: bounded loop; `TOOLS.get` (unknown-tool guardrail), `try/except` (tool-failure guardrail), iteration cap; `ToolMessage(tool_call_id=…)` | cell 19 |
| Ex 2.4 | `run_agent_instrumented()`: message count, total tokens, tokens per call + the growth answer | cell 22 |
| 03 / Ex 3.1 | `create_agent`, streaming, transcript dump + which messages were hand-built in Task 02 | cells 25–28 |
| 04 | Own tools `days_until`, `unit_convert`, `bus_fare` with model-facing docstrings; "Campus Buddy" persona + tool policy; chained question (days → weeks) | cell 31 |
| 04 break-it | "Does stuff." docstring (3 runs) and a raising tool, each with a one-sentence lesson | cells 32–33 |
| 05 / Ex 5.1 | API started in-notebook; `/tools`, `/agent/run`, `/agent/framework`; **`unit_convert` added to `TOOLS` in `api/main.py`** and used via `/agent/run` | cells 36–40, `api/main.py` |

## How to run

```bash
cd lab05-agentic-ai-part1
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
python -m ipykernel install --user --name agentic-w5 --display-name "Agentic AI (week 5)"
cp .env.example .env            # paste your own Google AI Studio key; .env is git-ignored
jupyter lab lab.ipynb           # Kernel → Restart & Run All

# the service on its own:
uvicorn api.main:app --reload --port 8000     # then open http://127.0.0.1:8000/docs
```

## Results from the executed run (summary; full text in `lab05_evidence.md`)

- **Amnesia and the fix:** a fresh call replied "I don't know your name…". Re-sending the history produced "Your name is Nadia."
- **Persona:** with the pirate `SystemMessage` the model replied "Arrr, yer name be Nadia…". After the message was deleted the reply lost the persona's "Arrr!" opening. In this run the model still mirrored the pirate wording already present in its own earlier reply ("Yer name be Nadia, captain!"), which also shows that the history (not memory) drives the behaviour.
- **Hand-rolled loop:** `[step 0] get_weather({'city': 'Colombo'})` → `[step 1] calculator({'expression': '3 * 4500'})` → "Rs. 13500". Instrumented run: **7 messages, 722 tokens, per call 196 → 236 → 290**, so each call re-sends a growing transcript.
- **`create_agent`:** same two tool calls and the same answer. The transcript dump is Human → AI(tool_calls) → Tool → AI(tool_calls) → Tool → AI, the exact shape of the Task 02 list.
- **Own agent:** `days_until(2027-03-15)` → 95 days, then `unit_convert(95, days, weeks)` → 13.57 weeks, chained by the model ("about 13.57 weeks (or 95 days) until your exam").
- **Break-it 1 ("Does stuff."):** in 3/3 runs the model still called the tool and answered 380 days. The function name and `date_iso` parameter still carried meaning (see the comment in cell 32).
- **Break-it 2 (raising tool):** with the installed LangChain version, `create_agent` **re-raised** the `RuntimeError` and the run ended in a traceback. The error was not converted into an observation. This is exactly why the Task 02 loop wraps `.invoke` in `try/except`.
- **API:** `/agent/run` returned `stop_reason: answered`, 7 messages, 1335 tokens, a two-step trace (get_weather → calculator). `/tools` lists `get_weather, calculator, split_bill, unit_convert`. "12 km there and back in miles" used `calculator` → `unit_convert` → **14.91 miles**.

## Written answers

**Exercise 1.1: where does the conversation live?** In the Python list (`history`) in our program. The chat endpoint is stateless, so the persona and the name only "exist" because those messages are re-sent on every call.

**Exercise 2.4: why do tokens grow faster than steps?** Every iteration re-sends the *entire* transcript (system prompt, question, every earlier `AIMessage` with `tool_calls`, every `ToolMessage`) plus the tool schemas. Call *n* pays again for everything in calls 1…n−1, so per-call input grows (196 → 236 → 290 here) and the total grows roughly quadratically, not linearly.

**Where does "the runtime dispose"?** `result = execute_tool_call(call)` inside the `for call in response.tool_calls` loop. The model only *proposes*; that line *executes*.

**Exercise 3.1: what I built by hand in Task 02:** the `HumanMessage`, appending every `AIMessage` returned by `invoke` (both the tool-calling ones and the final prose), and every `ToolMessage` (result + `tool_call_id`). The system prompt was mine too; `create_agent` passes it per call instead of storing it in the list.

**Task 04: what to add to the Task 02 loop to survive a failing tool:** a `try/except` around `selected.invoke(...)` that turns the exception into an error-string `ToolMessage` the model can read, plus the iteration cap, so a tool that always fails cannot cause endless retries.

**Exercise 5.1: why the iteration cap lives in API code, not the prompt:** a prompt is only a request. The model may ignore it, misread it, or be prompt-injected out of it, and a prompt cannot stop a client sending `max_iterations: 99`. `AskRequest(le=10)` rejects that with **422 before any token is spent**, and `for step in range(max_iterations)` bounds the loop deterministically on every request.

### Quick Test

1. **b**: the endpoint is a pure function of the messages you send
2. **c**: the model is requesting that YOUR code execute a function
3. **b**: the function's docstring
4. **c**: in your code, as an integer bound on the loop
5. **c**: you exceeded requests per minute; wait and retry
6. (1) **Hallucinated tool name**: look tools up with `TOOLS.get(name)` and return an error string if it is `None`, never `TOOLS[name]`. (2) **Tool raises**: wrap `.invoke` in `try/except` and feed the error back as a `ToolMessage`. (3) **Runaway loop**: a hard `max_iterations` bound in code, returning a "stopped" result.
7. The API is stateless, so every iteration re-sends the whole growing transcript (all earlier tool requests and results) plus the tool schemas. Input tokens per call therefore rise each step, and the total grows faster than the step count.
8. (1) A system prompt is **probabilistic**: the model can ignore or misinterpret it, and injected text (e.g. in a tool result) can override it. (2) It is **not enforceable or auditable**: nothing stops the sixth call or a `delete_order` call once the model emits it, and you cannot test a guarantee that does not exist in code. Instead: don't expose `delete_order` at all (or put it behind a human-approval gate and an allow-list check in the runtime), and enforce the five-call limit as an integer bound in the loop / request schema.

## Evidence checklist (for `IT24101574_Lab05.docx`)

- [x] Five checkpoint outputs: `lab05_evidence.md` and `Lab05_Report.pdf` (copied from the real kernel outputs)
- [x] Answers to Exercises 1.1, 2.4, 5.1 and Quick Test Q1–Q8: above
- [x] Completed `lab.ipynb` with Task 02 and Task 04 written, all cells run, outputs saved
- [ ] TODO (student): rename and submit the notebook as `IT24101574_Lab05_notebook.ipynb`, and paste the evidence into the Word document

---

<details><summary>Original lab-pack README (logistics card)</summary>

# SE3090 Lab 05 — Hello, Agent

**Agentic Software Development, Part 1 — building an agent from first principles**

SLIIT · Faculty of Computing · Department of Software Engineering

**Duration:** 2 hours in-lab + ~30 minutes compulsory pre-lab setup
**Cost:** Rs. 0 (Google AI Studio free tier, ~40 requests) · **Self-contained:** this folder needs nothing else.

> **Reading order.** This page is the logistics card (setup, timings, checkpoints).
> `SE3090_Lab05_LabSheet_STUDENT.pdf` is the **full walkthrough** — every concept and
> every code component, explained. `lab.ipynb` is where you type.

---

## What is in this folder

| Path | What it is |
|---|---|
| `SE3090_Lab05_LabSheet_STUDENT.pdf` | **The lab sheet.** Read before the lab; keep open during it. |
| `lab.ipynb` | **The lab.** Work top to bottom; contains all six tasks and the five checkpoints. |
| `demos.ipynb` | The Lecture 05 demos (one tool-call cycle, frame by frame). |
| `api/main.py` | The agent packaged as a **FastAPI service** — used in Task 05. |
| `requirements.txt` | Everything this lab installs. All free / open source. |
| `.env.example` | Copy to `.env` and paste your Google AI Studio key. |

`solutions.ipynb` is released by your lecturer **after** the session.

---

## §0 — Pre-lab setup (do this AT HOME, before the session)

**Do not arrive with an empty folder.** Installing takes 10–25 minutes, and forty
students downloading at once will saturate the lab network. Students who set up at
home reliably finish; students who start at 0:00 rarely get past Task 03.

### 1. Python 3.11+

```bash
python3 --version      # Windows: python --version
```

macOS: `brew install python@3.12` · Windows: <https://python.org/downloads> (tick *Add to PATH*) · Linux: your package manager.

### 2. Virtual environment and packages — run these **from this folder**

```bash
python3 -m venv .venv
source .venv/bin/activate                 # Windows: .venv\Scripts\Activate.ps1
pip install -U pip
pip install -r requirements.txt
python -m ipykernel install --user --name agentic-w5 --display-name "Agentic AI (week 5)"
```

**Verify:** `python -c "import langchain, fastapi; print('ok')"` prints `ok`, and
`jupyter kernelspec list` contains `agentic-w5`.

### 3. A free Google AI Studio API key (~3 minutes)

The only credential this course needs. Free, no credit card, no cloud project setup.

1. Open <https://aistudio.google.com/apikey> and sign in with a **personal** Google account.
2. Click **Create API key**. Accept the default project if prompted.
3. Copy the key — it begins with `AIzaSy` and contains no spaces.

> **Your key is a password, and your quota is per project, not per key.**
> Google applies rate limits per Google Cloud project, so making three keys inside one
> project gives you **no** extra quota, and sharing one key across a bench pools everyone
> into one person's limit. Every student must create their own key on their own account.
> Never commit `.env` — the `.gitignore` here already excludes it.

### 4. Secrets

```bash
cp .env.example .env                      # Windows: copy .env.example .env
```

Open `.env`, paste your key into `GOOGLE_API_KEY`. Leave `CHAT_MODEL` alone.

**Model IDs are plain names:** `gemini-2.5-flash-lite` — no publisher prefix, no endpoint URL.

### 5. Launch — and pick the kernel

```bash
jupyter lab lab.ipynb
```

The kernel indicator (top-right) must read **"Agentic AI (week 5)"**. If it says
plain *Python 3*, change it: **Kernel ▸ Change Kernel… ▸ Agentic AI (week 5)**.

> **Why "but I installed everything" does not help.** Activating `.venv` affects *that
> terminal*. JupyterLab does not run your cells in the terminal — it runs them in a
> **kernel**, a separate Python process the notebook selects. On the default *Python 3*
> kernel your cells execute on system Python, where none of the lab packages exist, so you
> get `ModuleNotFoundError: No module named 'langchain'` even though `pip list` looks perfect.

The notebook's **first cell is a kernel check**: standard library only, so it works even
when nothing else is installed. Run it first. The environment cell after it should print
`OK` — that is your green light.

#### Still getting `ModuleNotFoundError`?

| What you see | What it means | Fix |
|---|---|---|
| Kernel check says `on this lab .venv: no` | Wrong kernel selected | **Kernel ▸ Change Kernel… ▸ Agentic AI (week 5)** |
| No "Agentic AI (week 5)" in the list | Kernel never registered | With `.venv` active, rerun the `ipykernel install` line, then reload the tab |
| Kernel exists but imports still fail | Packages went elsewhere | With `.venv` active: `pip install -r requirements.txt` |
| You use **VS Code**, not JupyterLab | VS Code has its own picker | Kernel name at top-right → **Select Kernel** → *Python Environments…* → the `.venv` here |
| None of the above | — | In a cell: `%pip install -r requirements.txt`, then **restart the kernel** |

**The tip that avoids this whole class of problem** — launch Jupyter *from* the venv, so
even its default kernel is the right interpreter:

```bash
source .venv/bin/activate                 # Windows: .venv\Scripts\Activate.ps1
python -m jupyterlab lab.ipynb
```

---

## Working within the free tier

Google measures three things at once — requests per minute (RPM), input tokens per minute
(TPM), and requests per day (RPD). Exceeding **any one** returns the same error. In this
lab, **RPM is the one that bites**: the notebook fires bursts of 3–6 requests in seconds.

| Task | Requests |
|---|---|
| Task 00 — environment check | 1 |
| Task 01 — raw chat | 9 |
| Task 02 — the loop by hand | 7 |
| Task 03 — `create_agent` | 6 |
| Task 04 — your own agent | 8 |
| Task 05 — the API endpoint | 9 |
| **Clean single pass** | **≈ 40** (allow 60–90 with reruns while debugging) |

**Four rules that keep you under the limit:**

1. **Do not machine-gun the cells.** Read each output before running the next. This is
   rate-limit management, and it is also how you learn something.
2. **A 429 means "wait", not "stop".** `ResourceExhausted` almost always means you exceeded
   requests-per-minute. Wait ~60 seconds and rerun the same cell.
3. **If 429s keep coming, switch models.** Set `CHAT_MODEL=gemini-2.5-flash-lite` in `.env`
   and restart the kernel.
4. **Never share a key.** Limits are per project.

Every model client is built with `max_retries=3` and `timeout=60`, so short bursts are
absorbed automatically — but retrying cannot create quota you do not have.

Your live limits: <https://aistudio.google.com/rate-limit> · Google's docs:
<https://ai.google.dev/gemini-api/docs/rate-limits>

---

## Run sheet (2 hours)

| Time | Task | You produce |
|---|---|---|
| 0:00–0:10 | **00. Environment check** | `OK` from the model |
| 0:10–0:30 | **01. Raw chat** — statelessness, history, temperature | ✅ Checkpoint 1 |
| 0:30–1:05 | **02. The hand-rolled agent loop** ⭐ | ✅ Checkpoint 2 |
| 1:05–1:20 | **03. `create_agent`** — the loop, industrialised | ✅ Checkpoint 3 |
| 1:20–1:40 | **04. Your own agent + break-it experiments** | ✅ Checkpoint 4 |
| 1:40–1:55 | **05. Ship it behind a FastAPI endpoint** | ✅ Checkpoint 5 |
| 1:55–2:00 | Quick test, evidence, submit | Submitted files |

### Checkpoints

1. The amnesia demo plus your persona variant. *Where does the conversation actually live?*
2. Your loop's trace on the two-tool question, plus message and token counts. *Point to the line where "the runtime disposes".*
3. The streamed `create_agent` run, and which parts of the message dump you built by hand.
4. Your assistant chaining two tools, plus one sentence per break-it experiment.
5. `POST /agent/run` returning a two-step trace, and your extended `/tools` output.

---

## Submission

Two files to CourseWeb **before the end of the session**:

| File | Contains |
|---|---|
| `ITXXXXXXXX_Lab05.docx` | Name, IT number, the five checkpoint outputs, your answers to Exercises 1.1 / 2.4 / 5.1, and Quick Test Q1–Q8 |
| `ITXXXXXXXX_Lab05_notebook.ipynb` | This notebook with Task 02 and Task 04 completed, all cells run, outputs saved |

Example: `IT22123456_Lab05.docx`. Late submissions are not accepted without prior approval.

> **Do not submit your `.env` or your API key.** Before saving the notebook, check that no
> cell output contains it. If your key has ever appeared in a screenshot or a shared file,
> revoke it at <https://aistudio.google.com/apikey> and create a new one. Submitting a live
> credential is a security incident, not a formatting mistake.

Marks: **20** (Task 00+01: 3 · Task 02: 7 · Task 03: 2 · Task 04: 3 · Task 05: 3 · Quick Test: 2).

---

## Task 05 — running the API standalone

The notebook starts the service in a background thread, but it is a normal FastAPI app.
From this folder, with the venv active:

```bash
uvicorn api.main:app --reload --port 8000
```

Then:

- <http://127.0.0.1:8000/docs> — interactive Swagger UI; run the workflow from a browser
- `curl -s localhost:8000/health`
- `curl -s -X POST localhost:8000/agent/run -H 'content-type: application/json' -d '{"question":"Weather in Colombo, and 3 fans at Rs. 4500 each?"}'`

`--reload` picks up your edits to `api/main.py` automatically — that is how to do
Exercise 5.1 without restarting the notebook kernel.

---

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| `PermissionDenied` / "API key not valid" | Key wrong, expired, or copied with a trailing space |
| `NotFound` / "model not found" | Model ID typo — use a plain ID such as `gemini-2.5-flash-lite` |
| `ResourceExhausted` (429) | Free-tier rate limit — wait ~60 s; if it persists, stay on flash-lite |
| `tool_calls` always empty | You called `llm.invoke`, not `llm_with_tools.invoke`; or no tool is needed |
| `KeyError` on a tool name | The model hallucinated a tool — use `.get()` and return an error string |
| `AttributeError: 'list' object has no attribute 'strip'` | Content blocks, not a string — use the `text_of()` helper |
| Loop never ends | No iteration cap, or a tool always errors and the model keeps retrying |
| `BadRequestError` about a tool schema | A tool lacks type hints or a docstring, so no schema can be derived |
| `ModuleNotFoundError` on any lab package | Wrong kernel — run the notebook's first cell; see above |
| `422` from the API | Your request violated `AskRequest` — read the response body, it names the field |
| Task 05 cell hangs | An old server thread is still bound — restart the kernel and rerun |


</details>
