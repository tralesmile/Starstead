class_name HomeModule
extends RefCounted
## Pure rules of the carried house (Act 5): the farmhouse refitted as a module in the rocket. Fitted once at
## grandmother's lantern; from then on it stands beside the lander on every other world, with your own bed,
## chest and stove.

const OPEN_STEP := "sirocco_home"
const COST := {"wood": 60, "stone": 30, "iron_bar": 8, "copper_bar": 6}
const MONEY := 2500
const SIZE := Vector2i(3, 2)            # footprint in site cells
const REST_ENERGY := 60.0

var fitted := false
var rest_day := -99

static func lantern_hung(done: Dictionary) -> bool:
	return done.has(OPEN_STEP)

## "" = can be fitted now; else "story", "fitted", "materials" or "money".
func why_not(done: Dictionary, bag: Inventory, money: int) -> String:
	if not lantern_hung(done):
		return "story"
	if fitted:
		return "fitted"
	if not missing(bag).is_empty():
		return "materials"
	return "money" if money < MONEY else ""

func missing(bag: Inventory) -> Dictionary:
	var out := {}
	for id in COST:
		var n := int(COST[id]) - bag.count(id)
		if n > 0:
			out[id] = n
	return out

## Takes the materials and marks the house carried. {ok, cost, why}
func fit(done: Dictionary, bag: Inventory, money: int) -> Dictionary:
	var why := why_not(done, bag, money)
	if why != "":
		return {"ok": false, "cost": 0, "why": why}
	for id in COST:
		bag.remove(id, int(COST[id]))
	fitted = true
	return {"ok": true, "cost": MONEY, "why": ""}

func can_rest(day: int) -> bool:
	return fitted and day != rest_day

## One sleep in the module per day. Returns the energy given (0 = already slept).
func rest(day: int) -> float:
	if not can_rest(day):
		return 0.0
	rest_day = day
	return REST_ENERGY

func to_dict() -> Dictionary:
	return {"fitted": fitted, "rest_day": rest_day}

func from_dict(d: Dictionary) -> void:
	fitted = bool(d.get("fitted", false))
	rest_day = int(d.get("rest_day", -99))

## Where the module sets down on a site: the free footprint closest to the lander (top-left cell), clear of
## everything fixed there. Rocks and ore are not counted: they are swept from under it.
static func spot(m: MoonModel, size: Vector2i = SIZE, avoid: Rect2i = Rect2i()) -> Vector2i:
	var best := Vector2i(-1, -1)
	var bd := INF
	for y in range(m.rift_y + 3, m.h - size.y - 1):
		for x in range(2, m.w - size.x - 2):
			var d := Vector2(x + size.x * 0.5, y + 1.0).distance_to(Vector2(m.lander) + Vector2(0.5, 0.5))
			if d < bd and fits(m, Vector2i(x, y), size, avoid):
				bd = d
				best = Vector2i(x, y)
	return best

static func fits(m: MoonModel, at: Vector2i, size: Vector2i = SIZE, avoid: Rect2i = Rect2i()) -> bool:
	var area := Rect2i(at, size + Vector2i(0, 1))      # the footprint and the doorstep
	var apron := area.grow(1)
	if avoid.has_area() and apron.intersects(Rect2i(avoid.position, avoid.size + Vector2i(0, 1))):
		return false
	if apron.intersects(Rect2i(m.lander - Vector2i(2, 4), Vector2i(5, 8))):
		return false
	if apron.intersects(m.dome) or area.has_point(m.arrive) or apron.has_point(m.dome_door):
		return false
	if m.has_post and apron.intersects(m.post_area):
		return false
	if m.pen_rect.has_area() and apron.intersects(m.pen_rect):
		return false
	var points: Array = [m.fence_cell, m.board_cell, m.rover_pad, m.rover_pad + Vector2i(1, 0), m.claim, m.mast_cell]
	points.append_array(m.wells)
	for c in points:
		if apron.has_point(c):
			return false
	for y in range(apron.position.y, apron.end.y):
		for x in range(apron.position.x, apron.end.x):
			var c := Vector2i(x, y)
			if m.is_cliff(c) or m.near_trial_cell(c) or m.post_solid(c) or not m.bounds(c):
				return false
	return true
