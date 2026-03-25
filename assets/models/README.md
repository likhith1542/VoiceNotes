# Models Directory

Model files are **not bundled** in the app — they are downloaded on first launch to the device's application support directory.

## Why?
- Whisper Small: ~240 MB
- Gemma 3 4B Q4: ~2.5 GB
- Total: ~2.7 GB — too large for app bundle

## Where models are stored at runtime
- **iOS**: `~/Library/Application Support/whisper-small/` and `~/Library/Application Support/llm_models/`
- **Android**: `/data/data/com.example.voicenotes/files/whisper-small/` and `/data/data/com.example.voicenotes/files/llm_models/`

## Model sources
- Whisper: https://github.com/k2-fsa/sherpa-onnx/releases (pre-converted ONNX)
- Gemma 3 4B: https://huggingface.co/bartowski/gemma-3-4b-it-GGUF
- Phi-4 Mini: https://huggingface.co/microsoft/Phi-4-mini-instruct-gguf
- SmolLM2: https://huggingface.co/HuggingFaceTB/SmolLM2-1.7B-Instruct-GGUF
