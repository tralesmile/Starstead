class_name HomeSecurity
extends RefCounted
## Pure rules for the night thief who now and then tries your own buildings, and what keeps them out:
## a guard dog's kennel, door bolts, lamp posts; a strongbox keeps your cash out of reach. Numbers in data/security.json.

static func rules() -> Dictionary:
	return DataDB.load_json("security")

static func census(placed: Dictionary, bolts: Dictionary) -> Dictionary:
	var out := {"pieces": placed.size(), "bolts": bolts.size(), "kennels": 0, "boxes": 0, "lamps": 0}
	for c in placed:
		match String(placed[c]):
			"kennel": out["kennels"] += 1
			"strongbox": out["boxes"] += 1
			"lamp": out["lamps"] += 1
	return out

## The chance that a visit ends with the thief turned away.
static func stop_chance(r: Dictionary, c: Dictionary) -> float:
	var through := 1.0
	if int(c["kennels"]) > 0:
		through *= 1.0 - float(r["dog"])
	for i in mini(int(c["bolts"]), int(r["max_bolts"])):
		through *= 1.0 - float(r["bolt"])
	through *= 1.0 - float(r["lamp"]) * mini(int(c["lamps"]), int(r["max_lamps"]))
	return 1.0 - through

## Does anyone come tonight? `last` is the day of the previous visit (0 = never), `roll` is 0..1.
static func visits(r: Dictionary, day: int, last: int, pieces: int, roll: float) -> bool:
	if day < int(r["first_day"]) or pieces < int(r["min_pieces"]):
		return false
	if last > 0 and day - last < int(r["gap_days"]):
		return false
	return roll < float(r["chance"])

## What happens on a visit: {"by": "dog"|"bolt"|"lamp"|"" (nobody stopped them), "cash", "item", "n", "reward"}.
static func visit(r: Dictionary, c: Dictionary, money: int, stock: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var out := {"by": "", "cash": 0, "item": "", "n": 0, "reward": 0}
	if int(c["kennels"]) > 0 and rng.randf() < float(r["dog"]):
		out["by"] = "dog"
		out["reward"] = rng.randi_range(int(r["reward"][0]), int(r["reward"][1]))
		return out
	for i in mini(int(c["bolts"]), int(r["max_bolts"])):
		if rng.randf() < float(r["bolt"]):
			out["by"] = "bolt"
			return out
	if rng.randf() < float(r["lamp"]) * mini(int(c["lamps"]), int(r["max_lamps"])):
		out["by"] = "lamp"
		return out
	if int(c["boxes"]) == 0:
		out["cash"] = clampi(int(money * float(r["loss_frac"])), 0, int(r["max_loss"]))
	if int(out["cash"]) == 0:   # nothing in the purse to take: they help themselves to the shop shelves
		var ids := stock.keys()
		ids.sort()
		if not ids.is_empty():
			var id: String = ids[rng.randi_range(0, ids.size() - 1)]
			out["item"] = id
			out["n"] = mini(int(stock[id]), int(r["goods"]))
	return out

## Morning banner: [title, line, good news].
static func report(v: Dictionary, c: Dictionary, item_name: String) -> Array:
	match String(v["by"]):
		"dog":
			return ["Your dog chased off a thief!", "They dropped $%d running for it." % int(v["reward"]), true]
		"bolt":
			return ["Someone tried your door in the night", "The bolt held. Boot prints lead away.", true]
		"lamp":
			return ["A prowler kept out of the lamplight", "Your lamps put them off. Boot prints lead away.", true]
	var lost := ""
	if int(v["cash"]) > 0:
		lost = "$%d is missing." % int(v["cash"])
	elif int(v["n"]) > 0:
		lost = "%d x %s gone from your shop." % [int(v["n"]), item_name]
	else:
		return ["A thief found nothing to take", "Your strongbox stayed shut. Boot prints lead away.", true]
	var tip := "A kennel, a door bolt or a strongbox would help."
	if int(c["kennels"]) > 0:
		tip = "A door bolt or a strongbox would help." if int(c["boxes"]) == 0 else "A door bolt would help."
	elif int(c["boxes"]) > 0:
		tip = "A kennel or a door bolt would help."
	return ["A thief came in the night", lost + " " + tip, false]

## Boot prints along a walked path: [[position, direction]], one every `gap` px, left and right in turn.
static func prints(path: PackedVector2Array, gap: float = 13.0) -> Array:
	var out := []
	var total := MatchWalk.length(path)
	var d := gap * 0.5
	var side := 1.0
	while d < total:
		var at := MatchWalk.point_at(path, d)
		var dir := (MatchWalk.point_at(path, d + 1.0) - MatchWalk.point_at(path, d - 1.0)).normalized()
		out.append([at + Vector2(-dir.y, dir.x) * 3.5 * side, dir])
		side = -side
		d += gap
	return out
