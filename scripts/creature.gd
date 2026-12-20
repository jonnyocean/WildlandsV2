class_name Creature
extends RefCounted
## One creature the player or a trainer owns, or a wild one in battle.

var species: String
var nickname: String = ""
var level: int = 1
var xp: int = 0
var hp: int = 1
var bond: int = 0
var moves: Array = []
var data: Node


static func create(game_data: Node, species_id: String, lvl: int) -> Creature:
	var c := Creature.new()
	c.data = game_data
	c.species = species_id
	c.level = lvl
	c.xp = Creature.xp_for_level(lvl)
	c.moves = c.moves_for_level(lvl)
	c.hp = c.max_hp()
	return c


static func xp_for_level(lvl: int) -> int:
	return int(pow(lvl, 3) * 0.8)


func info() -> Dictionary:
	return data.creatures[species]


func display_name() -> String:
	return nickname if nickname != "" else info().name


func type_name() -> String:
	return info().type


func _stat(key: String) -> int:
	return int(info().stats[key] * 2.0 * level / 50.0) + 5


func max_hp() -> int:
	return int(info().stats.hp * 2.0 * level / 50.0) + level + 10


func atk() -> int:
	return _stat("atk")


func defense() -> int:
	return _stat("def")


func spd() -> int:
	return _stat("spd")


func is_fainted() -> bool:
	return hp <= 0


func heal_full() -> void:
	hp = max_hp()


## The last four moves learned at or below lvl.
func moves_for_level(lvl: int) -> Array:
	var learned: Array = []
	var levels: Array = info().learnset.keys().map(func(k): return int(k))
	levels.sort()
	for l in levels:
		if l <= lvl:
			learned.append(info().learnset[str(l)])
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
	return {"species": species, "nickname": nickname, "level": level, "xp": xp,
		"hp": hp, "bond": bond, "moves": moves}


static func from_dict(game_data: Node, d: Dictionary) -> Creature:
	var c := Creature.new()
	c.data = game_data
	c.species = d.species
	c.nickname = d.get("nickname", "")
	c.level = int(d.level)
	c.xp = int(d.xp)
	c.hp = int(d.hp)
	c.bond = int(d.get("bond", 0))
	c.moves = d.moves
	return c
