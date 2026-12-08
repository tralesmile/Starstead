class_name FreightContracts
extends RefCounted
## Pure rules of the post-game freight contract board (data/contracts.json): every day clients on different
## worlds post bulk orders at a premium over the best freight price. You take up to two, fill them bit by bit
## from your crates, home chest and bag, and are paid when the last unit lands. A late order pays only a cut of
## the freight price for what arrived and costs a little standing; standing unlocks bigger, better-paid orders.
## Anything a shop sells is never ordered (TradeModel.tradeable), so there is no buy-and-resell loop.

const FIELD_RATE := 8.0    # crop units a day a worked field can manage

# --- window layout (pure, so tests can check it against the 640x360 screen) ---
const PANEL := Rect2(48, 30, 544, 300)
const ROW_H := 40.0

static func offer_rect(i: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(8, 46 + i * (ROW_H + 2)), Vector2(PANEL.size.x - 16, ROW_H))

static func active_rect(i: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(8, 186 + i * (ROW_H + 2)), Vector2(PANEL.size.x - 16, ROW_H))

static func button_rect(row: Rect2) -> Rect2:
	return Rect2(Vector2(row.end.x - 82, row.position.y + 8), Vector2(76, row.size.y - 16))

# --- data ---
static var _cache: Dictionary = {}

static func data() -> Dictionary:
	if _cache.is_empty():
		_cache = DataDB.load_json("contracts")
	return _cache

static func tier_for(points: int) -> int:
	var t := 0
	for i in data()["tiers"].size():
		if points >= int(data()["tiers"][i]["points"]):
			t = i
	return t

static func client(id: String) -> Dictionary:
	for c in data()["clients"]:
		if String(c["id"]) == id:
			return c
	return {}

## The item ids that count towards an order for `good` (silver and gold produce count too).
static func accepted_ids(good: String) -> Array:
	var items := TradeModel._db("items")
	return [good, good + "_silver", good + "_gold"].filter(func(id) -> bool: return items.has(id))

## The best one unit fetches on an ordinary standing order.
static func freight_value(good: String) -> float:
	var best := 0.0
	for m in FreightModel.data()["markets"]:
		best = maxf(best, FreightModel.unit_value(String(m), good))
	return best

## What the player can get hold of: {good: {rate (units a day), lead (days before the first)}}.
## built = outposts built, animals = tamed animal dicts, day = today.
static func sources(built: Dictionary, animals: Array, day: int) -> Dictionary:
	var out := {}
	var season := ((maxi(day, 1) - 1) / GameClock.DAYS_PER_SEASON) % 4
	var crops := TradeModel._db("crops")
	for id in crops:
		var lead := int(crops[id]["grow_days"])
		var later := ((maxi(day, 1) - 1 + lead + 1) / GameClock.DAYS_PER_SEASON) % 4
		if TradeModel.in_season(id, season) and TradeModel.in_season(id, later):
			out[id] = {"rate": FIELD_RATE, "lead": lead}
	var herd := {}
	for a in animals:
		var kind := String(a.get("id", ""))
		herd[kind] = int(herd.get(kind, 0)) + 1
	var kinds: Dictionary = TradeModel._db("animals").get("animals", {})
	for kind in herd:
		var res: Dictionary = kinds.get(kind, {}).get("resource", {})
		if not res.is_empty():
			var item := String(res["item"])
			var rate := float(herd[kind]) / maxf(float(res["days"]), 1.0) + float(out.get(item, {}).get("rate", 0.0))
			out[item] = {"rate": rate, "lead": 1}
	var machines: Dictionary = TradeModel._db("artisan")["machines"]
	var made := {}
	for m in ["jar", "press", "loom"]:
		for r in machines[m]["recipes"]:
			var from := String(r["in"])
			var good := String(r["out"])
			if not out.has(from) or made.has(good):
				continue
			made[good] = {"rate": 1.0 / (float(r["days"]) * (0.5 if m == "jar" else 1.0)),
				"lead": int(out[from]["lead"]) + int(r["days"])}
	out.merge(made)
	for site in FreightModel.outpost_ids():
		if not built.has(site):
			continue
		var y: Dictionary = FreightModel.outpost(site)["yields"]
		for id in y:
			var had: float = float(out.get(id, {}).get("rate", 0.0))
			out[id] = {"rate": had + float(y[id]), "lead": 0}
	for id in out.keys():
		if not TradeModel.tradeable(id):
			out.erase(id)
	return out

