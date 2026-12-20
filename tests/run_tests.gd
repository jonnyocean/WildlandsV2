extends SceneTree
## Headless tests: godot --headless --path . --script res://tests/run_tests.gd

var failures := 0
var passes := 0
var gd: Node


func check(cond: bool, label: String) -> void:
	if cond:
		passes += 1
	else:
		failures += 1
		print("FAIL: ", label)


func _init() -> void:
	gd = load("res://scripts/game_data.gd").new()
	test_data()
	test_types()
	test_taming()
	test_loyalty_and_potential()
	test_creature()
	test_focus_and_damage()
	test_catch()
	test_battle_flow()
	test_save_roundtrip()
	test_party_overflow()
	test_evolution()
	test_breeding()
	test_items_and_coins()
	print("%d passed, %d failed" % [passes, failures])
	gd.free()
	quit(1 if failures > 0 else 0)


func test_data() -> void:
	check(gd.creatures.size() == 30, "30 creatures")
	check(gd.types.size() == 11, "10 affinities plus Neutral")
	for id in gd.creatures:
		var c: Dictionary = gd.creatures[id]
		check(c.types.size() >= 1 and c.types.size() <= 2, "%s has one or two affinities" % id)
		for t in c.types:
			check(gd.types.has(t), "%s affinity %s is known" % [id, t])
		check(c.stats.has("int"), "%s has Intelligence" % id)
		for lvl in c.learnset:
			check(gd.moves.has(c.learnset[lvl]), "%s move %s exists" % [id, c.learnset[lvl]])
		check(FileAccess.file_exists("res://assets/creatures/%s_battle.png" % id), "%s battle art" % id)
		check(c.has("egg_group"), "%s has an egg group" % id)
		for e in c.get("evolutions", []):
			check(gd.creatures.has(e.into), "%s evolves into a known species %s" % [id, e.into])
	for m in gd.maps:
		var tiles: Array = gd.maps[m].tiles
		for row in tiles:
			check(row.length() == tiles[0].length(), "%s rows equal width" % m)
		for w in gd.maps[m].get("warps", []):
			check(gd.maps.has(w.to), "%s warp target %s exists" % [m, w.to])
			var dest: Array = gd.maps[w.to].tiles
			check(w.ty < dest.size() and w.tx < dest[0].length(), "%s warp lands inside %s" % [m, w.to])
		for section in ["encounters", "roamers"]:
			for when in ["day", "night", "rain"]:
				for e in gd.maps[m].get(section, {}).get(when, []):
					check(gd.creatures.has(e.species), "%s %s species %s" % [m, section, e.species])


func test_types() -> void:
	check(gd.type_multiplier("Nature", ["Water"]) == 2.0, "Nature beats Water")
	check(gd.type_multiplier("Water", ["Nature"]) == 0.5, "Water resisted by Nature")
	check(gd.type_multiplier("Fire", ["Nature"]) == 2.0, "Fire beats Nature")
	check(gd.type_multiplier("Light", ["Shadow"]) == 2.0, "Light beats Shadow")
	check(gd.type_multiplier("Neutral", ["Earth"]) == 1.0, "Neutral is neutral")
	check(gd.type_multiplier("Fire", ["Nature", "Ice"]) == 4.0, "dual weakness stacks")
	check(gd.type_multiplier("Water", ["Nature", "Earth"]) == 1.0, "dual cancels out")
	check(gd.condition_boost("Water", ["rain"]) > 1.0, "rain boosts Water")
	check(gd.condition_boost("Fire", ["rain"]) < 1.0, "rain weakens Fire")
	check(gd.condition_boost("Shadow", ["night"]) > 1.0, "night boosts Shadow")


func test_taming() -> void:
	var timid := Creature.create(gd, "brookit", 4)
	timid.personality = "timid"
	var t := Taming.new(gd, timid, 1.0, 11)
	t.act("wait")
	t.act("soothe")
	t.act("food")
	var guard := 0
	while t.result == "" and guard < 5:
		t.act("food")
		guard += 1
	check(t.result == "tamed", "patience tames a timid creature")
	check(t.starting_loyalty() >= 10 and t.starting_loyalty() <= 70, "starting loyalty in range")
	var timid2 := Creature.create(gd, "brookit", 4)
	timid2.personality = "timid"
	var t2 := Taming.new(gd, timid2, 1.0, 12)
	for i in 5:
		t2.act("strength")
	check(t2.result == "escaped", "scaring a timid creature makes it flee")
	var aggro := Creature.create(gd, "thornback", 4)
	aggro.personality = "aggressive"
	var t3 := Taming.new(gd, aggro, 1.2, 13)
	t3.act("strength")
	t3.act("food")
	t3.act("strength")
	t3.act("food")
	t3.act("soothe")
	check(t3.trust > 60, "a strong stance earns an aggressive creature's respect")
	check(not t3.personality_known() == false, "personality revealed after two tries")


