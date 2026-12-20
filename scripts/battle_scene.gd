class_name BattleScene
extends CanvasLayer
## Draws a battle and turns menu choices into BattleEngine actions.

signal finished(result: String)

var engine: BattleEngine
var opts: Dictionary
var wild: bool

var root: Control
var enemy_sprite: TextureRect
var player_sprite: TextureRect
var enemy_panel: Dictionary
var player_panel: Dictionary
var text: Label
var menu_box: Container
var ring: RingGame

var _skip := false
var _waiting_text := false
var _forced_switch := false
var _last_quality := 1.0
var tame_loyalty := 0
var _net_sprite: TextureRect


class InfoPanel:
	static func make(parent: Control, at: Vector2, show_numbers: bool) -> Dictionary:
		var p := PanelContainer.new()
		p.position = at
		p.custom_minimum_size = Vector2(176, 0)
		parent.add_child(p)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 1)
		p.add_child(col)
		var top := HBoxContainer.new()
		col.add_child(top)
		var name_l := UI.label("", 10)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(name_l)
		var type_l := UI.label("", 8, Color.WHITE)
		var chip := PanelContainer.new()
		chip.add_child(type_l)
		top.add_child(chip)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(160, 6)
		col.add_child(bar)
		var bottom := HBoxContainer.new()
		col.add_child(bottom)
		var focus_l := UI.label("Focus", 8)
		bottom.add_child(focus_l)
		var pips: Array = []
		for i in BattleEngine.MAX_FOCUS:
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(8, 6)
			bottom.add_child(pip)
			pips.append(pip)
		var spacer := Control.new()
		spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bottom.add_child(spacer)
		var nums := UI.label("", 8)
		nums.visible = show_numbers
		bottom.add_child(nums)
		return {"panel": p, "name": name_l, "type": type_l, "chip": chip, "bar": bar, "pips": pips, "nums": nums}


class RingGame:
	extends Control
	## A ring shrinks around the target; press accept when it is smallest.
	signal thrown(quality: float)
	const MAX_R := 44.0
	const MIN_R := 6.0
	const TARGET_R := 10.0
	const PERIOD := 1.1
	var t := 0.0
	var radius := MAX_R
	var done := false

	func _process(delta: float) -> void:
		if done:
			return
		t = fmod(t + delta, PERIOD)
		radius = lerp(MAX_R, MIN_R, t / PERIOD)
		queue_redraw()

	func _draw() -> void:
		var c := size / 2
		draw_arc(c, TARGET_R, 0, TAU, 32, Color("#f8d870"), 2.0)
		draw_arc(c, radius, 0, TAU, 48, Color.WHITE, 2.0)

	func _input(event: InputEvent) -> void:
		if done:
			return
		if event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			done = true
			var q: float = clamp(1.5 - abs(radius - TARGET_R) / 24.0, 0.5, 1.5)
			thrown.emit(q)


func _init(player_party: Array, enemy_party: Array, is_wild: bool, options: Dictionary) -> void:
	wild = is_wild
	opts = options
	engine = BattleEngine.new(GameData, player_party, enemy_party, is_wild, -1,
		options.get("conditions", []), options.get("first_strike", false))
	layer = 3


func _ready() -> void:
	root = Control.new()
	root.theme = UI.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	_build_scene()
	_refresh_all()
	_intro()


