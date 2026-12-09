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

# --- upgrades and local hazards ---
const SHIELD_LEVEL := 3   # from this level the works shrug the local weather off

static func upgrades() -> Array:
	return data()["upgrades"]

static func max_level() -> int:
	return 1 + upgrades().size()

## One night's yield of `site` at a given works level (1 = as built).
static func yields_at(site: String, lvl: int) -> Dictionary:
	var pct := 100 if lvl <= 1 else int(upgrades()[mini(lvl, max_level()) - 2]["yield_pct"])
	var out := {}
	var y: Dictionary = outpost(site).get("yields", {})
	for id in y:
		out[id] = int(y[id]) * pct / 100
	return out

## The night's roll for a site, 0..99. Fixed per site and night, so reloading does not change the weather.
static func hazard_roll(site: String, night: int) -> int:
	return int(hash("%s/%d" % [site, night]) % 100)

## Does the weather hit these works tonight? `calm` = nights since they were built or repaired.
static func strikes(site: String, night: int, calm: int, lvl: int) -> bool:
	var h: Dictionary = data()["hazard"]
	return lvl < SHIELD_LEVEL and calm > int(h["calm_nights"]) and hazard_roll(site, night) < int(h["chance_pct"])

## The local weather by name, for lines like "Moonquake due tonight".
static func hazard_name(site: String) -> String:
	var h := String(outpost(site).get("hazard", "")).trim_prefix("A ")
	return h.left(1).to_upper() + h.substr(1)

# --- the evening before: forecast and bracing ---
## Sites the next day_tick will hit. The roll is fixed per site and night, so this is exact. Braced sites are safe.
func forecast() -> Array:
	var out := []
	for site in built:
		if not is_down(site) and not is_braced(site) and strikes(site, nights + 1, int(calm.get(site, 0)) + 1, level(site)):
			out.append(site)
	return out

func is_braced(site: String) -> bool:
	return braced.has(site)

## Tying things down yourself is free; talking someone through it from elsewhere costs a fee.
static func brace_cost(on_site: bool) -> int:
	return 0 if on_site else int(data()["hazard"]["brace_cost"])

## {ok, cost, why}; why: "braced", "fine" (no storm due there) or "money".
func brace(site: String, money: int, on_site: bool) -> Dictionary:
	var cost := brace_cost(on_site)
	var why := ""
	if is_braced(site):
		why = "braced"
	elif not site in forecast():
		why = "fine"
	elif cost > 0 and money < cost:
		why = "money"
	if why != "":
		return {"ok": false, "cost": 0, "why": why}
	braced[site] = true
	return {"ok": true, "cost": cost, "why": ""}

func level(site: String) -> int:
	return int(levels.get(site, 1)) if built.has(site) else 0

func is_down(site: String) -> bool:
	return down.has(site)

## The next upgrade for a built outpost: {name, cost, yield_pct}, or {} when it has them all.
func next_upgrade(site: String) -> Dictionary:
	var l := level(site)
	if l < 1 or l >= max_level():
		return {}
	var u: Dictionary = upgrades()[l - 1]
	return {"name": u["name"], "cost": int(outpost(site)["cost"]) * int(u["cost_pct"]) / 100, "yield_pct": int(u["yield_pct"])}

## {ok, cost, why}; why: "outpost", "max", "down" (repair first) or "money".
func upgrade(site: String, money: int) -> Dictionary:
	var u := next_upgrade(site)
	var why := ""
	if not built.has(site):
		why = "outpost"
	elif is_down(site):
		why = "down"
	elif u.is_empty():
		why = "max"
	elif money < int(u["cost"]):
		why = "money"
	if why != "":
		return {"ok": false, "cost": 0, "why": why}
	levels[site] = level(site) + 1
	return {"ok": true, "cost": int(u["cost"]), "why": ""}

## Parts you fit yourself on site are cheap; a crew sent from elsewhere is not.
static func repair_cost(on_site: bool) -> int:
	return int(data()["hazard"]["repair_cost" if on_site else "crew_cost"])

func repair(site: String, money: int, on_site: bool) -> Dictionary:
	if not is_down(site):
		return {"ok": false, "cost": 0, "why": "fine"}
	var cost := repair_cost(on_site)
	if money < cost:
		return {"ok": false, "cost": 0, "why": "money"}
	down.erase(site)
	calm[site] = 0
	return {"ok": true, "cost": cost, "why": ""}

## Average takings of one night of an outpost's yield shipped to `market_id`.
static func night_value(site: String, market_id: String, lvl: int = 1) -> int:
	var sum := 0.0
	var y := yields_at(site, lvl)
	for id in y:
		sum += unit_value(market_id, id) * int(y[id])
	return roundi(sum)

# --- saved state ---
var built: Dictionary = {}     # site -> true
var crates: Dictionary = {}    # site -> {item: n}
var routes: Dictionary = {}    # source -> market id ("" = held)
var haulers: Dictionary = {}   # source -> true once its freighter is paid for
var levels: Dictionary = {}    # site -> works level (missing = 1)
var down: Dictionary = {}      # site -> true while storm damage stops the works
var calm: Dictionary = {}      # site -> nights since built or repaired
var nights := 0                # nights run since the first outpost
var braced: Dictionary = {}    # site -> true: tied down for tonight (used up by day_tick)
var warned_day := -1           # the day of the last evening storm warning (not saved)
var struck: Array = []         # sites hit last night (not saved)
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
	struck = []
	if not built.is_empty():
		nights += 1
	for site in built:
		if is_down(site):
			continue
		calm[site] = int(calm.get(site, 0)) + 1
		if not is_braced(site) and strikes(site, nights, calm[site], level(site)):
			down[site] = true
			struck.append(site)
			continue
		var y := yields_at(site, level(site))
		var c: Dictionary = crates.get(site, {})
		for id in y:
			c[id] = mini(int(c.get(id, 0)) + int(y[id]), int(y[id]) * int(data()["crate_nights"]))
		crates[site] = c
	braced = {}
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
		"haulers": haulers.duplicate(), "account": account, "earned": earned, "last": last_night, "visit": visit_day,
		"levels": levels.duplicate(), "down": down.duplicate(), "calm": calm.duplicate(), "nights": nights, "braced": braced.duplicate()}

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
	levels = {}
	down = {}
	calm = {}
	struck = []
	braced = {}
	warned_day = -1
	for s in built:
		if d.get("braced", {}).has(s) and not d.get("down", {}).has(s):
			braced[s] = true
		if d.get("levels", {}).has(s):
			levels[s] = clampi(int(d["levels"][s]), 1, max_level())
		if d.get("down", {}).has(s):
			down[s] = true
		calm[s] = maxi(0, int(d.get("calm", {}).get(s, 0)))
	nights = maxi(0, int(d.get("nights", 0)))
	account = maxi(0, int(d.get("account", 0)))
	earned = maxi(0, int(d.get("earned", 0)))
	last_night = maxi(0, int(d.get("last", 0)))
	visit_day = int(d.get("visit", -1))
