# Edit 018: Carril Los Mochis, the long horse track (being built)

Eze, 2026-12-31: "Starting from version 196, make the horse track longer so it can host horse races like the arrancones. Use the
side land for the longer track. Make it as close to a professional horse track as possible, but with a Mexican, callejera,
clandestine mix."

## The plan
- The old track inside the compound had 168 studs between gate and line. The new one lies on the empty land south of it:
  **200 varas (603 studs)**, 6 stalls, straight on from east (gate, x 817) to west (line, x 214), z 640..692. All measures are in
  `src/shared/Carril.luau`; the builder, the server and the phones read them there.
- The line, the judges, the stands and the winner's circle are where one comes in from the street (gate of the compound, x 190,
  through it and under the new arch at z 586). The gate of the track is at the far end; the way back is the road behind the trucks.
- Professional: white rails that lean away from the horses, raked dirt, poles every 50 varas, padded starting gate with doors, bell
  and lights, judges' tower with photo finish, saddle cloths in the colors of the stalls, paddock, scales, vet, winner's circle.
- Callejera, clandestina: lamina and painted walls, pickups backed up to the rail, banda, papel picado, fire in drums, light towers
  with a generator, a brecha as a second way in, rock and cactus around it so nobody sees it from outside.
- No bets, no odds, no alcohol (rules of the repo), nothing of real crime.

## The race
One rides into a stall (or taps CORRER at the arch). Doors close, it gets quiet, the bell rings, the doors open. Whoever presses the
gas before that loses 0.45 s (the horse stands up). First nose over the line wins. Alone one runs against a horse of the house: seven
rivals, each faster than the one before; the first win over each pays once, again only a little (with the limit per day of the games).
The horse has the motorcycle's upgrades: what one buys for it decides how far one gets (`driving-tests/carril.luau`).
Every phone measures its own time from its own doors to its own nose at the line, the server checks it. A rival is a pure function
of time (`Carril.plan`), so what one sees is what counts.