func _build_scene() -> void:
	var night := engine.conditions.has("night")
	var sky := ColorRect.new()
	sky.color = Color("#2a3060") if night else Color("#bfe0f0")
	sky.size = Vector2(480, 120)
	root.add_child(sky)
	var ground := ColorRect.new()
	ground.color = Color("#3e6a3a") if night else Color("#8cc868")
	ground.position = Vector2(0, 120)
	ground.size = Vector2(480, 80)
	root.add_child(ground)
	for spot in [Vector2(374, 112), Vector2(124, 182)]:
		var pad := ColorRect.new()
		pad.color = Color("#6aa84e") if not night else Color("#2e5a2c")
		pad.position = spot - Vector2(70, 8)
		pad.size = Vector2(140, 16)
		root.add_child(pad)
	enemy_sprite = TextureRect.new()
	enemy_sprite.position = Vector2(310, -8)
	enemy_sprite.size = Vector2(128, 128)
	enemy_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	root.add_child(enemy_sprite)
	player_sprite = TextureRect.new()
	player_sprite.position = Vector2(60, 64)
	player_sprite.size = Vector2(128, 128)
	player_sprite.stretch_mode = TextureRect.STRETCH_SCALE
	player_sprite.flip_h = true
	root.add_child(player_sprite)
	enemy_panel = InfoPanel.make(root, Vector2(14, 12), false)
	player_panel = InfoPanel.make(root, Vector2(290, 136), true)
	var bottom := PanelContainer.new()
	bottom.position = Vector2(0, 200)
	bottom.custom_minimum_size = Vector2(480, 70)
	bottom.add_theme_stylebox_override("panel", UI.box(UI.PARCHMENT, UI.WOOD, 3, 0))
	root.add_child(bottom)
	text = UI.label("", 11)
	text.position = Vector2(12, 208)
	text.size = Vector2(250, 56)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(text)
	menu_box = VBoxContainer.new()
	menu_box.position = Vector2(270, 205)
	menu_box.custom_minimum_size = Vector2(200, 60)
	root.add_child(menu_box)


func _refresh_panel(side: int) -> void:
	var c := engine.current(side)
	var p: Dictionary = enemy_panel if side == 1 else player_panel
	p.name.text = "%s  Lv%d" % [c.display_name(), c.level]
	p.type.text = c.type_label()
	p.chip.add_theme_stylebox_override("panel", UI.box(GameData.type_color(c.types()[0]), Color(0, 0, 0, 0.3), 1, 2))
	p.bar.max_value = c.max_hp()
	p.bar.value = c.hp
	_color_bar(p.bar)
	p.nums.text = "%d/%d" % [c.hp, c.max_hp()]
	_set_pips(side, engine.focus[side])
	var spr := enemy_sprite if side == 1 else player_sprite
	spr.texture = GameData.battle_texture(c.species)
	VariantLook.apply(spr, c)
	spr.modulate = Color.WHITE
	spr.scale = Vector2.ONE


func _refresh_all() -> void:
	_refresh_panel(0)
	_refresh_panel(1)


func _color_bar(bar: ProgressBar) -> void:
	var fill := StyleBoxFlat.new()
	fill.bg_color = UI.hp_color(bar.value / max(1.0, bar.max_value))
	fill.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", fill)


func _set_pips(side: int, value: int) -> void:
	var p: Dictionary = enemy_panel if side == 1 else player_panel
	for i in p.pips.size():
		p.pips[i].color = Color("#f0a030") if i < value else Color("#8a7a60")


# ------------------------------------------------------------------ flow

func _intro() -> void:
	await _say(opts.get("title", "A battle begins!"))
	if engine.conditions.has("rain"):
		await _say("Rain is falling. Water moves are stronger, Fire moves weaker.")
	if opts.get("first_strike", false):
		await _say("You caught it off guard! Your Focus is up.")
	await _say("Go, %s!" % engine.current(0).display_name())
	_show_main_menu()


func _say(s: String) -> void:
	text.text = s
	_skip = false
	_waiting_text = true
	var t := 0.0
	while t < 1.1 and not _skip:
		await get_tree().process_frame
		t += get_process_delta_time()
	_waiting_text = false


func _input(event: InputEvent) -> void:
	if _waiting_text and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_skip = true


func _clear_menu() -> void:
	for c in menu_box.get_children():
		menu_box.remove_child(c)
		c.queue_free()


func _grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 4)
	g.add_theme_constant_override("v_separation", 3)
	menu_box.add_child(g)
	return g


