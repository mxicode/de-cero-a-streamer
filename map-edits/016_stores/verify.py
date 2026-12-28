#!/usr/bin/env python3
"""Did Roblox get exactly the planned change? Every thing in the game before and after edit 016, with all its properties,
held against the list the edit wrote down.

  python3 -I map-edits/pipeline/luau_file.py map-edits/pipeline/dump.luau before.txt <place> <version before>
  python3 -I map-edits/pipeline/luau_file.py map-edits/pipeline/dump.luau after.txt <place> <version after>
  python3 -I map-edits/016_stores/verify.py before.txt after.txt changes.txt [--scripts <file>]

A line of the list: what | full name before | place | size | place now | size now | full name now   (parts, signs, lights).
--scripts <file>: the scripts that went up with the map, one full name per line (what a new one is made of included).
Ends with RESULT: OK, or lists what nobody planned and exits 1."""
import sys, collections
args = [a for a in sys.argv[1:] if not a.startswith('--')]
before, after, plan = args[:3]
scripts = set(l.split(' ', 1)[-1].strip() for l in open(sys.argv[sys.argv.index('--scripts') + 1], encoding='utf-8')) if '--scripts' in sys.argv else set()
PARTS = {'Part', 'WedgePart', 'CornerWedgePart', 'TrussPart', 'MeshPart', 'UnionOperation', 'PartOperation', 'NegateOperation', 'Seat', 'VehicleSeat', 'SpawnLocation'}
def read(path):
    out = collections.Counter()
    for l in open(path, encoding='utf-8'):
        l = l.rstrip('\n')
        if l and l[0] != '#' and l.split('\t')[1] != 'Stats': out[l.replace('-0.000', '0.000')] += 1
    return out
A, B = read(before), read(after)
print(sum(A.values()), 'things before,', sum(B.values()), 'after')
old, new, what = collections.Counter(), collections.Counter(), collections.Counter()
renamed = {} # stores that got another name: everything in them is called differently without having changed
same = set() # what carries a sign with another text, or only got another name: it may itself be the same as before
for l in open(plan, encoding='utf-8'):
    w, name, p0, s0, p1, s1, name1 = (l.rstrip('\n').replace('-0.000', '0.000').split(' | ') + [''] * 7)[:7]
    what['new' if w.strip() == 'new' else 'removed' if w.strip() == 'removed' else 'changed'] += 1
    if w.strip() != 'new': old[name.strip(), p0.strip()] += 1
    if w.strip() != 'removed': new[(name1.strip() or name.strip()), p1.strip()] += 1
    if w.startswith('name') and not p0.strip(): renamed[name.strip()] = name1.strip()
    if w.strip() == 'text' and p0.strip() == p1.strip() != '' or w.strip() == 'name': same |= {(name.strip(), p0.strip()), (name1.strip(), p1.strip())}
print('plan:', dict(what))
def now(name): # the name after the edit
    for a, b in renamed.items():
        if name == a or name.startswith(a + '.'): return b + name[len(a):]
    return name
bad = 0
def near(a, b): return a == b or bool(a) and bool(b) and all(abs(float(x) - float(y)) < 0.0021 for x, y in zip(a.split(','), b.split(',')))
def check(lines, todo, word):
    global bad
    done = collections.Counter()
    byName = collections.defaultdict(list)
    above = set() # every folder and model that has something from the list in it
    for t in todo:
        for n in {t[0], now(t[0])} if word == 'before' else {t[0]}: # (the list has some names from before their store was renamed, some from after)
            byName[n].append(t)
            q = n.split('.')
            for i in range(1, len(q)): above.add('.'.join(q[:i]))
    for l, k in lines.items():
        q = l.split('\t')
        name, kind = q[0], q[1]
        at = ','.join(q[2].split(',')[:3]) if kind in PARTS else ''
        for _ in range(k):
            hit = next((t for t in byName[name] if (near(t[1], at) or t[1] == '') and done[t] < todo[t]), None)
            if hit: done[hit] += 1; continue
            # what hangs on a part of the list: its sign, light, button
            if kind not in PARTS and kind not in ('Script', 'LocalScript', 'ModuleScript') and any(name.startswith(n + '.') for n in byName): done['on a part of the list'] += 1; continue
            # a model that has something from the list in it: its middle, its name on the sign, whether it exists at all
            if kind in ('Model', 'Folder') and name in above: done['models around them'] += 1; continue
            if name == 'Workspace.Map' or kind == 'Terrain': done['map attribute, terrain'] += 1; continue
            if name in scripts: done['scripts'] += 1; continue
            bad += 1
            if bad <= 60: print('NOT PLANNED,', word + ':', l[:300])
    for t, n in todo.items():
        if done[t] < n and t in same: done['only their sign or name'] += n - done[t]; continue
        if done[t] < n:
            bad += 1
            if bad <= 60: print('MISSING,', word + ':', t, n - done[t])
    print(word + ':', sum(done.values()), 'lines as planned', {k: v for k, v in done.items() if isinstance(k, str)})
if renamed:
    print('stores with another name:', len(renamed))
    C = collections.Counter()
    for l, k in A.items():
        q = l.split('\t', 1)
        C[now(q[0]) + '\t' + q[1]] += k
    A = C
check(A - B, old, 'before')
check(B - A, new, 'after')
print('RESULT: OK' if bad == 0 else f'RESULT: {bad} PROBLEMS')
sys.exit(bad > 0)
