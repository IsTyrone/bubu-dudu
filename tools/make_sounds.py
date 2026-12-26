"""Makes the game's sound effects from scratch, so they belong to nobody else. Writes assets/sounds/*.wav.

    tools\\python\\venv\\Scripts\\python.exe tools\\make_sounds.py
"""
from pathlib import Path

import numpy as np
from scipy.io import wavfile

RATE = 44100
OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"


def tone(start, end, seconds, fade, bright=0.25):
    """A soft note that slides from one pitch to another (Hz) and dies away. `fade`: higher is shorter."""
    t = np.arange(int(RATE * seconds)) / RATE
    pitch = start * (end / start) ** (t / seconds)
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    wave = np.sin(phase) + bright * np.sin(2 * phase) + bright ** 2 * np.sin(3 * phase)
    return wave * np.minimum(t / 0.004, 1) * np.exp(-fade * t / seconds) * np.minimum((seconds - t) / 0.01, 1)


def mix(*parts):
    """Puts sounds together: (when it starts in seconds, how loud, sound)."""
    whole = np.zeros(max(int(at * RATE) + len(sound) for at, _, sound in parts))
    for at, volume, sound in parts:
        whole[int(at * RATE):int(at * RATE) + len(sound)] += volume * sound
    return whole


def puff(seconds, fade):
    noise = np.random.default_rng(1).normal(size=int(RATE * seconds))
    noise = np.convolve(noise, np.ones(24) / 24, "same") * 2  # takes off the hiss
    return noise * np.exp(-fade * np.linspace(0, 1, len(noise)))


SOUNDS = {
    "jump": tone(330, 720, 0.16, 3, 0.15),
    "coin": mix((0, 0.8, tone(988, 988, 0.08, 2)), (0.07, 1, tone(1319, 1319, 0.3, 5))),
    "hit": mix((0, 1, tone(260, 90, 0.14, 4)), (0, 0.6, puff(0.09, 6))),  # an enemy is beaten
    "hurt": mix((0, 1, tone(620, 430, 0.16, 2)), (0.15, 1, tone(500, 260, 0.28, 3))),
    "checkpoint": mix(*[(i * 0.09, 1, tone(note, note, 0.45, 5)) for i, note in enumerate((659, 784, 988, 1319))]),
    "fire": mix((0, 1, puff(0.4, 4)), (0, 0.5, tone(190, 80, 0.35, 3))),  # the dragon
    "kiss": mix((0, 1, tone(700, 1500, 0.09, 1, 0.1)), (0.09, 0.5, puff(0.04, 5))),
    "toot": tone(120, 74, 0.42, 2, 0.8) * (0.6 + 0.4 * np.sign(np.sin(np.arange(int(RATE * 0.42)) * 2 * np.pi * 34 / RATE))),  # Dudu in a hurry
}

OUT.mkdir(exist_ok=True)
for name, sound in SOUNDS.items():
    sound = sound / np.abs(sound).max() * 0.6
    wavfile.write(OUT / f"{name}.wav", RATE, (sound * 32767).astype(np.int16))
    print(f"{name}: {len(sound) / RATE:.2f} s")
