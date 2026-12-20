extends Node
## Scripted playthrough with screenshots. Needs a display:
##   xvfb-run godot --path . res://tests/playtest.tscn -- <out_dir>

var out_dir := "/tmp/shots"
var main: Node
var shot_n := 0
var log_lines: Array = []


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func say(s: String) -> void:
	print("[playtest] ", s)
	log_lines.append(s)


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_tree().root.get_viewport().get_texture().get_image()
	shot_n += 1
	img.save_png("%s/%02d_%s.png" % [out_dir, shot_n, name])


func tap(action: String, hold: float = 0.05) -> void:
	Input.action_press(action)
	var ev := InputEventAction.new()
	ev.action = action
	ev.pressed = true
	Input.parse_input_event(ev)
	await wait(hold)
	Input.action_release(action)
	var ev2 := InputEventAction.new()
	ev2.action = action
	ev2.pressed = false
	Input.parse_input_event(ev2)
	await wait(0.05)


func walk(dir: String, steps: int) -> void:
	for i in steps:
		var ow: Overworld = main.overworld
		while ow.busy or ow.moving or get_tree().root.get_node("Dialogue").active:
			await wait(0.05)
			if battle():
				return
		Input.action_press("ui_" + dir)
		await wait(0.05)
		Input.action_release("ui_" + dir)
		await wait(0.2)
		if battle():
			return


func battle() -> Node:
	for c in main.get_children():
		if c is BattleScene:
			return c
	return null


func clear_dialogue(max_presses: int = 30) -> void:
	var dlg := get_tree().root.get_node("Dialogue")
	for i in max_presses:
		await wait(0.12)
		if not dlg.active:
			return
		if dlg._choices.visible:
			return
		await tap("ui_accept")


func pos() -> Vector2i:
	return main.overworld.pos


func _run() -> void:
	var gs := get_tree().root.get_node("GameState")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.SAVE_PATH))
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await wait(1.0)
	await shot("title")
	await tap("ui_accept")      # New game (only button without a save)
	await wait(0.5)
	await clear_dialogue()
	await shot("home")
	say("start at %s on %s" % [pos(), gs.map_id])
	await walk("down", 3)
	await wait(0.6)
	say("after door: %s on %s" % [pos(), gs.map_id])
	await shot("village")
	# try to leave without a starter: should be blocked
	await walk("down", 1)
	await walk("right", 3)
	say("near elder: %s" % pos())
	Input.action_press("ui_down"); await wait(0.03); Input.action_release("ui_down"); await wait(0.1)
	await tap("ui_accept")
	await clear_dialogue()
	await shot("starter_choice")
	await tap("ui_accept")      # Mossling (Nature, can sniff out the hidden hollow)
	await clear_dialogue()
	say("party: %s" % [gs.party.map(func(c): return c.species)])
	await walk("right", 5)
	await walk("up", 5)
	await walk("right", 1)
	await walk("up", 2)
	await wait(0.8)
	say("route? %s at %s" % [gs.map_id, pos()])
	await shot("route1")
	await walk("left", 11)
	say("at %s" % pos())
	var battles := 0
	var guard := 0
	while battles < 8 and guard < 400 and gs.caught_count < 3:
		guard += 1
		if gs.map_id != "route1":
			say("lost a battle, back to route for the test")
			main.overworld.load_map("route1", Vector2i(8, 21), "up")
		if battles == 2 and gs.weather != "rain":
			gs.weather = "rain"
			main.overworld._update_hud()
			main.overworld._clear_roamers()
			for i in 6:
				main.overworld._spawn_roamer(true)
			await wait(0.5)
			await shot("rain")
		await walk("up" if guard % 2 == 0 else "down", 1)
		var b := battle()
		if b:
			battles += 1
			await wait(0.4)
			await _fight(b, battles)
			await clear_dialogue()
	say("battles: %d  netted: %d  party: %s" % [battles, gs.caught_count,
		gs.party.map(func(c): return "%s L%d %d/%d" % [c.species, c.level, c.hp, c.max_hp()])])
	await shot("after_route")
	# open menu
	await tap("menu")
	await wait(0.3)
	await shot("menu")
	await tap("ui_right")
	await tap("ui_accept")       # save
	await wait(0.2)
	await tap("menu")
	say("save exists: %s" % gs.has_save())
	# hidden hollow: needs a Nature creature in the party
	main.overworld.load_map("route1", Vector2i(1, 14), "left")
	await wait(0.4)
	await tap("ui_accept")
	await clear_dialogue()
	say("hollow open: %s" % gs.flag("hollow_open"))
	await walk("left", 1)
	await wait(0.8)
	say("now on %s" % gs.map_id)
	await shot("hollow")
	await tap("menu")
	await wait(0.2)
	await tap("ui_accept")       # Field journal
	await wait(0.3)
	await shot("journal")
	await tap("ui_accept")       # close
	await wait(0.2)
	# research center
	main.overworld.load_map("research_center", Vector2i(4, 3), "up")
	await wait(0.4)
	await tap("ui_accept")
	await clear_dialogue()
	await shot("research")
	# leader: jump ahead to the clan hall with a trained team
	await wait(0.3)
	for c in gs.party:
		c.gain_xp(Creature.xp_for_level(11) - c.xp)
		c.heal_full()
	gs.caught_count = max(gs.caught_count, 3)
	main.overworld.load_map("clan_hall", Vector2i(6, 3), "up")
	await wait(0.4)
	await tap("ui_accept")
	await clear_dialogue()
	var b2 := battle()
	say("leader battle started: %s" % (b2 != null))
	if b2:
		await _fight(b2, 99)
		await wait(0.5)
		await shot("after_leader")
		await clear_dialogue()
	say("beat rowan: %s" % gs.flag("beat_rowan"))
	await shot("end")
	FileAccess.open(out_dir + "/log.txt", FileAccess.WRITE).store_string("\n".join(log_lines))
	get_tree().quit()


