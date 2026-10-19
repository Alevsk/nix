#!/usr/bin/env python3
"""Transcribe audio.wav files produced by prep_refs.sh -> transcript.txt next to each.

usage: transcribe.py OUT_DIR            (walks OUT_DIR/*/audio.wav)
Bootstraps a private venv with faster-whisper at ~/.cache/ugly-ad-video/venv on first run.
Note: whisper hallucinates on music-only audio ("Thanks for watching", lyrics, garbage glyphs);
treat short/odd output as "music only, no speech".
"""
import glob
import os
import subprocess
import sys

VENV = os.path.expanduser("~/.cache/ugly-ad-video/venv")
PY = os.path.join(VENV, "bin", "python")

if sys.executable != PY:
    if not os.path.exists(PY):
        subprocess.check_call([sys.executable, "-m", "venv", VENV])
        subprocess.check_call([PY, "-m", "pip", "install", "-q", "faster-whisper", "numpy"])
    os.execv(PY, [PY] + sys.argv)

import wave  # noqa: E402

import numpy as np  # noqa: E402
from faster_whisper import WhisperModel  # noqa: E402

m = WhisperModel(os.environ.get("WHISPER_MODEL", "small"), compute_type="int8")
for f in sorted(glob.glob(os.path.join(sys.argv[1], "*", "audio.wav"))):
    w = wave.open(f)  # PCM from prep_refs.sh; avoids PyAV API drift in faster-whisper
    a = np.frombuffer(w.readframes(w.getnframes()), np.int16).astype(np.float32) / 32768
    segs, info = m.transcribe(a)
    lines = [f"[{s.start:5.1f}-{s.end:5.1f}] {s.text.strip()}" for s in segs]
    out = os.path.join(os.path.dirname(f), "transcript.txt")
    open(out, "w").write(f"lang={info.language} p={info.language_probability:.2f}\n" + "\n".join(lines))
    print("==", os.path.basename(os.path.dirname(f)), info.language, "|", " / ".join(lines)[:300])
