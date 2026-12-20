class_name VillageServices
extends RefCounted
## Village features the overworld hands off to: clan leaders, the market,
## the daycare, ship travel, the bag, evolution and hatching.
## Each takes the Overworld so it can reach the map, the HUD and battles.


# ------------------------------------------------------------------ clan leaders

## How far the player is toward a leader's trial.
static func trial_progress(trial: Dictionary) -> int:
	match trial.get("kind", "tamed"):
		"affinities":
			var seen: Dictionary = {}
			for c in GameState.party:
				for t in c.types():
					seen[t] = true
			return seen.size()
		_:
			return GameState.caught_count


static func trial_text(trial: Dictionary, have: int) -> String:
	match trial.get("kind", "tamed"):
		"affinities":
			return "(Different affinities on your team: %d of %d)" % [have, int(trial.count)]
		_:
			return "(Wild creatures tamed: %d of %d)" % [have, int(trial.count)]


static func leader(ow: Overworld, d: Dictionary) -> void:
	var L: Dictionary = d.leader
	if GameState.flag(L.flag):
		await Dialogue.say(d.after)
		return
	await Dialogue.say(d.dialog)
	if L.has("requires") and not GameState.flag(L.requires):
		await Dialogue.say(["Earn your first clan insignia, then come and see me."])
		return
	var have := trial_progress(L.trial)
	if have < int(L.trial.count):
		var lines: Array = d.trial.duplicate()
		lines.append(trial_text(L.trial, have))
		await Dialogue.say(lines)
		return
	await Dialogue.say(d.challenge)
	var team: Array = []
	for t in L.team:
		var c := Creature.create(GameData, t[0], int(t[1]))
		c.loyalty = 80
		c.variant = false
		team.append(c)
	var result: String = await ow.main.start_battle(team, false, {"title": "Clan leader %s wants to battle!" % L.name,
		"conditions": GameState.conditions(false)})
	if result == "win":
		GameState.set_flag(L.flag)
		for c in GameState.party:
			c.add_loyalty(5)
		var coins := int(L.get("coins", 0))
		GameState.coins += coins
		var lines: Array = L.win.duplicate()
		lines.insert(lines.size() - 1, "You got %d coins." % coins)
		await Dialogue.say(lines)
		await check_evolutions(ow)
		GameState.save_game()
	else:
		await ow._after_loss()
	ow._update_hud()


static func insignia_count() -> int:
	var n := 0
	for f in ["beat_rowan", "beat_marin"]:
		if GameState.flag(f):
			n += 1
	return n


# ------------------------------------------------------------------ evolution

static func evolution_context(ow: Overworld, item: String = "") -> Dictionary:
	var outdoor: bool = ow.map.get("outdoor", false)
	return {"night": GameState.is_night(), "weather": GameState.weather if outdoor else "clear", "item": item}


## Offers every party creature that is ready the chance to evolve.
static func check_evolutions(ow: Overworld) -> void:
	for c in GameState.party:
		var into := Evolution.ready_into(c, evolution_context(ow))
		if into != "":
			await offer_evolution(c, into)


static func offer_evolution(c: Creature, into: String) -> bool:
	var pick: int = await Dialogue.choose("%s is glowing... Let it evolve?" % c.display_name(), ["Let it evolve", "Not now"])
	if pick != 0:
		await Dialogue.say(["%s settles down. Maybe another time." % c.display_name()])
		return false
	var lines := Evolution.evolve(c, into)
	GameState.seen[into] = true
	GameState.caught[into] = true
	await Dialogue.say(lines)
	return true


# ------------------------------------------------------------------ market

static func shop(ow: Overworld, d: Dictionary) -> void:
	await Dialogue.say(d.dialog)
	while true:
		var opts: Array = []
		for s in d.stock:
			opts.append("%s  (%d coins)" % [s.name, int(s.price)])
		opts.append("Leave")
		var pick: int = await Dialogue.choose("You have %d coins. What would you like?" % GameState.coins, opts)
		if pick >= d.stock.size():
			break
		var s: Dictionary = d.stock[pick]
		if GameState.coins < int(s.price):
			await Dialogue.say(["Sorry, you don't have enough coins for that.",
				"Wild creatures you defeat leave coins behind. Clan leaders pay well too."])
			continue
		GameState.coins -= int(s.price)
		if s.item == "nets":
			GameState.nets += int(s.qty)
		else:
			GameState.add_item(s.item, int(s.qty))
		await Dialogue.say(["You bought %s. Thank you!" % s.name])
		ow._update_hud()
	await Dialogue.say(["Come again!"])


# ------------------------------------------------------------------ daycare

