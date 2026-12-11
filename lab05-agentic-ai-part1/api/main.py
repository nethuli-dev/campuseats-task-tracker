"""Week 5 Lab, Part 5 — the agent, shipped as an HTTP service.

This is the *same* agent you built in the notebook, packaged so anything that
speaks HTTP can run the workflow: a front-end, a cron job, another agent.

Run it from the `week-5/lab/` folder:

    uvicorn api.main:app --reload --port 8000

then open http://127.0.0.1:8000/docs for interactive Swagger docs.
(The notebook can also start it in a background thread — see Part 5.)

Endpoints
    GET  /health          — is the service up, and which model is it wired to?
    GET  /tools           — the exact schemas advertised to the model
    POST /agent/run       — YOUR hand-rolled loop, with the full trace returned
    POST /agent/framework — the same task via LangChain's create_agent

Everything here is free/open source; the only outbound calls go to the Gemini
API free tier (Google AI Studio), authenticated with GOOGLE_API_KEY from .env.
"""

import os
import re
import time
from pathlib import Path
from typing import Any, Literal

from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from langchain.agents import create_agent
from langchain_core.messages import HumanMessage, SystemMessage, ToolMessage
from langchain_core.tools import tool
from langchain_google_genai import ChatGoogleGenerativeAI
from pydantic import BaseModel, Field

# .env lives one level up, next to the notebook — load it no matter the CWD.
load_dotenv(Path(__file__).resolve().parents[1] / ".env")

CHAT_MODEL = os.getenv("CHAT_MODEL", "gemini-2.5-flash-lite")

# ── tools ────────────────────────────────────────────────────────────────────
# The docstring IS the tool's documentation for the model. Write it for a
# competent colleague who cannot read the implementation.


@tool
def get_weather(city: str) -> str:
    """Current weather for a city. Use whenever the user asks about weather."""
    fake = {
        "colombo": "31°C, humid, thunderstorms",
        "london": "12°C, drizzle",
        "singapore": "29°C, clear",
    }
    return fake.get(city.lower(), f"No data for {city}")


@tool
def calculator(expression: str) -> str:
    """Evaluate an arithmetic expression, e.g. '23*4+1'. Digits and + - * / ( ) only."""
    if not re.fullmatch(r"[0-9+\-*/(). ]+", expression):
        return "Error: invalid characters"
    return str(eval(expression))  # safe ONLY because of the whitelist above


@tool
def split_bill(total: float, people: int, tip_percent: float = 10.0) -> str:
    """Split a bill of `total` among `people`, adding `tip_percent`% tip."""
    if people < 1:
        return "Error: people must be >= 1"
    return f"{total * (1 + tip_percent / 100) / people:.2f} per person"


# Exercise 5.1 — one of MY Task 04 tools, added to the service.
@tool
def unit_convert(value: float, from_unit: str, to_unit: str) -> str:
    """Convert a number between units. Supported pairs: days<->weeks,
    hours<->minutes, km<->miles, kg<->lb, celsius<->fahrenheit.
    Use this for ANY unit conversion instead of doing the maths yourself."""
    f, t = from_unit.lower().strip(), to_unit.lower().strip()
    factors = {
        ("days", "weeks"): 1 / 7, ("weeks", "days"): 7,
        ("hours", "minutes"): 60, ("minutes", "hours"): 1 / 60,
        ("km", "miles"): 0.621371, ("miles", "km"): 1.609344,
        ("kg", "lb"): 2.204623, ("lb", "kg"): 0.453592,
    }
    if (f, t) == ("celsius", "fahrenheit"):
        return f"{value * 9 / 5 + 32:.2f} fahrenheit"
    if (f, t) == ("fahrenheit", "celsius"):
        return f"{(value - 32) * 5 / 9:.2f} celsius"
    if (f, t) not in factors:
        return f"Error: cannot convert {from_unit} to {to_unit}"
    return f"{value * factors[(f, t)]:.2f} {to_unit}"


def text_of(msg) -> str:
    """Return a message's text whether .content is a plain string or a list
    of content blocks. Gemini can return either; AskResponse.answer is typed
    `str`, so an unguarded list would fail Pydantic validation with a 500."""
    c = msg.content
    if isinstance(c, list):
        return "".join(b.get("text", "") for b in c if isinstance(b, dict))
    return c


TOOLS = [get_weather, calculator, split_bill, unit_convert]  # + Exercise 5.1
TOOLS_BY_NAME = {t.name: t for t in TOOLS}

SYSTEM_PROMPT = (
    "You are a precise assistant. Use tools for any factual lookup or arithmetic; "
    "never guess numbers. When you have everything you need, answer concisely."
)

# ── model ────────────────────────────────────────────────────────────────────


