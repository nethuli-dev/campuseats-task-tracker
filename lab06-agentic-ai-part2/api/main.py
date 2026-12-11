"""Week 6 Lab, Part 6 — the grounded, stateful graph as an HTTP service.

The same LangGraph you build in the notebook, packaged so the whole workflow —
including the **human approval gate** — can be driven over HTTP:

    POST /ask      →  answer, or a pause with an `interrupt` payload
    POST /resume   →  a human decides; the graph continues from where it froze

That pair is the point of the app. Between the two calls the process holds the
frozen graph state in its checkpointer; nothing about the request that started
the workflow needs to be resent.

Run it from the `week-6/lab/` folder:

    uvicorn api.main:app --reload --port 8000     # http://127.0.0.1:8000/docs

Endpoints
    GET  /health            — service + index status (no model call)
    POST /ingest            — (re)build the local Chroma index from ./data
    GET  /search            — raw hybrid search (BM25 + vector + RRF), no agent
    POST /ask               — run the graph on one thread
    POST /resume            — approve/deny a paused refund
    GET  /threads/{id}      — what the checkpointer remembers about a thread

Free stack: local Chroma on disk + the Gemini API free tier (Google AI Studio)
for chat and embeddings.
"""

import os
from functools import lru_cache
from pathlib import Path
from typing import Annotated, Any, Literal, TypedDict

from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException, Query
from langchain_chroma import Chroma
from langchain_community.retrievers import BM25Retriever
from langchain_core.documents import Document
from langchain_core.messages import AIMessage
from langchain_google_genai import ChatGoogleGenerativeAI, GoogleGenerativeAIEmbeddings
from langchain_text_splitters import RecursiveCharacterTextSplitter
from langgraph.checkpoint.memory import InMemorySaver
from langgraph.graph import END, START, StateGraph
from langgraph.graph.message import add_messages
from langgraph.types import Command, interrupt
from pydantic import BaseModel, Field

LAB_DIR = Path(__file__).resolve().parents[1]
load_dotenv(LAB_DIR / ".env")

DATA_DIR = LAB_DIR / "data"
CHROMA_DIR = str(LAB_DIR / "chroma_db")
COLLECTION = os.getenv("VECTOR_COLLECTION", "contoso-handbook")
CHAT_MODEL = os.getenv("CHAT_MODEL", "gemini-2.5-flash")
EMBEDDING_MODEL = os.getenv("EMBEDDING_MODEL", "gemini-embedding-001")

MAX_RETRIES = 2


def _api_key() -> str:
    key = os.getenv("GOOGLE_API_KEY", "")
    if not key or "XXXX" in key:
        raise HTTPException(
            status_code=500,
            detail="GOOGLE_API_KEY missing — copy .env.example to .env and paste your "
            "Google AI Studio key (https://aistudio.google.com/apikey).",
        )
    return key


# ── retrieval layer: local Chroma + BM25 + Reciprocal Rank Fusion ────────────
# This is the notebook's Part-1 code, packaged. A "vector database" here is a
# folder on disk; the paid equivalent is a managed search service.


def get_vector_store() -> Chroma:
    embeddings = GoogleGenerativeAIEmbeddings(
        model=EMBEDDING_MODEL,
        google_api_key=_api_key(),
    )
    return Chroma(
        collection_name=COLLECTION,
        embedding_function=embeddings,
        persist_directory=CHROMA_DIR,
    )


@lru_cache(maxsize=1)
def _bm25() -> BM25Retriever:
    """Keyword retriever over every chunk in the store (fine at course scale)."""
    data = get_vector_store().get()
    docs = [
        Document(page_content=text, metadata=meta or {})
        for text, meta in zip(data["documents"], data["metadatas"])
    ]
    if not docs:
        raise HTTPException(status_code=409, detail="Index is empty — POST /ingest first.")
    retriever = BM25Retriever.from_documents(docs)
    retriever.k = 8
    return retriever


def hybrid_search(query: str, k: int = 3) -> list[Document]:
    """BM25 + vector search, fused with RRF: each list contributes 1/(60+rank)."""
    vector_hits = get_vector_store().similarity_search(query, k=8)
    keyword_hits = _bm25().invoke(query)

    scores: dict[str, float] = {}
    by_key: dict[str, Document] = {}
    for hits in (vector_hits, keyword_hits):
        for rank, doc in enumerate(hits):
            key = doc.page_content[:80]
            by_key[key] = doc
            scores[key] = scores.get(key, 0.0) + 1.0 / (60 + rank)

    return [by_key[k_] for k_ in sorted(scores, key=scores.__getitem__, reverse=True)[:k]]


def format_docs(docs: list[Document]) -> str:
    return "\n\n".join(
        f"[{d.metadata.get('source', 'unknown')}]\n{d.page_content.strip()}" for d in docs
    ) or "No results."


def search_formatted(query: str, k: int = 3) -> str:
    return format_docs(hybrid_search(query, k))


