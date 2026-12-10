class_name WildForage
extends RefCounted
## Pure rules for wild finds on the home farmland (run 112): a few seasonal plants, nuts and mushrooms appear on open
## grass each morning and are picked up by walking over them. They cost no energy, so a tired afternoon still has
## something to do (DayOneSim, PLAYTEST Q6). Which cells are taken today is kept in an IsleState (GameState.forage).

const SPOTS := 5            # finds per day
const RAIN_EXTRA := 1       # one more after a wet day (mushrooms, fresh shoots)
const RADIUS := 24.0        # cells from the farmhouse yard centre: finds stay on the home meadow
const CENTER := Vector2i(32, 32)
const SPACING := 4          # no two finds closer than this many cells (they spread over the meadow)
const REACH := 16.0         # px: walking this close picks one up
## season (0 spring .. 3 winter) -> [[item, cumulative chance]]
const TABLE := {
	0: [["wild_leek", 0.55], ["dandelion", 1.0]],
	1: [["wild_berry", 0.55], ["elderflower", 1.0]],
	2: [["chanterelle", 0.45], ["hazelnut", 1.0]],
	3: [["winter_root", 0.5], ["holly", 1.0]],
}

static func all_items() -> Array:
	var out: Array = []
	for s in TABLE:
		for e in TABLE[s]:
			out.append(e[0])
	return out

static func item_for(season: int, roll: float) -> String:
	var rows: Array = TABLE[posmod(season, 4)]
	for e in rows:
		if roll < float(e[1]):
			return String(e[0])
	return String(rows[rows.size() - 1][0])

static func near_home(c: Vector2i) -> bool:
	return Vector2(c - CENTER).length() <= RADIUS

## Today's finds: [{cell, item}], deterministic for (day, season). cells: open meadow cells (World.forage_cells),
## blocked: cells covered today (tilled soil, buildings) that are skipped.
static func spots(day: int, season: int, cells: Array, blocked: Dictionary = {}, wet: bool = false) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 7919 + 4421
	var pool: Array = []
	for c in cells:
		if not blocked.has(c) and near_home(c):
			pool.append(c)
	var want := SPOTS + (RAIN_EXTRA if wet else 0)
	var out: Array = []
	var tries := 0
	while out.size() < want and not pool.is_empty() and tries < 400:
		tries += 1
		var j := rng.randi_range(0, pool.size() - 1)
		var c: Vector2i = pool[j]
		pool.remove_at(j)
		var far := true
		for o in out:
			var d: Vector2i = (o["cell"] as Vector2i) - c
			if maxi(absi(d.x), absi(d.y)) < SPACING:
				far = false
				break
		if far:
			# the first two finds of a day are one of each, so every morning shows the season's pair
			var roll := rng.randf()
			if out.size() < 2:
				roll = 0.0 if out.size() == 0 else 0.999
			out.append({"cell": c, "item": item_for(season, roll)})
	return out

## Small wind sway of a find (radians), never more than 0.12, phase by cell so the meadow does not move in step.
static func sway(t: float, cell: Vector2i, wind: float) -> float:
	var ph := float(cell.x * 13 + cell.y * 7) * 0.37
	return clampf(sin(t * 1.7 + ph) * (0.03 + 0.06 * clampf(wind, 0.0, 1.0)), -0.12, 0.12)

## Rustle as you walk up: a find within 2 cells leans away from you by up to 0.25 rad, more the closer you are.
static func lean_from(find_px: Vector2, walker: Vector2) -> float:
	var d := find_px - walker
	var dist := d.length()
	if dist > 64.0 or dist < 0.001:
		return 0.0
	var k := 1.0 - dist / 64.0
	return clampf(signf(d.x) * k * k * 0.25, -0.25, 0.25)

const SPRING_W := 14.0   # rad/s: a stiff little stalk
const SPRING_Z := 0.35   # under-damped: it springs back past upright once before settling

## One step of the stalk spring toward `target` (fixed 1/120 s substeps, so 30 and 120 fps agree). Returns [angle, vel].
static func lean_step(angle: float, vel: float, target: float, delta: float) -> Array:
	var left := delta
	var a := angle
	var v := vel
	while left > 1e-6:
		var h := minf(left, 1.0 / 120.0)
		v += (-SPRING_W * SPRING_W * (a - target) - 2.0 * SPRING_Z * SPRING_W * v) * h
		a += v * h
		left -= h
	return [a, v]
