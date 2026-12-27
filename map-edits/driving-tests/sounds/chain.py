"""What the game does to a sound, for measuring here: distortion, the three-band equalizer, and a phone's small speaker.
Recordings are read from a folder outside the repo (never commit them): <folder>/<asset id>.bin"""
import os, subprocess
import numpy as np

SR = 44100
FOLDER = os.environ.get("RECORDINGS", "")
PHONE = dict(distortion=0.4, low=-8, mid=9, high=4)      # Effects.TONE.phone
COMPUTER = dict(distortion=0.12, low=0, mid=2, high=1)   # Effects.TONE.computer
_cache = {}

def load(asset):
    asset = str(asset).split("//")[-1]
    if asset not in _cache:
        path = os.path.join(FOLDER, asset)
        if not os.path.exists(path + ".f32"):
            subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path + ".bin", "-ac", "1", "-ar", str(SR), "-f", "f32le", path + ".f32"], check=True)
        _cache[asset] = np.fromfile(path + ".f32", "<f4").astype(float)
    return _cache[asset]

def distort(x, level):
    k = 2 * level / (1 - level)
    return (1 + k) * x / (1 + k * np.abs(x))

def equalize(x, low, mid, high):
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR)
    a, b, g = 1 / (1 + (f / 400.0) ** 4), 1 / (1 + (f / 4000.0) ** 4), lambda d: 10 ** (d / 20)
    return np.fft.irfft(X * (g(low) * a + g(mid) * (1 - a) * b + g(high) * (1 - b)), len(x))

def speaker(x):
    """a phone speaker: next to nothing below about 350 Hz"""
    X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); r = (f / 350.0) ** 3
    return np.fft.irfft(X * (r / np.sqrt(1 + r * r)), len(x))

def tone(x, t): return equalize(distort(x, t["distortion"]), t["low"], t["mid"], t["high"])
def db(x): return 10 * np.log10((x * x).mean() + 1e-12)

def repeat(asset, a, b, speed, seconds):
    """the part a..b of a recording, repeated, at a playback speed"""
    s = load(asset)[int(round(a * SR)):int(round(b * SR))]; s = np.append(s, s[0])
    p = (np.arange(int(seconds * SR)) * speed) % (len(s) - 1); k = p.astype(int); f = p - k
    return s[k] * (1 - f) + s[k + 1] * f
