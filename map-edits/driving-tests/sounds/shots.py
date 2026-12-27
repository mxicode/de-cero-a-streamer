"""How loud the one-time engine sounds are on a phone, at the volume the game gives them.
    RECORDINGS=<folder> python3 shots.py shots.json"""
import json, sys
from chain import *
for s in sorted(json.load(open(sys.argv[1])), key=lambda s: s["name"]):
    x = load(s["id"])[int(s["from"] * SR):int(s["to"] * SR)]; m = int(len(x) / s["speed"]); p = np.minimum(np.arange(m) * s["speed"], len(x) - 2); i = p.astype(int)
    y = tone(x[i] * (1 - (p - i)) + x[i + 1] * (p - i), PHONE) * s["volume"]; h = speaker(y); w = int(0.1 * SR)
    loud = max(db(h[a:a + w]) for a in range(0, max(1, len(h) - w), w // 2))
    print("%-18s %.2f s  volume %.2f  loudest tenth of a second on a phone %.1f dB, overall %.1f dB, peak %.2f" % (s["name"], m / SR, s["volume"], loud, db(h), abs(y).max()))
