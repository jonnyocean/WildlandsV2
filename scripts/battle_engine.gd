class_name BattleEngine
extends RefCounted
## Pure battle rules. No drawing, no input: the battle scene feeds it actions
## and plays back the events it returns.
##
## Events are dictionaries with a "t" key:
##   text {s}            hp {side, hp, max}        focus {side, value}
##   faint {side}        send {side, index}        xp {s}
##   caught {}           need_switch {}            end {result: win|lose|caught|fled}

const MAX_FOCUS := 5
const START_FOCUS := 1

var data: Node
var rng := RandomNumberGenerator.new()
var parties: Array = [[], []]   # [player creatures, enemy creatures]
var active: Array = [0, 0]
var focus: Array = [START_FOCUS, START_FOCUS]
var is_wild := true
var can_run := true
var over := false
var participants: Dictionary = {}  # player party indices that fought the current enemy
var conditions: Array = []          # e.g. ["rain", "night"]: boosts some affinities


func _init(game_data: Node, player_party: Array, enemy_party: Array, wild: bool, seed_value: int = -1,
		battle_conditions: Array = [], first_strike: bool = false) -> void:
	conditions = battle_conditions
	if first_strike:
		focus = [START_FOCUS + 1, 0]
	data = game_data
	parties = [player_party, enemy_party]
	is_wild = wild
	can_run = wild
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	active[0] = first_alive(0)
	participants[active[0]] = true


func first_alive(side: int) -> int:
	for i in parties[side].size():
		if not parties[side][i].is_fainted():
			return i
	return -1


func current(side: int) -> Creature:
	return parties[side][active[side]]


func side_alive(side: int) -> bool:
	return first_alive(side) >= 0


func can_use(side: int, move_id: String) -> bool:
	return focus[side] >= int(data.moves[move_id].cost)


## Damage for one hit; roll is the random factor in [0.85, 1.0].
## Focus-costing moves draw on Intelligence as well as Attack.
func calc_damage(attacker: Creature, defender: Creature, move_id: String, roll: float) -> int:
	var m: Dictionary = data.moves[move_id]
	var power_stat: float = attacker.atk() if int(m.cost) == 0 else (attacker.atk() + attacker.intel()) / 2.0
	var base: float = ((2.0 * attacker.level / 5.0 + 2.0) * float(m.power) * power_stat / max(1, defender.defense())) / 50.0 + 2.0
	var stab := 1.25 if attacker.has_type(m.type) else 1.0
	var mult: float = stab * data.type_multiplier(m.type, defender.types()) * data.condition_boost(m.type, conditions) * roll
	return max(1, int(base * mult))


## Chance of a net throw landing a catch. quality is 0.5 (poor) to 1.5 (perfect).
func catch_chance(target: Creature, quality: float) -> float:
	var hp_frac := float(target.hp) / float(target.max_hp())
	var rate: float = target.info().catch_rate
	return clamp(rate * (1.0 - 0.7 * hp_frac + 0.15) * quality, 0.02, 0.95)


func choose_enemy_move() -> String:
	var me := current(1)
	var foe := current(0)
	var best := ""
	var best_score := -1.0
	for mv in me.moves:
		if not can_use(1, mv):
			continue
		var m: Dictionary = data.moves[mv]
		var score: float = float(m.power) * data.type_multiplier(m.type, foe.types())
		if me.has_type(m.type):
			score *= 1.25
		score *= rng.randf_range(0.8, 1.2)
		if score > best_score:
			best_score = score
			best = mv
	return best if best != "" else me.moves[0]


## Player acts: {"type": "move", "move": id} | {"type": "switch", "index": i}
## | {"type": "net", "quality": q} | {"type": "run"}
func player_action(action: Dictionary) -> Array:
	var ev: Array = []
	if over:
		return ev
	var enemy_move := choose_enemy_move()
	match action.type:
		"run":
			if not can_run:
				ev.append({"t": "text", "s": "You can't run from a clan battle!"})
				return ev
			ev.append({"t": "text", "s": "You got away safely."})
			ev.append({"t": "end", "result": "fled"})
			over = true
			return ev
		"switch":
			_do_switch(0, int(action.index), ev)
			_do_move(1, enemy_move, ev)
		"net":
			if not is_wild:
				ev.append({"t": "text", "s": "You can't net another tamer's creature!"})
				return ev
			if _do_net(float(action.quality), ev):
				return ev
			_do_move(1, enemy_move, ev)
		"move":
			var mv: String = action.move
			if not can_use(0, mv):
				ev.append({"t": "text", "s": "Not enough Focus!"})
				return ev
			var player_first := current(0).spd() >= current(1).spd()
			if current(0).spd() == current(1).spd():
				player_first = rng.randf() < 0.5
			if player_first:
				_do_move(0, mv, ev)
				if not over and not current(1).is_fainted():
					_do_move(1, enemy_move, ev)
			else:
				_do_move(1, enemy_move, ev)
				if not over and not current(0).is_fainted():
					_do_move(0, mv, ev)
	_after_turn(ev)
	return ev


