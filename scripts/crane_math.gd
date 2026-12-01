class_name CraneMath
extends RefCounted
## Pure maths for the farm crane that lifts a rocket part into place: a trolley on a level
## jib carries a load on a cable, a damped pendulum on a moving pivot with changing length.
## Pixels and seconds. x runs along the jib, cable length is the drop below the jib.

const GRAVITY := 600.0
const SUBSTEP := 1.0 / 240.0
const MAX_FRAME := 0.25

const TRAVEL_SPEED := 90.0
const TRAVEL_ACCEL := 70.0
const HOIST_SPEED := 55.0
const LOWER_SPEED := 40.0
const CABLE_ACCEL := 90.0
const CREEP_SPEED := 6.0  # slowest hoist/lower while easing into a stop
const MIN_LEN := 12.0
## Travel starts once this share of the hoist is done, so the part is clear of the ground.
const CLEAR_SHARE := 0.7

## Damping rates in 1/s (the swing's envelope decays at half the rate).
const DAMP := 0.55
const DAMP_STEADY := 1.6
## Sideways push of a full wind as an acceleration, with a slow gust on top.
const WIND_ACCEL := 14.0
const GUST_SHARE := 0.25
const GUST_RATE := 1.7

const CALM_ANGLE := 0.05
const CALM_OMEGA := 0.12
const PAUSE_ANGLE := 0.09
const PAUSE_OMEGA := 0.22
## Safety timeouts: longest wait for calm before lowering, and longest total pause in it.
const SETTLE_LIMIT := 7.0
const PAUSE_LIMIT := 3.0
## Over the last stretch the mount's guides draw the part in, so it lands without a jump.
const GUIDE_LEN := 18.0
const GUIDE_RATE := 7.0

static func new_state(from_x: float, to_x: float, ground_len: float, carry_len: float, set_len: float) -> Dictionary:
	return {
		"x": from_x, "vel": 0.0, "angle": 0.0, "omega": 0.0,
		"len": maxf(ground_len, MIN_LEN), "len_vel": 0.0,
		"from_x": from_x, "to_x": to_x,
		"ground_len": maxf(ground_len, MIN_LEN),
		"carry_len": maxf(carry_len, MIN_LEN),
		"set_len": maxf(set_len, MIN_LEN),
		"phase": "hoist", "t": 0.0, "touched": false,
		"acc": 0.0, "settle_t": 0.0, "paused_t": 0.0, "paused": false,
	}

## Advances by dt. Time is banked and spent in fixed substeps, so any frame rate gives the
## same motion. `touched` is true only after the call in which the load lands.
static func step(state: Dictionary, wind: float, steady: bool, dt: float) -> void:
	state["touched"] = false
	state["acc"] += clampf(dt, 0.0, MAX_FRAME)
	while state["acc"] >= SUBSTEP - 1e-9:
		state["acc"] -= SUBSTEP
		_substep(state, clampf(wind, -1.0, 1.0), steady, SUBSTEP)

static func load_pos(state: Dictionary) -> Vector2:
	var a: float = state["angle"]
	var l: float = state["len"]
	return Vector2(state["x"] + sin(a) * l, cos(a) * l)

static func is_calm(state: Dictionary) -> bool:
	return absf(state["angle"]) < CALM_ANGLE and absf(state["omega"]) < CALM_OMEGA

static func _substep(s: Dictionary, wind: float, steady: bool, h: float) -> void:
	# Once landed the part rests on its mount: nothing moves any more.
	if s["phase"] == "done":
		return
	s["t"] += h
	var pivot_acc := _drive_trolley(s, h)
	_drive_cable(s, h)
	_swing(s, pivot_acc, wind, steady, h)
	_guide(s, h)
	_advance_phase(s, h)

