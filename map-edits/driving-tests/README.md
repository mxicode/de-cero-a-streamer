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

`cloud/` runs the same physics on the REAL map, in a throwaway copy of the place (nothing is saved). A robot driver
takes every vehicle through streets, the oval, the drag strip and the ramps, with real shape casts for the wheels:

    python3 cloud/bundle.py cloud/drive_map.luau > /tmp/drive.luau
    ../pipeline/luau_run.sh 136078190015044 latest /tmp/drive.luau
