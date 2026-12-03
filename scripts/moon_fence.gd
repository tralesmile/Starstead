class_name MoonFence
extends RefCounted
## Pure rules of the black-market fence behind the Crater Marius post: it buys moon goods (ilmenite above all)
## with no questions and no duty. The price is the stall price times a premium, a few units a day at full
## rate, then it drops. Every unit fenced is remembered: the Vance customs guards grow suspicious of the next trip.

const CELL := Vector2i(26, 27)
const PREMIUM := {"ilmenite": 1.6, "lunar_ice": 1.25, "moon_regolith": 1.15}
const FREE_UNITS := 4
const DROP := 0.10                  # price loss per unit beyond FREE_UNITS, floor 50%
const SUSPECT_PER_UNIT := 0.02      # added customs search chance per fenced unit
const SUSPECT_CAP := 0.30
const SUSPECT_FADE := 2.0           # fenced units forgotten per Earth day

var sold: Dictionary = {}           # id -> units sold today
var sold_day := -1
var heat := 0.0                     # fenced units still remembered by the guards

static func solid_cell(c: Vector2i) -> bool:
	return c == CELL

static func buys(id: String) -> bool:
	return PREMIUM.has(id)

## `premium` is the site's table (MoonModel.fence_premium); Crater Marius' own is the default.
static func unit_price(base: int, id: String, units_sold: int, premium: Dictionary = PREMIUM) -> int:
	var p := maxf(0.5, 1.0 - DROP * maxi(0, units_sold - FREE_UNITS))
	return maxi(1, roundi(base * float(premium.get(id, 1.0)) * p))

## Glut counters are per site so selling at one dealer does not sink the other's price.
## Crater Marius keeps the plain id (old saves), every other site prefixes it.
static func glut_key(id: String, site: String) -> String:
	return id if site == "marius" else "%s/%s" % [site, id]

## Extra customs search chance from what you fenced lately.
func suspicion() -> float:
	return minf(SUSPECT_CAP, heat * SUSPECT_PER_UNIT)

func new_day(day: int) -> void:
	if day == sold_day:
		return
	if sold_day >= 0:
		heat = maxf(0.0, heat - SUSPECT_FADE * float(day - sold_day))
	sold_day = day
	sold = {}

## Sells every moon good in the bag. prices: id -> stall price. Returns {money, units}.
func sell_all(bag: Inventory, prices: Dictionary, site: String = "marius", premium: Dictionary = PREMIUM) -> Dictionary:
	var total := 0
	var units := 0
	for id in premium:
		var n := bag.count(id)
		if n <= 0:
			continue
		bag.remove(id, n)
		for k in n:
			var key := glut_key(id, site)
			total += unit_price(int(prices.get(id, 0)), id, int(sold.get(key, 0)), premium)
			sold[key] = int(sold.get(key, 0)) + 1
		units += n
	heat += units
	return {"money": total, "units": units}

func to_dict() -> Dictionary:
	return {"sold": sold, "sold_day": sold_day, "heat": heat}

func from_dict(d: Dictionary) -> void:
	sold = d.get("sold", {})
	sold_day = int(d.get("sold_day", -1))
	heat = float(d.get("heat", 0.0))