static func daycare(ow: Overworld, d: Dictionary) -> void:
	if GameState.egg_waiting and GameState.daycare.size() == 2:
		if GameState.eggs.size() >= GameState.EGGS_MAX:
			await Dialogue.say(["Your two found an egg! But you're carrying all the eggs you can.",
				"Walk around a bit and let one hatch first."])
		else:
			GameState.eggs.append(Breeding.make_egg(GameData, GameState.daycare[0], GameState.daycare[1], ow.rng))
			GameState.egg_waiting = false
			await Dialogue.say(["Oh, you're back! Your two found an EGG!",
				"Keep it with you. It will hatch as you walk around."])
	await Dialogue.say(d.dialog)
	while true:
		var opts: Array = []
		var acts: Array = []
		if GameState.daycare.size() < 2 and GameState.party.size() > 1:
			opts.append("Leave a creature")
			acts.append("leave")
		if GameState.daycare.size() > 0:
			opts.append("Take one back")
			acts.append("take")
		opts.append("How are they doing?")
		acts.append("check")
		opts.append("Goodbye")
		acts.append("bye")
		var pick: int = await Dialogue.choose("At the daycare: %s" % _daycare_names(), opts)
		match acts[pick]:
			"leave":
				var i := await pick_creature(GameState.party, "Who will stay with us?")
				if i >= 0:
					var c: Creature = GameState.party[i]
					GameState.party.remove_at(i)
					GameState.daycare.append(c)
					GameState.daycare_steps = 0
					await Dialogue.say(["We'll take good care of %s." % c.display_name()])
			"take":
				var i := await pick_creature(GameState.daycare, "Who are you picking up?")
				if i >= 0:
					var c: Creature = GameState.daycare[i]
					GameState.daycare.remove_at(i)
					GameState.daycare_steps = 0
					GameState.egg_waiting = false
					var where := GameState.add_creature(c)
					await Dialogue.say(["%s is happy to see you!" % c.display_name() if where == "party" else
						"Your team is full, so %s went to your home ranch." % c.display_name()])
			"check":
				if GameState.daycare.size() < 2:
					await Dialogue.say(["Leave two creatures with us. If they get along, an egg may turn up."])
				else:
					var why := Breeding.incompatible_reason(GameState.daycare[0], GameState.daycare[1])
					await Dialogue.say([why if why != "" else "Those two get along very well! Take a walk and come back."])
			_:
				break
	GameState.save_game()


static func _daycare_names() -> String:
	if GameState.daycare.is_empty():
		return "nobody yet"
	return " and ".join(GameState.daycare.map(func(c): return c.display_name()))


## Lets the player pick one creature from list. Returns its index, or -1.
static func pick_creature(list: Array, prompt: String) -> int:
	var opts: Array = list.map(func(c): return "%s Lv%d" % [c.display_name(), c.level])
	opts.append("Cancel")
	var pick: int = await Dialogue.choose(prompt, opts)
	return pick if pick < list.size() else -1


# ------------------------------------------------------------------ ships

static func ship(ow: Overworld, d: Dictionary) -> void:
	await Dialogue.say(d.dialog)
	var s: Dictionary = d.ship
	var pick: int = await Dialogue.choose(s.ask, ["Set sail", "Not yet"])
	if pick != 0:
		return
	await Dialogue.say(["The Saltgull's sails fill with wind..."])
	await ow._do_warp({"to": s.to, "tx": s.tx, "ty": s.ty, "facing": s.get("facing", "down")})
	ow.busy = true


# ------------------------------------------------------------------ bag and eggs

static func item_name(id: String) -> String:
	return GameData.items.get(id, {}).get("name", id.capitalize())


static func open_bag(ow: Overworld) -> void:
	var lines := ["Coins: %d   Nets: %d" % [GameState.coins, GameState.nets]]
	for e in GameState.eggs:
		lines.append("An egg. " + ("It's wobbling! Almost there." if int(e.steps) < 60 else "It feels warm."))
	await Dialogue.say(lines)
	var ids: Array = GameState.items.keys()
	if ids.is_empty():
		await Dialogue.say(["No special items in your bag yet. The Saltreach market sells some."])
		return
	var opts: Array = ids.map(func(i): return "%s x%d" % [item_name(i), GameState.item_count(i)])
	opts.append("Close")
	var pick: int = await Dialogue.choose("Use which item?", opts)
	if pick >= ids.size():
		return
	var id: String = ids[pick]
	await Dialogue.say([GameData.items.get(id, {}).get("desc", "")])
	var who := await pick_creature(GameState.party, "Use the %s on whom?" % item_name(id))
	if who < 0:
		return
	var c: Creature = GameState.party[who]
	var into := Evolution.ready_into(c, evolution_context(ow, id))
	if into == "":
		await Dialogue.say(["%s sniffs the %s, but nothing happens." % [c.display_name(), item_name(id)]])
		return
	if await offer_evolution(c, into):
		GameState.add_item(id, -1)
		GameState.save_game()


static func hatch(ow: Overworld, c: Creature) -> void:
	var where := GameState.add_creature(c)
	await Dialogue.say(["Oh? Your egg is moving...", "A %s hatched!%s" % [c.display_name(),
		" Its colors are unusual. A rare variant!" if c.variant else ""],
		"It joined your team." if where == "party" else "Your team is full, so it went to your home ranch."])
	GameState.save_game()
