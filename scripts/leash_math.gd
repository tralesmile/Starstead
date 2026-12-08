class_name LeashMath
extends RefCounted
## Pure physics of a dog on a chain: it accelerates toward where it wants to be, and when it reaches the end of the
## chain it is yanked up short and bounces back a little. Stepped in fixed slices so frame rate does not matter.

const SPEED := 95.0        # px/s flat out
const ACCEL := 520.0
const LENGTH := 66.0       # chain, px
const BOUNCE := 0.35       # share of the outward speed that comes back at the end of the chain
const YANK_SPEED := 35.0   # faster than this at the end counts as a yank (dust, chain snaps taut)
const ARRIVE := 22.0       # starts slowing this far from the goal
const SLICE := 1.0 / 120.0

## One frame: {"pos", "vel", "yank"}.
static func step(pos: Vector2, vel: Vector2, anchor: Vector2, goal: Vector2, dt: float, length: float = LENGTH) -> Dictionary:
	var p := pos
	var v := vel
	var yank := false
	var left := minf(dt, 0.25)
	while left > 0.0001:
		var h := minf(left, SLICE)
		left -= h
		var to := goal - p
		var want := to.normalized() * SPEED * minf(1.0, to.length() / ARRIVE) if to.length() > 1.0 else Vector2.ZERO
		v = v.move_toward(want, ACCEL * h)
		p += v * h
		var out := p - anchor
		if out.length() > length:
			var n := out.normalized()
			p = anchor + n * length
			var outward := v.dot(n)
			if outward > 0.0:
				yank = yank or outward > YANK_SPEED
				v -= n * outward * (1.0 + (BOUNCE if outward > YANK_SPEED else 0.0))
	return {"pos": p, "vel": v, "yank": yank}

## The chain as drawn: straight when taut, sagging toward the ground when slack.
static func chain(a: Vector2, b: Vector2, length: float = LENGTH, links: int = 12) -> PackedVector2Array:
	var sag := clampf((length - a.distance_to(b)) * 0.3, 0.0, 11.0)
	var out := PackedVector2Array()
	for i in links + 1:
		var u := float(i) / links
		out.append(a.lerp(b, u) + Vector2(0, sag * 4.0 * u * (1.0 - u)))
	return out
