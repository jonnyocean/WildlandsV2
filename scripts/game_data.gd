extends Node
## Loads all game content from data/*.json. Content changes need no code changes.

var types: Array = []
var beats: Dictionary = {}
var type_colors: Dictionary = {}
var moves: Dictionary = {}
var creatures: Dictionary = {}
var maps: Dictionary = {}
var tiles: Dictionary = {}


func _init() -> void:
	load_all()


func load_all() -> void:
	var t: Dictionary = _read_json("res://data/types.json")
	types = t.types
	beats = t.beats
	type_colors = t.colors
	moves = _read_json("res://data/moves.json")
	creatures = _read_json("res://data/creatures.json")
	tiles = _read_json("res://data/tiles.json")
	maps.clear()
	for id in ["hollowmere", "route1", "healer_hut", "clan_hall", "home"]:
		maps[id] = _read_json("res://data/maps/%s.json" % id)


func _read_json(path: String) -> Variant:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Missing data file: " + path)
		return {}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if parsed == null:
		push_error("Bad JSON in " + path)
		return {}
	return parsed


## 2.0 if move_type beats defender_type, 0.5 if defender_type beats move_type, else 1.0.
func type_multiplier(move_type: String, defender_type: String) -> float:
	var mult := 1.0
	if beats.get(move_type, []).has(defender_type):
		mult *= 2.0
	if beats.get(defender_type, []).has(move_type) and move_type != defender_type:
		mult *= 0.5
	return mult


func type_color(type_name: String) -> Color:
	return Color(type_colors.get(type_name, "#ffffff"))


func battle_texture(species: String) -> Texture2D:
	return load("res://assets/creatures/%s_battle.png" % species)


func icon_texture(species: String) -> Texture2D:
	return load("res://assets/creatures/%s.png" % species)
