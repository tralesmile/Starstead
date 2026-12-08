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
## A shot in the air at a hoop (shoot()); it flies over bleachers and fences until it comes down.
var shot := false
var rim := Vector2.ZERO    # ground point under the middle of the ring
var rim_z := 0.0
var long_by := 0.0        # px the shot was struck past the ring: a gentle one may still bank in
const BANK := 24.0

const SWISH := 7.0         # how far off centre still drops straight through
const IRON := 13.0         # ... or clips the ring
const OVERSHOOT := 140.0   # px of miss for a whole meter of power error
const FULL_RANGE := 200.0  # distance that needs a nearly full meter

## The meter fills in `FILL` seconds, then drains again.
const FILL := 0.9
static func meter(t: float) -> float:
	var u := fposmod(t / FILL, 2.0)
	return u if u <= 1.0 else 2.0 - u

static func need_power(dist: float) -> float:
	return clampf(dist / FULL_RANGE, 0.2, 0.9)

## Basketball: lofted at the ring. Right power lands in the middle, too little falls short, too much goes long.
func shoot(target: Vector2, target_z: float, power: float) -> void:
	var to := target - pos
	var dist := to.length()
	var dir := to / dist if dist > 1.0 else Vector2.UP
	var land := target + dir * (power - need_power(dist)) * OVERSHOOT
	var secs := 0.6 + dist / 400.0
	vel = (land - pos) / secs
	z = maxf(z, 14.0)   # leaves the hands, not the floor
	vz = (target_z - z + 0.5 * GRAVITY * secs * secs) / secs
	rim = target
	rim_z = target_z
	long_by = (power - need_power(dist)) * OVERSHOOT
	shot = true

## Football: struck along `dir`; a full meter lifts it high enough to clear the bar from close range.
func strike(dir: Vector2, power: float) -> void:
	var p := clampf(power, 0.0, 1.0)
	vel = dir.normalized() * (90.0 + 210.0 * p)
	vz = 35.0 + 120.0 * p * p
	shot = false

func reset(at: Vector2) -> void:
	pos = at
	vel = Vector2.ZERO
	z = 0.0
	vz = 0.0
	_acc = 0.0
	shot = false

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
## Returns "goal", "basket", "rim", "wall", "bounce" or "" (the most telling thing that happened).
func step(dt: float, solid: Callable, is_goal: Callable) -> String:
	var ev := ""
	_acc = minf(_acc + dt, 0.25)
	while _acc >= SUB - 0.000001:
		_acc -= SUB
		var e := _sub(solid, is_goal)
		if e == "goal" or e == "basket" or e == "rim":
			_acc = 0.0
			return e
		if e == "wall" or ev == "":
			ev = e if e != "" else ev
	return ev

func _sub(solid: Callable, is_goal: Callable) -> String:
	var ev := ""
	if z > 0.0 or vz > 0.0:
		vz -= GRAVITY * SUB
		var was := z
		z += vz * SUB
		if shot and vz < 0.0 and was > rim_z and z <= rim_z:
			var off := pos.distance_to(rim)
			shot = false
			if off < SWISH:
				vel *= 0.12
				vz = -40.0
				return "basket"
			if off < IRON:   # off the iron: pops up and away
				vel = (pos - rim).normalized() * 55.0
				vz = 110.0
				return "rim"
		if shot and vel.y < 0.0 and pos.y < rim.y - 9.0 and absf(pos.x - rim.x) < 13.0 and z > rim_z - 6.0 and z < rim_z + 26.0:
			vel.y = -vel.y * 0.45   # backboard
			ev = "wall"
			if long_by > BANK:
				shot = false   # thrown far too hard: it just clatters off the board
		if z <= 0.0:
			z = 0.0
			shot = false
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
		if shot and z > 18.0:
			pos = next
			continue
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
