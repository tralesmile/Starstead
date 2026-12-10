class_name CarBody
extends RefCounted
## Pure car-body maths: which of the 32 drawn headings to show, the footprint (reach, exits) and the sprung body
## that leans out of corners, dives under braking and squats on power (a damped spring per axis, in screen px).

const DIRS := 32
const HALF_LEN := 29.0       # drawn footprint, px
const HALF_WID := 16.0
const REACH := 17.0          # how far past the bodywork E still opens the door
const MAX_LEAN := 3.0        # px the body may move over its wheels
const STIFF := 140.0
const DAMP := 11.0           # under critical (23.7), so the body rocks once after a stop
const ACC_LIMIT := 900.0     # px/s^2: a wall hit must not throw the body off the car
const BRAKE_ACC := 260.0     # this much slowing = full dive
const TURN_ACC := 240.0      # this much sideways pull = full lean

const HEAVE_STIFF := 260.0
const HEAVE_DAMP := 12.0     # under critical (32), so a thump bounces twice
const MAX_HEAVE := 4.0       # px
const KERB_MIN_SPEED := 25.0
const KERB_FULL_SPEED := 190.0

static func kerb_kick(speed: float) -> float:
	## 0..1: how hard an axle hits a kerb. A crawl rolls over it, full thump from about 190 px/s.
	return clampf((speed - KERB_MIN_SPEED) / (KERB_FULL_SPEED - KERB_MIN_SPEED), 0.0, 1.0)

static func bump(state: Dictionary, strength: float, front: bool) -> Dictionary:
	## One axle over a kerb: the body is tossed up and that end rises (nose up for the front axle, tail for the rear).
	var out := state.duplicate()
	var s := clampf(strength, 0.0, 1.0)
	out["heave_v"] = float(out.get("heave_v", 0.0)) + 75.0 * s
	out["pitch_v"] = float(out["pitch_v"]) + (-22.0 if front else 22.0) * s
	return out

const CRUMPLE_MIN := 40.0     # px/s: a nudge below this does not jolt the body
const CRUMPLE_FULL := 260.0
const CRUMPLE_KICK := 85.0    # px/s of body velocity thrown toward the wall at a full-speed hit
const CRUMPLE_HOP := 55.0

static func crumple(speed_into: float) -> float:
	## 0..1: how hard a hit jolts the body, from the speed into the wall (along its normal).
	return clampf((speed_into - CRUMPLE_MIN) / (CRUMPLE_FULL - CRUMPLE_MIN), 0.0, 1.0)

static func crash_kick(state: Dictionary, local_normal: Vector2, speed_into: float) -> Dictionary:
	## Run 111: a wall or car hit throws the body over its wheels toward the impact (it keeps going a moment
	## while the wheels stop), then the springs pull it back with a rock. local_normal: the collision normal
	## turned into the car's frame (x along the nose, y to the right), pointing away from the wall.
	var out := state.duplicate()
	var s := crumple(speed_into)
	if s <= 0.0 or local_normal.length() < 0.001:
		return out
	var n := local_normal.normalized()
	out["pitch_v"] = float(out["pitch_v"]) - n.x * CRUMPLE_KICK * s
	out["roll_v"] = float(out["roll_v"]) - n.y * CRUMPLE_KICK * s
	out["heave_v"] = float(out.get("heave_v", 0.0)) + CRUMPLE_HOP * s
	return out

static func heave_offset(state: Dictionary) -> Vector2:
	return Vector2(0.0, -float(state.get("heave", 0.0)))

static func frame_for(heading: float) -> int:
	return posmod(roundi(heading / (TAU / DIRS)), DIRS)

static func rest() -> Dictionary:
	return {"pitch": 0.0, "pitch_v": 0.0, "roll": 0.0, "roll_v": 0.0, "heave": 0.0, "heave_v": 0.0}

static func accel(prev_vel: Vector2, vel: Vector2, heading: float, delta: float) -> Vector2:
	## (along the nose, towards the right-hand side) acceleration between two physics frames.
	if delta <= 0.0:
		return Vector2.ZERO
	var a := ((vel - prev_vel) / delta).limit_length(ACC_LIMIT)
	var f := Vector2.from_angle(heading)
	return Vector2(a.dot(f), a.dot(f.orthogonal() * -1.0))

