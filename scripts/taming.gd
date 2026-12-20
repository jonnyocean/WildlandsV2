class_name Taming
extends RefCounted
## The taming scene after a net catch. Each approach moves Trust and Fear by
## amounts that depend on the creature's personality (data/personalities.json).
## Trust reaching 100 tames it; Fear reaching 100, or running out of turns, frees it.

const ACTIONS := ["food", "play", "wait", "strength", "soothe"]
const LABELS := {"food": "Offer a berry", "play": "Play", "wait": "Wait calmly", "strength": "Stand tall", "soothe": "Speak softly"}
const MAX_TURNS := 5

var data: Node
var target: Creature
var rng := RandomNumberGenerator.new()
var trust := 0
var fear := 0
var turns := 0
var tried: Dictionary = {}
var result := ""   # "", "tamed", "escaped"


func _init(game_data: Node, creature: Creature, throw_quality: float, seed_value: int = -1) -> void:
	data = game_data
	target = creature
	if seed_value >= 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	# a good throw and a tired creature make it easier to start
	var hp_frac := float(creature.hp) / float(creature.max_hp())
	trust = int(10 + (throw_quality - 0.5) * 20 + (1.0 - hp_frac) * 20)


func hint() -> String:
	return data.personalities[target.personality].hint


## True once the player has seen enough to know its personality.
func personality_known() -> bool:
	return turns >= 2


## Applies one approach and returns the reaction line.
func act(action: String) -> String:
	if result != "":
		return ""
	turns += 1
	var table: Dictionary = data.personalities[target.personality].taming
	var delta: Array = table.get(action, [0, 10])
	# repeating the same approach works less well each time
	var repeat: float = 1.0 / (1.0 + tried.get(action, 0))
	tried[action] = tried.get(action, 0) + 1
	var dt := int(round(delta[0] * repeat)) + rng.randi_range(-3, 3)
	var df := int(delta[1]) + rng.randi_range(-2, 2)
	trust = clampi(trust + max(0, dt), 0, 100)
	fear = clampi(fear + max(0, df), 0, 100)
	var name := target.display_name()
	var line := ""
	if dt >= 25:
		line = "%s really liked that!" % name
	elif dt >= 12:
		line = "%s relaxes a little." % name
	elif df >= 10:
		line = "%s flinches away!" % name
	else:
		line = "%s doesn't react much." % name
	if trust >= 100:
		result = "tamed"
		line += " It nuzzles your hand. %s trusts you now!" % name
	elif fear >= 100 or turns >= MAX_TURNS:
		result = "escaped"
		line += " %s wriggles out of the net and dashes away!" % name
	return line


## Starting loyalty for a tamed creature: calmer taming, more loyal.
func starting_loyalty() -> int:
	return clampi(25 + (100 - fear) / 3 + (MAX_TURNS - turns) * 4, 10, 70)
