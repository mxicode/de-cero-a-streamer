# Driving tests

A small simulator for the car physics (`src/shared/Vehicle/Physics.luau` and `Specs.luau`). It runs with Lune, no
Roblox needed, and uses the real physics module, so a change can be checked in seconds.

    lune run quick.luau                 # every vehicle: launch, top speed, brakes, cornering
    lune run quick.luau Toro            # one vehicle
    lune run handling.luau all          # steering response, slalom, handbrake turn, donut, drift, curbs, jumps,
                                        # hills, and the same drive at different frame rates
    lune run handling.luau Toro drift   # one vehicle, one test
    lune run trace.luau Toro 6 5        # launch, step by step

`layouts.luau` holds each vehicle's wheel positions, measured from the models in the place.
