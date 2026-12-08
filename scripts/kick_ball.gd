class_name KickBall
extends RefCounted
## Pure physics of a loose ball lying on a venue you built: walk into it to knock it on, run into it to send it flying.
## It rolls with friction, hops and bounces with gravity, comes back off walls, trees and bleachers, and can go in the
## goal (only through the front, from the south). Pixel units, y down, fixed substeps so frame rate never matters.

const RADIUS := 5.0
const REACH := 13.0          # walker centre to ball centre
const GRAVITY := 420.0
const SUB := 1.0 / 120.0
const MAX_SPEED := 300.0
const BAR_Z := 26.0
const WALL_KEEP := 0.65
## kind 0 = basketball (lively), 1 = football (rolls further, bounces less)
const BOUNCE := [0.74, 0.52]
const DRAG := [1.5, 1.0]     # 1/s while rolling
const DECEL := [30.0, 24.0]  # px/s^2, so a slow ball really stops
const WALK_LIFT := [105.0, 0.0]   # a walked basketball dribbles, a walked football stays down
const RUN_LIFT := [150.0, 110.0]

var kind := 0
var pos := Vector2.ZERO
var vel := Vector2.ZERO
var z := 0.0
var vz := 0.0
var roll := 0.0
var _acc := 0.0

func reset(at: Vector2) -> void:
	pos = at
	vel = Vector2.ZERO
	z = 0.0
	vz = 0.0
	_acc = 0.0

func resting() -> bool:
	return vel.length() < 1.0 and z <= 0.0 and absf(vz) < 1.0

## A walker at `from` moving at `walk` touches the ball. True when it was knocked on.
func push(from: Vector2, walk: Vector2) -> bool:
	var off := pos - from
	if off.length() > REACH or z > 16.0 or walk.length() < 10.0:
		return false
	var away := off.normalized() if off.length() > 0.5 else walk.normalized()
	if walk.normalized().dot(away) < -0.2 or vel.dot(away) > walk.length() * 1.1:
		return false   # walking away from it, or it is already running ahead of the boot
	var running := walk.length() > 110.0
	var dir := (away * 0.45 + walk.normalized() * 0.55).normalized()
	vel = dir * minf(MAX_SPEED, walk.length() * (1.7 if running else 1.25))
	vz = maxf(vz, float(RUN_LIFT[kind] if running else WALK_LIFT[kind]))
	return true

## Advances by dt. `solid` (Vector2i -> bool) and `is_goal` (Vector2i -> bool) describe the tiles.
## Returns "goal", "wall", "bounce" or "" (the most telling thing that happened).
func step(dt: float, solid: Callable, is_goal: Callable) -> String:
	var ev := ""
	_acc = minf(_acc + dt, 0.25)
	while _acc >= SUB - 0.000001:
		_acc -= SUB
		var e := _sub(solid, is_goal)
		if e == "goal":
			_acc = 0.0
			return e
		if e == "wall" or ev == "":
			ev = e if e != "" else ev
	return ev

func _sub(solid: Callable, is_goal: Callable) -> String:
	var ev := ""
	if z > 0.0 or vz > 0.0:
		vz -= GRAVITY * SUB
		z += vz * SUB
		if z <= 0.0:
			z = 0.0
			if vz < -35.0:
				vz = -vz * float(BOUNCE[kind])
				vel *= 0.9
				ev = "bounce"
			else:
				vz = 0.0
	else:
		var s := vel.length()
		var ns := maxf(0.0, s * exp(-float(DRAG[kind]) * SUB) - float(DECEL[kind]) * SUB)
		vel = vel * (ns / s) if s > 0.001 else Vector2.ZERO
	roll += vel.length() * SUB
	for axis in 2:   # one axis at a time, so a corner turns it back on the side it actually hit
		if is_zero_approx(vel[axis]):
			continue
		var next := pos
		next[axis] += vel[axis] * SUB
		var lead := next
		lead[axis] += signf(vel[axis]) * RADIUS
		var cell := Vector2i(floori(lead.x / 32.0), floori(lead.y / 32.0))
		if bool(is_goal.call(cell)):
			var off := absf(lead.x - (cell.x * 32.0 + 16.0))
			if axis == 1 and vel.y < 0.0 and z < BAR_Z and off < 15.0:
				return "goal"
		elif not bool(solid.call(cell)):
			pos = next
			continue
		if absf(vel[axis]) > 30.0:
			ev = "wall"
		vel[axis] = -vel[axis] * WALL_KEEP
	return ev