static func targets(acc: Vector2) -> Vector2:
	## Where the body wants to sit as (pitch forward, roll right): it moves against the acceleration.
	return Vector2(clampf(-acc.x / BRAKE_ACC, -1.0, 1.0) * MAX_LEAN * 0.8,
		clampf(-acc.y / TURN_ACC, -1.0, 1.0) * MAX_LEAN * 0.8)

static func step(state: Dictionary, acc: Vector2, delta: float, soft: float = 1.0, lean: float = 1.0) -> Dictionary:
	## soft > 1: slacker, floatier springs. lean > 1: a taller body that moves further (VehicleStyles). 1,1 = sedan.
	var t := targets(acc) * lean
	var stiff := STIFF / soft
	var damp := DAMP / sqrt(soft)
	var limit := MAX_LEAN * maxf(lean, 1.0)
	var out := state.duplicate()
	var left := clampf(delta, 0.0, 0.25)
	while left > 0.0001:   # small substeps keep the spring stable at any frame rate
		var h := minf(left, 1.0 / 120.0)
		left -= h
		for axis in [["pitch", t.x], ["roll", t.y]]:
			var k: String = axis[0]
			var v: float = out[k + "_v"] + ((float(axis[1]) - float(out[k])) * stiff - float(out[k + "_v"]) * damp) * h
			out[k + "_v"] = v
			out[k] = clampf(float(out[k]) + v * h, -limit, limit)
		var z := float(out.get("heave", 0.0))
		var zv := float(out.get("heave_v", 0.0))
		zv += (-z * HEAVE_STIFF - zv * HEAVE_DAMP) * h
		out["heave_v"] = zv
		out["heave"] = clampf(z + zv * h, -MAX_HEAVE, MAX_HEAVE)
	return out

static func lean_offset(state: Dictionary, heading: float) -> Vector2:
	## Screen offset of the body over the wheels.
	var f := Vector2.from_angle(heading)
	var right := f.rotated(PI * 0.5)
	return f * float(state["pitch"]) + right * float(state["roll"])

static func in_reach(rel: Vector2, heading: float) -> bool:
	## Is a walker at `rel` from the car's centre close enough to get in, from any side?
	var local := rel.rotated(-heading)
	var dx := maxf(absf(local.x) - HALF_LEN, 0.0)
	var dy := maxf(absf(local.y) - HALF_WID, 0.0)
	return dx * dx + dy * dy < REACH * REACH

static func in_footprint(rel: Vector2, heading: float, grow: float = 0.0) -> bool:
	## Is a point (relative to the car's centre) under the bodywork, grown by `grow` px?
	var local := rel.rotated(-heading)
	return absf(local.x) <= HALF_LEN + grow and absf(local.y) <= HALF_WID - 2.0 + grow

static func corners(pos: Vector2, heading: float, grow: float = 0.0, extra_len: float = 0.0) -> PackedVector2Array:
	var f := Vector2.from_angle(heading) * (HALF_LEN - 1.0 + grow + extra_len)
	var r := Vector2.from_angle(heading + PI * 0.5) * (HALF_WID - 2.0 + grow)
	return PackedVector2Array([pos + f + r, pos + f - r, pos - f - r, pos - f + r])

static func touching(a_pos: Vector2, a_head: float, b_pos: Vector2, b_head: float, grow: float = 0.0, b_extra: float = 0.0) -> bool:
	## b_extra: how much longer than a sedan the second car is, at each end.
	## Two car footprints overlap (separating axis test): passing in the next lane is not a hit.
	var a := corners(a_pos, a_head, grow)
	var b := corners(b_pos, b_head, 0.0, b_extra)
	for h in [a_head, a_head + PI * 0.5, b_head, b_head + PI * 0.5]:
		var axis := Vector2.from_angle(h)
		var amin := INF; var amax := -INF; var bmin := INF; var bmax := -INF
		for p in a:
			amin = minf(amin, p.dot(axis)); amax = maxf(amax, p.dot(axis))
		for p in b:
			bmin = minf(bmin, p.dot(axis)); bmax = maxf(bmax, p.dot(axis))
		if amax < bmin or bmax < amin:
			return false
	return true

static func exit_spots(heading: float) -> Array[Vector2]:
	## Places to step out to, best first: driver side, other side, behind, in front.
	var f := Vector2.from_angle(heading)
	var right := f.rotated(PI * 0.5)
	return [-right * (HALF_WID + 12.0), right * (HALF_WID + 12.0), -f * (HALF_LEN + 14.0), f * (HALF_LEN + 14.0)]
