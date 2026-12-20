extends CanvasLayer
## Title: New game / Continue.

signal start(continue_game: bool)

var _t := 0.0
var _mons: Array = []


func _ready() -> void:
	var root := Control.new()
	root.theme = UI.theme()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var sky := ColorRect.new()
	sky.color = Color("#f0b878")
	sky.size = Vector2(480, 170)
	root.add_child(sky)
	var hill := ColorRect.new()
	hill.color = Color("#6aa84e")
	hill.position = Vector2(0, 170)
	hill.size = Vector2(480, 100)
	root.add_child(hill)
	var sun := ColorRect.new()
	sun.color = Color("#f8e0a0")
	sun.position = Vector2(360, 40)
	sun.size = Vector2(48, 48)
	root.add_child(sun)
	var logo := UI.label("WILDREACH", 36, Color("#fff8e0"))
	logo.add_theme_color_override("font_outline_color", UI.WOOD)
	logo.add_theme_constant_override("outline_size", 8)
	logo.position = Vector2(0, 30)
	logo.size = Vector2(480, 50)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(logo)
	var sub := UI.label("a cozy creature-taming adventure", 11, UI.WOOD)
	sub.position = Vector2(0, 80)
	sub.size = Vector2(480, 20)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(sub)
	var ids := ["mossling", "cindertail", "puddlefin", "featherwisp", "pebblot"]
	for i in ids.size():
		var tr := TextureRect.new()
		tr.texture = GameData.icon_texture(ids[i])
		tr.scale = Vector2(3, 3)
		tr.position = Vector2(90 + i * 64, 150)
		root.add_child(tr)
		_mons.append(tr)
	var box := VBoxContainer.new()
	box.position = Vector2(180, 206)
	box.custom_minimum_size = Vector2(120, 0)
	root.add_child(box)
	var cont := UI.button("Continue")
	var newg := UI.button("New game")
	if GameState.has_save():
		box.add_child(cont)
	box.add_child(newg)
	cont.pressed.connect(func(): start.emit(true))
	newg.pressed.connect(func(): start.emit(false))
	var ver := UI.label("First playable build", 8, UI.WOOD)
	ver.position = Vector2(6, 258)
	root.add_child(ver)
	await get_tree().process_frame
	(box.get_child(0) as Button).grab_focus()


func _process(delta: float) -> void:
	_t += delta
	for i in _mons.size():
		_mons[i].position.y = 150 + sin(_t * 3.0 + i) * 3.0
