class_name CarKits
extends RefCounted
## Pure rules for body kits on your own car: fitted at the workbench from money and materials. A kit you have
## bought is yours for good: it can come off and go back on for free. State is {id: fitted bool}.

const ORDER := ["bull_bar", "spoiler", "roof_rack", "stripes"]
const KITS := {
	"bull_bar": {"name": "Bull bar", "blurb": "Crashes hurt the car 20% less", "price": 80, "needs": {"iron_bar": 2}},
	"spoiler": {"name": "Racing wing", "blurb": "Up to +15% grip at speed", "price": 120, "needs": {"copper_bar": 2, "wood": 4}},
	"roof_rack": {"name": "Roof rack and cans", "blurb": "Fuel lasts 25% longer", "price": 70, "needs": {"wood": 8, "iron_bar": 1}},
	"stripes": {"name": "Racing stripes", "blurb": "Looks only. Very fast looks", "price": 60, "needs": {}},
}
const BULL_BAR_TAKEN := 0.8
const WING_GRIP := 0.15
const WING_FROM := 80.0     # px/s: below this the wing does nothing
const WING_FULL := 220.0    # px/s: full downforce (downforce grows with speed squared)
const RACK_BURN := 0.8      # 1 / 1.25

static func owned(state: Dictionary, id: String) -> bool:
	return state.has(id)

static func fitted(state: Dictionary, id: String) -> bool:
	return bool(state.get(id, false))

static func fitted_list(state: Dictionary) -> Array:
	var out: Array = []
	for id in ORDER:
		if fitted(state, id):
			out.append(id)
	return out

static func needs_text(id: String) -> String:
	var parts: Array = []
	var needs: Dictionary = KITS[id]["needs"]
	for item in needs:
		parts.append("%d %s" % [int(needs[item]), String(item).replace("_", " ")])
	return ", ".join(parts)

## Buy-and-fit, or take off / put back. Changes state and bag only on success.
## Returns {error, cost}: error "" on success.
static func choose(state: Dictionary, id: String, money: int, bag: Inventory) -> Dictionary:
	if not KITS.has(id):
		return {"error": "No such kit", "cost": 0}
	if owned(state, id):
		state[id] = not fitted(state, id)
		return {"error": "", "cost": 0}
	var price: int = KITS[id]["price"]
	if money < price:
		return {"error": "Not enough money ($%d)" % price, "cost": 0}
	var needs: Dictionary = KITS[id]["needs"]
	for item in needs:
		if bag.count(item) < int(needs[item]):
			return {"error": "Needs %s" % needs_text(id), "cost": 0}
	for item in needs:
		bag.remove(item, int(needs[item]))
	state[id] = true
	return {"error": "", "cost": price}

static func crash_mult(on: Array) -> float:
	return BULL_BAR_TAKEN if on.has("bull_bar") else 1.0

static func grip_mult(on: Array, speed: float) -> float:
	if not on.has("spoiler"):
		return 1.0
	var lo := WING_FROM * WING_FROM
	return 1.0 + WING_GRIP * clampf((speed * speed - lo) / (WING_FULL * WING_FULL - lo), 0.0, 1.0)

static func fuel_after(before: float, after: float, on: Array) -> float:
	## Scales the fuel burned in one step.
	return before - (before - after) * (RACK_BURN if on.has("roof_rack") else 1.0)

## Only a saved dictionary of known kit ids survives a load.
static func clean(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for id in ORDER:
			if (raw as Dictionary).has(id):
				out[id] = bool(raw[id])
	return out
