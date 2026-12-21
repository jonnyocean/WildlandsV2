extends Node
## Screenshots of each area and a battle, for checking art changes.
##   xvfb-run godot --path . res://tests/art_shots.tscn -- <out_dir>

var out_dir := "/tmp/art_shots"
var main: Node


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	DirAccess.make_dir_recursive_absolute(out_dir)
	_run.call_deferred()


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	get_tree().root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out_dir, name])


func _run() -> void:
	var gs := get_tree().root.get_node("GameState")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(gs.SAVE_PATH))
	main = load("res://scenes/main.tscn").instantiate()
	get_tree().root.add_child(main)
	await wait(0.8)
	gs.reset()
	gs.add_creature(Creature.create(GameData, "mossling", 8))
	gs.set_flag("has_starter")
	gs.map_id = "hollowmere"
	gs.pos = Vector2i(14, 8)
	gs.save_game()
	main._on_title_start(true)
	await wait(0.5)
	var ow: Overworld = main.overworld
	gs.minutes = 10 * 60
	for spot in [["hollowmere", Vector2i(14, 8)], ["route1", Vector2i(19, 12)], ["route2", Vector2i(20, 8)],
			["saltreach", Vector2i(15, 7)], ["gull_isle", Vector2i(12, 8)], ["clan_hall", Vector2i(6, 6)]]:
		ow.load_map(spot[0], spot[1], "down")
		await wait(1.6)
		await shot(spot[0])
	var wild := Creature.create(GameData, "coralyn", 8)
	main.start_battle([wild], true, {"title": "A wild Coralyn appeared!", "conditions": []})
	await wait(2.8)
	await shot("battle")
	get_tree().quit()
