"""
VoiceNotes Processing Server
----------------------------
Runs on your Mac. Receives audio from the Flutter app,
transcribes with Whisper, structures with an LLM, returns JSON.

Setup:
    pip install fastapi uvicorn openai-whisper ollama httpx python-multipart

Run:
    python server.py

Find your Mac's IP (to put in the Flutter app):
    ipconfig getifaddr en0
"""

import io
import json
import os
import re
import tempfile
from pathlib import Path

import httpx
import whisper
from fastapi import FastAPI, File, HTTPException, UploadFile
from fastapi.middleware.cors import CORSMiddleware

# ── Config ────────────────────────────────────────────────────────────────────

WHISPER_MODEL = os.getenv("WHISPER_MODEL", "small")   # tiny/base/small/medium
OLLAMA_MODEL  = os.getenv("OLLAMA_MODEL",  "gemma3:4b")  # any model pulled in Ollama
OLLAMA_URL    = os.getenv("OLLAMA_URL",    "http://localhost:11434")

# ── App ───────────────────────────────────────────────────────────────────────

app = FastAPI(title="VoiceNotes Server", version="1.0.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

# Load Whisper once at startup
print(f"Loading Whisper '{WHISPER_MODEL}'...")
_whisper = whisper.load_model(WHISPER_MODEL)
print("Whisper ready ✓")


# ── Prompts ───────────────────────────────────────────────────────────────────

SYSTEM_PROMPT = """You are a voice note processing assistant.
Given a raw voice transcript, produce a clean structured note.

Steps:
1. Remove ALL filler words: um, uh, ah, like, you know, so, basically,
   literally, right, okay so, i mean, kind of, sort of, actually, just
2. Fix grammar and sentence structure
3. Detect note type — pick ONE: meeting, idea, todo, journal, learning, general
4. Generate a concise title (max 6 words)
5. Format body with markdown suited to the type:
   todo     -> "- [ ] item" checkboxes
   meeting  -> ## Attendees, ## Discussion, ## Action Items
   idea     -> **Bold headline** then elaboration
   journal  -> clean prose paragraphs
   learning -> ## Key Concepts with bullet points
   general  -> clean paragraphs
6. Extract action items into a list (empty array if none)
7. Suggest 1-3 lowercase tags

Respond ONLY with valid JSON — no markdown fences, no preamble.
Exact format: {"title":"...","category":"...","body":"...","action_items":[],"tags":[]}"""


# ── Routes ────────────────────────────────────────────────────────────────────

@app.get("/health")
def health():
    return {"status": "ok", "whisper": WHISPER_MODEL, "llm": OLLAMA_MODEL}


@app.post("/process")
async def process_audio(audio: UploadFile = File(...)):
    """
    Accepts a WAV/M4A/MP3 audio file.
    Returns structured note JSON.
    """
    # 1. Save upload to temp file
    suffix = Path(audio.filename or "audio.wav").suffix or ".wav"
    with tempfile.NamedTemporaryFile(suffix=suffix, delete=False) as tmp:
        tmp.write(await audio.read())
        tmp_path = tmp.name

    try:
        file_size = os.path.getsize(tmp_path)
        print(f"Received: {audio.filename}, size={file_size} bytes")

        if file_size < 1000:
            raise HTTPException(
                status_code=422,
                detail=f"Audio file too small ({file_size} bytes). "
                       "Emulator mic may not be capturing audio. "
                       "Try enabling mic in Extended Controls > Microphone."
            )

        # 2. Transcribe with Whisper
        print(f"Transcribing {audio.filename}...")
        result = _whisper.transcribe(tmp_path, fp16=False)
        raw_transcript = result["text"].strip()
        print(f"Transcript: {raw_transcript[:80]}...")

        if not raw_transcript:
            # Return fallback instead of error — silent audio gets a blank note
            print("Warning: empty transcript — audio may be silent")
            raw_transcript = "(no speech detected)"

        # 3. Structure with LLM via Ollama
        structured = await _structure_with_llm(raw_transcript)
        structured["raw_transcript"] = raw_transcript
        return structured

    finally:
        os.unlink(tmp_path)


@app.post("/transcribe")
async def transcribe_only(audio: UploadFile = File(...)):
    """Just transcription, no LLM structuring."""
    suffix = Path(audio.filename or "audio.wav").suffix or ".wav"
    with tempfile.NamedTemporaryFile(suffix=suffix, delete=False) as tmp:
        tmp.write(await audio.read())
        tmp_path = tmp.name
    try:
        result = _whisper.transcribe(tmp_path, fp16=False)
        return {"transcript": result["text"].strip()}
    finally:
        os.unlink(tmp_path)


# ── LLM helper ────────────────────────────────────────────────────────────────

async def _structure_with_llm(transcript: str) -> dict:
    """Calls Ollama locally to structure the transcript."""
    payload = {
        "model": OLLAMA_MODEL,
        "messages": [
            {"role": "system", "content": SYSTEM_PROMPT},
            {"role": "user",   "content": f"Raw transcript:\n{transcript}"},
        ],
        "stream": False,
        "options": {"temperature": 0.1},
    }

    try:
        async with httpx.AsyncClient(timeout=120) as client:
            resp = await client.post(f"{OLLAMA_URL}/api/chat", json=payload)
            resp.raise_for_status()
            content = resp.json()["message"]["content"].strip()
    except Exception as e:
        print(f"Ollama error: {e} — using fallback structuring")
        return _fallback_structure(transcript)

    return _parse_json(content, transcript)


def _parse_json(raw: str, fallback_transcript: str) -> dict:
    # Strip accidental markdown fences
    text = re.sub(r"```json\s*", "", raw)
    text = text.replace("```", "").strip()
    start = text.find("{")
    end   = text.rfind("}")
    if start == -1 or end <= start:
        print(f"No JSON in LLM response, using fallback. Raw: {raw[:200]}")
        return _fallback_structure(fallback_transcript)
    try:
        return json.loads(text[start:end + 1])
    except json.JSONDecodeError as e:
        print(f"JSON parse error: {e}, using fallback")
        return _fallback_structure(fallback_transcript)


def _fallback_structure(transcript: str) -> dict:
    """Pure-Python filler removal when Ollama is unavailable."""
    fillers = r"\b(um+|uh+|ah+|you know|basically|literally|okay so|"  \
              r"i mean|kind of|sort of|just)\b"
    cleaned = re.sub(fillers, "", transcript, flags=re.IGNORECASE)
    cleaned = re.sub(r"  +", " ", cleaned).strip()

    lower = transcript.lower()
    if   "meeting" in lower or "discuss" in lower: category = "meeting"
    elif "idea"    in lower or "what if" in lower: category = "idea"
    elif "need to" in lower or "should"  in lower: category = "todo"
    elif "learned" in lower or "concept" in lower: category = "learning"
    elif "today"   in lower or "feeling" in lower: category = "journal"
    else:                                           category = "general"

    title = " ".join(cleaned.split()[:6])
    return {
        "title":        title or "Voice Note",
        "category":     category,
        "body":         cleaned,
        "action_items": [],
        "tags":         [category, "voice-note"],
    }


# ── Entry ─────────────────────────────────────────────────────────────────────

if __name__ == "__main__":
    import uvicorn
    import socket

    # Print local IP so you know what to put in the Flutter app
    hostname = socket.gethostname()
    local_ip = socket.gethostbyname(hostname)
    print(f"\n{'='*50}")
    print(f"  Server running at:")
    print(f"  http://localhost:8000      (from this Mac)")
    print(f"  http://{local_ip}:8000   (from Android emulator/device)")
    print(f"  Use the IP above in your Flutter app's serverUrl")
    print(f"{'='*50}\n")

    uvicorn.run("server:app", host="0.0.0.0", port=8000, reload=True)
