class_name IceMath
extends RefCounted
## Winter lake ice (pure rules): fishing through a hole, the thaw-crack warning near the shelf edge, skate scrape.

const BITE_MULT := 1.3        # fish are sluggish under the ice: bites take 30% longer
const BAR_BONUS := 0.05       # still water under a hole is easier to hold the reel on
const CRACK_FROM := 0.50      # |sdf| at an ice cell centre (safe middle of the shelf)
const CRACK_TO := 0.72        # |sdf| where the shader shelf ends: full warning

static func bite_mult(ice: bool, open_hole: bool) -> float:
	## Bite-time multiplier through the ice: a fresh drilled hole scares fish (BITE_MULT); a hole that is already
	## open (broken ice still floating with shards) needs no drilling, so bites come at the normal pace.
	if not ice or open_hole:
		return 1.0
	return BITE_MULT

static func near_open_hole(cell: Vector2i, holes: Dictionary) -> bool:
	## A cast that lands on or next to a broken hole (holes: cell -> day) drops straight into open water.
	for c in holes:
		var d: Vector2i = (c as Vector2i) - cell
		if absi(d.x) <= 1 and absi(d.y) <= 1:
			return true
	return false

static func hole(season: int, sdf: float) -> bool:
	## A cast that lands on the frozen shallows drills a hole.
	return PlayerMath.on_ice(season, sdf)

static func crack_level(season: int, cell_sdf: float, point_sdf: float) -> float:
	## 0 on the solid shelf .. 1 at its thin outer edge; only while standing on ice (cell_sdf) using the smooth sdf at the feet.
	if not PlayerMath.on_ice(season, cell_sdf):
		return 0.0
	return smoothstep(CRACK_FROM, CRACK_TO, -point_sdf)

static func creak_gap(level: float) -> float:
	## Seconds between creaks: none below 0.15, 2.4 s apart rising to 0.55 s at the edge.
	if level < 0.15:
		return INF
	return lerpf(2.4, 0.55, clampf(level, 0.0, 1.0))

static func creak_pitch(level: float) -> float:
	return lerpf(0.9, 1.5, clampf(level, 0.0, 1.0))

static func crack_segments(level: float) -> int:
	## Hairline cracks drawn under the boots (0..6).
	return int(floor(clampf(level, 0.0, 1.0) * 6.0 + 0.001))

static func scrape_gain(speed: float, turn_dot: float) -> float:
	## Skate scrape grows with slide speed and a sharp turn (turn_dot = cos of heading change; 1 straight, -1 reversal).
	var s := clampf((speed - 60.0) / 120.0, 0.0, 1.0)
	return s * (0.35 + 0.65 * clampf((1.0 - turn_dot) * 0.5, 0.0, 1.0))

# --- Ice that breaks (run 104): linger on the thin outer edge and it gives way under you ---
const STRESS_FROM := 0.8      # crack level where the ice starts to fail
const STRESS_TIME := 1.1      # seconds standing right at the edge (level 1) before it breaks
const STRESS_HEAL := 0.9      # stress lost per second on safer ice
const PLUNGE_T := 1.3         # seconds in the water before you haul yourself out
const SINK := 11.0            # px the body drops into the hole
const CLIMB_T := 0.45         # seconds of the scramble onto the bank
const CLIMB_H := 9.0          # px height of the scramble hop
const FALL_ENERGY := 12.0     # energy the cold water costs
const CHILL_T := 45.0         # seconds you stay soaked and shivering
const CHILL_SLOW := 0.82      # walking speed while soaked through (eases back as you dry)

static func stress_step(stress: float, level: float, dt: float) -> float:
	## Builds while you stand where the cracks are at >= STRESS_FROM (faster nearer the edge), heals on safe ice.
	if level >= STRESS_FROM:
		var k := (level - STRESS_FROM) / (1.0 - STRESS_FROM)
		return stress + maxf(k, 0.25) * dt / STRESS_TIME
	return maxf(stress - STRESS_HEAL * dt, 0.0)

static func breaks(stress: float) -> bool:
	return stress >= 1.0

static func plunge_sink(t: float) -> float:
	## px below the surface t seconds after breaking through: a quick drop with a damped bob (overshoot, then float).
	if t <= 0.0:
		return 0.0
	var settle := SINK / 1.1   # the first overshoot peaks near SINK, then it floats at settle
	return settle * (1.0 - exp(-6.0 * t) * cos(8.0 * t))

static func climb_height(u: float) -> float:
	## Scramble onto the bank: a hop arc over the climb (u 0..1), starting from the sunk depth so the body rises out.
	u = clampf(u, 0.0, 1.0)
	return 4.0 * CLIMB_H * u * (1.0 - u) - plunge_sink(PLUNGE_T) * (1.0 - u)

