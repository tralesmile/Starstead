class_name CustomsModel
extends RefCounted
## Pure rules of the Vance customs checkpoint at the home pad: what you haul back from the Moon is taxed.
## Common moon goods are duty-free up to a small allowance; ilmenite is licensed ore (high duty). You can pay
## the duty, or slip the goods through and risk a search that seizes them and fines you.

const ALLOWANCE := 3                      # units of common moon goods that pass untaxed
const DUTY := {"moon_regolith": 0.10, "lunar_ice": 0.15, "ilmenite": 0.40, "vine_fiber": 0.10, "sun_amber": 0.15, "verdant_crystal": 0.40}   # share of stall value
const LICENSED := ["ilmenite", "verdant_crystal"]            # always taxed, never inside the allowance
const BASE_CATCH := 0.10
const PER_VALUE := 0.00025                 # more search chance per $ of taxable goods
const MAX_CATCH := 0.85
const MIN_CATCH := 0.05
const STREET_EASE := 0.02                 # each street-rep level the guards know you lowers the odds
const FINE_SHARE := 0.5                   # of the goods' value, paid as far as you can
const SEIZE_HEAT := 30.0

## Units of each moon good that are taxable: {id: n}. The allowance covers common goods cheapest-first by duty.
static func taxable(carry: Dictionary) -> Dictionary:
	var out := {}
	var free := ALLOWANCE
	var ids: Array = DUTY.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return float(DUTY[a]) < float(DUTY[b]))
	for id in ids:
		var n := int(carry.get(id, 0))
		if n <= 0:
			continue
		if not id in LICENSED:
			var cover := mini(free, n)
			free -= cover
			n -= cover
		if n > 0:
			out[id] = n
	return out

static func value(prices: Dictionary, goods: Dictionary) -> int:
	var v := 0.0
	for id in goods:
		v += float(prices.get(id, 0)) * int(goods[id])
	return roundi(v)

static func duty(prices: Dictionary, goods: Dictionary) -> int:
	var d := 0.0
	for id in goods:
		d += float(prices.get(id, 0)) * int(goods[id]) * float(DUTY.get(id, 0.0))
	return roundi(d)

## Chance a guard searches you when you slip through.
static func catch_chance(prices: Dictionary, goods: Dictionary, street_rep: int, extra: float = 0.0) -> float:
	if goods.is_empty():
		return 0.0
	var c := BASE_CATCH + PER_VALUE * value(prices, goods) - STREET_EASE * maxi(street_rep, 0) + extra
	return clampf(c, MIN_CATCH, MAX_CATCH)

static func fine(prices: Dictionary, goods: Dictionary) -> int:
	return roundi(value(prices, goods) * FINE_SHARE)

## Deterministic roll for the day so reloading cannot re-roll: true = searched.
static func searched(prices: Dictionary, goods: Dictionary, street_rep: int, day: int, seed_n: int, extra: float = 0.0) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("customs:%d:%d" % [day, seed_n])
	return rng.randf() < catch_chance(prices, goods, street_rep, extra)

## Settle one choice. carry = what the bag holds of DUTY goods. Returns
## {pay, seize: {id:n}, heat, rep, msg}. `declare` true = pay the duty; false = slip through.
static func settle(prices: Dictionary, carry: Dictionary, declare: bool, money: int, street_rep: int, day: int, seed_n: int, extra: float = 0.0) -> Dictionary:
	var goods := taxable(carry)
	if goods.is_empty():
		return {"pay": 0, "seize": {}, "heat": 0.0, "rep": 0, "msg": "Nothing to declare. Welcome home"}
	if declare:
		var d := mini(duty(prices, goods), money)
		return {"pay": d, "seize": {}, "heat": 0.0, "rep": 0, "msg": "Declared. Duty paid: $%d" % d}
	if searched(prices, goods, street_rep, day, seed_n, extra):
		var f := mini(fine(prices, goods), money)
		return {"pay": f, "seize": goods, "heat": SEIZE_HEAT, "rep": 0, "msg": "Searched! Goods seized and a $%d fine" % f}
	return {"pay": 0, "seize": {}, "heat": 0.0, "rep": 1, "msg": "You waved through. Nobody looked twice"}
