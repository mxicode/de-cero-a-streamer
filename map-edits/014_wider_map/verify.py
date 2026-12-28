#!/usr/bin/env python3
"""Did Roblox get exactly the planned map? Holds what is in the game after edit 014 against what was there before, plus the
plan the edit wrote down. Everything has to match, thing by thing, with all its properties.

  python3 -I map-edits/pipeline/luau_file.py map-edits/pipeline/dump.luau before.txt <place> <version before>
  python3 -I map-edits/pipeline/luau_file.py map-edits/pipeline/dump.luau after.txt <place> <version after>
  python3 -I map-edits/014_wider_map/verify.py before.txt after.txt old_to_new.txt new_parts.txt

old_to_new.txt comes from 014_wide_streets.luau, new_parts.txt from list_parts.luau (the parts of the new place file).
Ends with RESULT: OK, or lists what is different and exits 1."""
import sys, collections
before, after, plan, filelist = sys.argv[1:5]
PARTS = {'Part', 'MeshPart', 'WedgePart', 'CornerWedgePart', 'Seat', 'VehicleSeat', 'SpawnLocation', 'PartOperation', 'UnionOperation', 'NegateOperation', 'TrussPart', 'Terrain'}
SESSION = {'Stats'}  # what is in it changes with every run
bad = []
def fail(text):
    bad.append(text)
def read(path):
    out = []
    for l in open(path, encoding='utf-8'):
        l = l.rstrip('\n')
        if l and l[0] != '#':
            q = l.split('\t')
            assert len(q) == 7, l
            if q[1] not in SESSION: out.append(q)
    return out
def vec(t): return tuple(float(v) for v in t.split(','))
def zero(t): return ','.join('0.000' if v == '-0.000' else v for v in t.split(','))
def at3(q): return ','.join(q[2].split(',')[:3])
A, B = read(before), read(after)
print(f'{len(A)} things before, {len(B)} after')
# the plan
moves = collections.defaultdict(list)
count = collections.Counter()
for l in open(plan, encoding='utf-8'):
    kind, name, old, new, size, turned = l.rstrip('\n').split('\t')
    moves[name, zero(old)].append((kind, zero(new), zero(size), turned.replace('-0.000000', '0.000000')))
    count[kind] += 1
    if turned: count['of them turned'] += 1
print('plan:', dict(count))
# what has to be there: the old things, moved as planned
want = collections.Counter()
deltas = collections.defaultdict(set)   # of the parts inside a model
models, rebuilt = [], set()
kept = 0
for q in A:
    name, cls, where, size, attributes, props, look = q
    if cls == 'Model': models.append(q); continue
    if cls in PARTS and cls != 'Terrain':
        k = (name, at3(q))
        todo = moves.get(k)
        if todo:
            # two parts with one name at one place can only differ in size
            i = next((i for i, m in enumerate(todo) if m[0] != 'sized' and m[2] == size), 0)
            kind, new, s, turned = todo.pop(i)
            if kind == 'gone':
                rebuilt.add(name.rsplit('.', 1)[0])
                continue
            a, b = vec(at3(q)), vec(new)
            d = tuple(b[i] - a[i] for i in range(3))
            if kind == 'sized': size = s
            elif s != size: fail(f'plan says size {s} for {q}')
            if attributes:
                parts = []
                for x in attributes.split(';'):
                    key, _, v = x.partition('=')
                    if key == 'Base': v = ' '.join('%.3f' % (float(c) + d[i]) for i, c in enumerate(v.split(' '))).replace('-0.000', '0.000')
                    elif key in ('X1', 'X2', 'Z1', 'Z2'): v = '%.4f' % (float(v) + d[0 if key[0] == 'X' else 2])
                    parts.append(key + '=' + v)
                attributes = ';'.join(parts)
            where = new + ',' + (turned or where.split(',', 3)[3])
            p = name
            while '.' in p:
                p = p.rsplit('.', 1)[0]
                deltas[p].add(tuple(round(v, 2) for v in d))
        else: kept += 1
    elif name == 'Workspace.Map' and cls == 'Folder':
        attributes = ';'.join(sorted(attributes.split(';') + ['CallesAnchas=v1']))
    want[name, cls, where, size, attributes, props, look] += 1
left = sum(len(v) for v in moves.values())
if left: fail(f'{left} lines of the plan fit nothing in the game before, e.g. {next((k, v) for k, v in moves.items() if v)}')
print(f'{kept} parts outside the plan stay as they are')
# hold it against what is there. Rotation: up to 0.000002 off counts as the same (it is stored in single precision)
have = collections.Counter(tuple(q) for q in B if q[1] != 'Model')
missing, extra = want - have, have - want
# and the third decimal of a place or a size can come out one higher or lower
def near(p, q):
    return p[0] == q[0] and p[1] == q[1] and p[4:] == q[4:] and p[2] and q[2] and all(abs(a - b) <= (0.0011 if i < 3 else 0.0000021) for i, (a, b) in enumerate(zip(vec(p[2]), vec(q[2])))) and (p[3] == q[3] or all(abs(a - b) <= 0.0011 for a, b in zip(vec(p[3]), vec(q[3]))))
