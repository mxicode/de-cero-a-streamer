"""Evens the engine recordings out. For every recording of Engines.luau it measures how loud a phone (and a speaker with
bass) plays it at the slow and the fast end of the speeds it is used at, and prints the three numbers of `rec(...)`:
volume on a phone, how much louder a phone plays it per doubling of its speed, volume on speakers with bass.
    RECORDINGS=<folder> python3 calibrate.py kinds.json"""
import json, sys, math
from chain import *
AT = -16.0   # every recording ends up this loud (dB) at volume 1
for kind, k in sorted(json.load(open(sys.argv[1])).items()):
    row = k["row"]; print(kind, "for", ", ".join(k["vehicles"]))
    for i, r in enumerate(row):
        slow = k["idle"] if i == 0 else math.sqrt(row[i - 1]["rpm"] * r["rpm"])
        fast = k["redline"] if i == len(row) - 1 else math.sqrt(row[i + 1]["rpm"] * r["rpm"])
        a, b = slow / r["rpm"], fast / r["rpm"]
        la, lb = (db(speaker(tone(repeat(r["id"], r["from"], r["to"], s, 1.6), PHONE))) for s in (a, b))
        rise = max(0.0, (lb - la) / 20 / math.log10(b / a)) * 0.8
        # volume = phone * speed ^ -rise
        phone = 10 ** ((AT - (la + lb) / 2) / 20) * (math.sqrt(a * b) ** rise)
        full = 10 ** ((AT - db(tone(repeat(r["id"], r["from"], r["to"], math.sqrt(a * b), 1.6), COMPUTER))) / 20)
        print("  %-28s played x%.2f - x%.2f, phone %.1f / %.1f dB  ->  %.2f, %.2f, %.2f" % (r["id"].split("//")[1] + " at %d" % r["rpm"], a, b, la, lb, phone, rise, full))
