class_name HopMath
extends RefCounted
## Pure physics of a mounted hop: a fixed parabola while the heading is mostly held, then a short landing recovery.

const DUR := 0.55          # seconds in the air
const PEAK := 20.0         # px at the top of the arc
const CLEAR := 8.0         # hooves this high pass over a rail
const COOLDOWN := 0.18     # after landing, before the next hop
const AIR_STEER := 0.2     # how much of the stick still counts in the air
const CLEAN_LO := 0.3      # crossing a rail near the top of the arc is a clean jump
const CLEAN_HI := 0.7

static func height(t: float) -> float:
	if t < 0.0 or t >= DUR:
		return 0.0
	var u := t / DUR
	return 4.0 * PEAK * u * (1.0 - u)

static func airborne(t: float) -> bool:
	return t >= 0.0 and t < DUR

static func ready(t: float) -> bool:
	## t < 0 means on the ground and rested; after a hop t keeps counting until the cooldown is over.
	return t < 0.0 or t >= DUR + COOLDOWN

static func step(t: float, dt: float) -> float:
	if t < 0.0:
		return -1.0
	var n := t + dt
	return -1.0 if n >= DUR + COOLDOWN else n

## Momentum carries the horse: the take-off direction mostly wins over the stick until it lands.
static func air_input(locked: Vector2, stick: Vector2) -> Vector2:
	if locked == Vector2.ZERO:
		return stick
	var v := locked.lerp(stick, AIR_STEER)
	return locked if v.length() < 0.05 else v.normalized() * locked.length()

static func clears(t: float) -> bool:
	return height(t) >= CLEAR

static func clean(t: float) -> bool:
	var u := t / DUR
	return u >= CLEAN_LO and u <= CLEAN_HI
