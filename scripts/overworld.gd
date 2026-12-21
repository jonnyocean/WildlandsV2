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
var roamers: Array = []         # wandering wild creatures, see _spawn_roamer
var rain: RainLayer

var layer: TileMapLayer
var overlay_layers: Array = []  # soft grass edges (n, s, w, e) and drop shadows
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
	var ov_set := _build_overlay_tileset()
	for i in 5:
		var l := TileMapLayer.new()
		l.tile_set = ov_set
		add_child(l)
		overlay_layers.append(l)
	player = _make_person("player")
	player.z_index = 2
	add_child(player)
	camera = Camera2D.new()
	player.add_child(camera)
	camera.position_smoothing_enabled = false
	tint = CanvasModulate.new()
	add_child(tint)
	_build_hud()
	rain = RainLayer.new()
	rain.size = Vector2(480, 270)
	rain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(rain)
	hud.move_child(rain, 0)


func _build_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	var src := TileSetAtlasSource.new()
	src.texture = load(GameData.tiles.atlas)
	src.texture_region_size = Vector2i(TILE, TILE)
	var rows := int(src.texture.get_height() / TILE)
	for i in GameData.tiles.order.size():
		for v in rows:
			src.create_tile(Vector2i(i, v))
	ts.add_source(src, 0)
	return ts


func _build_overlay_tileset() -> TileSet:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	var src := TileSetAtlasSource.new()
	src.texture = load(GameData.tiles.overlays.atlas)
	src.texture_region_size = Vector2i(TILE, TILE)
	for i in 5:
		src.create_tile(Vector2i(i, 0))
	ts.add_source(src, 0)
	return ts


static func _hash(x: int, y: int) -> int:
	return ((x * 73856093) ^ (y * 19349663) ^ 0x5bd1e995) & 0x7fffffff


func _name_at(x: int, y: int) -> String:
	if y < 0 or y >= tile_names.size() or x < 0 or x >= map_size.x:
		return ""
	return tile_names[y][x]


## Which row of the tile sheet to draw: variety for ground, and roofs and
## shorelines that follow their neighbors.
func _variant(x: int, y: int, tname: String) -> int:
	var h := _hash(x, y)
	match GameData.tiles.get("variants", {}).get(tname, ""):
		"random":
			return h % 4
		"shore":
			var above := _name_at(x, y - 1)
			if above != "" and not ["water", "bridge", "dock"].has(above):
				return 1
			return [0, 2, 3][h % 3]
		"vertical":
			var top := _name_at(x, y - 1) != tname
			var bottom := _name_at(x, y + 1) != tname
			return 3 if top and bottom else 1 if top else 2 if bottom else 0
		"ground":
			for n in [_name_at(x - 1, y), _name_at(x + 1, y), _name_at(x, y + 1)]:
				if n == "sand":
					return 1
			return 0
		"window":
			var r := h % 5
			return 1 if r < 2 else 2 if r == 2 else 0
	return 0


func _paint_cell(p: Vector2i) -> void:
	var tname: String = tile_names[p.y][p.x]
	layer.set_cell(p, 0, Vector2i(GameData.tiles.order.find(tname), _variant(p.x, p.y, tname)))


