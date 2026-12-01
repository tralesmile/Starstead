class_name LaunchMath
extends RefCounted
## Pure physics of the Vance night test launch (Act 2 finale): countdown, hold-down burn, a climb that speeds up
## as fuel burns off (thrust / mass - gravity), a gentle gravity turn, ground shake and rolling exhaust smoke.
## Distances are world px, times seconds.

const COUNT := 5.0          # countdown before ignition
const HOLD := 1.6           # engines burn while the clamps hold
const RELEASE := COUNT + HOLD
const LENGTH := 17.0        # the whole show
const GRAVITY := 60.0
const THRUST := 82.0        # on a full tank (mass 1.0): a slow, heavy lift
const BURN := 0.07          # mass lost per second of flight
const DRY_MASS := 0.42
const GONE_ALT := 900.0     # well out of the picture
const TURN_ALT := 150.0
const TURN_MAX := 0.16      # radians
const SHAKE_MAX := 3.2
const SHAKE_REACH := 420.0  # px: shake is halved at this distance
const PUFF_DRAG := 1.7
const PUFF_LIFT := 14.0

static func phase(t: float) -> String:
	if t < COUNT:
		return "count"
	if t < RELEASE:
		return "ignite"
	return "flight" if t < LENGTH else "done"

static func count_number(t: float) -> int:
	return clampi(int(ceil(COUNT - t)), 0, int(COUNT))

## Engine power 0..1: off in the countdown, spools up through the hold-down.
static func throttle(t: float) -> float:
	return clampf((t - COUNT) / (HOLD * 0.7), 0.0, 1.0)

static func mass(t: float) -> float:
	## The hold-down burn is counted as part of the launch margin; mass falls from release.
	return maxf(DRY_MASS, 1.0 - BURN * maxf(0.0, t - RELEASE))

static func accel(t: float) -> float:
	if t < RELEASE:
		return 0.0
	return maxf(0.0, THRUST * throttle(t) / mass(t) - GRAVITY)

## Advances {alt, vel} from time t by dt (semi-implicit Euler in small steps, so frame rate does not matter much).
static func climb(state: Dictionary, t: float, dt: float) -> void:
	var left := dt
	var now := t
	while left > 0.0:
		var h := minf(left, 1.0 / 120.0)
		state["vel"] = float(state["vel"]) + accel(now) * h
		state["alt"] = float(state["alt"]) + float(state["vel"]) * h
		now += h
		left -= h

static func altitude_at(t: float) -> float:
	var s := {"alt": 0.0, "vel": 0.0}
	climb(s, 0.0, maxf(0.0, t))
	return s["alt"]

static func tilt(alt: float) -> float:
	return TURN_MAX * smoothstep(TURN_ALT, TURN_ALT + 600.0, alt)

## Camera shake: grows while clamped, fades as the rocket climbs away, weaker the farther you stand.
static func shake(t: float, alt: float, dist: float) -> float:
	var power := throttle(t) * exp(-maxf(0.0, alt) / 380.0)
	return SHAKE_MAX * power / (1.0 + pow(dist / SHAKE_REACH, 2.0))

## A new exhaust puff. While the nozzle is near the pad the blast is turned sideways along the ground.
static func puff(alt: float, side: float, spread: float) -> Dictionary:
	var ground := 1.0 - smoothstep(10.0, 140.0, alt)
	var vx := side * lerpf(10.0, 90.0 + 150.0 * spread, ground)
	var vy := lerpf(110.0, -8.0 - 20.0 * spread, ground)   # +y is down: in the air the exhaust is thrown downwards
	return {"pos": Vector2(side * 4.0, -maxf(alt, 0.0)), "vel": Vector2(vx, vy), "age": 0.0,
		"life": lerpf(2.4, 5.5, ground * (0.5 + 0.5 * spread)), "r": 5.0 + 4.0 * spread}

## Drag stops the blast, warm smoke then lifts; nothing sinks through the pad.
static func step_puff(p: Dictionary, wind: float, dt: float) -> bool:
	var v: Vector2 = p["vel"]
	var k := exp(-PUFF_DRAG * dt)
	v = Vector2(wind + (v.x - wind) * k, -PUFF_LIFT + (v.y + PUFF_LIFT) * k)
	var pos: Vector2 = p["pos"] + v * dt
	if pos.y > 0.0:
		pos.y = 0.0
		v.x += signf(v.x) * v.y * 0.5   # what hits the pad spills outwards
		v.y = 0.0
	p["vel"] = v
	p["pos"] = pos
	p["age"] = float(p["age"]) + dt
	return float(p["age"]) < float(p["life"])

static func puff_radius(p: Dictionary) -> float:
	var f := clampf(float(p["age"]) / float(p["life"]), 0.0, 1.0)
	return float(p["r"]) * (1.0 + 2.4 * sqrt(f))

static func puff_alpha(p: Dictionary) -> float:
	var f := clampf(float(p["age"]) / float(p["life"]), 0.0, 1.0)
	return 0.85 * (1.0 - f * f)

## Camera: glides from you to the pad, looks up after the rocket, and glides home at the end (0 = on you, 1 = on the pad).
static func camera_blend(t: float) -> float:
	return smoothstep(0.0, 2.2, t) * (1.0 - smoothstep(LENGTH - 2.2, LENGTH, t))

static func camera_rise(alt: float) -> float:
	## Follows the rocket a little way up, never far enough to lose the pad.
	return 110.0 * (1.0 - exp(-maxf(0.0, alt) / 160.0))