## Called when the player picks a replacement after a faint.
func force_switch(index: int) -> Array:
	var ev: Array = []
	_do_switch(0, index, ev)
	return ev


func _do_switch(side: int, index: int, ev: Array) -> void:
	active[side] = index
	if side == 0:
		participants[index] = true
	ev.append({"t": "send", "side": side, "index": index})
	ev.append({"t": "text", "s": "Go, %s!" % current(side).display_name()})


func _do_net(quality: float, ev: Array) -> bool:
	var target := current(1)
	var chance := catch_chance(target, quality)
	ev.append({"t": "text", "s": "You threw a net!"})
	if rng.randf() < chance:
		ev.append({"t": "caught"})
		ev.append({"t": "text", "s": "Got it! %s is caught in the net!" % target.display_name()})
		ev.append({"t": "end", "result": "caught"})
		over = true
		return true
	ev.append({"t": "text", "s": "Oh no! %s wriggled free!" % target.display_name()})
	return false


func _do_move(side: int, move_id: String, ev: Array) -> void:
	var user := current(side)
	var target := current(1 - side)
	var m: Dictionary = data.moves[move_id]
	var who := ("Wild " if side == 1 and is_wild else ("Foe's " if side == 1 else "")) + user.display_name()
	if side == 0 and user.loyalty < 25 and rng.randf() < 0.2:
		ev.append({"t": "text", "s": "%s doesn't trust you yet and ignored the order..." % user.display_name()})
		return
	ev.append({"t": "text", "s": "%s used %s!" % [who, m.name]})
	var cost := int(m.cost)
	if cost == 0:
		focus[side] = min(MAX_FOCUS, focus[side] + 1)
	else:
		focus[side] -= cost
	ev.append({"t": "focus", "side": side, "value": focus[side]})
	var dmg := calc_damage(user, target, move_id, rng.randf_range(0.85, 1.0))
	var endured := false
	if side == 1 and dmg >= target.hp and target.hp > 1 and target.loyalty >= 70 and rng.randf() < 0.15:
		dmg = target.hp - 1
		endured = true
	target.hp = max(0, target.hp - dmg)
	ev.append({"t": "hp", "side": 1 - side, "hp": target.hp, "max": target.max_hp()})
	if endured:
		ev.append({"t": "text", "s": "%s held on for you!" % target.display_name()})
	var mult: float = data.type_multiplier(m.type, target.types())
	if mult > 1.0:
		ev.append({"t": "text", "s": "It's super effective!"})
	elif mult < 1.0:
		ev.append({"t": "text", "s": "It's not very effective..."})
	if target.is_fainted():
		ev.append({"t": "faint", "side": 1 - side})
		ev.append({"t": "text", "s": "%s fainted!" % target.display_name()})
		if side == 0:
			_award_xp(target, ev)


func _award_xp(defeated: Creature, ev: Array) -> void:
	var amount := int(defeated.info().xp * defeated.level / 5.0 * (1.0 if is_wild else 1.5))
	var alive_participants: Array = []
	for i in participants.keys():
		if not parties[0][i].is_fainted():
			alive_participants.append(i)
	if alive_participants.is_empty():
		return
	var share: int = max(1, amount / alive_participants.size())
	for i in alive_participants:
		var c: Creature = parties[0][i]
		c.wins += 1
		ev.append({"t": "xp", "s": "%s gained %d XP." % [c.display_name(), share]})
		for msg in c.gain_xp(share):
			ev.append({"t": "xp", "s": msg})
		if i == active[0]:
			ev.append({"t": "hp", "side": 0, "hp": c.hp, "max": c.max_hp()})


func _after_turn(ev: Array) -> void:
	if over:
		return
	if current(1).is_fainted():
		var next := first_alive(1)
		if next < 0:
			over = true
			ev.append({"t": "end", "result": "win"})
			return
		active[1] = next
		participants = {active[0]: true}
		ev.append({"t": "send", "side": 1, "index": next})
		ev.append({"t": "text", "s": "Your foe sent out %s!" % current(1).display_name()})
	if current(0).is_fainted():
		if not side_alive(0):
			over = true
			ev.append({"t": "end", "result": "lose"})
			return
		ev.append({"t": "need_switch"})
