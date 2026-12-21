class_name Breeding
extends RefCounted
## Breeding at the Saltreach daycare. Two creatures that share an egg group
## make an egg. The egg hatches into the first form of one parent's line and
## inherits Potential, a personality and one move from the parents.

const BRED_VARIANT_ODDS := 64     # 1 in 64 bred creatures has a rare color
const VARIANT_PARENT_ODDS := 16   # better odds if a parent is a variant
const EGG_STEPS := 250            # steps to hatch an egg
const DAYCARE_STEPS := 150        # steps for the daycare to find an egg


## "" when a and b can breed, otherwise the reason they can't.
static func incompatible_reason(a: Creature, b: Creature) -> String:
	var ga: String = a.info().get("egg_group", "none")
	var gb: String = b.info().get("egg_group", "none")
	if ga == "none" or gb == "none":
		return "%s doesn't seem interested in eggs." % (a.display_name() if ga == "none" else b.display_name())
	if ga != gb:
		return "%s and %s don't get along well enough." % [a.display_name(), b.display_name()]
	return ""


static func make_egg(game_data: Node, a: Creature, b: Creature, rng: RandomNumberGenerator) -> Dictionary:
	var parent: Creature = a if rng.randf() < 0.5 else b
	var other: Creature = b if parent == a else a
	var pot: int = max(a.potential, b.potential)
	if pot < 5 and rng.randf() < 0.25:
		pot += 1
	var odds := VARIANT_PARENT_ODDS if (a.variant or b.variant) else BRED_VARIANT_ODDS
	var base := Evolution.base_of(game_data, parent.species)
	# the other parent passes on a move the baby wouldn't learn by itself yet
	var start_moves: Array = Creature.moves_known_at(game_data, base, 1)
	var passed := ""
	for m in other.moves:
		if not start_moves.has(m):
			passed = m
	return {"species": base, "potential": pot,
		"personality": (a if rng.randf() < 0.5 else b).personality,
		"move": passed, "variant": rng.randi_range(1, odds) == 1, "steps": EGG_STEPS}


static func hatch(game_data: Node, egg: Dictionary, rng: RandomNumberGenerator) -> Creature:
	var c := Creature.create(game_data, egg.species, 1, rng)
	c.potential = int(egg.potential)
	c.personality = egg.personality
	c.variant = bool(egg.variant)
	c.loyalty = 50   # it knows you from the moment it hatched
	var m: String = egg.get("move", "")
	if m != "" and game_data.moves.has(m) and not c.moves.has(m):
		c.moves.append(m)
		if c.moves.size() > 4:
			c.moves.pop_front()
	c.heal_full()
	return c
