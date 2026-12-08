class_name FishStartle
extends RefCounted
## Pure rules of shy fish: feet pounding on the bank send nearby shadows darting off, creeping and standing
## still do not. A scared patch of water takes a while to bite again.

const SNEAK_RADIUS := 26.0
const WALK_RADIUS := 62.0
const RUN_RADIUS := 124.0
const RUN_SPEED := 130.0     # px/s above which feet count as running
const MOVING := 8.0
const BURST := 150.0         # px/s of the first dart
const DRAG := 2.6            # 1/s: how fast the dart dies away
const CALM_SPEED := 14.0     # the ordinary cruising speed
const MEMORY := 7.0          # seconds the water stays nervous
const NERVOUS_REACH := 150.0
const BITE_MULT := 1.5

static var _at := Vector2.ZERO
static var _time := -1000.0

static func radius(speed: float, sneaking: bool) -> float:
	if speed < MOVING:
		return 0.0
	if sneaking:
		return SNEAK_RADIUS
	return RUN_RADIUS if speed > RUN_SPEED else WALK_RADIUS

static func scares(fish: Vector2, walker: Vector2, speed: float, sneaking: bool) -> bool:
	return fish.distance_to(walker) < radius(speed, sneaking)

static func dart(fish: Vector2, walker: Vector2) -> Vector2:
	var away := fish - walker
	return (away.normalized() if away.length() > 0.01 else Vector2.DOWN) * BURST

## Exact exponential drag over dt: returns [distance moved, new velocity]. Same path at any frame rate.
static func step(v: Vector2, dt: float) -> Array:
	var k := exp(-DRAG * dt)
	return [v * (1.0 - k) / DRAG, v * k]

static func remember(at: Vector2, now: float) -> void:
	_at = at
	_time = now

static func forget() -> void:
	_time = -1000.0

static func nervous(cast_at: Vector2, now: float) -> bool:
	return now - _time < MEMORY and cast_at.distance_to(_at) < NERVOUS_REACH

static func now() -> float:
	return Time.get_ticks_msec() / 1000.0
