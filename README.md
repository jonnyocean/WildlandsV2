# Wildreach (vertical slice: Verdant Vale + Tidewater)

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

New in the vertical slice:
- Tidewater: Saltwind Coast (east of Route 1, opens with the Thornweave insignia), the village of
  Saltreach, and Gull Isle by ship. Seagrass on beaches hides creatures like tall grass does.
- 30 creatures, including Tidewater species and evolved forms.
- Branching evolution driven by level, loyalty, time of day, weather, items and battle wins. A loyal
  Mossling becomes Grovewarden by day; a battle-hardened one becomes Mossfang at night.
- Saltreach daycare: leave two creatures from the same egg group to find an egg, which hatches as you
  walk. Babies inherit Potential, a personality and a move. Rare color variants (1 in 256 wild,
  1 in 64 bred) are drawn with a hue shift.
- Coins from wins and leaders, the Saltreach market (nets, Tide Pearl) and a Bag in the menu.
- Tidecallers clan: leader Marin's trial needs a team with four different affinities.
- A hidden boulder on Gull Isle that an Earth creature can move, and a very rare night creature.

## Where things live
- `data/` creatures (with `evolutions` and `egg_group`), moves, items, types, tiles and maps as JSON.
  Add content here, no code needed. Clan leaders are defined in their map's NPC data.
- `assets/` all art. Replace any PNG with one of the same size and name to swap in final art.
- `scripts/` game code. `battle_engine.gd`, `taming.gd`, `evolution.gd` and `breeding.gd` hold the
  rules and have no drawing code. `village_services.gd` runs leaders, the market, daycare, ships and the bag.
- `tools/make_art.py` regenerates the placeholder art (Python + Pillow).
- `tests/run_tests.gd` rule tests: `godot --headless --path . --script res://tests/run_tests.gd`
- `tests/playtest.tscn` scripted playthrough with screenshots (needs a display).
