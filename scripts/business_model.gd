class_name BusinessModel
extends RefCounted
## Own business: the Port Halden cafe franchise. Buy the deed, hire up to level 3 (more tables, a barista, a bakery),
## and every night it earns a small deterministic profit into the till; walk in and collect (the till holds at most
## CAP_DAYS of takings, so passive income needs visits).

const PRICES := [1200, 1800, 3000]          # deed (level 1), then the upgrades to level 2 and 3
const PROFIT := [0, 55, 120, 210]            # base takings per night by level
const CAP_DAYS := 7
const MIN_HONEST_REP := 3                    # the bank wants a clean name for the loan paperwork
const MAX_LEVEL := 3

const STAFF := {
	"cook": {"name": "Cook", "bonus": 0.20, "level": 1},
	"waiter": {"name": "Waiter", "bonus": 0.20, "level": 2},
	"barista": {"name": "Barista", "bonus": 0.20, "level": 3},
}
const WAGE_FRAC := 0.08                      # each hire costs this share of the level's base takings a night
const MENUS := {
	"house": {"name": "House menu", "note": "steady, nothing special"},
	"coffee": {"name": "Coffee and soup", "note": "+30% on rainy days, -5% when dry"},
	"pastry": {"name": "Pastry counter", "note": "+30% at weekends, -5% on weekdays"},
	"lunch": {"name": "Lunch plates", "note": "+15% on weekdays, -10% at weekends"},
}

var level := 0
var till := 0
var total_earned := 0
var staff: Array = []                        # hired ids, at most `level` of them
var menu := "house"

static func night_profit(lvl: int, day: int, rain: bool = false) -> int:
	## Deterministic +-15% wobble, +20% on weekend days (day % 7 in 5..6), -10% when it rained.
	if lvl <= 0:
		return 0
	var base := float(PROFIT[clampi(lvl, 0, MAX_LEVEL)])
	var wobble := 1.0 + (float(absi(hash("cafe:" + str(day))) % 7 - 3) / 3.0) * 0.15
	var weekend := 1.2 if day % 7 >= 5 else 1.0
	return int(round(base * wobble * weekend * (0.9 if rain else 1.0)))

static func menu_mult(menu_id: String, day: int, rain: bool) -> float:
	var weekend := day % 7 >= 5
	match menu_id:
		"coffee": return 1.3 if rain else 0.95
		"pastry": return 1.3 if weekend else 0.95
		"lunch": return 0.9 if weekend else 1.15
	return 1.0

static func staff_mult(hired: Array, lvl: int) -> float:
	var m := 1.0
	for id in hired:
		if STAFF.has(id) and int(STAFF[id]["level"]) <= lvl:
			m += float(STAFF[id]["bonus"])
	return m

static func wages(hired: Array, lvl: int) -> int:
	var n := 0
	for id in hired:
		if STAFF.has(id) and int(STAFF[id]["level"]) <= lvl:
			n += 1
	return int(round(float(PROFIT[clampi(lvl, 0, MAX_LEVEL)]) * WAGE_FRAC * n))

static func net_profit(lvl: int, day: int, rain: bool, menu_id: String, hired: Array) -> int:
	## Takings with the menu and staff multipliers, minus the night's wages (never below zero).
	if lvl <= 0:
		return 0
	var gross := float(night_profit(lvl, day, rain)) * menu_mult(menu_id, day, rain) * staff_mult(hired, lvl)
	return maxi(0, int(round(gross)) - wages(hired, lvl))

func can_hire(id: String) -> String:
	## "" when allowed, else why not: unknown / level / hired / full.
	if not STAFF.has(id):
		return "unknown"
	if id in staff:
		return "hired"
	if int(STAFF[id]["level"]) > level:
		return "level"
	if staff.size() >= level:
		return "full"
	return ""

func hire(id: String) -> bool:
	if can_hire(id) != "":
		return false
	staff.append(id)
	return true

func dismiss(id: String) -> bool:
	if not id in staff:
		return false
	staff.erase(id)
	return true

func set_menu(id: String) -> bool:
	if not MENUS.has(id):
		return false
	menu = id
	return true

func next_cost() -> int:
	return PRICES[level] if level < MAX_LEVEL else 0

func can_buy(cash: int, honest_rep: int) -> String:
	## "" when allowed, else a short reason.
	if level >= MAX_LEVEL:
		return "maxed"
	if level == 0 and honest_rep < MIN_HONEST_REP:
		return "rep"
	if cash < next_cost():
		return "cash"
	return ""

func buy(cash: int, honest_rep: int) -> Dictionary:
	var why := can_buy(cash, honest_rep)
	if why != "":
		return {"ok": false, "why": why, "cash": cash}
	var cost := next_cost()
	level += 1
	return {"ok": true, "why": "", "cash": cash - cost, "level": level}

func day_tick(day: int, rain: bool = false) -> int:
	var p := net_profit(level, day, rain, menu, staff)
	var room := maxi(0, PROFIT[level] * 2 * CAP_DAYS - till)   # cap scales with the level's top takings
	var add := mini(p, room)
	till += add
	total_earned += add
	return add

func collect(cash: int) -> Dictionary:
	var got := till
	till = 0
	return {"cash": cash + got, "got": got}

func name_for_level() -> String:
	return ["No franchise", "Corner Cafe", "Busy Bistro", "Halden Grand Cafe"][clampi(level, 0, MAX_LEVEL)]

func to_dict() -> Dictionary:
	return {"level": level, "till": till, "total": total_earned, "staff": staff.duplicate(), "menu": menu}

func from_dict(d: Dictionary) -> void:
	level = clampi(int(d.get("level", 0)), 0, MAX_LEVEL)
	till = maxi(0, int(d.get("till", 0)))
	total_earned = maxi(0, int(d.get("total", 0)))
	staff = []
	for id in d.get("staff", []):
		if STAFF.has(id) and not id in staff and staff.size() < level:
			staff.append(String(id))
	menu = String(d.get("menu", "house")) if MENUS.has(String(d.get("menu", "house"))) else "house"
