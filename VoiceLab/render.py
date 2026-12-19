"""Render dialogue locally with the English Kokoro 82M voice presets."""
import hashlib
import json
import os
from pathlib import Path
import re
import time

os.environ["OMP_NUM_THREADS"] = "2"
os.environ["OPENBLAS_NUM_THREADS"] = "1"
import numpy as np
import soundfile as sf
from kokoro_onnx import Kokoro

BASE = Path(__file__).resolve().parent
OUT = BASE.parent / "OneHumanPresent/story/voices"
CAST = {
    "Dystenvia": ("af_heart", 1.05),
    "You": ("am_michael", 1.02),
    "Iona": ("bf_emma", 1.02),
    "Mim": ("af_bella", 1.10),
    "Sable": ("bf_isabella", 0.97),
    "Vesper": ("af_nicole", 0.98),
}
SPOKEN = {
    "Dystenvia": "Dis ten vee ah", "Iona": "Eye oh nah", "Mim": "Mimm",
    "06": "oh six", "14": "fourteen", "420": "four hundred and twenty",
    "637": "six hundred and thirty seven", "217": "two hundred and seventeen",
}

def prepare(text):
    text = text.replace("’", "'").replace("…", "...").lstrip(".")
    for term, pronunciation in SPOKEN.items():
        text = re.sub(r'\b'+term+r'\b', pronunciation, text)
    return text

def master(x, rate):
    assert rate == 24000 and np.isfinite(x).all() and len(x) > 2400
    active = np.flatnonzero(np.abs(x) > 0.012)
    x = x[max(0,active[0]-840):active[-1]+2400].copy()
    x -= x.mean()
    x *= min(0.85/np.abs(x).max(), 0.125/np.sqrt(np.mean(x*x)))
    x[:time_fade] *= np.linspace(0,1,time_fade)
    x[-time_fade:] *= np.linspace(1,0,time_fade)
    return x

time_fade = 120

def ensure_pcm_import(out):
    """Let Godot fill in the UID and defaults, keeping mouth animation in PCM."""
    meta = out.with_suffix(".wav.import")
    if meta.exists():
        return
    source = "res://story/voices/" + out.name
    sample = "res://.godot/imported/" + out.name + "-" + hashlib.md5(source.encode()).hexdigest() + ".sample"
    meta.write_text(
        '[remap]\n\nimporter="wav"\ntype="AudioStreamWAV"\n'
        f'path="{sample}"\n\n[deps]\n\nsource_file="{source}"\ndest_files=["{sample}"]\n'
        '\n[params]\n\ncompress/mode=0\n',
        encoding="utf-8", newline="\n")

if __name__ == "__main__":
    OUT.mkdir(parents=True, exist_ok=True)
    lines = json.loads((BASE/"lines.json").read_text(encoding="utf-8-sig"))
    t = time.monotonic()
    print("Loading Kokoro")
    engine = Kokoro(str(BASE/"kokoro-v1.0.int8.onnx"), str(BASE/"voices-v1.0.bin"))
    print("Loaded", time.monotonic()-t)
    for index,row in enumerate(lines,1):
        text, speaker = row["text"], row["speaker"]
        key = hashlib.md5((speaker+"|"+text).encode()).hexdigest()[:16]
        assert key == row["id"]
        out = OUT / (key+".wav")
        if out.exists():
            ensure_pcm_import(out)
            continue
        voice,speed = CAST[speaker]
        samples, rate = engine.create(prepare(text),voice=voice,speed=speed,
                                       lang="en-gb" if voice.startswith("b") else "en-us")
        samples = master(samples, rate)
        temp = BASE / (key+".wav")
        sf.write(temp,samples,rate,subtype="PCM_16")
        ensure_pcm_import(out)
        temp.replace(out)
        print(f"{index}/{len(lines)} {speaker} {key} {len(samples)/rate:.2f}s elapsed {time.monotonic()-t:.1f}s")
