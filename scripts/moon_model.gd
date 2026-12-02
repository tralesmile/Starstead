class_name MoonModel
extends RefCounted
## Pure rules of the first Moon site, Crater Marius (Act 3): a fixed walkable basin with the lander, a landing
## dome (both refill suit air), a rift you can only cross with a low-gravity leap, rocks to mine that come back
## each day, grandmother's claim spot beyond the rift, the flight's price and hours, and the suit air.

const W := 44
const H := 30
const RIFT_Y := 14
const LANDER := Vector2i(24, 24)          # the cell the rocket stands on
const ARRIVE := Vector2i(24, 26)          # where you step down
const DOME := Rect2i(11, 21, 6, 3)        # solid footprint; the sprite rises above it
const DOME_DOOR := Vector2i(14, 24)
const CLAIM := Vector2i(33, 5)
const AIR_MAX := 100.0
const AIR_USE := 1.0                      # per second walking: 100 s from full
const AIR_SPRINT := 1.8
const AIR_REFILL := 45.0
const AIR_LOW := 30.0
const REFILL_R := 74.0                    # px from the lander or the dome door
const FALL_AIR := 12.0                    # a scraped suit in the rift
const RESCUE_ENERGY := 25.0
const FUEL_COST := 150                    # per round trip, paid on the way out
const FLIGHT_MINUTES := 120.0             # game minutes each way
const LAST_TAKEOFF := 900.0               # clock minutes from 06:00: no take-off after 21:00
const ORES := {
	"regolith": {"item": "moon_regolith", "hp": 2, "frame": 1, "n": 2},
	"ice": {"item": "lunar_ice", "hp": 3, "frame": 2, "n": 1},
	"ilmenite": {"item": "ilmenite", "hp": 4, "frame": 3, "n": 1},
}
## how many of each lie south (landing side) and north (beyond the rift) each day
const SOUTH := {"regolith": 9, "ice": 1}
const NORTH := {"regolith": 2, "ice": 5, "ilmenite": 5}

var rocks: Dictionary = {}     # cell -> frame (0 boulder, 4 spire): solid, never mined
var craters: Array = []        # [{pos: px top-left, frame}]
var ores: Dictionary = {}      # cell -> {kind, hp}
var mined: Dictionary = {}     # cell -> true, today
var day := -1
var flag_planted := false
var trips := 0
var air := AIR_MAX
var tanks := 0                 # oxygen tanks bought (each adds MoonPost.TANK_AIR to the suit)
var post := MoonPost.new()     # greenhouse beds and the trading counter
var fence := MoonFence.new()   # the no-questions buyer of moon goods
var rover := MoonRover.new()   # rover bolt-ons and ore hold
var trial := MoonTrial.new()   # the buggy time trial: best lap and the day's purse

func air_cap() -> float:
	return AIR_MAX + MoonPost.TANK_AIR * tanks

static func why_not(complete: bool, money: int, minutes: float, wanted: bool) -> String:
	## "" = cleared for take-off.
	if not complete:
		return "The rocket is not finished"
	if wanted:
		return "Not with officers after you"
	if minutes > LAST_TAKEOFF:
		return "Too late to fly today (take off before 21:00)"
	if money < FUEL_COST:
		return "Fuel costs $%d" % FUEL_COST
	return ""

static func cell_px(c: Vector2i) -> Vector2:
	return Vector2(c) * 32.0 + Vector2(16, 16)

static func in_bounds(c: Vector2i) -> bool:
	return c.x >= 1 and c.y >= 1 and c.x < W - 1 and c.y < H - 1

static func is_rift(c: Vector2i) -> bool:
	return c.y == RIFT_Y

static func _kept_clear(c: Vector2i) -> bool:
	## The landing ground, the dome apron, both lips of the rift and the claim spot stay open.
	if Rect2i(LANDER - Vector2i(3, 4), Vector2i(7, 8)).has_point(c):
		return true
	if Rect2i(3, 25, 18, 4).has_point(c):   # greenhouse beds and the counter
		return true
	if DOME.grow(2).has_point(c) or MoonTrial.near_gate_cell(c):
		return true
	if absi(c.y - RIFT_Y) <= 2:
		return true
	return Rect2i(CLAIM - Vector2i(2, 2), Vector2i(5, 5)).has_point(c)

func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1969
	var tries := 0
	while rocks.size() < 46 and tries < 600:
		tries += 1
		var c := Vector2i(rng.randi_range(1, W - 2), rng.randi_range(1, H - 2))
		if not _kept_clear(c) and not rocks.has(c):
			rocks[c] = 4 if rng.randf() < 0.3 else 0
	for spot in [[3, 2, 0], [17, 7, 1], [36, 8, 2], [5, 17, 1], [31, 18, 0], [14, 1, 2], [26, 2, 1], [37, 24, 2], [2, 25, 1], [18, 18, 2]]:
		craters.append({"pos": Vector2(spot[0], spot[1]) * 32.0, "frame": spot[2]})