func _add(g: Container, label: String, cb: Callable, enabled: bool = true) -> Button:
	var b := UI.button(label)
	b.custom_minimum_size = Vector2(96, 26)
	b.disabled = not enabled
	if not enabled:
		b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(cb)
	g.add_child(b)
	return b


func _focus_first() -> void:
	await get_tree().process_frame
	for c in menu_box.get_children():
		for b in c.get_children():
			if b is Button and not b.disabled:
				b.grab_focus()
				return


func _show_main_menu() -> void:
	_clear_menu()
	text.text = "What will %s do?" % engine.current(0).display_name()
	var g := _grid()
	_add(g, "Fight", _show_moves)
	_add(g, "Net (%d)" % GameState.nets, _start_net, wild and GameState.nets > 0)
	_add(g, "Team", _show_team.bind(false))
	_add(g, "Run", func(): _act({"type": "run"}), engine.can_run)
	_focus_first()


func _show_moves() -> void:
	_clear_menu()
	var g := _grid()
	var me := engine.current(0)
	for mv in me.moves:
		var m: Dictionary = GameData.moves[mv]
		var cost_txt := "+1" if int(m.cost) == 0 else "-%d" % int(m.cost)
		var b := _add(g, "%s %s" % [m.name, cost_txt], func(): _act({"type": "move", "move": mv}), engine.can_use(0, mv))
		b.add_theme_font_size_override("font_size", 9)
		b.focus_entered.connect(func(): text.text = "%s  |  %s  Power %d\n%s" % [m.name, m.type, int(m.power), m.desc])
	_add(g, "Back", _show_main_menu)
	_focus_first()


func _show_team(forced: bool) -> void:
	_forced_switch = forced
	_clear_menu()
	text.text = "Choose a creature." if not forced else "Who will you send out next?"
	var g := _grid()
	for i in engine.parties[0].size():
		var c: Creature = engine.parties[0][i]
		var ok: bool = not c.is_fainted() and i != engine.active[0]
		var b := _add(g, "%s %d/%d" % [c.display_name(), c.hp, c.max_hp()], _pick_switch.bind(i), ok)
		b.add_theme_font_size_override("font_size", 8)
	if not forced:
		_add(g, "Back", _show_main_menu)
	_focus_first()


func _pick_switch(i: int) -> void:
	_clear_menu()
	if _forced_switch:
		_forced_switch = false
		await _play(engine.force_switch(i))
		_show_main_menu()
	else:
		_act({"type": "switch", "index": i})


func _start_net() -> void:
	_clear_menu()
	GameState.nets -= 1
	text.text = "Press Enter/Space when the ring is smallest!"
	ring = RingGame.new()
	ring.position = enemy_sprite.position + Vector2(14, 14)
	ring.size = Vector2(100, 100)
	root.add_child(ring)
	var q: float = await ring.thrown
	_last_quality = q
	ring.queue_free()
	var verdict := "Perfect throw!" if q > 1.35 else ("Nice throw!" if q > 1.0 else ("Okay throw." if q > 0.75 else "Clumsy throw..."))
	await _say(verdict)
	_act({"type": "net", "quality": q})


func _act(action: Dictionary) -> void:
	_clear_menu()
	var events := engine.player_action(action)
	var keep_going := await _play(events)
	if keep_going:
		_show_main_menu()


