class_name SmokeMath
extends RefCounted
## Pure smoke bomb rules: the pot's thrown arc (pos = spot on the ground, z = height above it), the cloud that
## swells, drifts downwind and thins away, and the segment-against-circle test that hides you from the police.

const THROW_SPEED := 120.0    # px/s along the ground
const THROW_UP := 90.0         # px/s upwards at release
const HAND_Z := 20.0          # release height
const GRAVITY := 420.0
const MAX_BOUNCES := 2        # the third landing breaks the pot
const BOUNCE_Z := 0.38        # share of the fall speed kept upwards
const BOUNCE_GROUND := 0.5    # share of ground speed kept by a landing (friction)
const WALL_KEEP := 0.2        # a wall knocks it gently back
const COOLDOWN := 0.8         # s between throws

const LIFE := 6.0
const GROW := 0.7             # s to full size
const FADE_AT := 4.3          # s when it starts to thin
const RADIUS := 62.0
const SMALL := 12.0           # a cloud thinner than this hides nothing
const DRIFT := 5.0            # px/s downwind on a calm day
const STORM_DRIFT := 11.0     # extra px/s in a storm

static func pot_new(from: Vector2, dir: Vector2) -> Dictionary:
	return {"pos": from, "z": HAND_Z, "vel": dir.normalized() * THROW_SPEED, "vz": THROW_UP, "bounces": 0, "done": false}

static func pot_step(p: Dictionary, dt: float, blocked: Callable = Callable()) -> void:
	## One tick of flight. blocked(ground_pos) -> bool: walls and water.
	if p["done"]:
		return
	var next: Vector2 = p["pos"] + p["vel"] * dt
	if blocked.is_valid() and bool(blocked.call(next)):
		p["vel"] = -p["vel"] * WALL_KEEP
	else:
		p["pos"] = next
	p["vz"] = float(p["vz"]) - GRAVITY * dt
	p["z"] = float(p["z"]) + float(p["vz"]) * dt
	if float(p["z"]) > 0.0:
		return
	p["z"] = 0.0
	if int(p["bounces"]) >= MAX_BOUNCES:
		p["done"] = true
		p["vel"] = Vector2.ZERO
		p["vz"] = 0.0
		return
	p["bounces"] = int(p["bounces"]) + 1
	p["vz"] = -float(p["vz"]) * BOUNCE_Z
	p["vel"] = p["vel"] * BOUNCE_GROUND

## How loud the pot clinks on a landing, from how fast it was falling (px/s): a hard first hop, a softer second.
static func clink_gain(fall_speed: float) -> float:
	return clampf(absf(fall_speed) / 220.0, 0.15, 1.0)

static func radius(age: float) -> float:
	if age < 0.0 or age >= LIFE:
		return 0.0
	if age < GROW:
		var k := 1.0 - age / GROW
		return RADIUS * (1.0 - k * k)
	if age <= FADE_AT:
		return RADIUS
	return RADIUS * (1.0 - 0.75 * (age - FADE_AT) / (LIFE - FADE_AT))

static func density(age: float) -> float:
	## 0..1 opacity.
	if age < 0.0 or age >= LIFE:
		return 0.0
	if age <= FADE_AT:
		return clampf(age / 0.2, 0.0, 1.0)
	return 1.0 - (age - FADE_AT) / (LIFE - FADE_AT)

static func wind_drift(rain: float, wind_angle: float) -> Vector2:
	## px/s the cloud slides: always a little downwind, more in a storm (WeatherMath.tree_wind strength).
	var storm := WeatherMath.tree_wind(rain, wind_angle).y
	return Vector2.from_angle(wind_angle) * (DRIFT + STORM_DRIFT * storm)

static func centre(origin: Vector2, age: float, drift: Vector2) -> Vector2:
	return origin + drift * clampf(age, 0.0, LIFE)

static func blocks(from: Vector2, to: Vector2, c: Vector2, r: float) -> bool:
	## True when the line of sight from..to crosses (or starts or ends in) the circle.
	if r < SMALL:
		return false
	return Geometry2D.get_closest_point_to_segment(c, from, to).distance_to(c) <= r

static func any_blocks(clouds: Array, from: Vector2, to: Vector2) -> bool:
	## clouds: [{pos, r}]
	for cl in clouds:
		if blocks(from, to, cl["pos"], float(cl["r"])):
			return true
	return false

static func puff(i: int, age: float) -> Dictionary:
	## Puff i of the drawn cloud, in units of the cloud radius: {off, size, tone 0 dark .. 2 light}. Pure so the
	## layout is stable. Puffs churn slowly and rise as the cloud ages.
	var tone := 0 if i < 9 else (1 if i < 18 else 2)
	var k := float(i % 9)
	var ring := 0.0 if i % 9 == 0 else 0.62
	var a := TAU * k / 8.0 + tone * 0.4 + age * (0.22 if i % 2 == 0 else -0.18)
	var off := Vector2(cos(a) * ring, sin(a) * ring * 0.5)
	var size := 0.5 if i % 9 == 0 else 0.34 + 0.05 * float((i * 5) % 3)
	if tone == 1:
		off = off * 0.78 + Vector2(-0.06, -0.22)
		size *= 0.92
	elif tone == 2:
		off = off * 0.55 + Vector2(-0.14, -0.42)
		size *= 0.74
	off.y -= 0.04 * age + 0.025 * sin(age * 2.3 + float(i))
	return {"off": off, "size": size, "tone": tone}
