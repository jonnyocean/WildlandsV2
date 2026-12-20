# Wildreach (first playable)

A cozy pixel-art creature-taming RPG, built in Godot 4.8.

## Play
- **Mac:** unzip `Wildreach-mac.zip`, then right-click `Wildreach.app` > Open (first time only, because the build isn't notarized yet).
- **From source:** install Godot 4.8, open this folder in Godot, press F5.

Controls: arrows or WASD to move, Enter/Space/Z to talk and confirm, Esc or M for the team menu and saving. Controllers work too.

## What's in this build
Hollowmere village, Route 1, 10 creatures, starter choice, turn-based battles with the Focus bar,
net catching with a timing ring, day and night (Glimmoths only at night), the Grove clan trial
(net 3 wild creatures) and the clan leader Rowan, autosave on every door plus manual save.

## Where things live
- `data/` creatures, moves, types, tiles and maps as JSON. Add content here, no code needed.
- `assets/` all art. Replace any PNG with one of the same size and name to swap in final art.
- `scripts/` game code. `battle_engine.gd` holds the battle rules and has no drawing code.
- `tools/make_art.py` regenerates the placeholder art (Python + Pillow).
- `tests/run_tests.gd` rule tests: `godot --headless --path . --script res://tests/run_tests.gd`
- `tests/playtest.tscn` scripted playthrough with screenshots (needs a display).
