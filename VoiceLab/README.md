# One Human Present · dialogue

This folder holds the offline speech production tools. The game plays rendered WAV files. It needs neither Python nor a voice model at runtime.

## Reproduce the dialogue

Use PowerShell from the workspace root with Python 3.13 and uv installed. Installation and the initial model download require a connection. The rendering and checks run locally.

When dialogue changes, refresh `lines.json` using `godot --path OneHumanPresent --headless --script res://story/tools/voice_list.gd`. The voice count in `tests/presentation.gd` tracks the current script.

```powershell
uv venv --python 3.13 VoiceLab/.venv
uv pip install --python VoiceLab/.venv/Scripts/python.exe -r VoiceLab/requirements.txt
VoiceLab/.venv/Scripts/python.exe -B VoiceLab/models.py
VoiceLab/.venv/Scripts/python.exe -B -u VoiceLab/render.py
VoiceLab/.venv/Scripts/python.exe -B VoiceLab/check.py
```

1. `models.py` retrieves two model assets if absent, then verifies their SHA-256 checksums against the copies used for the game.
2. `render.py` reads the supplied `lines.json` in order, starting with the opening scenes. It renders each line to a temporary file and moves the completed take into `OneHumanPresent/story/voices/`. Every file is a 24 kHz mono, 16-bit PCM WAV. No dialogue or recording is uploaded to a remote service.
3. `check.py` verifies cue identifiers, sample format, durations and signal levels. Listen to any flagged takes. An incomplete render will produce a missing-clips message. Running `render.py` again skips files already present.
4. Reimport the project in Godot after adding or changing recordings. `render.py` creates missing `.wav.import` files with compression disabled. It preserves existing settings. Keep the resulting `.wav.import` files with the assets. Mouth animation reads 16-bit PCM samples directly. Run the game's `-- --verify` checks to catch compressed or missing dialogue. The Python environment, ONNX model and preset package stay outside the game.

## Writing and casting

`lines.json` contains objects with `id`, `speaker` and `text`. Preserve subtitle punctuation and casing. The file key is the first 16 lowercase hexadecimal characters of the MD5 digest of the UTF-8 bytes of `speaker + "|" + text`. It is solely a lookup key. Update the manifest alongside dialogue revisions. Numbers and pronunciation hints are expanded for speech after calculating the key. If only pronunciation or casting changes, move the affected takes aside first to allow fresh takes for those same keys.

| Role | Kokoro preset | Direction |
| --- | --- | --- |
| Dystenvia | af_heart | Close in the prologue, then heard through the observation booth intercom |
| Player | am_michael | Low, conversational |
| Iona | bf_emma | Measured railway announcements |
| Mim | af_bella | Quick, intimate replies |
| Sable | bf_isabella | Deliberate, formal |
| Vesper | af_nicole | Near-whisper |

Keep Dystenvia’s source audio clean. Godot applies the intercom effect after she steps behind the glass. Both versions use the same speaker key.

## Attribution and source notes

Suggested credit for the game — English dialogue synthesized locally with **Kokoro-82M v1.0 by hexgrad**, using **kokoro-onnx by thewh1teagle** and stock English voice presets. The production used no voice cloning or reference recordings.

- [Original Kokoro-82M model card](https://huggingface.co/hexgrad/Kokoro-82M) identifies the model as Apache 2.0. See the [voice preset list](https://huggingface.co/hexgrad/Kokoro-82M/blob/main/VOICES.md).
- [kokoro-onnx release assets](https://github.com/thewh1teagle/kokoro-onnx/releases/tag/model-files-v1.0) supply `kokoro-v1.0.int8.onnx` and `voices-v1.0.bin`. [kokoro-onnx](https://github.com/thewh1teagle/kokoro-onnx) runs the model with ONNX Runtime and local English phonemization. Dependency versions are pinned in `requirements.txt`.
- Model and tooling are separate from the rendered game audio. Consult the upstream licenses and notices before redistributing the model or Python environment.