## Moves the trolley and returns the acceleration it really had.
static func _drive_trolley(s: Dictionary, h: float) -> float:
	if s["phase"] != "travel":
		return 0.0
	var left: float = s["to_x"] - s["x"]
	var v: float = s["vel"]
	# Fastest speed from which the limited brake can still stop on the mark.
	var want := signf(left) * minf(TRAVEL_SPEED, sqrt(2.0 * TRAVEL_ACCEL * absf(left)))
	var nv := move_toward(v, want, TRAVEL_ACCEL * h)
	if absf(left) < 0.5 and absf(v) <= TRAVEL_ACCEL * h * 4.0:
		s["x"] = s["to_x"]
		s["vel"] = 0.0
		return -v / h
	s["vel"] = nv
	s["x"] += nv * h
	return (nv - v) / h

static func _drive_cable(s: Dictionary, h: float) -> void:
	var target: float = s["len"]
	var top := 0.0
	match s["phase"]:
		"hoist", "travel":
			target = s["carry_len"]
			top = HOIST_SPEED
		"settle":
			target = s["carry_len"]
			top = HOIST_SPEED
		"lower":
			target = s["set_len"]
			top = LOWER_SPEED
			_check_pause(s, h)
			if s["paused"]:
				top = 0.0
	var left: float = target - s["len"]
	var want := 0.0
	if top > 0.0:
		want = signf(left) * minf(top, maxf(sqrt(2.0 * CABLE_ACCEL * absf(left)), CREEP_SPEED))
	s["len_vel"] = move_toward(s["len_vel"], want, CABLE_ACCEL * h)
	var move: float = s["len_vel"] * h
	if top > 0.0 and absf(left) <= maxf(absf(move), 0.05):
		s["len"] = target
		s["len_vel"] = 0.0
	else:
		s["len"] = maxf(s["len"] + move, MIN_LEN)

static func _check_pause(s: Dictionary, h: float) -> void:
	var a := absf(s["angle"])
	var w := absf(s["omega"])
	if s["paused_t"] >= PAUSE_LIMIT:
		s["paused"] = false
	elif a > PAUSE_ANGLE or w > PAUSE_OMEGA:
		s["paused"] = true
	elif is_calm(s):
		s["paused"] = false
	if s["paused"]:
		s["paused_t"] += h

## angle'' = (-g sin a - pivot_acc cos a + wind cos a - 2 len' a') / len - damping a'
static func _swing(s: Dictionary, pivot_acc: float, wind: float, steady: bool, h: float) -> void:
	var a: float = s["angle"]
	var w: float = s["omega"]
	var l: float = s["len"]
	var gust := 1.0 + GUST_SHARE * sin(s["t"] * GUST_RATE)
	var side := wind * WIND_ACCEL * gust - pivot_acc
	var alpha: float = (-GRAVITY * sin(a) + side * cos(a) - 2.0 * s["len_vel"] * w) / l
	w += alpha * h
	w *= exp(-(DAMP_STEADY if steady else DAMP) * h)
	s["omega"] = w
	s["angle"] = a + w * h

static func _guide(s: Dictionary, h: float) -> void:
	if s["phase"] != "lower" or s["paused"]:
		return
	var near := 1.0 - clampf(absf(s["set_len"] - s["len"]) / GUIDE_LEN, 0.0, 1.0)
	var keep := exp(-GUIDE_RATE * near * h)
	s["angle"] *= keep
	s["omega"] *= keep

static func _advance_phase(s: Dictionary, h: float) -> void:
	match s["phase"]:
		"hoist":
			var rise: float = s["carry_len"] - s["ground_len"]
			if absf(s["len"] - s["ground_len"]) >= absf(rise) * CLEAR_SHARE - 0.01:
				s["phase"] = "travel"
		"travel":
			if s["x"] == s["to_x"] and s["vel"] == 0.0:
				s["phase"] = "settle"
		"settle":
			s["settle_t"] += h
			var hoisted: bool = s["len"] == s["carry_len"]
			if (hoisted and is_calm(s)) or s["settle_t"] >= SETTLE_LIMIT:
				s["phase"] = "lower"
		"lower":
			if s["len"] == s["set_len"]:
				# Seated on the mount: whatever trace of swing the guides left is gone.
				s["angle"] = 0.0
				s["omega"] = 0.0
				s["len_vel"] = 0.0
				s["phase"] = "done"
				s["touched"] = true
