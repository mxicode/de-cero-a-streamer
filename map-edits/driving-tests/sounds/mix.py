"""Plays a ride (ride.luau) the way the game would: writes a sound file and prints what can be measured of it.
    RECORDINGS=<folder> python3 mix.py ride.json out.wav [computer]"""
import json, sys, wave
from chain import *
d = json.load(open(sys.argv[1])); T = COMPUTER if "computer" in sys.argv else PHONE
fr = d["frames"]; n = len(fr); N = int(n / 60 * SR); t = np.arange(N) / SR * 60; k = np.minimum(t.astype(int), n - 1); f = t - k
def curve(g):
    y = np.array([g(q) for q in fr]); return y[k] * (1 - f) + y[np.minimum(k + 1, n - 1)] * f
def loop(r, volume, rate):
    s = load(r["id"])[int(round(r["from"] * SR)):int(round(r["to"] * SR))]; s = np.append(s, s[0]); p = np.cumsum(rate) % (len(s) - 1); i = p.astype(int); g = p - i
    return (s[i] * (1 - g) + s[i + 1] * g) * volume
dry = np.zeros(N); layers = []
for i, r in enumerate(d["row"]):
    x = loop(r, 1, curve(lambda q: q["rate"][i])); vol = curve(lambda q: q["volume"][i])
    # the equalizer follows the throttle: mix an open and a shut version
    w = tone(x, T); shut = dict(T); shut["high"] -= d["dull"] + 3; shut["mid"] -= d["dull"] * 0.55; s = tone(x, shut); o = curve(lambda q: q["open"]); y = (w * o + s * (1 - o)) * vol; layers.append(y); dry += y
if any(q["whistle"] > 0 for q in fr): dry += loop(d["whistle"], curve(lambda q: q["whistle"]), curve(lambda q: q["whistleSpeed"]))
for s in d["shots"]:
    x = load(s["id"])[int(s["from"] * SR):int(s["to"] * SR)]; m = int(len(x) / s["speed"]); p = np.minimum(np.arange(m) * s["speed"], len(x) - 2); i = p.astype(int); y = tone(x[i] * (1 - (p - i)) + x[i + 1] * (p - i), T) * s["volume"]
    e = min(m, int(0.25 * SR)); y[-e:] *= np.linspace(1, 0, e); a = int(s["t"] * SR); y = y[:max(0, N - a)]; dry[a:a + len(y)] += y
heard = speaker(dry) if T is PHONE else dry
def part(a, b): return db(heard[int(a * SR):int(b * SR)])
print("%-10s %-9s peak %.2f | idle %.1f dB  flat out %.1f (start %.1f end %.1f)  off the gas %.1f  cruising %.1f | gears heard %d | pops and other single sounds %d" % (d["key"], d["kind"], abs(dry).max(), part(1.6, 2.5), part(5.2, 11), part(4.9, 6), part(9.5, 11), part(11.6, 12.4), part(16.3, 17.2), max(q["gear"] for q in fr), len(d["shots"])))
out = dry * 0.9 / max(0.9, abs(dry).max())
w = wave.open(sys.argv[2], "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(out, -1, 1) * 32000).astype("<i2").tobytes()); w.close()
