class_name CarDodge
extends RefCounted
## Pure rules for people leaping out of the way of a fast car: spot the car coming (closest approach), hop sideways
## off its line on a short ballistic arc, then stand there a moment before walking on. Visual-only walkers use this;
## CombatView still knocks over anyone a very fast car reaches before they are clear.

const MIN_SPEED := 70.0      # px/s: slower cars are walked around, not dived from
const LOOKAHEAD := 0.8       # s: how far ahead people judge the car's path
const MARGIN := 12.0         # px of air they want beside the bodywork
const NOTICE := 150.0        # px: further away nobody reacts yet
const HOP_SECS := 0.32
const HOP_HEIGHT := 11.0
const HOP_MIN := 22.0
const HOP_MAX := 40.0
const SHAKE_SECS := 1.1      # standing, glaring after the car

static func threat(who: Vector2, car: Vector2, vel: Vector2) -> Dictionary:
	## {} when safe, else {side: unit vector off the car's line, gap: closest miss in px, eta: seconds until then}.
	var speed := vel.length()
	var rel := who - car
	if speed < MIN_SPEED or rel.length() > NOTICE:
		return {}
	var dir := vel / speed
	var ahead := rel.dot(dir)
	if ahead < -CarBody.HALF_LEN * 0.5:
		return {}   # already behind
	var eta := maxf(ahead - CarBody.HALF_LEN, 0.0) / speed
	if eta > LOOKAHEAD:
		return {}
	var off := rel - dir * ahead
	var gap := off.length()
	if gap > CarBody.HALF_WID + MARGIN:
		return {}
	var side := off / gap if gap > 0.5 else dir.orthogonal()
	return {"side": side, "gap": gap, "eta": eta}

static func hop_length(gap: float) -> float:
	## Far enough to end clear of the bodywork: the nearer the centre line, the longer the leap.
	return clampf(CarBody.HALF_WID + MARGIN + 8.0 - gap, HOP_MIN, HOP_MAX)

static func landing(who: Vector2, t: Dictionary, free: Callable = Callable()) -> Vector2:
	## Where to land: off the car's line on your own side, else the other side, else a shorter hop; stay put if boxed in.
	var side: Vector2 = t["side"]
	var len_px := hop_length(float(t["gap"]))
	var other := len_px + 2.0 * float(t["gap"])   # crossing over has to clear the line first
	for cand in [who + side * len_px, who - side * minf(other, HOP_MAX * 1.5), who + side * len_px * 0.5]:
		if not free.is_valid() or bool(free.call(cand)):
			return cand
	return who

static func start(who: Vector2, to: Vector2) -> Dictionary:
	return {"from": who, "to": to, "t": 0.0}

static func hop_pos(from: Vector2, to: Vector2, k: float) -> Vector2:
	## Ground point under the jumper: quick off the mark, easing into the landing.
	var c := clampf(k, 0.0, 1.0)
	return from.lerp(to, 1.0 - (1.0 - c) * (1.0 - c))

static func hop_height(k: float) -> float:
	var c := clampf(k, 0.0, 1.0)
	return 4.0 * HOP_HEIGHT * c * (1.0 - c)

static func step(hop: Dictionary, delta: float) -> Dictionary:
	## Advance a running dive: {pos, height, landed (this step), done (glare over)}.
	var before := float(hop["t"])
	var t := before + delta
	hop["t"] = t
	var k := t / HOP_SECS
	return {"pos": hop_pos(hop["from"], hop["to"], k), "height": hop_height(k),
		"landed": before < HOP_SECS and t >= HOP_SECS, "done": t >= HOP_SECS + SHAKE_SECS}

const AGAIN_SECS := 1.2      # after the glare, before the same person can dive again

static func drive(e: Dictionary, body: Node2D, spr: Node2D, car: Node2D, free: Callable, delta: float) -> Dictionary:
	## Shared by the street views. `e` is the walker's own state. Returns {busy: the dive owns them this frame,
	## started: a new near miss, landed, done}.
	var out := {"busy": false, "started": false, "landed": false, "done": false}
	if e.has("hop"):
		var r := step(e["hop"], delta)
		body.position = r["pos"]
		if not e.has("base_y"):
			e["base_y"] = spr.position.y
		spr.position.y = float(e["base_y"]) - float(r["height"])
		out["busy"] = true
		out["landed"] = r["landed"]
		if r["done"]:
			spr.position.y = float(e["base_y"])
			e.erase("hop")
			e["hop_cd"] = AGAIN_SECS
			out["done"] = true
		return out
	e["hop_cd"] = float(e.get("hop_cd", 0.0)) - delta
	if float(e["hop_cd"]) > 0.0 or car == null or not bool(car.get("driving")):
		return out
	var t := threat(body.position, car.position, car.get("vel"))
	if t.is_empty():
		return out
	var to := landing(body.position, t, free)
	if to == body.position:
		return out
	e["hop"] = start(body.position, to)
	out["busy"] = true
	out["started"] = true
	return out
