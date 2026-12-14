class_name ReedMath
extends RefCounted
## Pure math for reeds/grass parting around a walker. Returns whole-pixel push of the plant top.

static func bend(plant: Vector2, walker: Vector2, radius: float = 22.0, max_px: float = 5.0) -> float:
	## Signed horizontal push (px): away from the walker, strongest when close; 0 outside radius.
	var d := plant - walker
	var l := d.length()
	if l >= radius:
		return 0.0
	var k := 1.0 - l / radius
	var dir := 1.0 if d.x >= 0.0 else -1.0
	return roundf(dir * max_px * k)

static func ease_to(cur: float, target: float, dt: float, rate: float = 10.0) -> float:
	## Springy return: exponential approach, snaps to target when close.
	var n: float = lerpf(cur, target, clampf(rate * dt, 0.0, 1.0))
	return target if absf(n - target) < 0.05 else n

# --- run 114: the wind of a passing car or galloping mount ------------------------------------------------------

const WAKE_MIN_SPEED := 90.0    # px/s: a walker or a crawling car moves no air
const WAKE_FULL_SPEED := 260.0
const WAKE_SIDE := 56.0         # px either side of the path
const WAKE_AHEAD := 14.0        # the bow wave reaches a little ahead of the nose
const WAKE_BEHIND := 90.0       # and the draught trails behind
const WAKE_PX := 9.0
const WAKE_W := 15.0            # rad/s
const WAKE_ZETA := 0.28         # under-damped: a plant whips back and forth before it settles
const WAKE_STEP := 1.0 / 120.0

static func wake_target(plant: Vector2, mover: Vector2, vel: Vector2) -> float:
	## Horizontal push (px) the passing air asks of a plant: dragged along an east-west pass, blown outward from a
	## north-south one. 0 when slow or out of the wake.
	var speed := vel.length()
	if speed <= WAKE_MIN_SPEED:
		return 0.0
	var dir := vel / speed
	var d := plant - mover
	var along := d.dot(dir)
	var side := absf(d.dot(dir.orthogonal()))
	if along > WAKE_AHEAD or along < -WAKE_BEHIND or side >= WAKE_SIDE:
		return 0.0
	var k := clampf((speed - WAKE_MIN_SPEED) / (WAKE_FULL_SPEED - WAKE_MIN_SPEED), 0.0, 1.0)
	var fall := (1.0 - side / WAKE_SIDE) * (1.0 if along >= 0.0 else 1.0 + along / WAKE_BEHIND)
	var outward := 1.0 if d.x >= 0.0 else -1.0
	var sideways := lerpf(outward, signf(dir.x), absf(dir.x))
	return sideways * WAKE_PX * k * fall

static func wake_step(x: float, v: float, target: float, dt: float) -> Vector2:
	## (push, speed) of a plant on its spring after dt, in fixed substeps; snaps to rest.
	var left := minf(dt, 0.1)
	while left > 0.00001:
		var h := minf(left, WAKE_STEP)
		v += (WAKE_W * WAKE_W * (target - x) - 2.0 * WAKE_ZETA * WAKE_W * v) * h
		x += v * h
		left -= h
	if target == 0.0 and absf(x) < 0.15 and absf(v) < 2.0:
		return Vector2.ZERO
	return Vector2(x, v)
