class_name AnimalDodge
extends RefCounted
## Pure rules for animals scattering from the player's fast car (people use CarDodge). Each species has its own
## profile: how soon it notices, how long it dithers, the shape of its jumps and how it flees afterwards.
## A dodge is a state machine: react (frozen, head up) -> hops -> run (speed decays exponentially) -> glare.
## Every jump is checked along its whole ground path, so nobody clears a fence or ends in water or a wall.

# notice px, look s (how far ahead they judge the car), margin/hop_min/hop_max px for the leap off the car's line,
# react s before moving, secs/high/drag/hang/flutter shape the first jump (drag 1 = steady ground speed, higher =
# slows in the air; hang < 1 = early peak and a long floaty fall), shuffle = a walked side-step, bounds = further
# jumps [secs, high, px], zig = degrees either side of the escape line, run px/s with time constant tau, glare s.
const PROFILES := {
	"rabbit": {"notice": 175.0, "look": 0.95, "react": 0.0, "secs": 0.2, "high": 7.0, "margin": 12.0, "hop_min": 24.0, "hop_max": 40.0,
		"bounds": [[0.17, 5.0, 24.0], [0.17, 5.0, 24.0], [0.16, 4.0, 22.0], [0.16, 4.0, 20.0]], "zig": 48.0, "run": 150.0, "tau": 0.5},
	"chicken": {"notice": 150.0, "look": 0.8, "react": 0.06, "secs": 0.78, "high": 26.0, "margin": 12.0, "hop_min": 30.0, "hop_max": 48.0,
		"drag": 2.4, "hang": 0.62, "flutter": 2.2, "run": 95.0, "tau": 0.4, "feathers": 6},
	"deer": {"notice": 230.0, "look": 1.15, "react": 0.05, "secs": 0.52, "high": 21.0, "margin": 16.0, "hop_min": 62.0, "hop_max": 82.0,
		"drag": 1.2, "bounds": [[0.4, 14.0, 56.0], [0.36, 11.0, 48.0]], "zig": 14.0, "run": 175.0, "tau": 1.15},
	"horse": {"notice": 200.0, "look": 1.05, "react": 0.1, "secs": 0.46, "high": 12.0, "margin": 18.0, "hop_min": 36.0, "hop_max": 56.0,
		"drag": 1.2, "bounds": [[0.4, 8.0, 50.0]], "run": 165.0, "tau": 0.85},
	"goat": {"notice": 155.0, "look": 0.85, "react": 0.12, "secs": 0.36, "high": 14.0, "margin": 13.0, "hop_min": 26.0, "hop_max": 44.0,
		"bounds": [[0.24, 7.0, 22.0]], "zig": 25.0, "run": 80.0, "tau": 0.5},
	"sheep": {"notice": 130.0, "look": 0.95, "react": 0.28, "secs": 0.46, "high": 2.5, "margin": 13.0, "hop_min": 24.0, "hop_max": 42.0,
		"shuffle": true, "run": 40.0, "tau": 0.4, "glare": 0.7},
	"cow": {"notice": 135.0, "look": 1.05, "react": 0.4, "secs": 0.62, "high": 1.2, "margin": 15.0, "hop_min": 26.0, "hop_max": 44.0,
		"shuffle": true, "glare": 1.5},
	"boar": {"notice": 95.0, "look": 0.34, "react": 0.0, "secs": 0.26, "high": 6.0, "margin": 11.0, "hop_min": 22.0, "hop_max": 38.0,
		"glare": 1.3, "face_car": true},
	"dog": {"notice": 135.0, "look": 0.65, "react": 0.08, "secs": 0.3, "high": 10.0, "margin": 12.0, "hop_min": 24.0, "hop_max": 40.0,
		"run": 60.0, "tau": 0.3, "glare": 0.5, "face_car": true},
}
const MIN_SPEED := CarDodge.MIN_SPEED
const AGAIN_SECS := 0.7      # calm time after a whole dodge before the next
const RUN_STOP := 18.0       # px/s: a slower flight is over
const RUN_MAX := 3.0         # s
const FORWARD_BIAS := 0.35   # fleeing animals angle a little away from where the car is going
const PATH_STEP := 6.0       # px between ground checks under a jump
const SHOVE_SPEED := 220.0   # px/s: the bumper eases a slow animal aside, it is never driven through or hurt
const SHOVE_GROW := 3.0

