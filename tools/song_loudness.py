"""Prints how loud each song is, for LOUDNESS in scripts/audio/music.gd. Run it after adding or changing a .wav:
tools/python/venv/Scripts/python.exe tools/song_loudness.py"""
from pathlib import Path

import numpy as np
from scipy.io import wavfile
from scipy.signal import lfilter, resample_poly

# The two filters and the gates of ITU-R BS.1770, the standard for loudness as people hear it, at 48 kHz.
SHELF = [1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, 0.73248077421585]
LOW_CUT = [1, -2, 1], [1, -1.99004745483398, 0.99007225036621]


def loudness(power):
    return -0.691 + 10 * np.log10(power + 1e-12)


for path in sorted((Path(__file__).parent.parent / "songs").glob("*.wav")):
    rate, sound = wavfile.read(path)
    assert sound.dtype == np.int16, f"{path.name} is not a 16-bit file"
    sound = sound.reshape(len(sound), -1) / 32768
    peak = 20 * np.log10(np.abs(sound).max())
    sound = resample_poly(sound, 48000, rate, axis=0)
    for filter in SHELF, LOW_CUT:
        sound = lfilter(*filter, sound, axis=0)
    parts = np.array([(sound[i:i + 19200] ** 2).mean(axis=0).sum() for i in range(0, len(sound) - 19200, 4800)])
    parts = parts[loudness(parts) > -70]
    parts = parts[loudness(parts) > loudness(parts.mean()) - 10]
    print(f'"{path.name}": {loudness(parts.mean()):.1f}, # loudest moment {peak:.1f} dB')