func _paint_overlays() -> void:
	for l in overlay_layers:
		l.clear()
	var ov: Dictionary = GameData.tiles.get("overlays", {})
	var grassy: Array = ov.get("grass_like", [])
	var onto: Array = ov.get("lip_onto", [])
	var casters: Array = ov.get("shadow_from", [])
	var dirs := [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
	for y in map_size.y:
		for x in map_size.x:
			var here: String = tile_names[y][x]
			if onto.has(here):
				for i in 4:
					if grassy.has(_name_at(x + dirs[i].x, y + dirs[i].y)):
						overlay_layers[i].set_cell(Vector2i(x, y), 0, Vector2i(i, 0))
			if not casters.has(here) and casters.has(_name_at(x, y - 1)) and here != "roof":
				overlay_layers[4].set_cell(Vector2i(x, y), 0, Vector2i(4, 0))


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
		tile_names.append(row_names)
	for y in map_size.y:
		for x in map_size.x:
			_paint_cell(Vector2i(x, y))
	_apply_secrets()
	_paint_overlays()
	_spawn_npcs()
	_clear_roamers()
	for i in map.get("roamers", {}).get("count", 0):
		_spawn_roamer(true)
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
	if npcs.has(p) or _roamer_at(p) != null:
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
		if GameState.minutes % 60 == 0:
			_roll_weather()
	_tick_roamers(delta)
	if busy:
		return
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
	var roamer: Variant = _roamer_at(target)
	if roamer != null:
		await _roamer_battle(roamer, true)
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
	GameState.steps += 1
	if GameState.steps % 60 == 0:
		for c in GameState.party:
			c.add_loyalty(1)
	var hatched: Array = GameState.tick_breeding(GameData, rng)
	if not hatched.is_empty():
		busy = true
		for c in hatched:
			await VillageServices.hatch(self, c)
		busy = false
	if warp.size() > 0:
		await _do_warp(warp)
	elif GameData.tiles.get("encounter_tiles", ["tallgrass"]).has(tile_at(pos)):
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
	var outdoor: bool = map.get("outdoor", false)
	if outdoor and GameState.weather == "rain":
		icon += ", rain"
	rain.visible = outdoor and GameState.weather == "rain"
	hud_label.text = "%s   %s (%s)   Nets: %d   Coins: %d" % [map.get("name", ""), GameState.clock_text(), icon,
		GameState.nets, GameState.coins]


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
	for sec in map.get("secrets", []):
		if int(sec.x) == front.x and int(sec.y) == front.y and not GameState.flag(sec.flag):
			busy = true
			await _try_secret(sec)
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
			if d.action == "heal":
				GameState.respawn = {"map": GameState.map_id, "x": pos.x, "y": pos.y}
			var lines := ["Your team is fully rested!"]
			if GameState.nets < 10:
				GameState.nets = 10
				lines.append("You also got a bundle of hand nets. (Nets: 10)")
			await Dialogue.say(lines)
			_update_hud()
		"leader":
			await VillageServices.leader(self, d)
		"research":
			await _research(d)
		"shop":
			await VillageServices.shop(self, d)
		"daycare":
			await VillageServices.daycare(self, d)
		"ship":
			await VillageServices.ship(self, d)
		_:
			await Dialogue.say(d.dialog)


func _starter(d: Dictionary) -> void:
	if GameState.flag("has_starter"):
		await Dialogue.say(d.after)
		return
	await Dialogue.say(d.dialog)
	var options := ["mossling", "puddlefin", "cindertail"]
	var labels := options.map(func(s): return "%s (%s)" % [GameData.creatures[s].name, "/".join(GameData.creatures[s].types)])
	var pick: int = await Dialogue.choose("Which partner will you choose?", labels)
	var c := Creature.create(GameData, options[pick], 5)
	c.loyalty = 70
	c.personality = "loyal"
	c.potential = 4
	GameState.add_creature(c)
	GameState.set_flag("has_starter")
	GameState.nets = max(GameState.nets, 5)
	await Dialogue.say(["You chose %s! %s" % [c.display_name(), c.info().desc],
		"Here are 5 hand nets. Weaken a wild creature, then throw one.",
		"Route 1 is north of the village. Good luck!"])
	_spawn_npcs()
	_update_hud()
	GameState.save_game()


# ------------------------------------------------------------------ encounters

func _encounter_table(section: Dictionary) -> Array:
	if section.has("rain") and GameState.weather == "rain" and map.get("outdoor", false):
		return section.rain
	return section.night if GameState.is_night() and section.has("night") else section.get("day", [])


func _pick_weighted(table: Array) -> Dictionary:
	var total := 0
	for e in table:
		total += int(e.weight)
	var roll := rng.randi_range(1, max(1, total))
	for e in table:
		roll -= int(e.weight)
		if roll <= 0:
			return e
	return table[0]


func _maybe_encounter() -> void:
	var enc: Dictionary = map.get("encounters", {})
	if enc.is_empty() or rng.randf() >= float(enc.rate):
		return
	var table := _encounter_table(enc)
	if table.is_empty():
		return
	var pick := _pick_weighted(table)
	var wild := Creature.create(GameData, pick.species, rng.randi_range(int(pick.min), int(pick.max)))
	busy = true
	await _wild_battle([wild], "A wild %s jumped out of the grass!" % wild.display_name(), false)
	busy = false


## Runs a wild battle and handles taming, wins and losses.
func _wild_battle(wilds: Array, title: String, first_strike: bool) -> String:
	for w in wilds:
		GameState.seen[w.species] = true
	if wilds.any(func(w): return w.variant):
		title += " Its colors look unusual!"
	var result: String = await main.start_battle(wilds, true, {"title": title,
		"conditions": GameState.conditions(map.get("outdoor", false)), "first_strike": first_strike})
	match result:
		"tamed":
			var tamed: Creature = null
			for w in wilds:
				if not w.is_fainted() and w.loyalty > 20:
					tamed = w
			if tamed == null:
				tamed = wilds[0]
			GameState.caught_count += 1
			var where := GameState.add_creature(tamed)
			var msg := "%s joined your team! (Loyalty %d, Potential %s)" % [tamed.display_name(), tamed.loyalty, tamed.stars()] if where == "party" \
				else "Your team is full, so %s went to your home ranch." % tamed.display_name()
			await Dialogue.say([msg])
		"escaped":
			pass
		"win":
			for c in GameState.party:
				if not c.is_fainted():
					c.add_loyalty(2)
			var coins := 0
			for w in wilds:
				coins += w.level * 2
			GameState.coins += coins
			await Dialogue.say(["You picked up %d coins." % coins])
			await VillageServices.check_evolutions(self)
		"lose":
			await _after_loss()
	_update_hud()
	return result


func _after_loss() -> void:
	await Dialogue.say(["Your team is exhausted...", "You hurry back to the nearest healer."])
	GameState.heal_party()
	var r: Dictionary = GameState.respawn
	load_map(r.get("map", "healer_hut"), Vector2i(int(r.get("x", 4)), int(r.get("y", 4))), "up")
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
		VariantLook.apply(icon, c)
		row.add_child(icon)
		var t := UI.label("%s%s  Lv %d  %s  HP %d/%d  Loyalty %d  %s  %s" % [c.display_name(), " (rare)" if c.variant else "",
			c.level, c.type_label(), c.hp, c.max_hp(), c.loyalty, c.personality.capitalize(), c.stars()], 9)
		row.add_child(t)
		col.add_child(row)
	col.add_child(UI.label("Tamed: %d   Seen: %d of %d   At the ranch: %d   Insignias: %d   Coins: %d   Eggs: %d" % [
		GameState.tamed_count(), GameState.seen.size(), GameData.creatures.size(), GameState.box.size(),
		VillageServices.insignia_count(), GameState.coins, GameState.eggs.size()], 9))
	var buttons := HBoxContainer.new()
	var journal_b := UI.button("Field journal")
	buttons.add_child(journal_b)
	journal_b.pressed.connect(_open_journal)
	var bag_b := UI.button("Bag")
	buttons.add_child(bag_b)
	bag_b.pressed.connect(_open_bag)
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
	journal_b.grab_focus()


func _open_bag() -> void:
	_close_menu()
	busy = true
	await VillageServices.open_bag(self)
	busy = false
	_update_hud()


func _close_menu() -> void:
	if menu:
		menu.queue_free()
		menu = null


# ------------------------------------------------------------------ weather

class RainLayer:
	extends Control
	var drops: Array = []

	func _ready() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 99
		for i in 90:
			drops.append(Vector2(r.randf_range(0, 480), r.randf_range(0, 270)))

	func _process(delta: float) -> void:
		if not visible:
			return
		for i in drops.size():
			var d: Vector2 = drops[i] + Vector2(-60, 260) * delta
			if d.y > 270:
				d = Vector2(d.x + 40 + fmod(d.x * 7.0, 60.0), -4)
			if d.x < 0:
				d.x += 480
			drops[i] = d
		queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 480, 270), Color(0.2, 0.25, 0.4, 0.18))
		for d in drops:
			draw_line(d, d + Vector2(-2, 7), Color(0.75, 0.85, 1.0, 0.6), 1.0)


