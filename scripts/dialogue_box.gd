extends CanvasLayer
## Bottom-of-screen text box. Usage:
##   await Dialogue.say(["Hello!", "Second line"])
##   var i: int = await Dialogue.choose("Pick one", ["A", "B"])

signal _advance
signal _chosen(index: int)

var active := false
var _panel: PanelContainer
var _text: Label
var _arrow: Label
var _choices: VBoxContainer
var _typing := false
var _full := ""
var _shown := 0.0
var _waiting := false

const CHARS_PER_SEC := 60.0


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UI.theme()
	add_child(root)
	_panel = PanelContainer.new()
	_panel.position = Vector2(12, 200)
	_panel.size = Vector2(456, 62)
	_panel.add_theme_stylebox_override("panel", UI.box(UI.PARCHMENT, UI.WOOD, 3, 4))
	root.add_child(_panel)
	_text = UI.label("", 11)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(440, 50)
	_text.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_panel.add_child(_text)
	_arrow = UI.label("v", 10, UI.WOOD)
	_arrow.position = Vector2(452, 246)
	root.add_child(_arrow)
	_choices = VBoxContainer.new()
	_choices.position = Vector2(300, 100)
	root.add_child(_choices)
	_hide_all()


func _hide_all() -> void:
	_panel.visible = false
	_arrow.visible = false
	_choices.visible = false


func say(lines: Array) -> void:
	active = true
	for line in lines:
		await _show_line(str(line))
		_arrow.visible = true
		_waiting = true
		await _advance
		_waiting = false
		_arrow.visible = false
	_hide_all()
	# let the accept press that closed the box finish before the game reacts
	await get_tree().process_frame
	active = false


func choose(prompt: String, options: Array) -> int:
	active = true
	await _show_line(prompt)
	for c in _choices.get_children():
		c.queue_free()
	for i in options.size():
		var b := UI.button(str(options[i]))
		b.custom_minimum_size = Vector2(160, 18)
		b.pressed.connect(func(): _chosen.emit(i))
		_choices.add_child(b)
	_choices.visible = true
	_choices.position = Vector2(468 - 160, 196 - options.size() * 21)
	await get_tree().process_frame
	(_choices.get_child(0) as Button).grab_focus()
	var picked: int = await _chosen
	_hide_all()
	await get_tree().process_frame
	active = false
	return picked


func _show_line(line: String) -> void:
	_panel.visible = true
	_full = line
	_shown = 0.0
	_text.text = line
	_text.visible_characters = 0
	_typing = true
	while _typing and _shown < line.length():
		await get_tree().process_frame
		_shown += CHARS_PER_SEC * get_process_delta_time()
		_text.visible_characters = int(_shown)
	_typing = false
	_text.visible_characters = -1


func _input(event: InputEvent) -> void:
	if not _panel.visible or _choices.visible:
		return
	if event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		if _typing:
			_typing = false
		elif _waiting:
			_advance.emit()