static func profile(id: String) -> Dictionary:
	return PROFILES.get(id, PROFILES["chicken"])

static func threat(id: String, who: Vector2, car: Vector2, vel: Vector2) -> Dictionary:
	## Like CarDodge.threat, with the species' own eyes: {} or {side, gap, eta}.
	var p := profile(id)
	var speed := vel.length()
	var rel := who - car
	if speed < MIN_SPEED or rel.length() > float(p["notice"]):
		return {}
	var dir := vel / speed
	var ahead := rel.dot(dir)
	if ahead < -CarBody.HALF_LEN * 0.5:
		return {}
	var eta := maxf(ahead - CarBody.HALF_LEN, 0.0) / speed
	if eta > float(p["look"]):
		return {}
	var off := rel - dir * ahead
	var gap := off.length()
	if gap > CarBody.HALF_WID + float(p["margin"]):
		return {}
	return {"side": off / gap if gap > 0.5 else dir.orthogonal(), "gap": gap, "eta": eta}

static func path_free(from: Vector2, to: Vector2, free: Callable) -> bool:
	if not free.is_valid():
		return true
	var n := maxi(1, ceili(from.distance_to(to) / PATH_STEP))
	for i in range(1, n + 1):
		if not bool(free.call(from.lerp(to, float(i) / n))):
			return false
	return true

static func hop_length(id: String, gap: float) -> float:
	var p := profile(id)
	return clampf(CarBody.HALF_WID + float(p["margin"]) + 8.0 - gap, float(p["hop_min"]), float(p["hop_max"]))

static func landing(id: String, who: Vector2, t: Dictionary, free: Callable = Callable()) -> Vector2:
	## Own side first, then across the line (far enough to clear it), then shorter; `who` when boxed in.
	var side: Vector2 = t["side"]
	var len_px := hop_length(id, float(t["gap"]))
	var across := minf(len_px + 2.0 * float(t["gap"]), float(profile(id)["hop_max"]) * 1.5)
	for cand in [who + side * len_px, who - side * across, who + side * len_px * 0.5]:
		if path_free(who, cand, free):
			return cand
	return who

static func start(id: String, who: Vector2, car: Vector2, vel: Vector2, free: Callable = Callable(), zig_sign: float = 1.0) -> Dictionary:
	## A new dodge state, or {} when the car is no threat or there is nowhere to go.
	var t := threat(id, who, car, vel)
	if t.is_empty():
		return {}
	var to := landing(id, who, t, free)
	if to == who:
		return {}
	var escape := ((to - who).normalized() + vel.normalized() * FORWARD_BIAS).normalized()
	return {"id": id, "phase": "react", "t": 0.0, "pos": who, "from": who, "to": to, "hop": 0, "escape": escape,
		"zig": 1.0 if zig_sign >= 0.0 else -1.0, "face": to - who, "car": car}

static func shape(id: String, hop: int) -> Dictionary:
	## {secs, high, drag, hang, flutter, shuffle} for jump number `hop` (0 = the leap off the line).
	var p := profile(id)
	if hop == 0:
		return {"secs": float(p["secs"]), "high": float(p["high"]), "drag": float(p.get("drag", 1.5)),
			"hang": float(p.get("hang", 1.0)), "flutter": float(p.get("flutter", 0.0)), "shuffle": bool(p.get("shuffle", false))}
	var b: Array = p["bounds"][hop - 1]
	return {"secs": float(b[0]), "high": float(b[1]), "drag": 1.1, "hang": 1.0, "flutter": 0.0, "shuffle": false}

