class_name GarageModel
extends RefCounted
## Pure garage prices: repairs, fuel and paint. All return the cost in money (0 = nothing to do).

const FUEL_PRICE := 1.5     # money per fuel unit
const REPAIR_PRICE := 6     # money per 1 hp
const PAINT_PRICE := 60
const PAINTS := [
	{"name": "Factory red", "color": Color(0.86, 0.24, 0.22)},
	{"name": "Midnight blue", "color": Color(0.24, 0.38, 0.74)},
	{"name": "Lime", "color": Color(0.50, 0.76, 0.24)},
	{"name": "Sunny yellow", "color": Color(0.97, 0.79, 0.20)},
	{"name": "Graphite", "color": Color(0.40, 0.42, 0.48)},
]

static func repair_cost(health: float, health_max: float) -> int:
	return int(ceil(maxf(health_max - health, 0.0) * REPAIR_PRICE))

static func discounted(cost: int, mult: float) -> int:
	## Repair price in your own garage; a job that costs something never becomes free.
	return 0 if cost <= 0 else maxi(1, int(ceil(cost * clampf(mult, 0.0, 1.0))))

static func fuel_cost(fuel: float, fuel_max: float) -> int:
	return int(ceil(maxf(fuel_max - fuel, 0.0) * FUEL_PRICE))

static func pay(money: int, cost: int) -> int:
	## New balance, or -1 when you cannot afford it or there is nothing to buy.
	if cost <= 0 or cost > money:
		return -1
	return money - cost

static func next_paint(i: int) -> int:
	return (i + 1) % PAINTS.size()
