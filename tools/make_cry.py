"""Trims raw_gifs/cry_sound.wav to one cry, as long as the bears cry on screen (HURT_TIME in player.gd).
Writes songs/effects/cry.wav: like the music it isn't ours to share, so it stays out of the repository.

    tools\\python\\venv\\Scripts\\python.exe tools\\make_cry.py
"""
from pathlib import Path

import numpy as np
from scipy.io import wavfile

ROOT = Path(__file__).resolve().parent.parent
START, END = 5.72, 7.04  # seconds: one long wail
FADE = 0.08

rate, sound = wavfile.read(ROOT / "raw_gifs" / "cry_sound.wav")
sound = sound[int(START * rate):int(END * rate)].astype(float).mean(axis=1)
sound[:int(0.005 * rate)] *= np.linspace(0, 1, int(0.005 * rate))
sound[-int(FADE * rate):] *= np.linspace(1, 0, int(FADE * rate))
_, beep = wavfile.read(ROOT / "assets" / "sounds" / "hurt.wav")
sound *= np.sqrt((beep.astype(float) ** 2).mean() / (sound ** 2).mean())  # as loud as the sound it replaces
sound *= min(1, 30000 / np.abs(sound).max())
out = ROOT / "songs" / "effects" / "cry.wav"
out.parent.mkdir(exist_ok=True)
wavfile.write(out, rate, sound.astype(np.int16))
print(f"{len(sound) / rate:.2f} s, loudest {np.abs(sound).max() / 32767:.2f}")