## Lays out today's ore. A new day forgets what was mined.
func set_day(d: int) -> void:
	post.new_day(d)
	fence.new_day(d)
	if d != day:
		mined = {}
		day = d
	ores = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * d + 31
	for band in [[SOUTH, RIFT_Y + 2, H - 2], [NORTH, 2, RIFT_Y - 2]]:
		var want: Dictionary = band[0]
		for kind in want:
			var placed := 0
			var tries := 0
			while placed < int(want[kind]) and tries < 400:
				tries += 1
				var c := Vector2i(rng.randi_range(2, W - 3), rng.randi_range(band[1], band[2]))
				if ores.has(c) or rocks.has(c) or MoonTrial.near_gate_cell(c) or DOME.grow(2).has_point(c) or c == CLAIM or MoonPost.solid_cell(c) or MoonFence.solid_cell(c) or Rect2i(3, 25, 18, 4).has_point(c) or Rect2i(LANDER - Vector2i(2, 3), Vector2i(5, 6)).has_point(c):
					continue
				if not _has_open_side(c):
					continue
				ores[c] = {"kind": kind, "hp": int(ORES[kind]["hp"])}
				placed += 1
	for c in mined:
		ores.erase(c)

func _has_open_side(c: Vector2i) -> bool:
	for dir in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
		var n: Vector2i = c + dir
		if in_bounds(n) and not rocks.has(n) and not is_rift(n):
			return true
	return false

func solid(c: Vector2i) -> bool:
	return not in_bounds(c) or rocks.has(c) or ores.has(c) or DOME.has_point(c) or c == LANDER or MoonPost.solid_cell(c) or MoonFence.solid_cell(c)

## The rover scoops a whole deposit at once (no pickaxe). {} when nothing is there.
func scoop_ore(c: Vector2i) -> Dictionary:
	if not ores.has(c):
		return {}
	var spec: Dictionary = ORES[ores[c]["kind"]]
	var got := rover.scoop(String(spec["item"]), int(spec["n"]))
	if got <= 0:
		return {}
	ores.erase(c)
	mined[c] = true
	return {"id": spec["item"], "n": got}

## A pickaxe blow. {} = nothing there; {hit} = cracked; {id, n, kind} = broken.
func hit_ore(c: Vector2i, power: int) -> Dictionary:
	if not ores.has(c):
		return {}
	var o: Dictionary = ores[c]
	o["hp"] = int(o["hp"]) - maxi(1, power)
	if int(o["hp"]) > 0:
		return {"hit": true}
	var spec: Dictionary = ORES[o["kind"]]
	ores.erase(c)
	mined[c] = true
	return {"id": spec["item"], "n": int(spec["n"]), "kind": o["kind"]}

static func near_air(at: Vector2) -> bool:
	## `at` is relative to the site's top-left corner.
	return at.distance_to(cell_px(LANDER) + Vector2(0, 24)) <= REFILL_R or at.distance_to(cell_px(DOME_DOOR)) <= REFILL_R

## Suit air for one frame. Returns "" , "low" (just crossed the warning line) or "out".
func breathe(delta: float, at: Vector2, sprinting: bool) -> String:
	if near_air(at):
		air = minf(air_cap(), air + AIR_REFILL * delta)
		return ""
	var before := air
	air = maxf(0.0, air - delta * (AIR_SPRINT if sprinting else AIR_USE))
	if air <= 0.0:
		return "out"
	return "low" if before > AIR_LOW and air <= AIR_LOW else ""

## Moves the day's mined cells and the claim into a save.
func to_dict() -> Dictionary:
	var cells := []
	for c in mined:
		cells.append([c.x, c.y])
	return {"day": day, "mined": cells, "flag": flag_planted, "trips": trips, "tanks": tanks, "post": post.to_dict(), "trial": trial.to_dict(), "rover": rover.to_dict(), "fence": fence.to_dict()}

func from_dict(d: Dictionary) -> void:
	day = int(d.get("day", -1))
	mined = {}
	for p in d.get("mined", []):
		mined[Vector2i(int(p[0]), int(p[1]))] = true
	flag_planted = bool(d.get("flag", false))
	trips = int(d.get("trips", 0))
	tanks = int(d.get("tanks", 0))
	post = MoonPost.new()
	post.from_dict(d.get("post", {}))
	trial = MoonTrial.new()
	trial.from_dict(d.get("trial", {}))
	rover = MoonRover.new()
	rover.from_dict(d.get("rover", {}))
	fence = MoonFence.new()
	fence.from_dict(d.get("fence", {}))
	ores = {}
	air = air_cap()
