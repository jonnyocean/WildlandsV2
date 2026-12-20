# First Playable Implementation Plan

> For agentic workers: execute task-by-task (superpowers:executing-plans). Steps use checkbox syntax.

**Goal:** A playable Godot 4.8 build: pick a starter in Hollowmere, explore the village and Route 1, battle and net wild creatures, beat the Grove clan leader, save and load.

**Architecture:** Data-driven. Creatures, moves, types and maps live in `data/*.json`; art lives in `assets/` and is referenced only by path from data, so a hired artist can replace PNGs without code changes. Battle rules are a pure `BattleEngine` (RefCounted) tested headless; scenes only draw and take input.

**Tech Stack:** Godot 4.8, GDScript, Python + Pillow for placeholder art generation.

**Spec:** Wildreach game design doc (https://claude.ai/artifact/1pKQt6xW2aF8zJSvUcziLg)

## Global Constraints
- 16x16 tiles, base resolution 480x270, integer scaling, nearest filtering.
- All names, sprites and music original.
- Eight types; this build uses Grove, Tide, Ember, Stone, Gale, Venom, Spirit (+ Neutral moves).
- Type wheel: Grove>Tide, Tide>Ember, Ember>Frost+Grove, Frost>Gale, Gale>Grove+Venom, Venom>Grove, Stone>Ember+Gale, Spirit>Spirit. 2x super, 0.5x when the defender's type beats the move's type.
- Focus bar per side, 0-5; basic moves +1, strong moves cost 2-3.
- Catching: hand net with a shrinking timing ring.
- Keyboard and controller input in this build; touch comes later.

## Review Focus
- Party all fainted in the wild: player returns to the healer with a full-heal, no softlock.
- Throwing a net at a trainer/leader creature: not offered.
- Party full (6): caught creature goes to the ranch box, not lost.
- Loading with no save file: title shows only New Game.
- Fleeing from the leader battle: not offered.

## Tasks
1. Project skeleton: project.godot, autoloads (GameData, GameState, Dialogue), input map. Test: data loads, 10 creatures, every move id referenced exists.
2. BattleEngine: stats, damage, type chart, Focus, XP/levels, AI choice, catch chance. Tests: type multipliers, focus spend/gain, level-up, catch chance rises as HP falls.
3. Placeholder art generator `tools/make_art.py` -> tiles, player, NPCs, 10 creatures, UI.
4. Overworld: map loader from JSON, grid movement, collisions, warps, NPC talk, tall grass encounters, day/night tint.
5. Battle scene: UI, menus, Focus bar, net timing ring, switching, XP, faint handling.
6. Story flow: starter pick, healer, trial gate (3 creatures caught), Grove leader, sigil, save/load from pause menu and title.
7. Exports: web (no threads) and macOS builds into the project files folder.