func _roll_weather() -> void:
	var before := GameState.weather
	if GameState.weather == "rain":
		if rng.randf() < 0.45:
			GameState.weather = "clear"
	elif rng.randf() < 0.2:
		GameState.weather = "rain"
	if before != GameState.weather:
		_update_hud()
		if map.get("outdoor", false):
			_show_toast("It's starting to rain..." if GameState.weather == "rain" else "The rain has stopped.")
			# who is out and about changes with the weather
			_clear_roamers()
			for i in map.get("roamers", {}).get("count", 0):
				_spawn_roamer(true)


# ------------------------------------------------------------------ secrets and field abilities

func _apply_secrets() -> void:
	for sec in map.get("secrets", []):
		if GameState.flag(sec.flag):
			var p := Vector2i(int(sec.x), int(sec.y))
			var tname: String = GameData.tiles.legend.get(sec.open_tile, "path")
			tile_names[p.y][p.x] = tname
			_paint_cell(p)


func _try_secret(sec: Dictionary) -> void:
	var helper: Creature = GameState.party_has_type(sec.ability)
	if helper == null:
		await Dialogue.say(sec.hint)
		return
	var lines: Array = sec.found.duplicate()
	lines[0] = lines[0] % helper.display_name()
	GameState.set_flag(sec.flag)
	if sec.has("item"):
		GameState.add_item(sec.item)
	_apply_secrets()
	_paint_overlays()
	await Dialogue.say(lines)
	GameState.save_game()


