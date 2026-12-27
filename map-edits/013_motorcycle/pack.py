"""Joins the shape tools, the drawing of the motorcycle and the export into one script for Roblox's cloud.
    python3 pack.py > build.luau         then:  ../pipeline/luau_file.py build.luau motorcycle.rbxm
    python3 pack.py "tank,shrouds"       only those pieces (while drawing)"""
import os, sys
here = os.path.dirname(os.path.abspath(__file__))
read = lambda n: open(os.path.join(here, n), encoding="utf-8").read()
only = [x.strip() for x in sys.argv[1].split(",")] if len(sys.argv) > 1 else []
print("local S = (function()\n" + read("shapes.luau") + "\nend)()")
print("local build = (function()\n" + read("moto.luau") + "\nend)()")
print("local only = " + ("{ " + ", ".join('["%s"] = true' % o for o in only) + " }" if only else "nil"))
print(read("export.luau"))