func test_loyalty_and_potential() -> void:
	var a := Creature.create(gd, "mossling", 20)
	var b := Creature.create(gd, "mossling", 20)
	a.personality = "lazy"
	b.personality = "lazy"
	a.potential = 1
	b.potential = 5
	check(b.atk() > a.atk(), "higher Potential, stronger growth")
	var c := Creature.create(gd, "mossling", 5)
	c.personality = "loyal"
	c.loyalty = 50
	c.add_loyalty(10)
	check(c.loyalty == 65, "loyal personality gains loyalty faster")
	c.add_loyalty(100)
	check(c.loyalty == 100, "loyalty caps at 100")
	var old := Creature.from_dict(gd, {"species": "glimmoth", "level": 5, "xp": 100, "hp": 10, "bond": 4, "moves": ["glimmer", "soul_flare"]})
	check(old.loyalty == 40 and old.moves == ["glimmer"], "first-playable saves load")


func test_creature() -> void:
	var c := Creature.create(gd, "mossling", 5)
	check(c.hp == c.max_hp() and c.max_hp() > 15, "fresh creature full hp")
	check(c.moves == ["bump", "leaf_flick"], "mossling L5 moves")
	check(c.potential >= 1 and c.potential <= 5, "potential 1 to 5")
	check(Creature.PERSONALITIES.has(c.personality), "has a personality")
	var msgs := c.gain_xp(Creature.xp_for_level(7) - c.xp)
	check(c.level == 7, "levels up to 7")
	check(c.moves.has("bramble_lash"), "learns Bramble Lash at 7")
	check(msgs.size() >= 3, "level up messages")


func test_focus_and_damage() -> void:
	var p := Creature.create(gd, "cindertail", 8)
	var e := Creature.create(gd, "mossling", 8)
	p.loyalty = 90
	var eng := BattleEngine.new(gd, [p], [e], false, 42)
	check(eng.focus[0] == 1, "start focus 1")
	check(not eng.can_use(0, "flare_tail"), "cannot afford cost 2 at focus 1")
	var strong := eng.calc_damage(p, e, "flare_tail", 1.0)
	var weak := eng.calc_damage(e, p, "leaf_flick", 1.0)
	check(strong > weak * 2, "super effective STAB beats resisted move")
	eng.player_action({"type": "move", "move": "spark_nip"})
	check(eng.focus[0] == 2, "basic move builds focus")
	eng.player_action({"type": "move", "move": "flare_tail"})
	check(eng.focus[0] <= 1, "strong move spends focus")
	var eng_b := BattleEngine.new(gd, [Creature.create(gd, "mossling", 5)], [Creature.create(gd, "oakhorn", 5)], false, 5)
	var ev := eng_b.player_action({"type": "run"})
	check(ev[0].s.begins_with("You can't run"), "no running from clan battle")
	var ev2 := eng_b.player_action({"type": "net", "quality": 1.5})
	check(ev2[0].s.contains("can't net"), "no netting trainer creatures")


func test_catch() -> void:
	var w := Creature.create(gd, "pebblot", 4)
	var eng := BattleEngine.new(gd, [Creature.create(gd, "mossling", 5)], [w], true, 1)
	var full := eng.catch_chance(w, 1.0)
	w.hp = 1
	var low := eng.catch_chance(w, 1.0)
	check(low > full, "catch chance rises as hp falls")
	check(eng.catch_chance(w, 1.5) > eng.catch_chance(w, 0.5), "better throw, better odds")
	check(eng.catch_chance(w, 1.5) <= 0.95, "never a sure thing")