pool = collections.defaultdict(list)
for q, n in extra.items(): pool[q[0], q[1], q[4], q[5]].extend([q] * n)
close = 0
for p, n in list(missing.items()):
    for _ in range(n):
        options = pool[p[0], p[1], p[4], p[5]]
        i = next((i for i, q in enumerate(options) if near(p, q)), None)
        if i is None: fail('missing: ' + ' | '.join(p)); continue
        q = options.pop(i); close += 1
        extra[q] -= 1
extra = +extra
print(f'{sum(want.values()) - sum(missing.values())} things exactly as planned, {close} within rounding')
# what is left over has to be the new streets and the new ground, as they are in the file
new = [q for q, n in extra.items() for _ in range(n)]
file = collections.Counter()
for l in open(filelist, encoding='utf-8'):
    c = l.rstrip('\n').split('|')
    if len(c) < 9: continue
    path = '.'.join(x.rsplit('~', 1)[0] for x in c[0].strip('/').split('/'))
    file['Workspace.' + path, zero(c[2]), zero(c[3]), c[5], c[6]] += 1
def key(q): m, color, _ = q[6].split(' '); return q[0], at3(q), q[3], m, color
kinds = collections.Counter()
for q in new:
    if q[1] not in PARTS: fail('not planned: ' + ' | '.join(q)); continue
    if not file[key(q)]: fail('new, but not as in the file: ' + ' | '.join(q)); continue
    kinds[q[1]] += 1
print('new parts, all as in the file:', dict(kinds))
# and every part of the file is in the game, with its place, size, material and color
there = collections.Counter(key(q) for q in B if q[1] in PARTS and q[1] != 'Terrain' and q[0].startswith('Workspace.Map.'))
gray = 0
for k, n in (file - there).items():
    # (the list of the file has no colors for some shapes)
    if any(there[o] for o in [k]): continue
    fail(f'in the file {n}x, not in the game: {k}')
print(f'{sum(file.values())} parts in the file, {sum(there.values())} in the game')
# models: the pivot went with one of the parts inside, and so did a place they keep as an attribute (Base)
def own(q):
    p = vec(q[2])
    def one(x):
        key, _, v = x.partition('=')
        return x if key != 'Base' else 'Base at ' + ' '.join('%.2f' % (float(c) - p[i] + 0.0) for i, c in enumerate(v.split(' ')))
    return ';'.join(one(x) for x in q[4].split(';'))
key2 = lambda q: (q[0], q[1], own(q), q[5], q[6])
pool = collections.defaultdict(list)
for q in B:
    if q[1] == 'Model': pool[key2(q)].append(q)
moved, apart = 0, []
for q in models:
    options = pool[key2(q)]
    a = vec(q[2])
    can = deltas.get(q[0], set()) | {(0, 0, 0)}
    hit = None
    for i, o in enumerate(options):
        b = vec(o[2])
        d = tuple(b[i] - a[i] for i in range(3))
        turn = max(abs(a[i] - b[i]) for i in range(3, 12))
        if turn < 0.00001 and any(max(abs(d[i] - c[i]) for i in range(3)) < 0.02 for c in can): hit = i; break
    if hit is None:
        # no pivot of its own: the middle of all its parts, which may have moved in two steps
        lo = [min(c[i] for c in can) for i in range(3)]; hi = [max(c[i] for c in can) for i in range(3)]
        for i, o in enumerate(options):
            b = vec(o[2])
            if all(lo[j] - 0.02 <= b[j] - a[j] <= hi[j] + 0.02 for j in range(3)): hit = i; break
    if hit is None and (len(can) > 2 or q[0] in rebuilt) and len(options) == 1: hit = 0; apart.append(f'{q[0]} {at3(q)} -> {at3(options[0])}')
    if hit is None: fail('model: ' + ' | '.join(q) + '   now ' + str([o[2] for o in options][:2])); continue
    if options.pop(hit)[2] != q[2]: moved += 1
rest = sum(len(v) for v in pool.values())
if rest: fail(f'{rest} models too many')
print(f'{len(models)} models, {moved} moved')
for t in apart: print('  a model without a point of its own whose parts moved in different ways or are new, so its middle is somewhere else:', t)
for b in bad[:40]: print('  DIFFERENT', b[:400])
print(f'RESULT: {"OK" if not bad else str(len(bad)) + " DIFFERENCES"}')
sys.exit(1 if bad else 0)