def get_llm() -> ChatGoogleGenerativeAI:
    return ChatGoogleGenerativeAI(
        model=CHAT_MODEL,
        google_api_key=_api_key(),
        temperature=0,
        timeout=60,
        max_retries=3,  # the free tier is metered per minute; back off and retry
    )


# ── the graph ────────────────────────────────────────────────────────────────
#
#   START → router ──"refund"──▶ human_gate → process_refund → END
#             │
#          "question"
#             ▼
#         retrieve → grade ──relevant──▶ answer → END
#             ▲          │
#             └─ rewrite ◀┘ irrelevant (max 2 retries, then answer honestly)



def text_of(msg) -> str:
    """Return a message's text whether .content is a plain string or a list of
    content blocks (newer Gemini models return blocks). Code that assumes a string
    fails with AttributeError / a 500 the first time it meets the other shape."""
    c = getattr(msg, "content", msg)
    if isinstance(c, list):
        return "".join(b.get("text", "") if isinstance(b, dict) else str(b) for b in c)
    return str(c)


class State(TypedDict):
    messages: Annotated[list, add_messages]  # APPEND across nodes (the reducer)
    question: str
    search_query: str
    docs: str
    retries: int
    intent_: str
    relevant_: bool
    approved_: bool


class Intent(BaseModel):
    intent: Literal["question", "refund"] = Field(
        description="'refund' if the user is requesting a refund; else 'question'"
    )


class Grade(BaseModel):
    relevant: bool = Field(
        description="True only if the documents contain enough information to answer "
        "the user's question."
    )


def router(state: State) -> dict:
    result = get_llm().with_structured_output(Intent).invoke(
        f"Classify this customer message: {state['question']!r}"
    )
    return {"search_query": state["question"], "retries": 0, "intent_": result.intent}


def route_decision(state: State) -> str:
    return state.get("intent_", "question")


def retrieve(state: State) -> dict:
    return {"docs": search_formatted(state["search_query"])}


def grade(state: State) -> dict:
    result = get_llm().with_structured_output(Grade).invoke(
        f"Question: {state['question']}\n\nDocuments:\n{state['docs']}\n\n"
        "Do these documents contain enough information to answer the question?"
    )
    return {"relevant_": result.relevant}


def decide(state: State) -> str:
    if state["relevant_"] or state["retries"] >= MAX_RETRIES:
        return "answer"  # good docs — or give up gracefully and be honest
    return "rewrite"


def rewrite(state: State) -> dict:
    reply = get_llm().invoke(
        "The search query below failed to retrieve documents that answer the user's "
        "question. Write ONE sharper query for a company handbook (returns policy, "
        "warranty guide, product FAQ). Reply with the query only.\n\n"
        f"Question: {state['question']}\nFailed query: {state['search_query']}\n"
        f"Unhelpful docs (snippet): {state['docs'][:400]}"
    )
    return {"search_query": text_of(reply).strip().strip('\"'), "retries": state["retries"] + 1}


def answer(state: State) -> dict:
    prompt = (
        "Answer ONLY from these handbook excerpts, citing sources like [returns-policy]. "
        "If they don't contain the answer, say so honestly.\n\n"
        f"Excerpts:\n{state['docs']}\n\nQuestion: {state['question']}"
    )
    return {"messages": [get_llm().invoke(state["messages"] + [("user", prompt)])]}


def human_gate(state: State) -> dict:
    """The whole workflow freezes here until a human answers /resume.

    interrupt() checkpoints the ENTIRE graph state and stops the run. The server
    could restart between the pause and the decision (with a durable checkpointer
    it would survive that) — the resume carries only the decision, not the context.
    """
    decision = interrupt({"ask": f"Refund requested: {state['question']!r}. Approve?"})
    return {"approved_": str(decision).lower().startswith("approve")}


def process_refund(state: State) -> dict:
    if state.get("approved_"):
        msg = "Refund approved and queued — expect 5-10 business days. Ref #R-2210."
    else:
        msg = "A human reviewed this request and it was not approved. You can reply to escalate."
    return {"messages": [AIMessage(msg)]}


def build_graph():
    g = StateGraph(State)
    for name, fn in [
        ("router", router),
        ("retrieve", retrieve),
        ("grade", grade),
        ("rewrite", rewrite),
        ("answer", answer),
        ("human_gate", human_gate),
        ("process_refund", process_refund),
    ]:
        g.add_node(name, fn)

    g.add_edge(START, "router")
    g.add_conditional_edges(
        "router", route_decision, {"question": "retrieve", "refund": "human_gate"}
    )
    g.add_edge("retrieve", "grade")
    g.add_conditional_edges("grade", decide, {"answer": "answer", "rewrite": "rewrite"})
    g.add_edge("rewrite", "retrieve")  # ← the self-correction loop, one edge
    g.add_edge("answer", END)
    g.add_edge("human_gate", "process_refund")
    g.add_edge("process_refund", END)

    # The checkpointer gives per-thread memory AND makes interrupt/resume possible.
    # Swap for SqliteSaver to survive a restart (stretch goal 4).
    return g.compile(checkpointer=InMemorySaver())


