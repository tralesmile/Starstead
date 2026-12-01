class_name HangarGuard
extends RefCounted
## Pure model of the foot guard in the Vance hangar. His patrol is a loop round the middle crate and a function of the
## patrol clock (the static funcs). One instance per raid adds investigating: if his own cone has seen you with the meter
## past NOTICE_AT, then once you are out of sight he pauses ("?"), walks round to the last spot he saw you, looks both
## ways, walks back to where he left off, and the patrol clock (raid time minus `lag`) carries on from there.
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
const NOTICE_AT := 0.3         # meter level at which a sighting of his is worth checking
const REACT_TIME := 0.8        # the "?" pause before he sets off
const LOOK_TIME := 2.6         # looking left, then right, at the spot
const LOOK_SWING := 1.2        # rad either side
const TURN_SPEED := 6.0        # rad/s while looking
const REPLAN := 8.0            # px the glimpsed spot must move before he picks a new way there
const DOORSTEP := Vector2(48, 116)   # he never goes into the partition: he looks in from outside its door

enum Mode { PATROL, REACT, SEEK, LOOK, RETURN }

var mode: int = Mode.PATROL
var lag := 0.0                 # raid seconds spent off patrol
var alerted := false           # seen enough: he will investigate once you are out of sight
var target := Vector2.ZERO     # last spot he saw you
var pos := Vector2.ZERO        # the next four are only used off patrol
var facing := 0.0
var walking := false
var walked := 0.0
var left_at := Vector2.ZERO    # where he stepped off his patrol
var path: Array = []           # waypoints still to walk
var planned_for := Vector2.ZERO
var look_t := 0.0              # time into REACT or LOOK
var look_base := 0.0

func now(t: float) -> Dictionary:
	## Where he really is at raid time t: {pos, facing, walking, walked}.
	if mode == Mode.PATROL:
		return state(t - lag)
	return {"pos": pos, "facing": facing, "walking": walking, "walked": walked}

func investigating() -> bool:
	## True while the "?" is over his head (not on the way back).
	return mode == Mode.REACT or mode == Mode.SEEK or mode == Mode.LOOK

func advance(d: float) -> void:
	## Moves him on by d seconds. On patrol the raid clock does it; off patrol the patrol clock stands still.
	if mode == Mode.PATROL:
		return
	lag += d
	walking = false
	match mode:
		Mode.REACT:
			look_t += d
			if look_t >= REACT_TIME:
				_set_off()
		Mode.SEEK:
			if _follow(d):
				mode = Mode.LOOK
				look_t = 0.0
				look_base = (target - pos).angle() if pos.distance_to(target) > 4.0 else facing
		Mode.LOOK:
			look_t += d
			var goal := look_base
			if look_t < LOOK_TIME * 0.4:
				goal = look_base - LOOK_SWING
			elif look_t < LOOK_TIME * 0.8:
				goal = look_base + LOOK_SWING
			facing = wrapf(facing + clampf(angle_difference(facing, goal), -TURN_SPEED * d, TURN_SPEED * d), -PI, PI)
			if look_t >= LOOK_TIME:
				mode = Mode.RETURN
				path = HangarHeist.guard_path(pos, left_at)
		Mode.RETURN:
			if _follow(d):
				mode = Mode.PATROL   # he is exactly where the patrol clock stopped
				walked = 0.0

func notice(t: float, saw: bool, meter: float, p: Vector2) -> void:
	## Call after each sight check: `saw` is HIS cone only, `meter` the shared detection meter.
	if saw:
		if meter >= NOTICE_AT:
			alerted = true
		target = p
		if mode == Mode.SEEK and target.distance_to(planned_for) > REPLAN:
			_set_off()
		elif (mode == Mode.LOOK or mode == Mode.RETURN) and target.distance_to(planned_for) > 0.5:
			_set_off()
	elif alerted and mode == Mode.PATROL:
		var s := state(t - lag)
		pos = s["pos"]
		facing = s["facing"]
		walked = 0.0
		walking = false
		left_at = pos
		look_t = 0.0
		mode = Mode.REACT
	if mode != Mode.PATROL:
		alerted = false

func copy() -> HangarGuard:
	var c := HangarGuard.new()
	for k in ["mode", "lag", "alerted", "target", "pos", "facing", "walking", "walked", "left_at", "planned_for", "look_t", "look_base"]:
		c.set(k, get(k))
	c.path = path.duplicate()
	return c

func _set_off() -> void:
	mode = Mode.SEEK
	planned_for = target
	path = HangarHeist.guard_path(pos, DOORSTEP if HangarHeist.behind_partition(target) else target)

func _follow(d: float) -> bool:
	## Walks along `path`, at most SPEED * d px. True once there is nothing left to walk.
	var budget := SPEED * d
	while not path.is_empty() and budget > 0.0:
		var to: Vector2 = path[0]
		var gap := pos.distance_to(to)
		if gap > 0.001:
			facing = (to - pos).angle()
			walking = true
		var go := minf(gap, budget)
		pos = to if gap <= budget else pos.move_toward(to, go)
		walked += go
		budget -= go
		if pos == to:
			path.pop_front()
	return path.is_empty()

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

static func sees_from(s: Dictionary, p: Vector2, door_open: bool) -> bool:
	var from: Vector2 = s["pos"]
	var d := p - from
	if d.length() > RANGE or d.length() < 1.0:
		return false
	if absf(angle_difference(d.angle(), float(s["facing"]))) > FOV * 0.5:
		return false
	return not HangarHeist.guard_blocked(from, p, door_open)

static func touching_at(s: Dictionary, p: Vector2) -> bool:
	return p.distance_to(s["pos"]) < TOUCH

static func can_lift_from(s: Dictionary, p: Vector2, sneaking: bool) -> bool:
	if not sneaking:
		return false
	var d: Vector2 = p - Vector2(s["pos"])
	if d.length() > LIFT_REACH or d.length() < TOUCH:
		return false
	return absf(angle_difference(d.angle(), float(s["facing"]))) >= LIFT_BEHIND

## The same three tests for a guard who has not left his patrol, at patrol time t.
static func sees(t: float, p: Vector2, door_open: bool) -> bool:
	return sees_from(state(t), p, door_open)

static func touching(t: float, p: Vector2) -> bool:
	return touching_at(state(t), p)

static func can_lift(t: float, p: Vector2, sneaking: bool) -> bool:
	return can_lift_from(state(t), p, sneaking)

static func dir_row(facing: float) -> int:
	## Sprite sheet row: 0 down, 1 left, 2 up, 3 right.
	var v := Vector2.from_angle(facing)
	if absf(v.x) > absf(v.y):
		return 3 if v.x > 0.0 else 1
	return 0 if v.y > 0.0 else 2
