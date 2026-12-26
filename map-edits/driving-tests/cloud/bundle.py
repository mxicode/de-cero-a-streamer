#!/usr/bin/env python3
"""Join a test script and the modules it needs into one file that Luau Execution can run.
In the script write:   local Physics = --[[module]] "src/shared/Vehicle/Physics.luau"
Usage: bundle.py main.luau > out.luau"""
import os, re, sys
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", "..", ".."))
main = open(sys.argv[1]).read()
mods = {}
def load(path):
    if path in mods: return mods[path][0]
    name = "__mod_" + re.sub(r"\W", "_", path)
    src = open(os.path.join(ROOT, path)).read()
    src = re.sub(r"^--!.*$", "", src, flags=re.M)
    here = os.path.dirname(path)
    def req(m):
        target = os.path.normpath(os.path.join(here, m.group(1) + ".luau"))
        return load(target)
    mods[path] = (name, None)
    src = re.sub(r'require\(script\.Parent\.(\w+)\)', req, src)
    src = re.sub(r'require\(script\.Parent:WaitForChild\("(\w+)"\)\)', req, src)
    del mods[path]
    mods[path] = (name, src)
    return name
main = re.sub(r'--\[\[module\]\] "([^"]+)"', lambda m: load(m.group(1)), main)
out = ["--!native", "--!optimize 2"]
for path, (name, src) in mods.items():
    out.append(f"local {name} = (function()\n{src}\nend)()")
out.append(main)
sys.stdout.write("\n".join(out))
