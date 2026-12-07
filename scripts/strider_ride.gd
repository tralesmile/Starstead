class_name StriderRide
extends MoonWalk
## Pure riding physics of a tamed strider (unit-tested). It replaces the walker's MoonWalk while you are in the
## saddle: a heavy animal builds speed over a second or so, turns wider the faster it runs, digs in and skids
## when you yank the reins back, and springs farther than boots can. Distances world px, times seconds.

const TOP := 235.0          # full gallop
const ACCEL := 230.0        # px/s^2 building speed
const COAST := 170.0        # reins slack
const BRAKE := 460.0        # reins hauled back against the run
const TURN_SLOW := 11.0     # rad/s at a walk
const TURN_FAST := 2.6      # rad/s at a full gallop
const BACK_ANGLE := 2.3     # rad: steering this far behind you means "stop first"
const TROT := 0.72           # share of TOP without urging it on (sprint = full gallop)
const SPRING := 1.12        # leap take-off compared with boots
const SPRING_PUSH := 165.0  # ground speed a leap carries at the least
const SEAT := 12.0          # px the rider sits above the ground
const GAIT_BOB := 2.5
const STRIDE_LEN := 34.0    # px of ground per footfall

var heading := Vector2.RIGHT
var stride := 0.0           # 0..1 through the current pair of steps
var skidding := false
var footfall := false       # true for the one step on which a foot lands

## Which saddled view the heading shows: 0 side, 1 coming towards you (down), 2 going away (up).
static func ride_view(head: Vector2) -> int:
	if absf(head.y) <= absf(head.x) * 1.4:
		return 0
	return 1 if head.y > 0.0 else 2

## Radians per second the animal can swing round at this speed.
static func turn_rate(speed: float) -> float:
	return lerpf(TURN_SLOW, TURN_FAST, clampf(speed / TOP, 0.0, 1.0))

## One step of ground movement: returns {v, heading, skid}.
static func steer(v: Vector2, head: Vector2, input: Vector2, delta: float, top: float) -> Dictionary:
	var speed := v.length()
	var dir := v / speed if speed > 4.0 else head
	if input.length() < 0.1:
		return {"v": dir * maxf(0.0, speed - COAST * delta), "heading": dir, "skid": false}
	var want := input.normalized()
	var off := dir.angle_to(want)
	if speed > 60.0 and absf(off) > BACK_ANGLE:
		return {"v": dir * maxf(0.0, speed - BRAKE * delta), "heading": dir, "skid": true}
	if speed <= 30.0:
		dir = want
	else:
		var swing := turn_rate(speed) * delta
		dir = dir.rotated(clampf(off, -swing, swing))
	# a hard turn scrubs speed
	var goal := top * clampf(input.length(), 0.0, 1.0) * (1.0 - 0.35 * clampf(absf(off) / BACK_ANGLE, 0.0, 1.0))
	var next := move_toward(speed, goal, (ACCEL if goal > speed else COAST) * delta)
	return {"v": dir * next, "heading": dir, "skid": false}

func leap(ground_v: Vector2, input: Vector2) -> Vector2:
	if not can_leap():
		return ground_v
	var out := super.leap(ground_v, input)
	vz *= SPRING
	var dir := out if out != Vector2.ZERO else heading
	return dir.normalized() * maxf(SPRING_PUSH, ground_v.length())

func step(v: Vector2, input: Vector2, delta: float, speed: float) -> Vector2:
	footfall = false
	skidding = false
	if airborne:
		return super.step(v, input, delta, speed)
	landed = false
	rest = maxf(0.0, rest - delta)
	var top := TOP * ground_mult * clampf(TROT * speed / PlayerMath.SPEED, 0.35, 1.0)
	var r := steer(v, heading, input, delta, top)
	heading = r["heading"]
	skidding = r["skid"]
	var out: Vector2 = r["v"]
	if out.length() > 10.0:
		var before := stride
		stride += out.length() * delta / (STRIDE_LEN * 2.0)
		footfall = floorf(stride * 2.0) > floorf(before * 2.0)
		stride = fposmod(stride, 1.0)
	else:
		stride = 0.0
	return out

func height() -> float:
	if airborne:
		return SEAT + h
	return SEAT + GAIT_BOB * absf(sin(stride * TAU))
