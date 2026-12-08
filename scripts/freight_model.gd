class_name FreightModel
extends RefCounted
## Pure rules of Starstead Freight (Act 5, data/freight.json): outposts on other worlds gather local goods into a
## crate each night; a standing order (route) ships a crate, or the produce in your home chest, to one price board
## every night while you are elsewhere. The money waits in the freight account until you collect it.

const HOME := "home"

static var _cache: Dictionary = {}

static func data() -> Dictionary:
	if _cache.is_empty():
		_cache = DataDB.load_json("freight")
	return _cache

static func outpost_ids() -> Array:
	return ["marius", "tycho", "shackleton", "kryos", "verdance", "sirocco"]

static func outpost(site: String) -> Dictionary:
	return data()["outposts"].get(site, {})

static func source_ids() -> Array:
	return [HOME] + outpost_ids()

static func price_of(id: String) -> int:
	return int(TradeModel._db("items").get(id, {}).get("price", 0))

## Boards a source can ship to: every selling board except the one at its own site.
static func destinations(source: String) -> Array:
	var own := String(outpost(source).get("market", ""))
	return data()["markets"].filter(func(m) -> bool: return String(m) != own)

## What one unit fetches at a board, after the freight fee. `repeat` = another hold already sold it there tonight.
static func unit_value(market_id: String, id: String, repeat: bool = false) -> float:
	var v := price_of(id) * (100 + TradeModel.pct(market_id, id)) / 100.0
	if repeat:
		v *= int(data()["glut_pct"]) / 100.0
	return v * (100 - int(data()["fee_pct"])) / 100.0

## Average takings of one night of an outpost's yield shipped to `market_id`.
static func night_value(site: String, market_id: String) -> int:
	var sum := 0.0
	var y: Dictionary = outpost(site).get("yields", {})
	for id in y:
		sum += unit_value(market_id, id) * int(y[id])
	return roundi(sum)

# --- saved state ---
var built: Dictionary = {}     # site -> true
var crates: Dictionary = {}    # site -> {item: n}
var routes: Dictionary = {}    # source -> market id ("" = held)
var haulers: Dictionary = {}   # source -> true once its freighter is paid for
var account := 0
var earned := 0                # lifetime takings
var last_night := 0
var visit_day := -1            # the day a freighter last called at the home pad (FreighterVisit)

func has_outpost(site: String) -> bool:
	return built.has(site)

func outpost_count() -> int:
	return built.size()

## "" or "unknown", "built", "money".
func why_not_build(site: String, money: int) -> String:
	if outpost(site).is_empty():
		return "unknown"
	if built.has(site):
		return "built"
	return "money" if money < int(outpost(site)["cost"]) else ""

func build(site: String, money: int) -> Dictionary:
	var why := why_not_build(site, money)
	if why != "":
		return {"ok": false, "cost": 0, "why": why}
	built[site] = true
	crates[site] = {}
	return {"ok": true, "cost": int(outpost(site)["cost"]), "why": ""}

func crate_count(site: String) -> int:
	var n := 0
	for id in crates.get(site, {}):
		n += int(crates[site][id])
	return n

## The next stop in a source's cycle: held, then each board in turn, then held again.
static func next_route(source: String, current: String) -> String:
	var d := destinations(source)
	var i := d.find(current)
	if current == "":
		return String(d[0])
	return "" if i < 0 or i == d.size() - 1 else String(d[i + 1])

## Changes a source's standing order. The first order for a source buys its freighter.
## Returns {ok, cost, why}; why: "outpost" (none built there) or "money".
func cycle_route(source: String, money: int) -> Dictionary:
	if source != HOME and not built.has(source):
		return {"ok": false, "cost": 0, "why": "outpost"}
	var cost := 0
	if not haulers.has(source):
		cost = int(data()["route_cost"])
		if money < cost:
			return {"ok": false, "cost": 0, "why": "money"}
		haulers[source] = true
	routes[source] = next_route(source, String(routes.get(source, "")))
	return {"ok": true, "cost": cost, "why": ""}