func _fight(b: BattleScene, n: int) -> void:
	await wait(2.6)
	await shot("battle_%d" % n)
	var turns := 0
	var taming_turn := 0
	while is_instance_valid(b) and battle() and turns < 30:
		turns += 1
		var e: Creature = b.engine.current(1)
		var want_net: bool = b.wild and float(e.hp) / e.max_hp() < 0.6 and get_tree().root.get_node("GameState").nets > 0
		# wait for menu
		var t := 0.0
		while battle() and b.menu_box.get_child_count() == 0 and t < 8.0:
			await wait(0.1)
			t += 0.1
		if not battle():
			break
		if b._forced_switch:
			await tap("ui_accept")
			continue
		if b.text.text.begins_with("How will you approach"):
			taming_turn += 1
			if taming_turn == 1:
				await shot("taming")
			var nav: Array = [[], ["ui_down"], ["ui_down", "ui_down"], ["ui_right"], []][taming_turn % 5]
			for k in nav:
				await tap(k)
			await tap("ui_accept")
			await wait(0.3)
			while battle() and b.menu_box.get_child_count() == 0:
				await tap("ui_accept")
				await wait(0.15)
			continue
		if want_net:
			await tap("ui_right")
			await tap("ui_accept")
			await wait(0.4)
			if n == 1:
				await shot("net_ring")
			# wait for the ring to be small: radius shrinks over 1.1s
			while is_instance_valid(b.ring) and b.ring.radius > 12.0:
				await get_tree().process_frame
			await tap("ui_accept")
		else:
			await tap("ui_accept")      # Fight
			await wait(0.15)
			var mv: Array = b.engine.current(0).moves
			if mv.size() > 1 and b.engine.can_use(0, mv[1]):
				await tap("ui_right")
			await tap("ui_accept")
		await wait(0.3)
		while battle() and b.menu_box.get_child_count() == 0 and not b._forced_switch:
			await tap("ui_accept")
			await wait(0.15)
	say("battle %d done after %d turns" % [n, turns])
