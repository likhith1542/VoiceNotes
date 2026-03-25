# 🎙 VoiceNotes

> Record a voice note. Get a clean, structured markdown note. No cloud. No subscriptions.

Part of the [#30AppsIn30Days](https://twitter.com/likhith1542) challenge.

---

## What it does

1. **Record** — tap mic, speak naturally (fillers and all)
2. **Transcribe** — Whisper Small converts audio to text
3. **Structure** — Gemma 3 4B removes fillers, detects note type, formats markdown, extracts action items
4. **Save** — stored locally in SQLite, searchable, never leaves your device

### Before vs After

| Raw transcript | Structured note |
|---|---|
| *"um so I need to like finish the landing page today and also um reach out to the designer and basically ship the update by Friday"* | **Ship update by Friday** `todo` · `- [ ] Finish landing page` · `- [ ] Reach out to designer` · `- [ ] Ship by Friday` |

---

## Stack

| Component | Tech | License |
|---|---|---|
| Mobile app | Flutter (iOS + Android) | BSD-3 |
| Speech-to-text | Whisper Small via sherpa-onnx | MIT |
| LLM structuring | Gemma 3 4B Q4 via Ollama | Apache 2.0 |
| Processing server | FastAPI + Python | MIT |
| Local storage | SQLite via sqflite | MIT |

**100% open source. Zero proprietary dependencies.**

---

## Architecture

```
Android/iOS app
      │
      │  POST /process (WAV audio)
      ▼
FastAPI server (runs on your Mac)
      │
      ├── Whisper Small  →  raw transcript
      └── Gemma 3 4B     →  structured JSON note
             │
             ▼
    { title, category, body, action_items, tags }
      │
      ▼
SQLite (local, on-device)
```

---

## Getting Started

### Prerequisites

- Flutter SDK ≥ 3.2.0
- Python 3.10+
- [Ollama](https://ollama.ai) installed on your Mac

### 1. Clone

```bash
git clone https://github.com/likhith1542/voicenotes.git
cd voicenotes
```

### 2. Start the processing server

```bash
cd voicenotes_server
python3 -m venv venv && source venv/bin/activate
pip install -r requirements.txt
ollama pull gemma3:4b
python server.py
```

The server prints your Mac's IP on startup.

### 3. Run the Flutter app

```bash
cd voicenotes
flutter pub get
flutter run
```

On the setup screen:
- **Android emulator** → use `10.0.2.2` (default)
- **Physical device** → enter your Mac's LAN IP (`ipconfig getifaddr en0`)

---

## Note Categories

The LLM auto-detects the note type and formats accordingly:

| Category | Format |
|---|---|
| 🤝 Meeting | `## Attendees`, `## Discussion`, `## Action Items` |
| 💡 Idea | Bold headline + elaboration paragraphs |
| ✅ To-Do | `- [ ] item` checkbox list |
| 📓 Journal | Clean prose paragraphs |
| 🧠 Learning | `## Key Concepts` + bullet points |
| 📝 General | Clean paragraphs |

---

## Project Structure

```
voicenotes/
├── lib/
│   ├── main.dart
│   ├── models/note_model.dart
│   ├── services/
│   │   ├── audio_service.dart       # Recording (record package)
│   │   ├── processing_service.dart  # HTTP client → server
│   │   └── database_service.dart    # SQLite
│   ├── screens/
│   │   ├── setup_screen.dart        # Server IP config
│   │   ├── home_screen.dart         # Note list + search
│   │   ├── record_screen.dart       # Recording UI
│   │   └── note_detail_screen.dart  # Markdown note view
│   └── widgets/
│       ├── note_card.dart
│       └── category_filter.dart
└── voicenotes_server/
    ├── server.py                    # FastAPI + Whisper + Ollama
    └── requirements.txt
```

---

## Server Endpoints

| Endpoint | Method | Description |
|---|---|---|
| `/health` | GET | Check server status |
| `/process` | POST | Transcribe + structure audio |
| `/transcribe` | POST | Transcription only |

---

## Environment Variables (server)

| Variable | Default | Description |
|---|---|---|
| `WHISPER_MODEL` | `small` | `tiny` / `base` / `small` / `medium` |
| `OLLAMA_MODEL` | `gemma3:4b` | Any model pulled in Ollama |
| `OLLAMA_URL` | `http://localhost:11434` | Ollama server URL |

---

## Roadmap

- [ ] On-device LLM (no server needed)
- [ ] iCloud / local folder sync
- [ ] Widget for quick capture
- [ ] Wearable companion (watch tap → record)
- [ ] Export to Notion / Obsidian

---

## Contributing

PRs welcome. Open an issue first for major changes.

---

## License

MIT — see [LICENSE](LICENSE)

---

Built by [@likhith1542](https://twitter.com/likhith1542) · [#30AppsIn30Days](https://twitter.com/likhith1542) · [#BuildInPublic](https://twitter.com/likhith1542)