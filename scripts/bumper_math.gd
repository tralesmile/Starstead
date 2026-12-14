class_name BumperMath
extends RefCounted
## Run 113: pure maths of a bumper hanging loose by one end after a hard hit on the nose or tail.
## One number swings: `a`, how far the free end has dropped (0 = back against the body, 1 = on the road).
## An under-damped spring holds it around a sag; road roughness (tied to distance driven), kerbs and crashes
## shake it. Fixed substeps, so 30 fps and 120 fps swing the same. Bumper code: 0 none, +-1 nose, +-2 tail,
## the sign is the side that hangs (+ right, - left).

const LOOSE_HEALTH := 50.0    # % car health: above this every bumper is bolted on
const HARD_DEPTH := 0.35      # CarDents mark depth that counts as a hard hit
const H := 1.0 / 120.0        # fixed substep
const REST := 0.6             # parked sag
const SPEED_SAG := 0.12       # extra sag at speed (the loose end works its way down)
const STIFF := 170.0
const DAMP := 4.0             # critical would be 26: it rattles
const FULL_SPEED := 220.0
const ROAD_FORCE := 30.0      # shaking at full speed on the roughest ground
const KERB_KICK := 3.5        # end velocity added by a full-speed kerb
const CRASH_KICK := 5.0
const CLACK_SPEED := 1.6      # end velocity into the body (or road) that makes a noise
const CLACK_GAP := 0.12       # s between clacks
const DRAG_AT := 0.92         # this low, the end scrapes the road
const DRAG_SPEED := 150.0
const SPARK_GAP := 0.35

static func code_for(marks: Array) -> int:
	## Which bumper these knocks broke loose: the deepest hard hit on the nose or tail, hanging on the side it took.
	var best := 0.0
	var code := 0
	for m in marks:
		var at: Vector2 = m["at"]
		var depth: float = m["depth"]
		if absf(at.x) >= absf(at.y) and depth >= HARD_DEPTH and depth > best:
			best = depth
			code = (1 if at.x > 0.0 else 2) * (1 if at.y >= 0.0 else -1)
	return code

static func update_code(code: int, health: float, marks: Array) -> int:
	## A loose bumper stays the same one until the car is repaired; a sound car never has one.
	if health >= LOOSE_HEALTH:
		return 0
	return code if code != 0 else code_for(marks)

static func saved_code(world_state: Dictionary, seeded_code: int, health: float) -> int:
	## The bumper stored with the parked car (main.gd); older or bad saves keep the one read off the seeded dents.
	var car = world_state.get("car")
	var c = car.get("bumper") if car is Dictionary else null
	if health >= LOOSE_HEALTH:
		return 0
	if not (c is int or c is float) or absi(int(c)) > 2:
		return seeded_code
	return int(c)

static func roughness(tile: int, rumble_kerb: bool = false) -> float:
	## Asphalt barely shakes it, a dirt or stone path more, open ground (and circuit kerbs) most.
	if rumble_kerb:
		return 1.0
	if tile == WorldGen.ASPHALT:
		return 0.35
	return 0.65 if WorldGen.is_road(tile) else 1.0

static func rest() -> Dictionary:
	return {"a": REST, "v": 0.0, "t": 0.0, "dist": 0.0, "carry": 0.0, "clack_cd": 0.0, "spark_cd": 0.0, "clack": 0.0, "spark": false}

static func kick(state: Dictionary, amount: float) -> Dictionary:
	var out := state.duplicate()
	out["v"] = float(out["v"]) + amount
	return out

static func kerb_kick(state: Dictionary, strength: float) -> Dictionary:
	## The wheel throws the body up and the loose end lags behind: it swings down first.
	return kick(state, KERB_KICK * clampf(strength, 0.0, 1.0))

static func crash_kick(state: Dictionary, speed_into: float) -> Dictionary:
	return kick(state, -CRASH_KICK * CarBody.crumple(speed_into))

