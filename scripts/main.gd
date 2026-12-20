extends Node
## Switches between the title screen, the overworld and battles.

var overworld: Overworld
var title: Node


func _ready() -> void:
	_setup_input()
	show_title()


func _setup_input() -> void:
	var add_key := func(action: String, key: Key) -> void:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = key
		InputMap.action_add_event(action, ev)
	add_key.call("ui_up", KEY_W)
	add_key.call("ui_down", KEY_S)
	add_key.call("ui_left", KEY_A)
	add_key.call("ui_right", KEY_D)
	add_key.call("ui_accept", KEY_Z)
	add_key.call("ui_accept", KEY_E)
	add_key.call("ui_cancel", KEY_X)
	add_key.call("menu", KEY_ESCAPE)
	add_key.call("menu", KEY_M)
	var pad := InputEventJoypadButton.new()
	pad.button_index = JOY_BUTTON_START
	InputMap.action_add_event("menu", pad)


func show_title() -> void:
	title = load("res://scripts/title_screen.gd").new()
	add_child(title)
	title.start.connect(_on_title_start)


func _on_title_start(continue_game: bool) -> void:
	if continue_game and GameState.load_game(GameData):
		pass
	else:
		GameState.reset()
	title.queue_free()
	title = null
	overworld = Overworld.new()
	overworld.main = self
	add_child(overworld)
	overworld.load_map(GameState.map_id, GameState.pos, GameState.facing)
	if not continue_game:
		overworld.busy = true
		await Dialogue.say(["Spring has come to Hollowmere.", "Today is the day you become a tamer!",
			"(Talk to people with Enter or Space. Press Esc for your team and to save.)"])
		overworld.busy = false


func back_to_title() -> void:
	if overworld:
		overworld.queue_free()
		overworld = null
	show_title()


## Runs a battle and returns "win", "lose", "caught" or "fled".
func start_battle(enemy_party: Array, wild: bool, opts: Dictionary) -> String:
	overworld.visible = false
	overworld.hud.visible = false
	overworld.process_mode = Node.PROCESS_MODE_DISABLED
	var battle: BattleScene = BattleScene.new(GameState.party, enemy_party, wild, opts)
	add_child(battle)
	var result: String = await battle.finished
	battle.queue_free()
	overworld.process_mode = Node.PROCESS_MODE_INHERIT
	overworld.visible = true
	overworld.hud.visible = true
	return result
