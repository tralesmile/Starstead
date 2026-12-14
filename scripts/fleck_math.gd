class_name FleckMath
extends RefCounted
## Pure flight of a petal or grass blade torn loose by a passing car or mount (run 115): thrown up and along the
## draught, dragged by the air, fluttering as it falls, then lying on the grass until it fades.
## State: {"pos": ground point, "h": height px, "vel": ground px/s, "vh": upward px/s, "t": s, "rest": s on the ground}

const GRAVITY := 150.0
const DRAG := 2.4            # 1/s on the ground speed
const AIR_FALL := 34.0       # px/s: a petal never drops faster than this
const FLUTTER_PX := 14.0     # px/s of side-to-side wobble while airborne
const LIE := 1.6             # s on the ground before gone
const FADE := 0.6
const STEP := 1.0 / 120.0

static func launch(at: Vector2, push: float, mover_vel: Vector2, roll_a: float, roll_b: float) -> Dictionary:
	## push: the wake's horizontal push on the plant (its sign is the side it is blown to). rolls in 0..1.
	var speed := mover_vel.length()
	var k := clampf(speed / ReedMath.WAKE_FULL_SPEED, 0.0, 1.0)
	var side := signf(push) if push != 0.0 else 1.0
	var along := mover_vel.normalized() * speed * lerpf(0.12, 0.34, roll_a)
	var vel := along + Vector2(side * lerpf(8.0, 44.0, roll_b), lerpf(-14.0, 14.0, roll_a))
	return {"pos": at, "h": 6.0, "vel": vel * k, "vh": lerpf(46.0, 92.0, roll_b) * k, "t": 0.0, "rest": 0.0, "seed": roll_a * TAU}

static func step(f: Dictionary, dt: float) -> void:
	var left := minf(dt, 0.1)
	while left > 0.00001:
		var h := minf(left, STEP)
		left -= h
		f.t = float(f.t) + h
		if float(f.h) <= 0.0:
			f.rest = float(f.rest) + h
			continue
		f.vel = (f.vel as Vector2) * (1.0 - DRAG * h)
		f.vh = maxf(float(f.vh) - GRAVITY * h, -AIR_FALL)
		f.pos = (f.pos as Vector2) + (f.vel as Vector2) * h + Vector2(sin(float(f.t) * 11.0 + float(f.seed)) * FLUTTER_PX * h, 0.0)
		f.h = maxf(float(f.h) + float(f.vh) * h, 0.0)

static func alpha(f: Dictionary) -> float:
	return clampf((LIE - float(f.rest)) / FADE, 0.0, 1.0)

static func done(f: Dictionary) -> bool:
	return float(f.rest) >= LIE
