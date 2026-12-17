class_name ClotheslineMath
extends RefCounted
## Pure washing on a line: each garment is a damped pendulum pegged at the top. The wind holds it out downwind,
## gusts swing it further, rain makes it heavy, and whoever walks or drives past stirs it. Fixed steps, so the
## swing is the same at any frame rate. Angles are radians from hanging straight down, + = hem towards +x.

const STEP := 1.0 / 120.0
const OMEGA := 6.0            # rad/s natural swing of a 16 px garment
const ZETA_DRY := 0.16        # underdamped: it overshoots and settles
const ZETA_WET := 0.55
const WET_CATCH := 0.45       # wet cloth takes less of the wind
const PUSH := 80.0            # wind px/s that holds cloth out at 45 degrees
const MAX_ANGLE := 1.1
const MAX_SPIN := 9.0
const BODY_REACH := 14.0      # px each side that a walker brushes
const WAKE_REACH := 80.0      # px a passing car's air reaches

static func garment() -> Dictionary:
	return {"a": 0.0, "w": 0.0, "left": 0.0}

## Where the cloth would hang in this wind. `wind_x` px/s, `gust` the LeafMath.gust factor at the garment.
static func target(wind_x: float, gust: float, wet: bool) -> float:
	return clampf(atan(wind_x * gust / PUSH) * (WET_CATCH if wet else 1.0), -MAX_ANGLE, MAX_ANGLE)

static func step(g: Dictionary, dt: float, rest: float, wet: bool, length: float = 16.0) -> void:
	var w0 := OMEGA * sqrt(16.0 / maxf(length, 4.0))
	var z := ZETA_WET if wet else ZETA_DRY
	var left := float(g["left"]) + minf(dt, 0.1)
	while left >= STEP - 0.000001:
		var acc := -w0 * w0 * (float(g["a"]) - rest) - 2.0 * z * w0 * float(g["w"])
		g["w"] = clampf(float(g["w"]) + acc * STEP, -MAX_SPIN, MAX_SPIN)
		g["a"] = float(g["a"]) + float(g["w"]) * STEP
		if absf(g["a"]) > MAX_ANGLE:
			g["a"] = clampf(g["a"], -MAX_ANGLE, MAX_ANGLE)
			g["w"] = 0.0
		left -= STEP
	g["left"] = maxf(left, 0.0)

## A person pushing through: `offset` is garment x minus walker x. Sideways movement drags the cloth along,
## walking through it up or down parts it away from the body.
static func brush(g: Dictionary, offset: float, vel: Vector2, dt: float) -> void:
	if absf(offset) >= BODY_REACH:
		return
	var side := 1.0 if offset >= 0.0 else -1.0
	g["w"] = clampf(float(g["w"]) + (vel.x * 0.14 + side * absf(vel.y) * 0.09) * dt * (1.0 - absf(offset) / BODY_REACH), -MAX_SPIN, MAX_SPIN)

## The draught of a car going by at `dist` px.
static func wake(g: Dictionary, dist: float, vel: Vector2, dt: float) -> void:
	if dist >= WAKE_REACH or vel.length() < 60.0:
		return
	var k := 1.0 - dist / WAKE_REACH
	var along := vel.x if absf(vel.x) > absf(vel.y) * 0.4 else absf(vel.y) * 0.4
	g["w"] = clampf(float(g["w"]) + along * 0.08 * k * dt, -MAX_SPIN, MAX_SPIN)

## The quick ripple of the hem in a stiff wind (added to the drawn angle only).
static func flutter(t: float, phase: float, speed: float, wet: bool) -> float:
	if wet:
		return 0.0
	return sin(t * 14.0 + phase) * 0.07 * clampf((speed - 20.0) / 50.0, 0.0, 1.0)

## A clear patch near `door` for the line: four cells wide and three deep, nearest first. Returns the middle
## row's left cell, or (-1, -1).
static func find_spot(door: Vector2i, free: Callable) -> Vector2i:
	for r in range(2, 12):
		for dy in range(-r, r + 1):
			for dx in range(-r - 1, r - 1):
				if maxi(absi(dx + 1), absi(dy)) != r:
					continue
				var c := door + Vector2i(dx, dy)
				var ok := true
				for y in range(-1, 2):
					for x in 4:
						if ok and not free.call(c + Vector2i(x, y)):
							ok = false
				if ok:
					return c
	return Vector2i(-1, -1)
