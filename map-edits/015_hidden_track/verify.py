#!/usr/bin/env python3
"""Did Roblox get exactly the planned change? Every thing in the game before and after edit 015, with all its properties,
held against the list the edit wrote down.

  python3 -I map-edits/pipeline/luau_file.py map-edits/pipeline/dump.luau before.txt <place> <version before>
  python3 -I map-edits/pipeline/luau_file.py map-edits/pipeline/dump.luau after.txt <place> <version after>
  python3 -I map-edits/015_hidden_track/verify.py before.txt after.txt changes.txt

Scripts are left out when a change of src/ went up with the map (--scripts <name,name>: these may differ).
Ends with RESULT: OK, or lists what nobody planned and exits 1."""
import sys, collections
args = [a for a in sys.argv[1:] if not a.startswith('--')]
before, after, plan = args[:3]
scripts = set(sys.argv[sys.argv.index('--scripts') + 1].split(',')) if '--scripts' in sys.argv else set()
def read(path):
    out = collections.Counter()
    for l in open(path, encoding='utf-8'):
        l = l.rstrip('\n')
        if l and l[0] != '#' and l.split('\t')[1] != 'Stats': out[l.replace('-0.000', '0.000')] += 1
    return out
A, B = read(before), read(after)
print(sum(A.values()), 'things before,', sum(B.values()), 'after')
old, new, what = collections.Counter(), collections.Counter(), collections.Counter()
for l in open(plan, encoding='utf-8'):
    w, name, p0, s0, p1, s1 = (l.rstrip('\n').replace('-0.000', '0.000').split(' | ') + [''] * 6)[:6]
    what['new' if w == 'new' else 'removed' if w == 'removed' else 'changed'] += 1
    if w != 'new': old[name, p0] += 1
    if w != 'removed': new[name, p1] += 1
print('plan:', dict(what))
bad = 0
def near(a, b): return a == b or bool(a) and bool(b) and all(abs(float(x) - float(y)) < 0.0021 for x, y in zip(a.split(','), b.split(',')))
def check(lines, todo, word):
    global bad
    done = collections.Counter()
    parents = {n for n, _ in todo}
    for l, k in lines.items():
        q = l.split('\t')
        at = ','.join(q[2].split(',')[:3]) if q[1] not in ('Model', 'Attachment') else ''
        for _ in range(k):
            hit = next((t for t in todo if t[0] == q[0] and near(t[1], at) and done[t] < todo[t]), None)
            if hit: done[hit] += 1; continue
            if q[1] in ('SurfaceGui', 'TextLabel') and any(q[0].startswith(n + '.') for n in parents): done['their signs'] += 1; continue
            # (a model without a main part has its middle where its parts are)
            if q[1] == 'Model' and any(n.startswith(q[0] + '.') for n in parents): done['the middle of a model'] += 1; continue
            if q[0] == 'Workspace.Map' or q[1] == 'Terrain': done['map attribute, terrain'] += 1; continue
            if q[1] in ('Script', 'LocalScript', 'ModuleScript') and q[0].split('.')[-1] in scripts: done['scripts'] += 1; continue
            bad += 1; print('NOT PLANNED,', word + ':', l[:260])
    for t, n in todo.items():
        if done[t] < n: bad += 1; print('MISSING,', word + ':', t, n - done[t])
    print(word + ':', sum(done.values()), 'lines as planned', {k: v for k, v in done.items() if isinstance(k, str)})
check(A - B, old, 'before')
check(B - A, new, 'after')
print('RESULT: OK' if bad == 0 else f'RESULT: {bad} PROBLEMS')
sys.exit(bad > 0)
