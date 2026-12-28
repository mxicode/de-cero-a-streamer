#!/usr/bin/env python3
"""Do the game's scripts put things in the right place on the new map? Holds what they did on the old map against what they
do on the new one (both lists from ../pipeline/script_places.luau) and against the plan of edit 014.

  python3 -I map-edits/014_wider_map/scripts_moved.py before.txt after.txt old_to_new.txt

Everything a script moves has to start where the plan says and go as far as before (signs that turn: about); everything it
makes has to be as far from its old place as the parts around it. Ends with RESULT: OK or lists what is different."""
import sys, collections
before, after, plan = sys.argv[1:4]
def vec(t): return tuple(float(v) for v in t.split(','))
def off(a, b): return max(abs(x - y) for x, y in zip(a, b))
def read(path):
    t = collections.defaultdict(list)
    for l in open(path, encoding='utf-8'):
        c = l.rstrip('\n').split('\t'); t[c[0]].append(c[1:])
    return t
A, B = read(before), read(after)
moves = collections.defaultdict(list); planned = []
for l in open(plan, encoding='utf-8'):
    kind, name, old, new = l.rstrip('\n').split('\t')[:4]
    if kind == 'gone': continue
    a, b = vec(old), vec(new)
    moves[name].append((a, b)); planned.append((a, tuple(y - x for x, y in zip(a, b))))
bad = []
if sorted(A['script']) != sorted(B['script']): bad.append('not the same scripts')
for f in B['failed']: bad.append('script fails: ' + f[0])
def new_place(name, at):
    q = min(moves.get(name, []), key=lambda m: off(m[0], at), default=None)
    return q[1] if q and off(q[0], at) < 0.2 else at
def take(options, fits):
    i = next((i for i, o in enumerate(options) if fits(o)), None)
    return None if i is None else options.pop(i)
far = 0
for kind in ('gone', 'moved'):
    left = collections.defaultdict(list)
    for q in B[kind]: left[q[0]].append(q)
    for q in A[kind]:
        a = vec(q[1]); want = new_place(q[0], a)
        def fits(o):
            if off(vec(o[1]), want) > 0.25: return False
            if kind == 'gone': return True
            # what turns or dances is somewhere else at every moment, but not further away than its own size
            d = [y - x for x, y in zip(a, vec(q[2]))]; e = [y - x for x, y in zip(vec(o[1]), vec(o[2]))]
            return off(d, e) < 26 and off(e, (0, 0, 0)) < 26 or off(d, e) < 0.25
        o = take(left[q[0]], fits)
        if o is None: bad.append(f'{kind} on the old map, not the same on the new one: {q}, expected at {want}')
        elif kind == 'moved': far = max(far, off(vec(o[1]), vec(o[2])))
    # (a part may just stand where it began at that moment)
    for name, rest in left.items():
        for o in rest:
            if kind == 'gone' or off(vec(o[1]), vec(o[2])) > 26: bad.append(f'{kind} only on the new map: {o}')
left = collections.defaultdict(list)
for q in B['made']: left[q[0], q[2]].append(q)
for q in A['made']:
    a = vec(q[1])
    near = sorted(planned, key=lambda m: sum((x - y) ** 2 for x, y in zip(m[0], a)))[:60]
    can = {d for _, d in near} | {(0, 0, 0)}
    o = take(left[q[0], q[2]], lambda o: any(off(vec(o[1]), tuple(x + y for x, y in zip(a, d))) < 1.5 for d in can))
    if o is None: bad.append(f'made on the old map, not on the new one: {q}, there: {[r[1] for r in left[q[0], q[2]]][:3]}')
for rest in left.values():
    for o in rest: bad.append(f'made only on the new map: {o}')
print(f"{len(A['script'])} scripts; moved {len(A['moved'])} parts before, {len(B['moved'])} now, none further than {far:.0f}; made {len(A['made'])} before, {len(B['made'])} now; terrain {A['terrain']} -> {B['terrain']}")
for b in bad[:40]: print('  DIFFERENT', b)
print('RESULT: OK' if not bad else f'RESULT: {len(bad)} DIFFERENCES')
sys.exit(1 if bad else 0)
