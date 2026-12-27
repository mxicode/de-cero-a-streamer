# The motorcycle

The player's first vehicle: a tall enduro bike drawn from nothing (no brand, nothing taken from another game). It lives in
the place as `ServerStorage.Vehicles.Motoneta`; `vehicleServer` copies it for each player, paints it in their color and adds
the plate and their racing number. If the model is ever missing the server builds the simple motorcycle it had before.

| File | What it is |
|---|---|
| `shapes.luau` | shape tools: join, carve, tubes, rings, panels (Roblox's `GeometryService`, so it only runs in Roblox) |
| `moto.luau` | the drawing, piece by piece: wheels, engine, frame, tank, plastics, lights... |
| `export.luau` | the invisible parts the driving needs and the numbers other scripts read, then the model as a file |
| `pack.py` | puts the three together into one script for the cloud |
| `../013_motorcycle.luau` | puts the model file into the place file |

## Changing it

    python3 map-edits/013_motorcycle/pack.py > build.luau
    python3 map-edits/pipeline/luau_file.py build.luau motorcycle.rbxm       # Roblox builds it in a throwaway copy
    lune run map-edits/013_motorcycle.luau <in.rbxl> <out.rbxl> motorcycle.rbxm

then the usual pipeline (`filecheck.py`, Saved, `compare.sh`, Published). Joined shapes only come out right in the cloud, and
Lune keeps them byte by byte. `pack.py "tank,shrouds"` builds only those pieces, handy while drawing. The build prints the
triangles of each piece: keep the total under about 20,000 (now 18,366 in 74 parts); thin round tubes cost the most.

To see it with plate, number and garage upgrades on: `../driving-tests/cloud/garage.luau`.

## What must stay

- **Where the driving is.** Ground at y = -1.35, axles at (0, -0.15, -2.1) and (0, -0.15, 2.1), wheels 2.4 across: `Chassis`,
  `Collider`, `Tire`, `Soporte`, `CuerpoColision` and `Seat` are the same, in the same places, as the simple motorcycle had. The
  bike drives exactly like it because of that. `CuerpoColision` has the attribute `Exacta`: the server leaves its size alone.
- **Names.** The garage paints `Paint*`, `FrontShield`, `FrontFender` and `RearFender`, and changes `Rim`. `Headlight` and
  `TailLight` are the lamps, `Handlebar` tells the garage that this is a motorcycle.
- **`Join`** on a part says what it moves with (`Rig`): `wheel`, `hub` (steers and moves with the wheel), `fork` (steers), `swing`
  (the rear arm), `arm` (the rear shock, from `A` to `B`). Without it the part belongs to the frame.

## The numbers on the model (attributes, in chassis space: +X right, +Y up, -Z forward)

| Attribute | Who reads it |
|---|---|
| `Rake`, `Trail`, `SwingPivot` | `Rig`: the angle the fork leans back and turns around, and where the rear arm hinges |
| `RiderHip`, `RiderHand`, `RiderGrip`, `RiderFoot` | `Rider`: seat, middle of the right grip and its direction, right peg (the left side mirrors them) |
| `PlateAt`, `NumberAt` | `vehicleServer`: license plate and racing number |
| `PipeAt`, `GlowAt`, `StrobeRear`, `StrobeFront` | the garage: end of the exhaust (looking back), neon, strobe lights |