static func step(state: Dictionary, speed: float, rough: float, delta: float) -> Dictionary:
	## rough 0..1: how bumpy the ground is. The returned "clack" (0..1, loudness of a hit) and "spark" (the end
	## dragged) are what happened during this call only.
	var out := state.duplicate()
	var a: float = out["a"]
	var v: float = out["v"]
	var t: float = out["t"]
	var dist: float = out["dist"]
	var clack_cd: float = out["clack_cd"]
	var spark_cd: float = out["spark_cd"]
	var clack := 0.0
	var spark := false
	var left: float = float(out["carry"]) + clampf(delta, 0.0, 0.25)
	var s := clampf(absf(speed) / FULL_SPEED, 0.0, 1.0)
	var r := clampf(rough, 0.0, 1.0)
	while left >= H - 0.00001:
		left -= H
		t += H
		dist += absf(speed) * H
		clack_cd -= H
		spark_cd -= H
		var road := (sin(dist * 0.067) + 0.7 * sin(dist * 0.171 + 1.9) + 0.5 * sin(t * 13.0 + 0.7)) * ROAD_FORCE * r * s
		v += ((REST + SPEED_SAG * s - a) * STIFF - v * DAMP + road) * H
		a += v * H
		var hit := 0.0
		if a <= 0.0:          # slaps back against the bodywork
			a = 0.0
			hit = -v
			v = absf(v) * 0.45
		elif a >= 1.0:        # bounces off the road
			a = 1.0
			hit = v
			v = -absf(v) * 0.4
		if hit >= CLACK_SPEED and clack_cd <= 0.0:
			clack = maxf(clack, clampf(hit / 6.0, 0.25, 1.0))
			clack_cd = CLACK_GAP
		if a >= DRAG_AT and absf(speed) >= DRAG_SPEED and spark_cd <= 0.0:
			spark = true
			spark_cd = SPARK_GAP * (1.0 + 0.8 * absf(sin(dist * 0.013)))
	out["a"] = a
	out["v"] = v
	out["t"] = t
	out["dist"] = dist
	out["carry"] = left
	out["clack_cd"] = clack_cd
	out["spark_cd"] = spark_cd
	out["clack"] = clack
	out["spark"] = spark
	return out

static func point(code: int, heading: float, half_len: float, a: float, u: float) -> Vector2:
	## Screen offset (px from the car's ground point) of the bar at u: 0 = the end still bolted on, 1 = the free
	## end. heading is one of the 32 drawn ones; the view is the sprite's own (no squash, height * 0.85 up).
	var end := 1.0 if absi(code) == 1 else -1.0
	var side := float(signi(code))
	const HW := 13.0
	var y := side * HW * (2.0 * u - 1.0)
	var x := half_len - 0.3 - maxf(absf(y) - (HW - 4.0), 0.0) * 0.7   # follows the rounded corners
	var local := Vector2(end * (x + a * 2.5 * u), y)
	var z := maxf(4.8 - a * 7.5 * u, -0.5)
	var r := local.rotated(heading)
	return Vector2(r.x, r.y - z * 0.85)

static func end_shows(code: int, heading: float) -> bool:
	## An end pointing up the screen is hidden behind the car.
	return code != 0 and Vector2.from_angle(heading).y * (1.0 if absi(code) == 1 else -1.0) > -0.2

static func clack_samples(rate: int = 22050) -> PackedByteArray:
	## A short tinny clatter: two quick metal ticks with a ringing partial.
	var rng := RandomNumberGenerator.new()
	rng.seed = 113
	var n := int(rate * 0.11)
	var out := PackedByteArray()
	out.resize(n * 2)
	for i in n:
		var t := float(i) / rate
		var v := 0.0
		for hit in [[0.0, 1.0], [0.045, 0.6]]:
			var k: float = t - float(hit[0])
			if k >= 0.0:
				var env := exp(-k * 70.0) * float(hit[1])
				v += env * (0.45 * sin(TAU * 740.0 * k) + 0.3 * sin(TAU * 1870.0 * k) + 0.4 * rng.randf_range(-1.0, 1.0) * exp(-k * 180.0))
		var iv := int(clampf(v * 0.7, -1.0, 1.0) * 32000.0)
		out[i * 2] = iv & 0xFF
		out[i * 2 + 1] = (iv >> 8) & 0xFF
	return out
