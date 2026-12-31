# The horse (edit 017)

Eze, 2026-12-31: "I'd like to add a horse as a transport. The horse needs to be as fast and strong as the motorcycle".

Being built. What is here so far: the horse as a model, sculpted and painted for this game, in two looks (Texas and Sinaloa).

## How the model is made
Roblox gives no permission to upload meshes with our key, and meshes with bones are not possible that way. But a solid that the engine
made itself (a union) lives inside the place file, with any triangles, normals and colors. So:

1. `clay.py` = tools to sculpt with (rounded shapes that melt into each other), `horse.py` = the body and its joints, `hair.py` = mane,
   forelock and tail out of strands, `tack.py` = saddle, blanket, girth, stirrups, bridle, `dress.py` = the paint of each look.
2. `solidmesh.py`, `rbxm.py` write the pieces as a Roblox model file; `pack.py` + `assemble.luau` send them through Roblox's engine in the
   cloud (that proves it takes every shape), add the parts the driving needs and one joint per bone (`Huesos`).
3. `readback.py` reads the finished file and compares every piece with what was drawn; `act.py` draws it moving, posed by the game's own
   code (`src/shared/Vehicle/Horse.luau`).

`./build.sh` does all of it (`PY` = a python with numpy, scipy, scikit-image, fast-simplification, lz4, zstandard; `THREE` = three.js for
the drawings). The model files stay out of the repo. A piece Roblox does not take comes back as a plain box: `check_solid.py` finds out why.
