extends Node
## Loads all game content from data/*.json. Content changes need no code changes.

var types: Array = []
var beats: Dictionary = {}
var type_colors: Dictionary = {}
var moves: Dictionary = {}
var creatures: Dictionary = {}
var maps: Dictionary = {}
var tiles: Dictionary = {}
var personalities: Dictionary = {}
var weather_boost: Dictionary = {}
var items: Dictionary = {}

const MAP_IDS := ["hollowmere", "route1", "healer_hut", "clan_hall", "home", "research_center", "whispering_hollow",
	"route2", "saltreach", "salt_healer", "tide_hall", "market", "daycare", "gull_isle"]


func _init() -> void:
	load_all()


func load_all() -> void:
	var t: Dictionary = _read_json("res://data/types.json")
	types = t.types
	beats = t.beats
	type_colors = t.colors
	weather_boost = t.get("weather_boost", {})
	personalities = _read_json("res://data/personalities.json")
	moves = _read_json("res://data/moves.json")
	creatures = _read_json("res://data/creatures.json")
	tiles = _read_json("res://data/tiles.json")
	items = _read_json("res://data/items.json")
	maps.clear()
	for id in MAP_IDS:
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


## Multiplier of move_type against every one of the defender's affinities:
## x2 for each it beats, x0.5 for each that beats it.
func type_multiplier(move_type: String, defender_types: Array) -> float:
	var mult := 1.0
	for d in defender_types:
		if beats.get(move_type, []).has(d):
			mult *= 2.0
		if beats.get(d, []).has(move_type) and move_type != d:
			mult *= 0.5
	return mult


## Boost to a move's type from conditions such as "rain" or "night".
func condition_boost(move_type: String, conditions: Array) -> float:
	var mult := 1.0
	for c in conditions:
		mult *= float(weather_boost.get(c, {}).get(move_type, 1.0))
	return mult


func type_color(type_name: String) -> Color:
	return Color(type_colors.get(type_name, "#ffffff"))


func battle_texture(species: String) -> Texture2D:
	return load("res://assets/creatures/%s_battle.png" % species)


func icon_texture(species: String) -> Texture2D:
	return load("res://assets/creatures/%s.png" % species)
