"""Use standard Python to check subtitle keys, duration, and mono PCM levels."""
import array
import hashlib
import json
import math
from pathlib import Path
import sys
import wave

BASE = Path(__file__).resolve().parent
OUT = BASE.parent / "OneHumanPresent/story/voices"
rows = json.loads((BASE/"lines.json").read_text(encoding="utf-8-sig"))
counts = {}
seconds = 0
missing = []
seen = set()
peaks = []
lengths = []
loudness = []
for row in rows:
    speaker, text = row["speaker"], row["text"]
    key = hashlib.md5((speaker + "|" + text).encode("utf8")).hexdigest()[:16]
    assert row["id"] == key and key not in seen, key
    seen.add(key)
    path = OUT / (key + ".wav")
    if not path.is_file():
        missing.append(key)
        continue
    with wave.open(str(path), "rb") as reader:
        assert reader.getnchannels() == 1 and reader.getsampwidth() == 2, key
        assert reader.getframerate() == 24000 and reader.getcomptype() == "NONE", key
        audio = array.array("h", reader.readframes(reader.getnframes()))
        if sys.byteorder == "big":
            audio.byteswap()
        assert reader.getnframes() == len(audio), key
    duration = len(audio) / 24000
    peak = max(map(abs, audio)) / 32768
    rms = (sum(s*s for s in audio)/len(audio))**0.5 / 32768
    assert 0.20 < duration < 18 and 0.05 < peak < 0.99 and rms > 0.008, key
    if len(text) / duration > 38 or len(text) / duration < 5:
        print("Check pacing", key, round(duration,2), len(text), "characters")
    lengths.append(duration)
    peaks.append(peak)
    loudness.append(20*math.log10(rms))
    seconds += duration
    counts[speaker] = counts.get(speaker,0) + 1
print(f"Verified {len(lengths)} of {len(rows)} clips. {seconds:.1f}s of speech.", counts)
if lengths:
    print("Peak %.2f. RMS %.1f to %.1f dBFS. Duration %.2f to %.2fs." % (
        max(peaks), min(loudness), max(loudness), min(lengths), max(lengths)))
if missing:
    raise SystemExit(f"Missing {len(missing)} recordings. First missing id {missing[0]}.")
