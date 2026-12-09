class_name PebbleMath
extends RefCounted
## Pure physics of the loose stones kicked off dirt and paths: launch, flight, bounce, roll, rest and fade.
## A pebble is {pos: ground point, vel: ground velocity, z: height, vz, rest: seconds lying still}.

const MAX_LIVE := 60
const GRAVITY := 320.0        # px/s^2
const RESTITUTION := 0.45     # share of the fall speed a bounce gives back
const BOUNCE_KEEP := 0.7      # share of ground speed kept through a bounce
const MIN_BOUNCE := 18.0      # a landing that would rebound slower than this just rolls
const ROLL_FRICTION := 110.0  # px/s^2
const REST := 1.4             # seconds lying still before fading
const FADE := 0.6
const STEP := 1.0 / 120.0     # fixed sub-step, so 10 fps and 144 fps throw the same arc
const WHEEL_MIN := 105.0      # px/s: a car or mount slower than this throws nothing

## Loose stones lie on dirt and path tiles, except under winter snow.
static func loose(tile: int, season: int) -> bool:
	return season % 4 != 3 and tile >= WorldGen.DIRT and tile < WorldGen.PATH + 3

## Stones thrown by one footstep.
static func step_count(sprinting: bool, roll: float) -> int:
	if sprinting:
		return 2 + int(roll < 0.5)
	return int(roll < 0.6)

## Stones per second off wheels or galloping hooves.
static func wheel_rate(speed: float) -> float:
	if speed <= WHEEL_MIN:
		return 0.0
	return clampf(5.0 + (speed - WHEEL_MIN) * 0.12, 5.0, 24.0)

## A stone thrown behind a mover: `side`, `power`, `lift` are random 0..1. Faster movers throw harder and higher.
static func kick(mover: Vector2, side: float, power: float, lift: float) -> Dictionary:
	var speed := mover.length()
	var back := -mover.normalized() if speed > 0.01 else Vector2.DOWN
	var dir := back.rotated((side - 0.5) * 1.8)
	var out := (10.0 + speed * 0.22) * (0.6 + 0.8 * power)
	var up := (22.0 + minf(speed, 320.0) * 0.28) * (0.7 + 0.6 * lift)
	return {"vel": dir * out, "vz": up}

static func make(pos: Vector2, mover: Vector2, side: float, power: float, lift: float) -> Dictionary:
	var k := kick(mover, side, power, lift)
	return {"pos": pos, "vel": k["vel"], "z": 1.0, "vz": k["vz"], "rest": 0.0}

## Adds a stone, dropping the oldest once the cap is reached.
static func add(list: Array, p: Dictionary) -> void:
	while list.size() >= MAX_LIVE:
		list.pop_front()
	list.append(p)

static func airborne(p: Dictionary) -> bool:
	return float(p["z"]) > 0.0 or float(p["vz"]) > 0.0

static func step(p: Dictionary, delta: float) -> void:
	var left := delta
	while left > 0.00001:
		var dt := minf(left, STEP)
		left -= dt
		var vel: Vector2 = p["vel"]
		if airborne(p):
			p["pos"] += vel * dt
			var vz: float = p["vz"]
			var z: float = float(p["z"]) + vz * dt - 0.5 * GRAVITY * dt * dt
			vz -= GRAVITY * dt
			if z <= 0.0:
				z = 0.0
				var up := -vz * RESTITUTION
				vz = up if up >= MIN_BOUNCE else 0.0
				p["vel"] = vel * BOUNCE_KEEP
			p["z"] = z
			p["vz"] = vz
		elif vel != Vector2.ZERO:
			var slowed := vel.move_toward(Vector2.ZERO, ROLL_FRICTION * dt)
			p["pos"] += (vel + slowed) * 0.5 * dt
			p["vel"] = slowed
		else:
			p["rest"] = float(p["rest"]) + dt

static func alpha(p: Dictionary) -> float:
	return clampf(1.0 - (float(p["rest"]) - REST) / FADE, 0.0, 1.0)
