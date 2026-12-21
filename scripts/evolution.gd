class_name Evolution
extends RefCounted
## Branching evolution. Each species may list "evolutions" in creatures.json:
##   {"into": "grovewarden", "level": 12, "loyalty": 70, "time": "day"}
## Conditions: level, loyalty, time ("day"/"night"), weather ("rain"),
## wins (enemies defeated), item (evolves only when that item is used).
## The first entry whose conditions all hold wins, so order sets priority.


## ctx: {"night": bool, "weather": String, "item": String}
## Returns the species to evolve into, or "" if none.
static func ready_into(c: Creature, ctx: Dictionary) -> String:
	for e in c.info().get("evolutions", []):
		if _meets(c, e, ctx):
			return e.into
	return ""


static func _meets(c: Creature, e: Dictionary, ctx: Dictionary) -> bool:
	var item: String = ctx.get("item", "")
	if e.has("item") != (item != ""):
		return false        # item evolutions need the item, the rest never use one
	if e.has("item") and e.item != item:
		return false
	if c.level < int(e.get("level", 0)):
		return false
	if c.loyalty < int(e.get("loyalty", 0)):
		return false
	if c.wins < int(e.get("wins", 0)):
		return false
	if e.has("time") and (e.time == "night") != bool(ctx.get("night", false)):
		return false
	if e.has("weather") and e.weather != ctx.get("weather", "clear"):
		return false
	return true


## Turns c into the species `into`. Keeps damage taken, learns the new form's
## move for the current level. Returns messages to show.
static func evolve(c: Creature, into: String) -> Array:
	var old_name := c.display_name()
	var missing := c.max_hp() - c.hp
	c.species = into
	c.hp = max(1, c.max_hp() - missing)
	var lines := ["%s evolved into %s!" % [old_name, c.info().name]]
	var new_move: Variant = c.info().learnset.get(str(c.level))
	if new_move != null and not c.moves.has(new_move):
		c.moves.append(new_move)
		if c.moves.size() > 4:
			c.moves.pop_front()
		lines.append("%s learned %s!" % [c.display_name(), c.data.moves[new_move].name])
	return lines


## The first form of a species (what hatches from its eggs).
static func base_of(game_data: Node, species: String) -> String:
	for id in game_data.creatures:
		for e in game_data.creatures[id].get("evolutions", []):
			if e.into == species:
				return base_of(game_data, id)
	return species


## Human-readable evolution hints for the field journal.
static func hints(game_data: Node, species: String) -> Array:
	var out: Array = []
	for e in game_data.creatures[species].get("evolutions", []):
		var parts: Array = []
		if e.has("item"):
			parts.append("with a %s" % String(e.item).replace("_", " ").capitalize())
		if e.has("level"):
			parts.append("at Lv %d" % int(e.level))
		if e.has("loyalty"):
			parts.append("with loyalty %d+" % int(e.loyalty))
		if e.has("wins"):
			parts.append("after %d wins" % int(e.wins))
		if e.has("time"):
			parts.append("by " + ("night" if e.time == "night" else "day"))
		if e.has("weather"):
			parts.append("in the " + String(e.weather))
		out.append("Evolves into %s %s." % [game_data.creatures[e.into].name, " ".join(parts)])
	return out
