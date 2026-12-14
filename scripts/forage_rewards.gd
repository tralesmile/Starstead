class_name ForageRewards
extends RefCounted
## Pure rules for "Field notes": one-time rewards for the number of wild-find kinds recorded in the forage journal
## (data/forage_rewards.json), and the lasting "keen eye" chance of picking up two. Claimed ids live in ForageState.

static var _table: Array = []
static var _items: Dictionary = {}

static func table() -> Array:
	if _table.is_empty():
		_table = DataDB.load_json("forage_rewards")
	return _table

static func items() -> Dictionary:
	if _items.is_empty():
		_items = DataDB.load_json("items")
	return _items

static func total_kinds() -> int:
	return ForageJournal.catalogue().size()

## Kinds recorded that the journal page lists.
static func count(found: Dictionary) -> int:
	var n := 0
	for id in ForageJournal.catalogue():
		if found.has(id):
			n += 1
	return n

static func need(row: Dictionary) -> int:
	return total_kinds() if str(row["kinds"]) == "all" else int(row["kinds"])

## The first milestone not yet claimed ({} when all are).
static func next_row(claimed: Dictionary) -> Dictionary:
	for row in table():
		if not claimed.has(row["id"]):
			return row
	return {}

static func keen_chance(claimed: Dictionary) -> float:
	var best := 0.0
	for row in table():
		if claimed.has(row["id"]):
			best = maxf(best, float(row.get("keen", 0.0)))
	return best

## Keen eye: whether the find on this cell today is a double one. The same answer every time for (day, cell).
static func double_find(day: int, cell: Vector2i, chance: float) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([day, cell.x, cell.y, "keen eye"])
	return rng.randf() < chance

static func reward_text(row: Dictionary) -> String:
	var parts: Array = []
	if int(row.get("money", 0)) > 0:
		parts.append("$%d" % int(row["money"]))
	var list: Dictionary = row.get("items", {})
	for id in list:
		parts.append("%s x%d" % [items()[id]["name"], int(list[id])])
	if row.has("keen"):
		parts.append("keen eye (%d%% double finds)" % roundi(float(row["keen"]) * 100.0))
	return ", ".join(parts)

## Pays every reached, unclaimed milestone whose items fit in the bag (the rest wait for a later find).
## Returns {money, message}; items go straight into the bag.
static func claim(state: ForageState, bag: Inventory) -> Dictionary:
	var money := 0
	var lines: Array = []
	var got := count(state.found)
	for row in table():
		if state.claimed.has(row["id"]) or got < need(row):
			continue
		var list: Dictionary = row.get("items", {})
		var trial := Inventory.new(bag.slots.size(), bag.stack_limits)
		trial.from_array(bag.to_array())
		var fits := true
		for id in list:
			if trial.add(id, int(list[id])) > 0:
				fits = false
		if not fits:
			continue
		for id in list:
			bag.add(id, int(list[id]))
		money += int(row.get("money", 0))
		state.claimed[row["id"]] = true
		lines.append("Field notes, %d kinds: %s" % [need(row), reward_text(row)])
	return {"money": money, "message": "\n".join(lines)}

## A wild find was just taken (one already in the bag): records it, adds the keen-eye extra and pays milestones.
## extra_chance (Field craft) adds to the keen-eye chance. Returns {n (how many were picked up), money, message}.
static func pickup(state: ForageState, bag: Inventory, id: String, day: int, cell: Vector2i, extra_chance: float = 0.0) -> Dictionary:
	var n := 1
	if double_find(day, cell, keen_chance(state.claimed) + extra_chance) and bag.add(id, 1) == 0:
		n = 2
	state.discover(QualityMath.base_id(id))
	var out := claim(state, bag)
	out["n"] = n
	return out

## The journal's progress line: {text, fill 0..1}.
static func progress(state: ForageState) -> Dictionary:
	var got := count(state.found)
	var row := next_row(state.claimed)
	var keen := keen_chance(state.claimed)
	var eye := "" if keen <= 0.0 else "   [Keen eye %d%%]" % roundi(keen * 100.0)
	if row.is_empty():
		return {"text": "Field notes complete" + eye, "fill": 1.0}
	var want := need(row)
	if got >= want:
		return {"text": "Reward ready, paid on your next find (keep bag room): " + reward_text(row), "fill": 1.0}
	return {"text": "%d/%d  Next: %s%s" % [got, want, reward_text(row), eye], "fill": float(got) / float(want)}