## Today's board: the same answer all day for the same outposts, herd and standing.
## Each offer is {key, client, good, n, days, pay}.
static func offers(day: int, built: Dictionary, animals: Array, points: int) -> Array:
	var tier: Dictionary = data()["tiers"][tier_for(points)]
	var src := sources(built, animals, day)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("contracts:%d" % day)
	var clients: Array = data()["clients"].duplicate()
	var used := {}
	var out: Array = []
	while out.size() < int(data()["offers"]) and not clients.is_empty():
		var c: Dictionary = clients.pop_at(rng.randi_range(0, clients.size() - 1))
		var pool: Array = []
		var own: Dictionary = FreightModel.outpost(String(c["site"])).get("yields", {})
		for id in src:
			if not used.has(id) and not own.has(id):   # nobody orders what their own world digs up
				pool.append(id)
		if pool.is_empty():
			continue
		pool.sort()
		var good: String = pool[rng.randi_range(0, pool.size() - 1)]
		used[good] = true
		var rate: float = src[good]["rate"]
		var lead: int = src[good]["lead"]
		var price := FreightModel.price_of(good)
		var most := mini(int(data()["max_units"]), floori(rate * maxi(1, int(data()["max_days"]) - lead - 1)))
		var n := clampi(roundi(float(tier["target"]) * rng.randf_range(0.8, 1.2) / price), 1, maxi(1, most))
		var days := mini(int(data()["max_days"]), maxi(int(tier["days"]), lead + ceili(n / rate) + 1))
		var pay := roundi(freight_value(good) * n * (100 + int(tier["premium"])) / 100.0)
		out.append({"key": "%d:%s" % [day, c["id"]], "client": String(c["id"]), "good": good, "n": n, "days": days, "pay": pay})
	return out

# --- saved state ---
var active: Array = []         # accepted offers plus {done, due}
var taken: Dictionary = {}     # offer key -> day, so a slot is signed once
var points := 0
var completed := 0

func tier() -> int:
	return tier_for(points)

func tier_name() -> String:
	return String(data()["tiers"][tier()]["name"])

## "" or "taken", "full".
func why_not_accept(offer: Dictionary) -> String:
	if taken.has(offer["key"]):
		return "taken"
	return "full" if active.size() >= int(data()["max_active"]) else ""

## The order is due at the end of day `day + days - 1`.
func accept(offer: Dictionary, day: int) -> bool:
	if why_not_accept(offer) != "":
		return false
	var c := offer.duplicate()
	c["done"] = 0
	c["due"] = day + int(offer["days"]) - 1
	active.append(c)
	taken[offer["key"]] = day
	return true

## Units you could hand over right now.
static func stock(good: String, bag: Inventory, chest: Inventory, crates: Dictionary) -> int:
	var n := 0
	for id in accepted_ids(good):
		n += bag.count(id) + chest.count(id)
		for site in crates:
			n += int(crates[site].get(id, 0))
	return n

## Hands over what you have, up to what is still owed: crates first, then the chest, then the bag.
## Returns {moved, pay, finished}; the caller adds the pay.
func deliver(i: int, bag: Inventory, chest: Inventory, crates: Dictionary) -> Dictionary:
	if i < 0 or i >= active.size():
		return {"moved": 0, "pay": 0, "finished": false}
	var c: Dictionary = active[i]
	var owed := int(c["n"]) - int(c["done"])
	var start := owed
	var ids := accepted_ids(c["good"])
	for id in ids:
		for site in crates:
			var take := mini(owed, int(crates[site].get(id, 0)))
			if take > 0:
				crates[site][id] = int(crates[site][id]) - take
				if int(crates[site][id]) <= 0:
					crates[site].erase(id)
				owed -= take
	for inv in [chest, bag]:
		for id in ids:
			var take := mini(owed, (inv as Inventory).count(id))
			if take > 0 and (inv as Inventory).remove(id, take):
				owed -= take
	c["done"] = int(c["n"]) - owed
	var pay := 0
	if owed <= 0:
		pay = int(c["pay"])
		points += 1
		completed += 1
		active.remove_at(i)
	return {"moved": start - owed, "pay": pay, "finished": owed <= 0}

## Called with the new day: drops late orders. Returns {expired, salvage}.
func day_tick(day: int) -> Dictionary:
	var expired := 0
	var salvage := 0
	for i in range(active.size() - 1, -1, -1):
		var c: Dictionary = active[i]
		if day > int(c["due"]):
			salvage += roundi(freight_value(c["good"]) * int(c["done"]) * int(data()["salvage_pct"]) / 100.0)
			points = maxi(0, points - int(data()["fail_points"]))
			active.remove_at(i)
			expired += 1
	for k in taken.keys():
		if day - int(taken[k]) > 1:
			taken.erase(k)
	return {"expired": expired, "salvage": salvage}

## The night's tick for the game: salvage lands in the freight account. Returns the toast ("" = nothing).
func night(day: int, freight: FreightModel) -> String:
	var r := day_tick(day)
	if int(r["expired"]) == 0:
		return ""
	freight.account += int(r["salvage"])
	freight.earned += int(r["salvage"])
	return "A freight contract ran out of time ($%d salvage)" % int(r["salvage"])

func to_dict() -> Dictionary:
	return {"active": active.duplicate(true), "taken": taken.duplicate(), "points": points, "completed": completed}

func from_dict(d: Dictionary) -> void:
	active = []
	taken = {}
	for c in d.get("active", []):
		var good := String(c.get("good", ""))
		if FreightModel.price_of(good) <= 0 or client(String(c.get("client", ""))).is_empty():
			continue
		active.append({"key": str(c.get("key", "")), "client": str(c["client"]), "good": good, "n": int(c.get("n", 1)),
			"days": int(c.get("days", 1)), "pay": int(c.get("pay", 0)), "done": int(c.get("done", 0)), "due": int(c.get("due", 0))})
	for k in d.get("taken", {}):
		taken[str(k)] = int(d["taken"][k])
	points = maxi(0, int(d.get("points", 0)))
	completed = maxi(0, int(d.get("completed", 0)))