def get_llm() -> ChatGoogleGenerativeAI:
    key = os.getenv("GOOGLE_API_KEY", "")
    if not key or "XXXX" in key:
        raise HTTPException(
            status_code=500,
            detail="GOOGLE_API_KEY missing — copy .env.example to .env and paste your "
            "Google AI Studio key (https://aistudio.google.com/apikey).",
        )
    return ChatGoogleGenerativeAI(
        model=CHAT_MODEL,
        google_api_key=key,
        temperature=0,
        timeout=60,
        max_retries=3,  # the free tier is metered per minute; back off and retry
    )


# ── request/response schemas (FastAPI validates these for you) ───────────────


class AskRequest(BaseModel):
    question: str = Field(..., examples=["What's the weather in Colombo?"])
    max_iterations: int = Field(5, ge=1, le=10, description="Loop guardrail.")


class Step(BaseModel):
    step: int
    tool: str
    args: dict[str, Any]
    result: str


class AskResponse(BaseModel):
    answer: str
    steps: list[Step]
    stop_reason: Literal["answered", "iteration_cap"]
    messages: int
    total_tokens: int
    seconds: float


app = FastAPI(
    title="Week 5 — Agent Service",
    description="A tool-calling agent behind HTTP. Built in the Week 5 lab notebook.",
    version="1.0.0",
)


@app.get("/health")
def health() -> dict:
    """Cheap liveness probe — makes NO model call, so it costs no quota."""
    key = os.getenv("GOOGLE_API_KEY", "")
    return {
        "status": "ok",
        "provider": "Google AI Studio (Gemini API, free tier)",
        "model": CHAT_MODEL,
        "api_key_configured": bool(key) and "XXXX" not in key,
    }


@app.get("/tools")
def list_tools() -> list[dict]:
    """Exactly what the model is shown about each tool: name, description, schema."""
    return [
        {
            "name": t.name,
            "description": t.description,
            "schema": t.args_schema.model_json_schema(),
        }
        for t in TOOLS
    ]

# Exercise 5.1 — why the iteration cap lives in CODE, not in the system prompt:
# the prompt is a request the model may ignore, misread or be prompt-injected
# out of, and it cannot stop a client sending max_iterations=99. AskRequest
# (le=10 -> HTTP 422 before any token is spent) plus the bounded `for` loop are
# enforced deterministically by this runtime on every request.


@app.post("/agent/run", response_model=AskResponse)
def agent_run(req: AskRequest) -> AskResponse:
    """The hand-rolled loop from Part 2 — the trace is part of the response.

    Model proposes (`tool_calls`) → this code disposes (executes) → repeat.
    Returning the trace is not decoration: an agent you cannot inspect is an
    agent you cannot debug (Week 7 calls this the trajectory).
    """
    started = time.time()
    llm_with_tools = get_llm().bind_tools(TOOLS)

    messages = [SystemMessage(SYSTEM_PROMPT), HumanMessage(req.question)]
    steps: list[Step] = []
    total_tokens = 0

    for step in range(req.max_iterations):
        response = llm_with_tools.invoke(messages)
        messages.append(response)
        # Token counts live on usage_metadata (LangChain's provider-neutral
        # field). response_metadata["token_usage"] does NOT exist for Gemini,
        # so reading it silently reported 0. The `or {}` guard matters too:
        # usage is not guaranteed on every response, and an observability
        # feature must never break the request it is observing.
        total_tokens += (response.usage_metadata or {}).get("total_tokens", 0)

        if not response.tool_calls:  # prose → the agent is done
            return AskResponse(
                answer=text_of(response),
                steps=steps,
                stop_reason="answered",
                messages=len(messages),
                total_tokens=total_tokens,
                seconds=round(time.time() - started, 2),
            )

        for call in response.tool_calls:
            selected = TOOLS_BY_NAME.get(call["name"])
            if selected is None:  # failure mode #1: hallucinated tool name
                result = f"Error: no tool named {call['name']!r}"
            else:
                try:
                    result = str(selected.invoke(call["args"]))
                except Exception as exc:  # feed errors back; never crash the loop
                    result = f"Error running {call['name']}: {exc}"
            steps.append(
                Step(step=step, tool=call["name"], args=call["args"], result=result)
            )
            messages.append(ToolMessage(content=result, tool_call_id=call["id"]))

    return AskResponse(  # failure mode #3 guardrail: caps live in CODE
        answer="Stopped: iteration cap reached.",
        steps=steps,
        stop_reason="iteration_cap",
        messages=len(messages),
        total_tokens=total_tokens,
        seconds=round(time.time() - started, 2),
    )


@app.post("/agent/framework")
def agent_framework(req: AskRequest) -> dict:
    """The same job via LangChain's create_agent — compare the answers *and* the
    amount of code. The transcript underneath is identical in shape to /agent/run."""
    agent = create_agent(get_llm(), tools=TOOLS, system_prompt=SYSTEM_PROMPT)
    result = agent.invoke({"messages": [{"role": "user", "content": req.question}]})
    return {
        "answer": text_of(result["messages"][-1]),
        "transcript": [
            {
                "type": type(m).__name__,
                "content": str(m.content)[:400],
                "tool_calls": getattr(m, "tool_calls", []),
            }
            for m in result["messages"]
        ],
    }