## Plays events. Returns false when the battle ended or a forced switch menu opened.
func _play(events: Array) -> bool:
	for ev in events:
		match ev.t:
			"text", "xp":
				await _say(ev.s)
			"hp":
				var p: Dictionary = enemy_panel if ev.side == 1 else player_panel
				p.bar.max_value = ev.max
				var tw := create_tween()
				tw.tween_property(p.bar, "value", float(ev.hp), 0.35)
				await tw.finished
				_color_bar(p.bar)
				p.nums.text = "%d/%d" % [ev.hp, ev.max]
				_flash(enemy_sprite if ev.side == 1 else player_sprite)
			"focus":
				_set_pips(ev.side, ev.value)
			"faint":
				var spr := enemy_sprite if ev.side == 1 else player_sprite
				var tw2 := create_tween()
				tw2.tween_property(spr, "modulate:a", 0.0, 0.4)
				await tw2.finished
			"send":
				_refresh_panel(ev.side)
			"caught":
				var tw3 := create_tween()
				tw3.tween_property(enemy_sprite, "modulate", Color(1, 1, 1, 0), 0.5)
				var net := TextureRect.new()
				net.texture = load("res://assets/ui/net.png")
				net.position = enemy_sprite.position + Vector2(48, 48)
				net.size = Vector2(32, 32)
				net.stretch_mode = TextureRect.STRETCH_SCALE
				root.add_child(net)
				_net_sprite = net
				await tw3.finished
			"need_switch":
				_show_team(true)
				return false
			"end":
				await get_tree().create_timer(0.3).timeout
				if ev.result == "caught":
					finished.emit(await _taming())
				else:
					finished.emit(ev.result)
				return false
	return true


## The taming scene: returns "tamed" or "escaped".
func _taming() -> String:
	var target := engine.current(1)
	var tame := Taming.new(GameData, target, _last_quality)
	if _net_sprite:
		_net_sprite.queue_free()
	enemy_sprite.modulate = Color.WHITE
	var tw := create_tween()
	tw.tween_property(enemy_sprite, "position", Vector2(176, 30), 0.5)
	player_sprite.visible = false
	enemy_panel.panel.visible = false
	player_panel.panel.visible = false
	var meters := PanelContainer.new()
	meters.position = Vector2(14, 12)
	root.add_child(meters)
	var col := VBoxContainer.new()
	meters.add_child(col)
	var title := UI.label("Taming %s" % target.display_name(), 11)
	col.add_child(title)
	var trust_bar := _meter(col, "Trust", Color("#5ab04a"))
	var fear_bar := _meter(col, "Fear", Color("#d04a3a"))
	var pers := UI.label("Personality: ???", 9)
	col.add_child(pers)
	var update := func():
		trust_bar.value = tame.trust
		fear_bar.value = tame.fear
		if tame.personality_known():
			pers.text = "Personality: %s" % target.personality.capitalize()
	update.call()
	await _say("%s is held in the net. Now win its trust." % target.display_name())
	await _say(tame.hint())
	while tame.result == "":
		_clear_menu()
		text.text = "How will you approach it? (%d tries left)" % (Taming.MAX_TURNS - tame.turns)
		var g := _grid()
		g.columns = 2
		var picked := [""]
		for a in Taming.ACTIONS:
			var b := _add(g, Taming.LABELS[a], func(): picked[0] = a)
			b.custom_minimum_size = Vector2(96, 20)
			b.add_theme_font_size_override("font_size", 9)
		_focus_first()
		while picked[0] == "":
			await get_tree().process_frame
		_clear_menu()
		var line := tame.act(picked[0])
		update.call()
		await _say(line)
	if tame.result == "tamed":
		tame_loyalty = tame.starting_loyalty()
		target.loyalty = tame_loyalty
		return "tamed"
	var tw2 := create_tween()
	tw2.tween_property(enemy_sprite, "modulate:a", 0.0, 0.4)
	await tw2.finished
	return "escaped"


func _meter(parent: Container, label_text: String, color: Color) -> ProgressBar:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var l := UI.label(label_text, 8)
	l.custom_minimum_size = Vector2(32, 0)
	row.add_child(l)
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = 100
	bar.custom_minimum_size = Vector2(120, 6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	bar.add_theme_stylebox_override("fill", fill)
	row.add_child(bar)
	return bar


func _flash(spr: TextureRect) -> void:
	var tw := create_tween()
	for i in 2:
		tw.tween_property(spr, "modulate:a", 0.3, 0.06)
		tw.tween_property(spr, "modulate:a", 1.0, 0.06)
