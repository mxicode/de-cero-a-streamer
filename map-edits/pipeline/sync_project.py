"""Add exported active scripts to default.project.json, one explicit node per script.
Usage: python3 -I sync_project.py <repoRoot> <manifest.json>
Each script node: {"$path": <file>, "$ignoreUnknownInstances": true}. Each container on the way:
{"$className": <exact class from the place>} (no $path, so Rojo ignores unknown children there).
Never uses folder $path for exported scripts: a folder $path makes Rojo delete anything not in the repo.
"""
import json, sys, os
root, manifest = sys.argv[1], sys.argv[2]
proj_path = os.path.join(root, 'default.project.json')
proj = json.load(open(proj_path))
m = json.load(open(manifest))
for s in m['active']:
    node = proj['tree']
    for seg in s['segments'][:-1]:
        name, cls = seg['name'], seg['class']
        if name.startswith('$'): sys.exit(f'name starts with $: {s["path"]}')
        child = node.get(name)
        if child is None:
            child = node[name] = {'$className': cls}
        elif child.get('$className', cls) != cls:
            sys.exit(f'class mismatch at {name}: project {child.get("$className")} vs place {cls}')
        if '$path' in child:
            sys.exit(f'{s["path"]} would go inside a $path folder node ({name}); not allowed')
        node = child
    leaf = s['segments'][-1]['name']
    if leaf in node: sys.exit(f'project already has a node {leaf} under {s["path"]}')
    node[leaf] = {'$path': s['file'], '$ignoreUnknownInstances': True}
with open(proj_path, 'w') as f:
    json.dump(proj, f, indent=2, ensure_ascii=False); f.write('\n')
print('mapped', len(m['active']), 'scripts into default.project.json')