GRAPH = build_graph()


# ── API ──────────────────────────────────────────────────────────────────────


class AskRequest(BaseModel):
    question: str = Field(..., examples=["What's the return window for tents?"])
    thread_id: str = Field("demo", description="Conversation key: same id = same memory.")


class ResumeRequest(BaseModel):
    thread_id: str
    decision: Literal["approve", "deny"]


class GraphResponse(BaseModel):
    status: Literal["completed", "awaiting_approval"]
    answer: str | None = None
    interrupt: dict[str, Any] | None = None
    nodes: list[str] = Field(default_factory=list, description="Nodes that ran, in order.")
    thread_id: str


app = FastAPI(
    title="Week 6 — Grounded, Stateful Support Agent",
    description="Hybrid retrieval + self-correcting LangGraph + memory + human approval.",
    version="1.0.0",
)


def _run(inputs: Any, thread_id: str) -> GraphResponse:
    """Stream the graph so we can report which nodes ran — the trajectory."""
    config = {"configurable": {"thread_id": thread_id}}
    nodes: list[str] = []
    paused: dict[str, Any] | None = None

    for chunk in GRAPH.stream(inputs, config, stream_mode="updates"):
        for node, update in chunk.items():
            if node == "__interrupt__":
                paused = dict(update[0].value)
            else:
                nodes.append(node)

    if paused is not None:
        return GraphResponse(
            status="awaiting_approval", interrupt=paused, nodes=nodes, thread_id=thread_id
        )

    values = GRAPH.get_state(config).values
    final = text_of(values["messages"][-1]) if values.get("messages") else ""
    return GraphResponse(
        status="completed", answer=final, nodes=nodes, thread_id=thread_id
    )


@app.get("/health")
def health() -> dict:
    """Liveness + index status. Makes no model call, so it costs no quota."""
    indexed = None
    try:
        indexed = len(get_vector_store().get()["ids"])
    except Exception:  # noqa: BLE001 — an unconfigured key should not 500 /health
        pass
    return {
        "status": "ok",
        "provider": "Google AI Studio (Gemini API, free tier)",
        "model": CHAT_MODEL,
        "embedding_model": EMBEDDING_MODEL,
        "chroma_dir": CHROMA_DIR,
        "indexed_chunks": indexed,
    }


@app.post("/ingest")
def ingest() -> dict:
    """Load ./data → chunk → embed → store. Idempotent: re-running replaces the index."""
    docs = [
        Document(page_content=p.read_text(encoding="utf-8"), metadata={"source": p.stem})
        for p in sorted(DATA_DIR.glob("*.md"))
    ]
    if not docs:
        raise HTTPException(status_code=404, detail=f"No .md files in {DATA_DIR}")

    splitter = RecursiveCharacterTextSplitter(
        chunk_size=800,
        chunk_overlap=120,
        separators=["\n## ", "\n\n", "\n", " "],
    )
    chunks = splitter.split_documents(docs)

    store = get_vector_store()
    existing = store.get()["ids"]
    if existing:
        store.delete(ids=existing)
    store.add_documents(chunks)
    _bm25.cache_clear()  # the keyword index is derived from the store — rebuild it

    return {"documents": len(docs), "chunks": len(chunks), "chroma_dir": CHROMA_DIR}


@app.get("/search")
def search(q: str = Query(..., description="Search query"), k: int = 3) -> list[dict]:
    """Raw hybrid search — what the agent sees before it says anything."""
    return [
        {"source": d.metadata.get("source"), "text": d.page_content.strip()}
        for d in hybrid_search(q, k=k)
    ]


@app.post("/ask", response_model=GraphResponse)
def ask(req: AskRequest) -> GraphResponse:
    """Run the workflow. A refund request comes back as `awaiting_approval`."""
    return _run({"messages": [("user", req.question)], "question": req.question}, req.thread_id)


@app.post("/resume", response_model=GraphResponse)
def resume(req: ResumeRequest) -> GraphResponse:
    """A human decides; the graph continues from exactly where it froze."""
    return _run(Command(resume=req.decision), req.thread_id)


@app.get("/threads/{thread_id}")
def thread_state(thread_id: str) -> dict:
    """What the checkpointer remembers for this thread — memory, made inspectable."""
    values = GRAPH.get_state({"configurable": {"thread_id": thread_id}}).values
    if not values:
        raise HTTPException(status_code=404, detail=f"No state for thread {thread_id!r}")
    return {
        "thread_id": thread_id,
        "question": values.get("question"),
        "retries": values.get("retries"),
        "messages": [
            {"type": type(m).__name__, "content": str(m.content)[:300]}
            for m in values.get("messages", [])
        ],
    }
