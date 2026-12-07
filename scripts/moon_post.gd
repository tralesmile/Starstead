class_name MoonPost
extends RefCounted
## Pure rules of the Crater Marius trading post: a glass greenhouse of six planter beds watered with lunar ice,
## a counter that pays more for farm goods than Earth, and oxygen tanks that stretch the suit air.

const BEDS := [Vector2i(5, 27), Vector2i(6, 27), Vector2i(7, 27), Vector2i(8, 27), Vector2i(9, 27), Vector2i(10, 27)]
const COUNTER := Vector2i(19, 26)          # two cells wide (19 and 20)
const LOCKER := Vector2i(22, 27)
const BOARD := Vector2i(17, 27)          # the export price board
const BAY := Vector2i(14, 27)              # the rover bay: upgrades
const FARM_MULT := 1.5                     # farm goods fetch this much more here
const FREE_UNITS := 6                      # per good per day at full price, then -6% each down to 50%
const TANK_COST := 240
const TANK_MAX := 2
const TANK_AIR := 50.0                     # extra suit air per tank
const MOON_GOODS := ["moon_regolith", "lunar_ice", "ilmenite", "vine_fiber", "sun_amber", "verdant_crystal"]   # everything dug up off-world
const FARM_GOODS := ["egg", "milk", "wool", "cheese", "jam"]
const ICE := "lunar_ice"
const YIELD_BONUS := 1                     # extra harvest from the gentle greenhouse

var beds: Array = []     # [{crop, days, need, wet}]; crop "" = empty
var sold: Dictionary = {}
var sold_day := -1

var farm_mult := FARM_MULT   # this counter's premium for farm goods (data "post" farm_mult)

func _init(bed_count: int = BEDS.size()) -> void:
	for i in bed_count:
		beds.append({"crop": "", "days": 0, "need": 0, "wet": false})

static func bed_at(c: Vector2i) -> int:
	return BEDS.find(c)

static func solid_cell(c: Vector2i) -> bool:
	return c in BEDS or c == COUNTER or c == COUNTER + Vector2i(1, 0) or c == LOCKER or c == BAY or c == BOARD

## Days a crop needs here: a quarter quicker than outdoors, never under 2.
static func need_days(grow_days: int) -> int:
	return maxi(2, int(ceil(grow_days * 0.75)))

func plant(i: int, crop: String, grow_days: int) -> bool:
	if i < 0 or i >= beds.size() or beds[i]["crop"] != "":
		return false
	beds[i] = {"crop": crop, "days": 0, "need": need_days(grow_days), "wet": false}
	return true

func water(i: int) -> bool:
	if i < 0 or i >= beds.size() or beds[i]["crop"] == "" or beds[i]["wet"] or ripe(i):
		return false
	beds[i]["wet"] = true
	return true

func ripe(i: int) -> bool:
	return beds[i]["crop"] != "" and int(beds[i]["days"]) >= int(beds[i]["need"])

## 0 empty, 1 seeded (day 0, dry), 2 dry sprout, 3 watered sprout, 4 grown: the frame of moon_beds.png.
func frame(i: int) -> int:
	var b: Dictionary = beds[i]
	if b["crop"] == "":
		return 0
	if ripe(i):
		return 4
	if b["wet"]:
		return 3
	return 1 if int(b["days"]) == 0 else 2

## Soft light a bed's glass throws on the dust (energy 0..0.6): nothing for an empty or dry bed, a faint green
## for a watered sprout, a warm bright pool when ripe. `frame` is MoonPost.frame().
static func bed_glow(frame: int) -> float:
	match frame:
		3:
			return 0.28
		4:
			return 0.6
	return 0.0

## Harvests a ripe bed: {id, n} or {}. `crop_yield` is the crop's normal yield.
func harvest(i: int, crop_yield: int) -> Dictionary:
	if i < 0 or i >= beds.size() or not ripe(i):
		return {}
	var id: String = beds[i]["crop"]
	beds[i] = {"crop": "", "days": 0, "need": 0, "wet": false}
	return {"id": id, "n": maxi(1, crop_yield) + YIELD_BONUS}

## Called when a new Earth day starts: watered beds grow a day and dry out again; the counter forgets its glut.
func new_day(day: int) -> void:
	if day == sold_day:
		return
	sold_day = day
	sold = {}
	for b in beds:
		if b["crop"] != "":
			if b["wet"]:
				b["days"] = int(b["days"]) + 1
			b["wet"] = false

static func sells(id: String, crops: Dictionary) -> bool:
	return crops.has(id) or id in FARM_GOODS or id in MOON_GOODS

static func multiplier(id: String, farm: float = FARM_MULT) -> float:
	return 1.0 if id in MOON_GOODS else farm

static func pressure(units: int) -> float:
	return maxf(0.5, 1.0 - 0.06 * maxi(0, units - FREE_UNITS))

## Price of the next unit of `id` given a base price and how many went across the counter today.
static func unit_price(base: int, id: String, units_sold: int, farm: float = FARM_MULT) -> int:
	return maxi(1, int(round(base * multiplier(id, farm) * pressure(units_sold))))

## Sells every sellable item in the bag. `prices` maps id -> Earth price. Returns {money, units, lines}.
func sell_all(bag: Inventory, prices: Dictionary, crops: Dictionary) -> Dictionary:
	var total := 0
	var units := 0
	var lines := {}
	for id in prices:
		if not sells(id, crops):
			continue
		var n := bag.count(id)
		var got := 0
		for k in n:
			got += unit_price(int(prices[id]), id, int(sold.get(id, 0)), farm_mult)
			sold[id] = int(sold.get(id, 0)) + 1
		if n > 0:
			bag.remove(id, n)
			total += got
			units += n
			lines[id] = got
	return {"money": total, "units": units, "lines": lines}

static func tank_why_not(tanks: int, money: int) -> String:
	if tanks >= TANK_MAX:
		return "Both tanks are already on your suit"
	if money < TANK_COST:
		return "A tank costs $%d" % TANK_COST
	return ""

## Nothing planted and no sales ever counted: nothing worth saving.
func is_blank() -> bool:
	for b in beds:
		if b["crop"] != "":
			return false
	return sold.is_empty() and sold_day == -1

func to_dict() -> Dictionary:
	return {"beds": beds.duplicate(true), "sold": sold, "sold_day": sold_day}

func from_dict(d: Dictionary) -> void:
	for i in mini(beds.size(), d.get("beds", []).size()):
		var b: Dictionary = d["beds"][i]
		beds[i] = {"crop": str(b.get("crop", "")), "days": int(b.get("days", 0)), "need": int(b.get("need", 0)), "wet": bool(b.get("wet", false))}
	sold = d.get("sold", {})
	sold_day = int(d.get("sold_day", -1))