static func ground_k(s: Dictionary, k: float) -> float:
	## Share of the ground distance covered at time share k.
	var c := clampf(k, 0.0, 1.0)
	if bool(s["shuffle"]):
		return c * c * (3.0 - 2.0 * c)   # heavy feet: slow to start, slow to stop
	return 1.0 - pow(1.0 - c, float(s["drag"]))

static func height(s: Dictionary, k: float) -> float:
	var c := clampf(k, 0.0, 1.0)
	if c <= 0.0 or c >= 1.0:
		return 0.0
	if bool(s["shuffle"]):
		return float(s["high"]) * absf(sin(c * TAU))   # two plodding steps
	var u := pow(c, float(s["hang"]))
	var h := 4.0 * float(s["high"]) * u * (1.0 - u)
	if float(s["flutter"]) > 0.0:   # wing beats, about 8 a second, fading at both ends
		h += float(s["flutter"]) * sin(c * float(s["secs"]) * TAU * 8.0) * sin(c * PI)
	return maxf(h, 0.0)

static func next_bound(state: Dictionary, free: Callable) -> Vector2:
	## Where jump number state.hop goes: along the escape line, zig-zagging; turns aside from obstacles.
	var p := profile(state["id"])
	var n := int(state["hop"])
	var px := float(p["bounds"][n - 1][2])
	var zig := deg_to_rad(float(p.get("zig", 0.0))) * float(state["zig"]) * (1.0 if n % 2 == 1 else -1.0)
	var from: Vector2 = state["pos"]
	var esc: Vector2 = state["escape"]
	for turn in [zig, -zig, 0.0, PI * 0.35, -PI * 0.35, PI * 0.5, -PI * 0.5]:
		var cand := from + esc.rotated(turn) * px
		if path_free(from, cand, free):
			if absf(turn) > PI * 0.3 and absf(turn) > absf(zig) + 0.01:
				state["escape"] = esc.rotated(turn)   # went round an obstacle: that is the way out now
			return cand
	return from

static func run_dir(from: Vector2, dir: Vector2, dist: float, free: Callable) -> Vector2:
	## The first open heading near `dir` (never straight back), or ZERO when cornered.
	for turn in [0.0, PI * 0.25, -PI * 0.25, PI * 0.5, -PI * 0.5]:
		var d := dir.rotated(turn)
		if path_free(from, from + d * maxf(dist, PATH_STEP), free):
			return d
	return Vector2.ZERO

static func run_speed(id: String, t: float) -> float:
	var p := profile(id)
	if float(p.get("run", 0.0)) <= 0.0:
		return 0.0
	return float(p["run"]) * exp(-t / float(p["tau"]))

static func step(state: Dictionary, delta: float, free: Callable = Callable()) -> Dictionary:
	## Advance: {pos, height, phase, takeoff, landed (this step), done}. Long frames are split across phases.
	var out := {"takeoff": false, "landed": false, "done": false, "height": 0.0}
	var p := profile(state["id"])
	var left := delta
	while left > 0.00001 and state["phase"] != "done":
		var h := minf(left, 1.0 / 60.0)
		left -= h
		state["t"] = float(state["t"]) + h
		var t := float(state["t"])
		match String(state["phase"]):
			"react":
				if t >= float(p["react"]):
					_phase(state, "hop")
					out["takeoff"] = true
			"hop":
				var s := shape(state["id"], int(state["hop"]))
				var k := t / float(s["secs"])
				state["pos"] = (state["from"] as Vector2).lerp(state["to"], ground_k(s, k))
				if k >= 1.0:
					out["landed"] = true
					state["pos"] = state["to"]
					_after_landing(state, free)
			"run":
				var v := run_speed(state["id"], t)
				var pos: Vector2 = state["pos"]
				var dir := run_dir(pos, state["escape"], v * h + PATH_STEP, free) if v >= RUN_STOP and t < RUN_MAX else Vector2.ZERO
				if dir == Vector2.ZERO:
					_phase(state, "glare")
				else:
					state["escape"] = dir
					state["face"] = dir
					state["pos"] = pos + dir * v * h
			"glare":
				if bool(p.get("face_car", false)):
					state["face"] = (state["car"] as Vector2) - (state["pos"] as Vector2)
				if t >= float(p.get("glare", 0.0)):
					_phase(state, "done")
	if state["phase"] == "hop":
		var sh := shape(state["id"], int(state["hop"]))
		out["height"] = height(sh, float(state["t"]) / float(sh["secs"]))
	out["pos"] = state["pos"]
	out["phase"] = state["phase"]
	out["done"] = state["phase"] == "done"
	return out

