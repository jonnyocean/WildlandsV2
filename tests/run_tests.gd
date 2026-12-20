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
	print("%d passed, %d failed" % [passes, failures])
	gd.free()
	quit(1 if failures > 0 else 0)


func test_data() -> void:
	check(gd.creatures.size() == 12, "12 creatures")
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
	gs.free()
	gs2.free()


func test_party_overflow() -> void:
	var gs: Node = load("res://scripts/game_state.gd").new()
	for i in 6:
		gs.add_creature(Creature.create(gd, "pebblot", 3))
	check(gs.add_creature(Creature.create(gd, "brookit", 3)) == "box", "7th creature goes to the ranch")
	check(gs.box.size() == 1 and gs.party.size() == 6, "nothing lost")
	gs.free()
