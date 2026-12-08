class_name RopeMath
extends RefCounted
## Pure physics of a springy ring rope: a damped spring for the bulge at the push point (px, + = out of the ring),
## the bulge shape along the span, and the rebound off the ropes at running speed.

const SUBSTEP := 1.0 / 240.0
const STIFFNESS := 420.0     # 1/s^2: twangs at about 3 Hz
const DAMPING := 6.0         # 1/s
const MAX_BEND := 12.0       # px: past this the rope slips over a slow walker
const MAX_SPEED := 260.0     # px/s of the rope itself
const REBOUND_SPEED := 110.0 # toward the rope: faster than a walk (90), slower than a sprint (130)
const REBOUND_MIN := 110.0
const REBOUND_MAX := 170.0

static func new_spring(x: float = 0.0, v: float = 0.0) -> Dictionary:
	return {"x": x, "v": v, "acc": 0.0}

## Advances a spring in fixed substeps (left-over time is kept), so the swing is the same at any frame rate.
static func step(s: Dictionary, delta: float) -> void:
	var x: float = s.x
	var v: float = s.v
	var acc: float = s.acc + clampf(delta, 0.0, 0.1)
	while acc >= SUBSTEP - 0.000001:
		acc -= SUBSTEP
		v = clampf(v + (-STIFFNESS * x - DAMPING * v) * SUBSTEP, -MAX_SPEED, MAX_SPEED)
		x = clampf(x + v * SUBSTEP, -MAX_BEND, MAX_BEND)
	if absf(x) < 0.08 and absf(v) < 2.0:
		x = 0.0
		v = 0.0
		acc = 0.0
	s.x = x
	s.v = v
	s.acc = acc

static func resting(s: Dictionary) -> bool:
	return s.x == 0.0 and s.v == 0.0

## 0 at both posts (u = 0 and 1), 1 at the push point p, rounded at the top.
static func shape(u: float, p: float) -> float:
	var q := clampf(p, 0.08, 0.92)
	var k := clampf(u, 0.0, 1.0)
	var s := k / q if k < q else (1.0 - k) / (1.0 - q)
	return sin(s * PI * 0.5)

## The velocity to leave the rope with, or ZERO for no rebound. `outward` points out of the ring.
## Only a runner coming from inside bounces; the way along the rope is kept.
static func rebound(vel: Vector2, outward: Vector2, from_inside: bool) -> Vector2:
	var toward := vel.dot(outward)
	if not from_inside or toward <= REBOUND_SPEED:
		return Vector2.ZERO
	return vel - outward * (toward + clampf(toward * 0.9, REBOUND_MIN, REBOUND_MAX))
