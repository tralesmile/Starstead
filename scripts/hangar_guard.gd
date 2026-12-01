class_name HangarGuard
extends RefCounted
## Pure patrol of the foot guard in the Vance hangar: a loop round the middle crate. His state is a function of time.
## He walks a leg, then stops at the corner and looks round: ahead, then outwards, then down the next leg.
## He carries the keycard for the partition door; it can be lifted by sneaking up behind him.

const PATH := [Vector2(128, 144), Vector2(320, 144), Vector2(320, 232), Vector2(128, 232)]
const SPEED := 40.0
const PAUSE := 2.7             # seconds stopped at each corner
const LOOK_AHEAD := 0.35       # share of the pause spent looking ahead, then LOOK_OUT outwards, then the next leg
const LOOK_OUT := 0.65
const RANGE := 84.0            # short vision cone
const FOV := 1.15
const TOUCH := 14.0            # bumping into him trips the alarm
const LIFT_REACH := 30.0
const LIFT_BEHIND := 1.75      # rad: the player must be at least this far round from where he faces
const LIFT_TIME := 1.2

static func cycle() -> float:
	var s := 0.0
	for i in PATH.size():
		s += (PATH[i] as Vector2).distance_to(PATH[(i + 1) % PATH.size()]) / SPEED + PAUSE
	return s

static func state(t: float) -> Dictionary:
	## {pos, facing (rad), walking, walked (px along the leg, for the walk frames)}
	var u := fposmod(t, cycle())
	for i in PATH.size():
		var a: Vector2 = PATH[i]
		var b: Vector2 = PATH[(i + 1) % PATH.size()]
		var c: Vector2 = PATH[(i + 2) % PATH.size()]
		var heading := (b - a).angle()
		var walk := a.distance_to(b) / SPEED
		if u < walk:
			return {"pos": a.lerp(b, u / walk), "facing": heading, "walking": true, "walked": u * SPEED}
		u -= walk
		if u < PAUSE:
			var f := u / PAUSE
			var face := heading
			if f >= LOOK_OUT:
				face = (c - b).angle()
			elif f >= LOOK_AHEAD:
				face = heading - angle_difference(heading, (c - b).angle())
			return {"pos": b, "facing": face, "walking": false, "walked": 0.0}
		u -= PAUSE
	return {"pos": PATH[0], "facing": 0.0, "walking": false, "walked": 0.0}

static func sees(t: float, p: Vector2, door_open: bool) -> bool:
	var s := state(t)
	var from: Vector2 = s["pos"]
	var d := p - from
	if d.length() > RANGE or d.length() < 1.0:
		return false
	if absf(angle_difference(d.angle(), float(s["facing"]))) > FOV * 0.5:
		return false
	return not HangarHeist.guard_blocked(from, p, door_open)

static func touching(t: float, p: Vector2) -> bool:
	return p.distance_to(state(t)["pos"]) < TOUCH

static func can_lift(t: float, p: Vector2, sneaking: bool) -> bool:
	if not sneaking:
		return false
	var s := state(t)
	var d: Vector2 = p - Vector2(s["pos"])
	if d.length() > LIFT_REACH or d.length() < TOUCH:
		return false
	return absf(angle_difference(d.angle(), float(s["facing"]))) >= LIFT_BEHIND

static func dir_row(facing: float) -> int:
	## Sprite sheet row: 0 down, 1 left, 2 up, 3 right.
	var v := Vector2.from_angle(facing)
	if absf(v.x) > absf(v.y):
		return 3 if v.x > 0.0 else 1
	return 0 if v.y > 0.0 else 2