func route_of(source: String) -> String:
	return String(routes.get(source, ""))

func route_count() -> int:
	var n := 0
	for s in routes:
		if String(routes[s]) != "":
			n += 1
	return n

## Moves what fits from a crate into the bag. Returns the units taken.
func take_crate(site: String, bag: Inventory) -> int:
	var taken := 0
	var c: Dictionary = crates.get(site, {})
	for id in c.keys():
		var n := int(c[id])
		var left: int = bag.add(id, n)
		taken += n - left
		if left > 0:
			c[id] = left
		else:
			c.erase(id)
	return taken

## Home-chest goods a board pays extra for, dearest first, up to the hold's size: {id: n}.
static func home_load(chest: Inventory, market_id: String) -> Dictionary:
	var out := {}
	var room := int(data()["home_units"])
	for row in TradeModel.wanted_goods(chest, market_id):
		if room <= 0:
			break
		var n := mini(room, int(row["n"]))
		out[row["id"]] = n
		room -= n
	return out

## One night: outposts fill their crates, then every standing order ships and sells. Returns the takings.
func day_tick(chest: Inventory) -> int:
	for site in built:
		var y: Dictionary = outpost(site).get("yields", {})
		var c: Dictionary = crates.get(site, {})
		for id in y:
			c[id] = mini(int(c.get(id, 0)) + int(y[id]), int(y[id]) * int(data()["crate_nights"]))
		crates[site] = c
	var total := 0.0
	var sold := {}   # "market:item" already sold tonight
	for source in source_ids():
		var market_id := route_of(source)
		if market_id == "" or (source != HOME and not built.has(source)):
			continue
		var cargo: Dictionary = home_load(chest, market_id) if source == HOME else crates.get(source, {}).duplicate()
		for id in cargo:
			var n := int(cargo[id])
			if source == HOME:
				if not chest.remove(id, n):
					continue
			var key := market_id + ":" + str(id)
			total += unit_value(market_id, id, sold.has(key)) * n
			sold[key] = true
		if source != HOME:
			crates[source] = {}
	last_night = roundi(total)
	account += last_night
	earned += last_night
	return last_night

func collect() -> int:
	var got := account
	account = 0
	return got

## The freighter's climb t seconds after its order is given: it spools on the pad, then accelerates away.
const SPOOL := 0.7
const THRUST := 190.0   # px/s^2

static func lift_height(t: float) -> float:
	var u := maxf(0.0, t - SPOOL)
	return 0.5 * THRUST * u * u

## Sideways shudder on the pad while the engines spool, in whole pixels.
static func spool_shake(t: float) -> float:
	if t <= 0.0 or t >= SPOOL:
		return 0.0
	return roundf(sin(t * 70.0) * 2.0 * t / SPOOL)

func to_dict() -> Dictionary:
	return {"built": built.duplicate(), "crates": crates.duplicate(true), "routes": routes.duplicate(),
		"haulers": haulers.duplicate(), "account": account, "earned": earned, "last": last_night, "visit": visit_day}

func from_dict(d: Dictionary) -> void:
	built = {}
	crates = {}
	routes = {}
	haulers = {}
	for s in d.get("built", {}):
		if not outpost(str(s)).is_empty():
			built[str(s)] = true
	for s in d.get("crates", {}):
		if built.has(str(s)):
			var c := {}
			for id in d["crates"][s]:
				c[str(id)] = int(d["crates"][s][id])
			crates[str(s)] = c
	for s in d.get("haulers", {}):
		haulers[str(s)] = true
	for s in d.get("routes", {}):
		var to := str(d["routes"][s])
		if to == "" or to in destinations(str(s)):
			routes[str(s)] = to
	account = maxi(0, int(d.get("account", 0)))
	earned = maxi(0, int(d.get("earned", 0)))
	last_night = maxi(0, int(d.get("last", 0)))
	visit_day = int(d.get("visit", -1))