static func chill_mult(chill: float) -> float:
	## Speed multiplier while soaked: CHILL_SLOW right after the fall, back to 1 as you dry (chill counts down from CHILL_T).
	return lerpf(1.0, CHILL_SLOW, clampf(chill / CHILL_T, 0.0, 1.0))

static func shiver(chill: float, t: float) -> float:
	## Horizontal body shake in px while soaked (whole pixels, fades as you dry).
	var a := clampf(chill / CHILL_T, 0.0, 1.0)
	return round(sin(t * 38.0) * a * 1.4)

static func bank_cell(cell: Vector2i, sdf_fn: Callable, radius: int = 4) -> Vector2i:
	## Nearest dry land (sdf >= 0) to haul out onto; the cell itself when none is in reach.
	var best := cell
	var bd := 1.0e9
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var c := cell + Vector2i(dx, dy)
			if float(sdf_fn.call(c)) < 0.0:
				continue
			var d2 := float(dx * dx + dy * dy)
			if d2 < bd:
				bd = d2
				best = c
	return best

static func floe_offset(i: int, t: float) -> Vector2:
	## Broken ice shards bobbing and slowly turning in the hole (graphics), i = shard index.
	var ph := float(i) * 2.1
	return Vector2(sin(t * 0.7 + ph) * 1.5, sin(t * 1.9 + ph * 1.3) * 0.8).round()

# --- Drying off (run 105): heat dries you faster; steam shows it ---
const DRY_RATE := [1.0, 2.5, 6.0]   # chill seconds lost per second: outdoors, indoors, beside a stove/fire

static func dry_step(chill: float, dt: float, heat: int) -> float:
	## Soaked time left after dt: outdoors it counts down in real time, a warm room 2.5x, a stove or fire 6x
	## (45 s soaked -> 18 s indoors -> 7.5 s at the stove). Never below 0.
	return maxf(chill - dt * float(DRY_RATE[clampi(heat, 0, 2)]), 0.0)

static func steam_rate(chill: float, heat: int) -> float:
	## Steam wisps per second rising off wet clothes: faint in the cold air, thick beside the heat, none once dry.
	if chill <= 0.0:
		return 0.0
	var wet := clampf(chill / CHILL_T, 0.0, 1.0)
	return [1.2, 3.5, 9.0][clampi(heat, 0, 2)] * (0.35 + 0.65 * wet)

static func steam_puff(age: float, life: float, seed_x: float) -> Dictionary:
	## One wisp: rises and slows (ease-out), sways sideways, swells, fades in quickly then out. {off, r, a}
	var u := clampf(age / life, 0.0, 1.0)
	var rise := 22.0 * (1.0 - (1.0 - u) * (1.0 - u))
	var sway := sin(age * 3.2 + seed_x * 5.0) * (1.0 + 3.0 * u) + seed_x * 6.0 * u
	var a := minf(u / 0.15, 1.0) * (1.0 - u)
	return {"off": Vector2(sway, -rise), "r": 1.5 + 3.0 * u, "a": a}

# --- Run 106: Glacier Pike sighting, props kept off open holes ---
const PIKE_LIFE := 6.5     # s a sighting lasts
const PIKE_SPAN := 70.0    # px from the path's middle to each end

static func pike_window(season: int, hour: float) -> bool:
	## The legend's shadow shows where it bites: winter, at dawn (05-09).
	return season % 4 == 3 and hour >= 5.0 and hour < 9.0

static func pike_glide(age: float) -> Dictionary:
	## One sighting: drifts the length of its path with a slow-in/slow-out glide, fades in and out, the tail
	## sweeping faster while it cruises. {along -1..1, a 0..1, tail -1..1}
	var u := clampf(age / PIKE_LIFE, 0.0, 1.0)
	var e := u * u * (3.0 - 2.0 * u)
	var a := minf(u / 0.2, 1.0) * minf((1.0 - u) / 0.25, 1.0)
	var speed := 6.0 * u * (1.0 - u)   # 0 at both ends, 1.5 mid-glide
	return {"along": e * 2.0 - 1.0, "a": clampf(a, 0.0, 1.0), "tail": sin(age * (3.0 + 4.0 * speed))}

static func hidden_by_hole(pos: Vector2, hole_centres: Array, r: float = 22.0) -> bool:
	## Reeds, tufts and flowers standing over an open ice hole are hidden so they never cover the water.
	for h in hole_centres:
		if (h as Vector2).distance_to(pos) < r:
			return true
	return false