func _research(d: Dictionary) -> void:
	await Dialogue.say(d.dialog)
	var seen := GameState.seen.size()
	var tamed := GameState.tamed_count()
	var total := GameData.creatures.size()
	var lines := ["Your journal: %d of %d creatures seen, %d tamed." % [seen, total, tamed]]
	var rewards := [["r_seen5", seen >= 5, 5, "You've seen 5 kinds of creatures! Here, take 5 nets."],
		["r_tamed5", tamed >= 5, 10, "5 creatures tamed! Take these 10 nets for your research."],
		["r_seen10", seen >= 10, 15, "10 kinds seen! You're a natural. Have 15 nets."]]
	var gave := false
	for r in rewards:
		if r[1] and not GameState.flag(r[0]):
			GameState.set_flag(r[0])
			GameState.nets += r[2]
			lines.append(r[3])
			gave = true
	if not gave:
		if seen < 5:
			lines.append("See 5 different creatures and I'll have something for you.")
		elif tamed < 5:
			lines.append("Tame 5 creatures and come back. I'll make it worth your while.")
		else:
			lines.append("Keep exploring. Some creatures only come out at night, or in the rain.")
	await Dialogue.say(lines)
	_update_hud()


# ------------------------------------------------------------------ roaming creatures

func _clear_roamers() -> void:
	for r in roamers:
		for spr in r.sprites:
			spr.queue_free()
	roamers.clear()


func _roamer_at(p: Vector2i) -> Variant:
	for r in roamers:
		if r.pos == p:
			return r
	return null


func _open_tile(p: Vector2i) -> bool:
	var t := tile_at(p)
	if not ["grass", "tallgrass", "flowers", "path"].has(t):
		return false
	if npcs.has(p) or p == pos or _roamer_at(p) != null or _warp_at(p).size() > 0:
		return false
	return true


func _spawn_roamer(anywhere: bool) -> void:
	var section: Dictionary = map.get("roamers", {})
	var table := _encounter_table(section)
	if table.is_empty():
		return
	var pick := _pick_weighted(table)
	var spot := Vector2i(-1, -1)
	for attempt in 60:
		var p := Vector2i(rng.randi_range(1, map_size.x - 2), rng.randi_range(1, map_size.y - 2))
		if _open_tile(p) and (p - pos).length() > (6 if anywhere else 12):
			spot = p
			break
	if spot.x < 0:
		return
	var pack_size := 1
	if pick.has("pack"):
		pack_size = rng.randi_range(int(pick.pack[0]), int(pick.pack[1]))
	var sprites: Array = []
	for i in pack_size:
		var spr := Sprite2D.new()
		spr.texture = GameData.icon_texture(pick.species)
		spr.z_index = 1
		spr.position = _world(spot) + Vector2(5 * i, -3 * i)
		if i > 0:
			spr.scale = Vector2(0.75, 0.75)
		add_child(spr)
		sprites.append(spr)
	roamers.append({"species": pick.species, "min": int(pick.min), "max": int(pick.max), "pos": spot,
		"pack": pack_size, "prey": pick.get("predator_of", []), "sprites": sprites,
		"timer": rng.randf_range(0.4, 1.4), "moving": false})


func _tick_roamers(delta: float) -> void:
	for r in roamers.duplicate():
		if r.moving:
			continue
		r.timer -= delta
		if r.timer > 0:
			continue
		r.timer = rng.randf_range(0.6, 1.6)
		var dirs: Array = DIRS.values()
		var step: Vector2i = dirs[rng.randi_range(0, 3)]
		# predators stalk nearby prey
		var target: Variant = _nearest_prey(r)
		if target != null:
			var d: Vector2i = target.pos - r.pos
			step = Vector2i(signi(d.x), 0) if abs(d.x) > abs(d.y) else Vector2i(0, signi(d.y))
			r.timer = 0.45
			if (target.pos - r.pos).length() <= 1.0:
				_prey_flees(r, target)
				continue
		var next: Vector2i = r.pos + step
		if next == pos and not busy and not moving:
			await _roamer_battle(r, false)
			return
		if not _open_tile(next):
			continue
		r.pos = next
		r.moving = true
		var tw := create_tween().set_parallel(true)
		for i in r.sprites.size():
			tw.tween_property(r.sprites[i], "position", _world(next) + Vector2(5 * i, -3 * i), 0.35)
			r.sprites[i].flip_h = step.x > 0
		tw.chain().tween_callback(func(): r.moving = false)


