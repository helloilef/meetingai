import json
import os
import re

import httpx
from fastapi import FastAPI, File, Form, HTTPException, UploadFile
from pydantic import BaseModel

app = FastAPI(title="MeetingAI API")

# MOCK = works with no key and no model (perfect to test the app)
# Real mode: set LLM_PROVIDER=openai or anthropic and LLM_API_KEY
LLM_PROVIDER = os.getenv("LLM_PROVIDER", "mock")
LLM_API_KEY = os.getenv("LLM_API_KEY", "")
LLM_MODEL = os.getenv("LLM_MODEL", "")
LLM_BASE_URL = os.getenv("LLM_BASE_URL", "https://api.openai.com/v1")
WHISPER_MODEL = os.getenv("WHISPER_MODEL", "whisper-1")
WHISPER_MODE = os.getenv("WHISPER_MODE", "mock")  # mock | local | openai

SAMPLE = (
    "Sara: Welcome everyone. Today we decide the launch date. "
    "Karim: We agreed to launch on the 15th of March. "
    "Sara: Good. Karim will prepare the demo by Friday. "
    "Leila: I will write the user guide by next week. "
    "Sara: We decided to use Flutter for the mobile app. "
    "Karim: Someone needs to book the meeting room tomorrow. "
    "Sara: Thanks all, meeting closed."
)


class AnalyzeIn(BaseModel):
    transcript: str
    language: str = "en"


@app.get("/health")
def health():
    return {"status": "ok", "llm": LLM_PROVIDER, "whisper": WHISPER_MODE}


# ---------- 1) Speech to text ----------
@app.post("/transcribe")
async def transcribe(file: UploadFile = File(...), language: str = Form("en")):
    data = await file.read()
    if WHISPER_MODE == "mock":
        return {"transcript": SAMPLE}
    if WHISPER_MODE == "openai":
        async with httpx.AsyncClient(timeout=300) as c:
            r = await c.post(
                f"{LLM_BASE_URL}/audio/transcriptions",
                headers={"Authorization": f"Bearer {LLM_API_KEY}"},
                data={"model": WHISPER_MODEL, **({"language": language} if language not in ("", "auto") else {})},
                files={"file": (file.filename or "audio.m4a", data)},
            )
        if r.status_code != 200:
            raise HTTPException(502, r.text)
        return {"transcript": r.json()["text"]}
    if WHISPER_MODE == "local":
        import tempfile

        from faster_whisper import WhisperModel  # pip install faster-whisper

        with tempfile.NamedTemporaryFile(delete=False, suffix=".audio") as f:
            f.write(data)
            path = f.name
        model = WhisperModel("small", compute_type="int8")
        segments, _ = model.transcribe(path, language=None if language in ("", "auto") else language)
        return {"transcript": " ".join(s.text.strip() for s in segments)}
    raise HTTPException(500, "Unknown WHISPER_MODE")


# ---------- 2) Analysis ----------
def split_sentences(text: str):
    parts = re.split(r"(?<=[.!?])\s+|\n+", text)
    return [p.strip() for p in parts if p.strip()]


def mock_analyze(text: str):
    sentences = split_sentences(text)
    decisions, tasks = [], []
    for s in sentences:
        body = re.sub(r"^[A-Z][\w-]*:\s*", "", s)  # remove "Sara: "
        speaker = re.match(r"^([A-Z][\w-]*):", s)
        if re.search(r"\b(decided|agreed|approved|will go with|let's go with)\b", body, re.I):
            decisions.append(body)
        m = re.search(r"\b([A-Z][a-z]+) (will|needs to|has to|should)\b", body)
        if m and m.group(1) not in ("We", "The", "It", "This", "Someone", "Everyone", "Nobody"):
            owner = m.group(1)
        elif re.search(r"\b(I will|I'll)\b", body) and speaker:
            owner = speaker.group(1)
        elif re.search(r"\b(needs to|has to|should)\b", body):
            owner = "Unassigned"
        else:
            continue
        due = re.search(r"\b(by [A-Za-z]+(?: week)?|tomorrow|next week|today)\b", body, re.I)
        tasks.append({"task": body, "owner": owner, "due": due.group(1) if due else ""})
    summary = " ".join(sentences[:2]) + f" ({len(decisions)} decisions, {len(tasks)} tasks)."
    minutes = "# Meeting minutes\n\n## Summary\n" + summary + "\n\n## Decisions\n"
    minutes += "\n".join(f"- {d}" for d in decisions) or "- none"
    minutes += "\n\n## Action items\n"
    minutes += "\n".join(f"- [{t['owner']}] {t['task']} {t['due']}" for t in tasks) or "- none"
    minutes += "\n\n## Action items by owner\n"
    by_owner = {}
    for t in tasks:
        by_owner.setdefault(t["owner"], []).append(t)
    for owner, items in by_owner.items():
        minutes += f"\n### {owner}\n"
        minutes += "\n".join(f"- {t['task']} {t['due']}".rstrip() for t in items) + "\n"
    return {"summary": summary, "decisions": decisions, "tasks": tasks, "minutes": minutes}


PROMPT = (
    "You analyse meeting transcripts. Reply with ONE JSON object only, no markdown, "
    'with exactly these keys: "summary" (string, 3-5 sentences), "decisions" (list of strings), '
    '"tasks" (list of objects with "task", "owner", "due"; owner "Unassigned" and due "" if unknown), '
    '"minutes" (string, formal meeting minutes in markdown). '
    'OWNERS: for every task fill "owner" with the first name of the person responsible, '
    'exactly as written in the transcript. If a speaker says "I will", the owner is that speaker. '
    'If a person is named ("Karim will..."), the owner is that person. If nobody is responsible use "Unassigned". '
    'In the minutes add an "Action items by owner" section that groups the tasks per person. '
    'Write in the language code: {lang}.'
)


def parse_json(text: str):
    text = text.strip()
    text = re.sub(r"^```(?:json)?|```$", "", text, flags=re.M).strip()
    return json.loads(text)


async def llm_analyze(text: str, lang: str):
    system = PROMPT.format(lang=lang)
    async with httpx.AsyncClient(timeout=120) as c:
        if LLM_PROVIDER == "openai":
            r = await c.post(
                f"{LLM_BASE_URL}/chat/completions",
                headers={"Authorization": f"Bearer {LLM_API_KEY}"},
                json={
                    "model": LLM_MODEL or "gpt-4o-mini",
                    "response_format": {"type": "json_object"},
                    "messages": [
                        {"role": "system", "content": system},
                        {"role": "user", "content": text},
                    ],
                },
            )
            if r.status_code != 200:
                raise HTTPException(502, r.text)
            return parse_json(r.json()["choices"][0]["message"]["content"])
        if LLM_PROVIDER == "anthropic":
            r = await c.post(
                "https://api.anthropic.com/v1/messages",
                headers={"x-api-key": LLM_API_KEY, "anthropic-version": "2023-06-01"},
                json={
                    "model": LLM_MODEL or "claude-sonnet-5-5",
                    "max_tokens": 2500,
                    "system": system,
                    "messages": [{"role": "user", "content": text}],
                },
            )
            if r.status_code != 200:
                raise HTTPException(502, r.text)
            return parse_json(r.json()["content"][0]["text"])
    raise HTTPException(500, "Unknown LLM_PROVIDER")


@app.post("/analyze")
async def analyze(body: AnalyzeIn):
    if not body.transcript.strip():
        raise HTTPException(400, "Empty transcript")
    if LLM_PROVIDER == "mock":
        return mock_analyze(body.transcript)
    return await llm_analyze(body.transcript, body.language)
