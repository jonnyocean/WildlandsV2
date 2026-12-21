extends Node
## Everything that goes into a save file.

const SAVE_PATH := "user://save.json"
const SAVE_VERSION := 2
const PARTY_MAX := 6

var party: Array = []
var box: Array = []        # the home ranch: creatures beyond the party
var nets := 5
var flags: Dictionary = {}
var seen: Dictionary = {}
var caught: Dictionary = {}
var caught_count := 0      # wild creatures netted (starter not counted)
var map_id := "home"
var pos := Vector2i(4, 4)
var facing := "down"
var minutes := 8 * 60      # time of day, 0..1439
var weather := "clear"     # "clear" or "rain"
var steps := 0
var coins := 0
var items: Dictionary = {}  # item id -> count
var eggs: Array = []       # egg dictionaries from Breeding.make_egg
var daycare: Array = []    # up to two creatures left at the Saltreach daycare
var daycare_steps := 0
var egg_waiting := false   # the daycare keeper has an egg for you
var respawn: Dictionary = {}  # last healer used: {"map", "x", "y"}

const EGGS_MAX := 3


func reset() -> void:
	party = []
	box = []
	nets = 5
	flags = {}
	seen = {}
	caught = {}
	caught_count = 0
	map_id = "home"
	pos = Vector2i(4, 4)
	facing = "down"
	minutes = 8 * 60
	weather = "clear"
	steps = 0
	coins = 0
	items = {}
	eggs = []
	daycare = []
	daycare_steps = 0
	egg_waiting = false
	respawn = {}


func flag(name: String) -> bool:
	return flags.get(name, false)


func set_flag(name: String, value: bool = true) -> void:
	flags[name] = value


func is_night() -> bool:
	var h := minutes / 60
	return h >= 19 or h < 5


## Conditions that change battles and which creatures appear.
func conditions(outdoor: bool) -> Array:
	var c: Array = []
	if outdoor and weather == "rain":
		c.append("rain")
	if is_night():
		c.append("night")
	return c


func party_has_type(t: String) -> Creature:
	for c in party:
		if c.has_type(t):
			return c
	return null


func tamed_count() -> int:
	return caught.size()


func clock_text() -> String:
	return "%02d:%02d" % [minutes / 60, minutes % 60]


## Adds a creature to the party, or to the ranch box if the party is full.
## Returns "party" or "box".
func add_creature(c: Creature) -> String:
	caught[c.species] = true
	seen[c.species] = true
	if party.size() < PARTY_MAX:
		party.append(c)
		return "party"
	box.append(c)
	return "box"


func item_count(id: String) -> int:
	return int(items.get(id, 0))


func add_item(id: String, n: int = 1) -> void:
	items[id] = max(0, item_count(id) + n)
	if items[id] == 0:
		items.erase(id)


## One step of walking: eggs warm up and the daycare looks for an egg.
## Returns the creatures that hatched this step.
func tick_breeding(game_data: Node, rng: RandomNumberGenerator) -> Array:
	var hatched: Array = []
	for e in eggs.duplicate():
		e.steps = int(e.steps) - 1
		if e.steps <= 0:
			eggs.erase(e)
			hatched.append(Breeding.hatch(game_data, e, rng))
	if daycare.size() == 2 and not egg_waiting \
			and Breeding.incompatible_reason(daycare[0], daycare[1]) == "":
		daycare_steps += 1
		if daycare_steps >= Breeding.DAYCARE_STEPS:
			daycare_steps = 0
			egg_waiting = true
	return hatched


func heal_party() -> void:
	for c in party:
		c.heal_full()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"party": party.map(func(c): return c.to_dict()),
		"box": box.map(func(c): return c.to_dict()),
		"nets": nets, "flags": flags, "seen": seen, "caught": caught,
		"caught_count": caught_count, "map": map_id, "x": pos.x, "y": pos.y,
		"facing": facing, "minutes": minutes, "weather": weather, "steps": steps,
		"coins": coins, "items": items, "eggs": eggs,
		"daycare": daycare.map(func(c): return c.to_dict()),
		"daycare_steps": daycare_steps, "egg_waiting": egg_waiting, "respawn": respawn,
	}


func from_dict(d: Dictionary, game_data: Node) -> void:
	reset()
	party = d.get("party", []).map(func(x): return Creature.from_dict(game_data, x))
	box = d.get("box", []).map(func(x): return Creature.from_dict(game_data, x))
	nets = int(d.get("nets", 5))
	flags = d.get("flags", {})
	seen = d.get("seen", {})
	caught = d.get("caught", {})
	caught_count = int(d.get("caught_count", 0))
	map_id = d.get("map", "home")
	pos = Vector2i(int(d.get("x", 4)), int(d.get("y", 4)))
	facing = d.get("facing", "down")
	minutes = int(d.get("minutes", 480))
	weather = d.get("weather", "clear")
	steps = int(d.get("steps", 0))
	coins = int(d.get("coins", 0))
	items = d.get("items", {})
	eggs = d.get("eggs", [])
	daycare = d.get("daycare", []).map(func(x): return Creature.from_dict(game_data, x))
	daycare_steps = int(d.get("daycare_steps", 0))
	egg_waiting = bool(d.get("egg_waiting", false))
	respawn = d.get("respawn", {})
	# first-playable saves used the Grove clan's flags; they carry over as is


func save_game() -> bool:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(to_dict(), "\t"))
	return true


func load_game(game_data: Node) -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	from_dict(parsed, game_data)
	return true
