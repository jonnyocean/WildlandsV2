class_name Overworld
extends Node2D
## Tile-based exploring: maps from data/maps/*.json, grid movement, NPCs,
## signs, warps, tall-grass encounters, day and night.

const TILE := 16
const STEP_TIME := 0.16
const SECONDS_PER_GAME_MINUTE := 0.75

var main: Node
var map: Dictionary = {}
var map_size := Vector2i.ZERO
var tile_names: Array = []      # [y][x] tile name
var npcs: Dictionary = {}       # Vector2i -> {"def": Dictionary, "sprite": Sprite2D}

var layer: TileMapLayer
var player: Sprite2D
var camera: Camera2D
var tint: CanvasModulate
var hud: CanvasLayer
var hud_label: Label
var toast: Label
var menu: Control

var pos := Vector2i.ZERO
var facing := "down"
var moving := false
var busy := false               # an event (talk, battle, warp) is running
var step_frame := 0
var _clock_acc := 0.0
var rng := RandomNumberGenerator.new()

const DIRS := {"down": Vector2i(0, 1), "up": Vector2i(0, -1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}
const DIR_ROW := {"down": 0, "up": 1, "left": 2, "right": 3}


func _ready() -> void:
	rng.randomize()
	layer = TileMapLayer.new()
	layer.tile_set = _build_tileset()
	add_child(layer)
	player = _make_person("player")
	player.z_index = 2
	add_child(player)
	camera = Camera2D.new()
	player.add_child(camera)
	camera.position_smoothing_enabled = false
	tint = CanvasModulate.new()
	add_child(tint)
	_build_hud()


func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	var src := TileSetAtlasSource.new()
	src.texture = load(GameData.tiles.atlas)
	src.texture_region_size = Vector2i(TILE, TILE)
	for i in GameData.tiles.order.size():
		src.create_tile(Vector2i(i, 0))
	ts.add_source(src, 0)
	return ts


func _make_person(sprite_name: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/chars/%s.png" % sprite_name)
	s.hframes = 2
	s.vframes = 4
	s.offset = Vector2(0, -2)
	return s


func _build_hud() -> void:
	hud = CanvasLayer.new()
	hud.layer = 5
	add_child(hud)
	var root := Control.new()
	root.theme = UI.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(root)
	var p := PanelContainer.new()
	p.position = Vector2(6, 6)
	root.add_child(p)
	hud_label = UI.label("", 9)
	p.add_child(hud_label)
	toast = UI.label("", 14, Color("#fff8e0"))
	toast.add_theme_color_override("font_outline_color", UI.WOOD)
	toast.add_theme_constant_override("outline_size", 4)
	toast.position = Vector2(0, 40)
	toast.size = Vector2(480, 20)
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.modulate.a = 0
	root.add_child(toast)
	var hint := UI.label("Arrows/WASD move  ·  Enter/Space talk  ·  Esc menu", 8, Color("#fff8e0"))
	hint.add_theme_color_override("font_outline_color", UI.WOOD)
	hint.add_theme_constant_override("outline_size", 3)
	hint.position = Vector2(6, 256)
	root.add_child(hint)


# ------------------------------------------------------------------ maps

func load_map(id: String, at: Vector2i, face: String) -> void:
	map = GameData.maps[id]
	GameState.map_id = id
	var rows: Array = map.tiles
	map_size = Vector2i(rows[0].length(), rows.size())
	layer.clear()
	tile_names.clear()
	for y in map_size.y:
		var row_names: Array = []
		for x in map_size.x:
			var ch: String = rows[y][x]
			var tname: String = GameData.tiles.legend.get(ch, "grass")
			row_names.append(tname)
			layer.set_cell(Vector2i(x, y), 0, Vector2i(GameData.tiles.order.find(tname), 0))
		tile_names.append(row_names)
	_spawn_npcs()
	_set_camera_limits()
	_place_player(at, face)
	_update_tint()
	_update_hud()
	_show_toast(map.name)


func _set_camera_limits() -> void:
	var w := map_size.x * TILE
	var h := map_size.y * TILE
	var view := Vector2i(480, 270)
	if w < view.x:
		camera.limit_left = -(view.x - w) / 2
		camera.limit_right = camera.limit_left + view.x
	else:
		camera.limit_left = 0
		camera.limit_right = w
	if h < view.y:
		camera.limit_top = -(view.y - h) / 2
		camera.limit_bottom = camera.limit_top + view.y
	else:
		camera.limit_top = 0
		camera.limit_bottom = h


func _spawn_npcs() -> void:
	for k in npcs:
		npcs[k].sprite.queue_free()
	npcs.clear()
	for d in map.get("npcs", []):
		if d.has("hide_if") and GameState.flag(d.hide_if):
			continue
		var s := _make_person(d.sprite)
		s.z_index = 1
		var p := Vector2i(int(d.x), int(d.y))
		s.position = _world(p)
		s.frame = DIR_ROW[d.get("facing", "down")] * 2
		add_child(s)
		npcs[p] = {"def": d, "sprite": s}


func _world(p: Vector2i) -> Vector2:
	return Vector2(p.x * TILE + TILE / 2, p.y * TILE + TILE / 2)


func _place_player(at: Vector2i, face: String) -> void:
	pos = at
	facing = face
	player.position = _world(at)
	player.frame = DIR_ROW[facing] * 2
	GameState.pos = pos
	GameState.facing = facing
	camera.reset_smoothing()


func tile_at(p: Vector2i) -> String:
	if p.x < 0 or p.y < 0 or p.x >= map_size.x or p.y >= map_size.y:
		return "tree"
	return tile_names[p.y][p.x]


func walkable(p: Vector2i) -> bool:
	if npcs.has(p):
		return false
	if _warp_at(p).size() > 0:
		return true
	return not GameData.tiles.solid.has(tile_at(p))


func _warp_at(p: Vector2i) -> Dictionary:
	for w in map.get("warps", []):
		if int(w.x) == p.x and int(w.y) == p.y:
			return w
	return {}


# ------------------------------------------------------------------ loop

func _process(delta: float) -> void:
	if busy or Dialogue.active or menu:
		return
	_clock_acc += delta
	while _clock_acc >= SECONDS_PER_GAME_MINUTE:
		_clock_acc -= SECONDS_PER_GAME_MINUTE
		GameState.minutes = (GameState.minutes + 1) % 1440
		if GameState.minutes % 10 == 0:
			_update_tint()
			_update_hud()
	if moving:
		return
	var dir := ""
	if Input.is_action_pressed("ui_up"):
		dir = "up"
	elif Input.is_action_pressed("ui_down"):
		dir = "down"
	elif Input.is_action_pressed("ui_left"):
		dir = "left"
	elif Input.is_action_pressed("ui_right"):
		dir = "right"
	if dir != "":
		_try_step(dir)


func _unhandled_input(event: InputEvent) -> void:
	if busy or Dialogue.active or moving:
		return
	if menu:
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("menu"):
			get_viewport().set_input_as_handled()
			_close_menu()
		return
	if event.is_action_pressed("menu"):
		get_viewport().set_input_as_handled()
		_open_menu()
	elif event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_interact()


func _try_step(dir: String) -> void:
	facing = dir
	player.frame = DIR_ROW[dir] * 2
	var target: Vector2i = pos + DIRS[dir]
	var warp := _warp_at(target)
	if warp.size() > 0 and warp.has("require") and not GameState.flag(warp.require):
		busy = true
		await Dialogue.say(warp.get("deny", ["You can't go that way yet."]))
		busy = false
		return
	if not walkable(target):
		return
	moving = true
	step_frame = 1 - step_frame
	player.frame = DIR_ROW[dir] * 2 + step_frame
	var tw := create_tween()
	tw.tween_property(player, "position", _world(target), STEP_TIME)
	await tw.finished
	pos = target
	GameState.pos = pos
	GameState.facing = facing
	player.frame = DIR_ROW[dir] * 2
	moving = false
	if warp.size() > 0:
		await _do_warp(warp)
	elif tile_at(pos) == "tallgrass":
		await _maybe_encounter()


func _do_warp(w: Dictionary) -> void:
	busy = true
	var fade := _fade_rect()
	var tw := create_tween()
	tw.tween_property(fade, "modulate:a", 1.0, 0.18)
	await tw.finished
	load_map(w.to, Vector2i(int(w.tx), int(w.ty)), w.get("facing", "down"))
	GameState.save_game()   # autosave on every map change
	tw = create_tween()
	tw.tween_property(fade, "modulate:a", 0.0, 0.18)
	await tw.finished
	fade.queue_free()
	busy = false


func _fade_rect() -> ColorRect:
	var r := ColorRect.new()
	r.color = Color.BLACK
	r.size = Vector2(480, 270)
	r.modulate.a = 0
	hud.add_child(r)
	return r


func _update_tint() -> void:
	if not map.get("outdoor", false):
		tint.color = Color.WHITE
		return
	var h := GameState.minutes / 60.0
	var c := Color.WHITE
	if h >= 20 or h < 5:
		c = Color(0.55, 0.58, 0.85)
	elif h >= 18:
		c = Color(1.0, 0.82, 0.7).lerp(Color(0.55, 0.58, 0.85), (h - 18) / 2.0)
	elif h >= 16:
		c = Color.WHITE.lerp(Color(1.0, 0.82, 0.7), (h - 16) / 2.0)
	elif h < 7:
		c = Color(0.55, 0.58, 0.85).lerp(Color(1.0, 0.9, 0.8), (h - 5) / 2.0)
	tint.color = c


func _update_hud() -> void:
	var icon := "night" if GameState.is_night() else "day"
	hud_label.text = "%s   %s (%s)   Nets: %d" % [map.get("name", ""), GameState.clock_text(), icon, GameState.nets]


func _show_toast(text: String) -> void:
	toast.text = text
	var tw := create_tween()
	toast.modulate.a = 1.0
	tw.tween_interval(1.2)
	tw.tween_property(toast, "modulate:a", 0.0, 0.6)


# ------------------------------------------------------------------ talking

func _interact() -> void:
	var front: Vector2i = pos + DIRS[facing]
	if tile_at(front) == "counter":
		front += DIRS[facing]
	if npcs.has(front):
		busy = true
		await _talk(npcs[front])
		busy = false
		return
	for s in map.get("signs", []):
		if int(s.x) == front.x and int(s.y) == front.y:
			busy = true
			await Dialogue.say(s.text)
			busy = false
			return


func _face_toward(entry: Dictionary) -> void:
	var opposite := {"down": "up", "up": "down", "left": "right", "right": "left"}
	entry.sprite.frame = DIR_ROW[opposite[facing]] * 2


func _talk(entry: Dictionary) -> void:
	_face_toward(entry)
	var d: Dictionary = entry.def
	match d.get("action", ""):
		"starter":
			await _starter(d)
		"heal", "heal_home":
			await Dialogue.say(d.dialog)
			GameState.heal_party()
			var lines := ["Your team is fully rested!"]
			if GameState.nets < 10:
				GameState.nets = 10
				lines.append("You also got a bundle of hand nets. (Nets: 10)")
			await Dialogue.say(lines)
			_update_hud()
		"leader":
			await _leader(d)
		_:
			await Dialogue.say(d.dialog)


func _starter(d: Dictionary) -> void:
	if GameState.flag("has_starter"):
		await Dialogue.say(d.after)
		return
	await Dialogue.say(d.dialog)
	var options := ["mossling", "puddlefin", "cindertail"]
	var labels := options.map(func(s): return "%s (%s)" % [GameData.creatures[s].name, GameData.creatures[s].type])
	var pick: int = await Dialogue.choose("Which partner will you choose?", labels)
	var c := Creature.create(GameData, options[pick], 5)
	c.bond = 5
	GameState.add_creature(c)
	GameState.set_flag("has_starter")
	GameState.nets = max(GameState.nets, 5)
	await Dialogue.say(["You chose %s! %s" % [c.display_name(), c.info().desc],
		"Here are 5 hand nets. Weaken a wild creature, then throw one.",
		"Route 1 is north of the village. Good luck!"])
	_spawn_npcs()
	_update_hud()
	GameState.save_game()


func _leader(d: Dictionary) -> void:
	if GameState.flag("beat_rowan"):
		await Dialogue.say(d.after)
		return
	await Dialogue.say(d.dialog)
	if GameState.caught_count < 3:
		var lines: Array = d.trial.duplicate()
		lines.append("(Wild creatures netted: %d of 3)" % GameState.caught_count)
		await Dialogue.say(lines)
		return
	await Dialogue.say(d.challenge)
	var team := [Creature.create(GameData, "thornback", 6), Creature.create(GameData, "mossling", 7),
		Creature.create(GameData, "oakhorn", 8)]
	var result: String = await main.start_battle(team, false, {"title": "Clan leader Rowan wants to battle!"})
	if result == "win":
		GameState.set_flag("beat_rowan")
		for c in GameState.party:
			c.bond += 3
		await Dialogue.say(["...The forest has spoken. You and your team move as one.",
			"Take this. The Grove sigil is yours.",
			"You received the GROVE SIGIL!",
			"Thanks for playing the Wildreach first playable! Keep exploring and catching."])
		GameState.save_game()
	else:
		await _after_loss()


# ------------------------------------------------------------------ encounters

func _maybe_encounter() -> void:
	var enc: Dictionary = map.get("encounters", {})
	if enc.is_empty() or rng.randf() >= float(enc.rate):
		return
	var table: Array = enc.night if GameState.is_night() else enc.day
	var total := 0
	for e in table:
		total += int(e.weight)
	var roll := rng.randi_range(1, total)
	var pick: Dictionary = table[0]
	for e in table:
		roll -= int(e.weight)
		if roll <= 0:
			pick = e
			break
	var wild := Creature.create(GameData, pick.species, rng.randi_range(int(pick.min), int(pick.max)))
	GameState.seen[wild.species] = true
	busy = true
	var result: String = await main.start_battle([wild], true, {"title": "A wild %s appeared!" % wild.display_name()})
	match result:
		"caught":
			wild.bond = 1
			GameState.caught_count += 1
			var where := GameState.add_creature(wild)
			var msg := "%s joined your team!" % wild.display_name() if where == "party" \
				else "Your team is full, so %s went to your home ranch." % wild.display_name()
			await Dialogue.say([msg])
		"win":
			for c in GameState.party:
				if not c.is_fainted():
					c.bond += 1
		"lose":
			await _after_loss()
	_update_hud()
	busy = false


func _after_loss() -> void:
	await Dialogue.say(["Your team is exhausted...", "You hurry back to the healer's hut."])
	GameState.heal_party()
	load_map("healer_hut", Vector2i(4, 4), "up")
	await Dialogue.say(["There, there. Everyone is patched up. Be careful out there!"])


# ------------------------------------------------------------------ menu

func _open_menu() -> void:
	menu = Control.new()
	menu.theme = UI.theme()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(menu)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.size = Vector2(480, 270)
	menu.add_child(shade)
	var panel := PanelContainer.new()
	panel.position = Vector2(40, 24)
	panel.custom_minimum_size = Vector2(400, 220)
	menu.add_child(panel)
	var col := VBoxContainer.new()
	panel.add_child(col)
	col.add_child(UI.label("Your team", 13))
	if GameState.party.is_empty():
		col.add_child(UI.label("No creatures yet. Find Elder Bramwell in the village square."))
	for c in GameState.party:
		var row := HBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = GameData.icon_texture(c.species)
		icon.custom_minimum_size = Vector2(16, 16)
		row.add_child(icon)
		var t := UI.label("%s  Lv %d  %s   HP %d/%d   Bond %d" % [c.display_name(), c.level, c.type_name(),
			c.hp, c.max_hp(), c.bond])
		row.add_child(t)
		col.add_child(row)
	col.add_child(UI.label("Netted: %d   Seen: %d   At the ranch: %d   Sigils: %d" % [GameState.caught_count,
		GameState.seen.size(), GameState.box.size(), 1 if GameState.flag("beat_rowan") else 0], 9))
	var buttons := HBoxContainer.new()
	var save_b := UI.button("Save")
	var close_b := UI.button("Close")
	var quit_b := UI.button("Title screen")
	buttons.add_child(save_b)
	buttons.add_child(close_b)
	buttons.add_child(quit_b)
	col.add_child(buttons)
	var status := UI.label("", 9)
	col.add_child(status)
	save_b.pressed.connect(func(): status.text = "Game saved." if GameState.save_game() else "Could not save!")
	close_b.pressed.connect(_close_menu)
	quit_b.pressed.connect(func():
		GameState.save_game()
		_close_menu()
		main.back_to_title())
	save_b.grab_focus()


func _close_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null
