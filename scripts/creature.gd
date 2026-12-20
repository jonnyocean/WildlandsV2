class_name Creature
extends RefCounted
## One creature the player or a trainer owns, or a wild one in battle.
## Attributes: Health, Attack, Defense, Speed, Intelligence (species base stats,
## scaled by level and Potential, nudged by personality), plus Loyalty and Potential.

const WILD_VARIANT_ODDS := 256   # 1 in 256 wild creatures has a rare color
const PERSONALITIES := ["aggressive", "timid", "playful", "stubborn", "loyal", "curious", "lazy"]

var species: String
var nickname: String = ""
var level: int = 1
var xp: int = 0
var hp: int = 1
var loyalty: int = 20        # 0..100
var potential: int = 3       # 1..5 stars
var personality: String = "loyal"
var moves: Array = []
var wins: int = 0            # enemies this creature helped defeat (some evolutions need them)
var variant: bool = false    # rare color variant
var data: Node


static func create(game_data: Node, species_id: String, lvl: int, rng: RandomNumberGenerator = null) -> Creature:
	var r := rng if rng else RandomNumberGenerator.new()
	if rng == null:
		r.randomize()
	var c := Creature.new()
	c.data = game_data
	c.species = species_id
	c.level = lvl
	c.xp = Creature.xp_for_level(lvl)
	c.potential = r.randi_range(1, 5)
	c.personality = PERSONALITIES[r.randi_range(0, PERSONALITIES.size() - 1)]
	c.moves = c.moves_for_level(lvl)
	c.hp = c.max_hp()
	c.variant = r.randi_range(1, Creature.WILD_VARIANT_ODDS) == 1
	return c


static func xp_for_level(lvl: int) -> int:
	return int(pow(lvl, 3) * 0.8)


func info() -> Dictionary:
	return data.creatures[species]


func display_name() -> String:
	return nickname if nickname != "" else info().name


func types() -> Array:
	return info().types


func type_label() -> String:
	return "/".join(types())


func has_type(t: String) -> bool:
	return types().has(t)


func _personality_mod(key: String) -> float:
	return float(data.personalities.get(personality, {}).get("stats", {}).get(key, 1.0))


func _growth() -> float:
	return 0.92 + 0.04 * potential


func _stat(key: String) -> int:
	return int(info().stats[key] * 2.0 * level / 50.0 * _growth() * _personality_mod(key)) + 5


func max_hp() -> int:
	return int(info().stats.hp * 2.0 * level / 50.0 * _growth() * _personality_mod("hp")) + level + 10


func atk() -> int:
	return _stat("atk")


func defense() -> int:
	return _stat("def")


func spd() -> int:
	return _stat("spd")


func intel() -> int:
	return _stat("int")


func is_fainted() -> bool:
	return hp <= 0


func heal_full() -> void:
	hp = max_hp()


func add_loyalty(amount: int) -> void:
	var mult := float(data.personalities.get(personality, {}).get("loyalty_gain", 1.0))
	loyalty = clampi(loyalty + int(round(amount * mult)), 0, 100)


func stars() -> String:
	return "*".repeat(potential)


## The last four moves learned at or below lvl.
func moves_for_level(lvl: int) -> Array:
	return Creature.moves_known_at(data, species, lvl)


## The last four moves a species knows at lvl.
static func moves_known_at(game_data: Node, species_id: String, lvl: int) -> Array:
	var learnset: Dictionary = game_data.creatures[species_id].learnset
	var learned: Array = []
	var levels: Array = learnset.keys().map(func(k): return int(k))
	levels.sort()
	for l in levels:
		if l <= lvl:
			learned.append(learnset[str(l)])
	return learned.slice(max(0, learned.size() - 4))


## Adds xp, returns the list of messages for level ups and new moves.
func gain_xp(amount: int) -> Array:
	var messages: Array = []
	xp += amount
	while level < 100 and xp >= Creature.xp_for_level(level + 1):
		var old_max := max_hp()
		level += 1
		hp += max_hp() - old_max
		messages.append("%s grew to level %d!" % [display_name(), level])
		var new_move: Variant = info().learnset.get(str(level))
		if new_move != null and not moves.has(new_move):
			moves.append(new_move)
			if moves.size() > 4:
				var forgot: String = moves.pop_front()
				messages.append("%s forgot %s." % [display_name(), data.moves[forgot].name])
			messages.append("%s learned %s!" % [display_name(), data.moves[new_move].name])
	return messages


func to_dict() -> Dictionary:
	return {"species": species, "nickname": nickname, "level": level, "xp": xp, "hp": hp,
		"loyalty": loyalty, "potential": potential, "personality": personality, "moves": moves,
		"wins": wins, "variant": variant}


static func from_dict(game_data: Node, d: Dictionary) -> Creature:
	var c := Creature.new()
	c.data = game_data
	c.species = d.species
	c.nickname = d.get("nickname", "")
	c.level = int(d.level)
	c.xp = int(d.xp)
	c.hp = int(d.hp)
	# saves from the first playable stored "bond" instead of loyalty
	c.loyalty = int(d.get("loyalty", 20 + int(d.get("bond", 0)) * 5))
	c.potential = int(d.get("potential", 3))
	c.personality = d.get("personality", "loyal")
	c.wins = int(d.get("wins", 0))
	c.variant = bool(d.get("variant", false))
	c.moves = d.moves.filter(func(m): return game_data.moves.has(m))
	if c.moves.is_empty():
		c.moves = c.moves_for_level(c.level)
	return c