static func _phase(state: Dictionary, name: String) -> void:
	state["phase"] = name
	state["t"] = 0.0

static func _after_landing(state: Dictionary, free: Callable) -> void:
	var bounds: Array = profile(state["id"]).get("bounds", [])
	var n := int(state["hop"])
	if n < bounds.size():
		state["hop"] = n + 1
		var to := next_bound(state, free)
		if to != state["pos"]:
			state["from"] = state["pos"]
			state["to"] = to
			state["face"] = to - (state["pos"] as Vector2)
			_phase(state, "hop")
			return
	_phase(state, "run")

static func nudge(state: Dictionary, offset: Vector2) -> void:
	## Something outside moved the animal (the bumper): carry the running dodge along with it.
	for k in ["pos", "from", "to"]:
		state[k] = (state[k] as Vector2) + offset

static func shove(who: Vector2, car: Vector2, heading: float, delta: float, free: Callable = Callable()) -> Vector2:
	## An animal on the ground under the bodywork is eased out sideways (own side first). Unchanged if clear or pinned.
	if not CarBody.in_footprint(who - car, heading, SHOVE_GROW):
		return who
	var local := (who - car).rotated(-heading)
	var sgn := 1.0 if local.y >= 0.0 else -1.0
	var edge := CarBody.HALF_WID + SHOVE_GROW
	for s in [sgn, -sgn]:
		var goal := car + Vector2(local.x, s * edge).rotated(heading)
		var np := who.move_toward(goal, SHOVE_SPEED * delta)
		if path_free(who, np, free):
			return np
	return who

static func drive(e: Dictionary, id: String, pos: Vector2, car: Node2D, free: Callable, delta: float) -> Dictionary:
	## Shared by the animal views. `e` is the animal's own state. Returns {busy: the dodge owns it this frame,
	## started, takeoff, landed, done, pos, height, phase, face}.
	var out := {"busy": false, "started": false, "takeoff": false, "landed": false, "done": false, "pos": pos, "height": 0.0, "phase": "", "face": Vector2.ZERO}
	var live: bool = car != null and bool(car.get("driving"))
	if not e.has("dodge"):
		e["dodge_cd"] = maxf(0.0, float(e.get("dodge_cd", 0.0)) - delta)
	var state: Dictionary = e.get("dodge", {})
	# idle ones may start; one already fleeing or glaring starts over if the car comes round at it again
	if live and ((state.is_empty() and float(e.get("dodge_cd", 0.0)) <= 0.0) or String(state.get("phase", "")) in ["run", "glare"]):
		var fresh := start(id, pos, car.position, car.get("vel"), free, 1.0 if randf() < 0.5 else -1.0)
		if not fresh.is_empty():
			state = fresh
			e["dodge"] = fresh
			out["started"] = true
	if state.is_empty():
		return out
	if live:
		state["car"] = car.position
	var r := step(state, delta, free)
	for k in ["pos", "height", "phase", "takeoff", "landed", "done"]:
		out[k] = r[k]
	out["face"] = state["face"]
	out["busy"] = true
	if r["done"]:
		e.erase("dodge")
		e["dodge_cd"] = AGAIN_SECS
	return out
