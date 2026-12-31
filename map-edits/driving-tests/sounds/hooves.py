"""The recordings of the horse, measured the way the game plays them (chain.py).
    RECORDINGS=<folder> python3 hooves.py even hooves.json             volumes that make every knock and every voice equally loud
    RECORDINGS=<folder> python3 hooves.py mix ride.json out.wav [computer]     a ride (hooves.luau ride) as a sound file, and how loud it is"""
import json, sys, wave
from chain import *
KNOCK = {"phone": -17.0, "full": -18.0}     # the loudest 60 ms of a knock at volume 1 (dB)
def cut(a, t, to, speed):
    s = load(a)[max(0, int(round(t * SR))):int(round(to * SR))]; n = int(len(s) / speed); p = np.minimum(np.arange(n) * speed, len(s) - 2); i = p.astype(int); f = p - i
    y = s[i] * (1 - f) + s[i + 1] * f; e = min(n, int(0.02 * SR)); y[-e:] *= np.linspace(1, 0, e); return y
def loudest(y, w=0.06):
    k = int(w * SR); c = np.cumsum(np.append(0, y * y)); return 10 * np.log10((c[k:] - c[:-k]).max() / k + 1e-12)
if sys.argv[1] == "even":
    d = json.load(open(sys.argv[2]))
    for name, k in d["knocks"].items():
        print(name)
        for h in k["hits"]:
            y = cut(k["id"], h["at"] - 0.03, h["at"] + h["long"], k["speed"])
            a, b = loudest(speaker(tone(y, PHONE))), loudest(tone(y, COMPUTER))
            print("  at %6.3f  phone %5.1f dB -> %.2f (now %.2f)   computer %5.1f dB -> %.2f (now %.2f)   highest peak at that volume %.2f" % (h["at"], a, 10 ** ((KNOCK["phone"] - a) / 20), h["phone"], b, 10 ** ((KNOCK["full"] - b) / 20), h["full"], np.abs(tone(y, PHONE)).max() * h["phone"]))
    for name, r in d["says"].items():
        y = cut(r["id"], r["from"], r["to"], r["speed"]); print("%-7s %.2f s   phone %5.1f dB  computer %5.1f dB   peak %.2f" % (name, len(y) / SR, db(speaker(y)) + 20 * np.log10(r["phone"]), db(y) + 20 * np.log10(r["full"]), abs(y).max() * r["phone"]))
    sys.exit()
d = json.load(open(sys.argv[2])); T = COMPUTER if "computer" in sys.argv else PHONE; N = int((d["seconds"] + 1) * SR); hooves, voice = np.zeros(N), np.zeros(N)
for s in d["sounds"]:
    y = cut(s["id"], s["from"], s["to"], s["speed"]); y = (tone(y, T) if s["set"] != "voice" else y) * s["volume"]; a = int(s["t"] * SR); y = y[:max(0, N - a)]; (hooves if s["set"] != "voice" else voice)[a:a + len(y)] += y
dry = hooves + voice; ear = (lambda x: speaker(x)) if T is PHONE else (lambda x: x); t = 0
for i, p in enumerate(d["plan"]):
    a, b = int((t + p[0] * (0.4 if i < 9 else 0)) * SR), int((t + p[0]) * SR); t += p[0]
    print("%4.1f s  speed %2d  hooves %6.1f dB   voice and breath %6.1f dB   highest peak %.2f" % (t, p[1], db(ear(hooves)[a:b]), db(ear(voice)[a:b]), abs(dry[a:b]).max()))
w = wave.open(sys.argv[3], "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(dry * 0.9 / max(0.9, abs(dry).max()), -1, 1) * 32000).astype("<i2").tobytes()); w.close()