func test_battle_flow() -> void:
	var p := Creature.create(gd, "cindertail", 15)
	p.loyalty = 90
	var e := Creature.create(gd, "mossling", 2)
	var eng := BattleEngine.new(gd, [p], [e], true, 7)
	var result := ""
	for i in 20:
		for ev in eng.player_action({"type": "move", "move": "spark_nip"}):
			if ev.t == "end":
				result = ev.result
		if eng.over:
			break
	check(result == "win", "strong creature wins")
	check(p.xp > Creature.xp_for_level(15), "winner gained xp")
	# losing
	var weak := Creature.create(gd, "mossling", 2)
	weak.loyalty = 10
	var boss := Creature.create(gd, "oakhorn", 20)
	var eng2 := BattleEngine.new(gd, [weak], [boss], false, 3)
	var r2 := ""
	for i in 20:
		for ev in eng2.player_action({"type": "move", "move": "bump"}):
			if ev.t == "end":
				r2 = ev.result
		if eng2.over:
			break
	check(r2 == "lose", "weak creature loses")
	# need switch when one of two faints
	var a := Creature.create(gd, "mossling", 2)
	var b := Creature.create(gd, "puddlefin", 2)
	var eng3 := BattleEngine.new(gd, [a, b], [Creature.create(gd, "oakhorn", 20)], false, 3)
	var asked := false
	for i in 10:
		for ev in eng3.player_action({"type": "move", "move": "bump"}):
			if ev.t == "need_switch":
				asked = true
		if asked or eng3.over:
			break
	check(asked, "asks for a switch when active faints")
	eng3.force_switch(1)
	check(eng3.current(0) == b, "switch puts in the second creature")


func test_save_roundtrip() -> void:
	var gs: Node = load("res://scripts/game_state.gd").new()
	gs.add_creature(Creature.create(gd, "glimmoth", 4))
	gs.set_flag("has_starter")
	gs.pos = Vector2i(9, 3)
	var d: Dictionary = JSON.parse_string(JSON.stringify(gs.to_dict()))
	var gs2: Node = load("res://scripts/game_state.gd").new()
	gs2.from_dict(d, gd)
	check(gs2.party.size() == 1 and gs2.party[0].species == "glimmoth", "party survives save")
	check(gs2.flag("has_starter"), "flags survive save")
	check(gs2.pos == Vector2i(9, 3), "position survives save")
	gs.coins = 123
	gs.add_item("tide_pearl")
	gs.party[0].wins = 7
	gs.party[0].variant = true
	gs.daycare = [Creature.create(gd, "saltpup", 9)]
	gs.eggs = [{"species": "shellby", "potential": 4, "personality": "playful", "move": "", "variant": false, "steps": 12}]
	var gs3: Node = load("res://scripts/game_state.gd").new()
	gs3.from_dict(JSON.parse_string(JSON.stringify(gs.to_dict())), gd)
	check(gs3.coins == 123, "coins survive save")
	check(gs3.item_count("tide_pearl") == 1, "items survive save")
	check(gs3.party[0].wins == 7 and gs3.party[0].variant, "wins and variant survive save")
	check(gs3.daycare.size() == 1 and gs3.daycare[0].species == "saltpup", "daycare survives save")
	check(gs3.eggs.size() == 1 and int(gs3.eggs[0].steps) == 12, "eggs survive save")
	gs3.free()
	gs.free()
	gs2.free()


func test_party_overflow() -> void:
	var gs: Node = load("res://scripts/game_state.gd").new()
	for i in 6:
		gs.add_creature(Creature.create(gd, "pebblot", 3))
	check(gs.add_creature(Creature.create(gd, "brookit", 3)) == "box", "7th creature goes to the ranch")
	check(gs.box.size() == 1 and gs.party.size() == 6, "nothing lost")
	gs.free()