func _nearest_prey(r: Dictionary) -> Variant:
	if r.prey.is_empty():
		return null
	var best: Variant = null
	var best_d := 5.5
	for o in roamers:
		if o != r and r.prey.has(o.species):
			var dist: float = (o.pos - r.pos).length()
			if dist < best_d:
				best_d = dist
				best = o
	return best


func _prey_flees(hunter: Dictionary, prey: Dictionary) -> void:
	roamers.erase(prey)
	var tw := create_tween().set_parallel(true)
	for spr in prey.sprites:
		tw.tween_property(spr, "modulate:a", 0.0, 0.5)
		tw.tween_property(spr, "position", spr.position + Vector2(0, -24), 0.5)
	tw.chain().tween_callback(func():
		for spr in prey.sprites:
			spr.queue_free())
	if (prey.pos - pos).length() < 10:
		_show_toast("A %s chased off a %s!" % [GameData.creatures[hunter.species].name, GameData.creatures[prey.species].name])
	get_tree().create_timer(8.0).timeout.connect(func():
		if is_instance_valid(self) and map.has("roamers"):
			_spawn_roamer(false))


func _roamer_battle(r: Dictionary, player_started: bool) -> void:
	busy = true
	roamers.erase(r)
	for spr in r.sprites:
		spr.queue_free()
	var wilds: Array = []
	for i in r.pack:
		wilds.append(Creature.create(GameData, r.species, rng.randi_range(r.min, r.max)))
	var name: String = wilds[0].display_name()
	var title := "You crept up on a wild %s!" % name if player_started else "A wild %s rushed at you!" % name
	if r.pack > 1:
		title = "A pack of %d wild %ss!" % [r.pack, name]
	await _wild_battle(wilds, title, player_started)
	busy = false
	get_tree().create_timer(6.0).timeout.connect(func():
		if is_instance_valid(self) and map.has("roamers"):
			_spawn_roamer(false))


# ------------------------------------------------------------------ field journal

const JOURNAL_PAGE := 8


func _open_journal(page: int = 0) -> void:
	_close_menu()
	menu = Control.new()
	menu.theme = UI.theme()
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.add_child(menu)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.size = Vector2(480, 270)
	menu.add_child(shade)
	var panel := PanelContainer.new()
	panel.position = Vector2(16, 10)
	panel.custom_minimum_size = Vector2(448, 250)
	menu.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	panel.add_child(col)
	var ids: Array = GameData.creatures.keys()
	var pages := int(ceil(ids.size() / float(JOURNAL_PAGE)))
	page = posmod(page, pages)
	col.add_child(UI.label("Field journal   Seen %d/%d   Tamed %d/%d   Page %d of %d" % [GameState.seen.size(), ids.size(),
		GameState.tamed_count(), ids.size(), page + 1, pages], 11))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 3)
	col.add_child(grid)
	for id in ids.slice(page * JOURNAL_PAGE, (page + 1) * JOURNAL_PAGE):
		var info: Dictionary = GameData.creatures[id]
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(214, 36)
		var icon := TextureRect.new()
		icon.texture = GameData.icon_texture(id)
		icon.custom_minimum_size = Vector2(16, 16)
		icon.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var seen: bool = GameState.seen.has(id) or GameState.caught.has(id)
		if not seen:
			icon.modulate = Color(0, 0, 0, 0.55)
		row.add_child(icon)
		var txt := "???   (not yet seen)"
		if seen:
			txt = "%s%s  %s\n%s" % [info.name, "  [tamed]" if GameState.caught.has(id) else "", "/".join(info.types), info.habitat]
			if GameState.caught.has(id):
				for h in Evolution.hints(GameData, id):
					txt += "\n" + h
		var l := UI.label(txt, 7)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(194, 0)
		row.add_child(l)
		grid.add_child(row)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(spacer)
	var nav := HBoxContainer.new()
	col.add_child(nav)
	var prev_b := UI.button("< Prev")
	var next_b := UI.button("Next >")
	var close_b := UI.button("Close")
	nav.add_child(prev_b)
	nav.add_child(next_b)
	nav.add_child(close_b)
	prev_b.pressed.connect(func(): _open_journal(page - 1))
	next_b.pressed.connect(func(): _open_journal(page + 1))
	close_b.pressed.connect(_close_menu)
	next_b.grab_focus()
