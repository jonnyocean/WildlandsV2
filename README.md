# Wildreach (first playable)

A cozy pixel-art creature-taming RPG, built in Godot 4.8.

## Play
- **Mac:** unzip `Wildreach-mac.zip`, then right-click `Wildreach.app` > Open (first time only, because the build isn't notarized yet).
- **From source:** install Godot 4.8, open this folder in Godot, press F5.

Controls: arrows or WASD to move, Enter/Space/Z to talk and confirm, Esc or M for the team menu and saving. Controllers work too.

## What's in this build
- Hollowmere (Verdant Vale), Route 1, a research center and the hidden Whispering Hollow.
- 12 creatures across the 10 affinities (Fire, Water, Earth, Wind, Lightning, Ice, Nature, Shadow,
  Light, Arcane), some with two. Each has Health, Attack, Defense, Speed, Intelligence, Loyalty and
  Potential (1-5 stars), plus a personality.
- Capture then tame: weaken, net (timing ring), then win its trust in a taming scene. Personality
  decides which approaches work; how it goes sets starting Loyalty.
- Creatures roam Route 1 in the open: packs, predators that chase prey, night-only and rain-only
  species. Walk into one from behind for the first move. Tall grass still hides surprises.
- Weather and time: rain boosts Water and weakens Fire, night boosts Shadow.
- Field journal (from the menu) and research rewards. A Nature creature can sniff out the hidden hollow.
- Turn-based battles with the Focus bar, Loyalty (low: may ignore orders; high: may hold on at 1 HP).
- Thornweave clan trial (tame 3 wild creatures) and leader Rowan. Autosave on every door plus manual save.

## Where things live
- `data/` creatures, moves, types, tiles and maps as JSON. Add content here, no code needed.
- `assets/` all art. Replace any PNG with one of the same size and name to swap in final art.
- `scripts/` game code. `battle_engine.gd` holds the battle rules and has no drawing code.
- `tools/make_art.py` regenerates the placeholder art (Python + Pillow).
- `tests/run_tests.gd` rule tests: `godot --headless --path . --script res://tests/run_tests.gd`
- `tests/playtest.tscn` scripted playthrough with screenshots (needs a display).