func test_evolution() -> void:
	var day := {"night": false, "weather": "clear", "item": ""}
	var night := {"night": true, "weather": "clear", "item": ""}
	var m := Creature.create(gd, "mossling", 11)
	m.loyalty = 80
	check(Evolution.ready_into(m, day) == "", "no evolution below the level")
	m.level = 12
	check(Evolution.ready_into(m, day) == "grovewarden", "loyal Mossling by day becomes Grovewarden")
	check(Evolution.ready_into(m, night) == "", "night Mossling needs wins first")
	m.wins = 10
	check(Evolution.ready_into(m, night) == "mossfang", "battle-tested Mossling at night becomes Mossfang")
	m.loyalty = 30
	check(Evolution.ready_into(m, day) == "", "a Mossling that isn't loyal doesn't become Grovewarden")
	var b := Creature.create(gd, "brookit", 30)
	check(Evolution.ready_into(b, day) == "", "Brookit never evolves without its item")
	check(Evolution.ready_into(b, {"item": "tide_pearl"}) == "rivercat", "Tide Pearl evolves Brookit")
	check(Evolution.ready_into(m, {"item": "tide_pearl"}) == "", "Tide Pearl does nothing for Mossling")
	var s := Creature.create(gd, "sparkit", 15)
	check(Evolution.ready_into(s, day) == "", "Sparkit needs rain")
	check(Evolution.ready_into(s, {"weather": "rain"}) == "voltail", "Sparkit evolves in the rain")
	var p := Creature.create(gd, "puddlefin", 14)
	p.hp -= 5
	var lines := Evolution.evolve(p, "tidefin")
	check(p.species == "tidefin" and lines.size() >= 1, "evolve changes species")
	check(p.hp == p.max_hp() - 5, "evolving keeps damage taken")
	check(p.moves.has("tidal_crash"), "evolving learns the new form's move at this level")
	check(Evolution.base_of(gd, "barnaclaw") == "shellby", "base form of Barnaclaw")
	check(Evolution.base_of(gd, "mossfang") == "mossling", "base form of Mossfang")
	check(Evolution.base_of(gd, "gullwisp") == "gullwisp", "a species with no line is its own base")
	check(Evolution.hints(gd, "mossling").size() == 2, "Mossling has two branches")
	# battle wins count toward evolutions
	var hero := Creature.create(gd, "mossling", 20)
	var eng := BattleEngine.new(gd, [hero], [Creature.create(gd, "pebblot", 2)], true, 3)
	var res := ""
	for i in 20:
		for ev in eng.player_action({"type": "move", "move": hero.moves[0]}):
			if ev.t == "end":
				res = ev.result
		if eng.over:
			break
	check(res == "win" and hero.wins == 1, "a knockout adds a win")


func test_breeding() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var a := Creature.create(gd, "seahound", 20, rng)
	var b := Creature.create(gd, "saltpup", 10, rng)
	a.potential = 5
	b.potential = 2
	check(Breeding.incompatible_reason(a, b) == "", "same egg group can breed")
	check(Breeding.incompatible_reason(a, Creature.create(gd, "shellby", 5)) != "", "different groups can't breed")
	check(Breeding.incompatible_reason(a, Creature.create(gd, "tidewyrm", 5)) != "", "rare creatures don't breed")
	var egg := Breeding.make_egg(gd, a, b, rng)
	check(egg.species == "saltpup", "egg is the first form of the line")
	check(int(egg.potential) == 5, "egg inherits the higher Potential")
	var variants := 0
	for i in 2000:
		if Breeding.make_egg(gd, a, b, rng).variant:
			variants += 1
	check(variants > 10 and variants < 70, "bred variants are about 1 in 64 (%d of 2000)" % variants)
	var baby := Breeding.hatch(gd, egg, rng)
	check(baby.level == 1 and baby.species == "saltpup" and baby.loyalty == 50, "hatchling")
	check(baby.hp == baby.max_hp(), "hatchling is healthy")
	var gs: Node = load("res://scripts/game_state.gd").new()
	gs.daycare = [a, b]
	for i in Breeding.DAYCARE_STEPS:
		gs.tick_breeding(gd, rng)
	check(gs.egg_waiting, "daycare finds an egg after enough steps")
	egg.steps = 2
	gs.eggs = [egg]
	check(gs.tick_breeding(gd, rng).is_empty(), "egg not ready yet")
	var hatched: Array = gs.tick_breeding(gd, rng)
	check(hatched.size() == 1 and gs.eggs.is_empty(), "egg hatches when its steps run out")
	gs.free()


func test_items_and_coins() -> void:
	var gs: Node = load("res://scripts/game_state.gd").new()
	gs.add_item("tide_pearl", 2)
	gs.add_item("tide_pearl", -1)
	check(gs.item_count("tide_pearl") == 1, "item counts add up")
	gs.add_item("tide_pearl", -1)
	check(not gs.items.has("tide_pearl"), "used-up items disappear")
	gs.free()
