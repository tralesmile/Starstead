class_name PropAvoid
extends RefCounted
## Pure steering round loose street props. A walker keeps following its own path; this only works out the sideways
## offset added on top of it: it eases out before a prop in the way, passes beside it and eases back afterwards.
## The side is latched while anything is in the way (no left/right jitter) and the offset never ends on a blocked cell.

const BODY := 6.0          # px: half the room a walker needs
const LOOK := 36.0         # px ahead where the sidestep starts
const BEHIND := 20.0       # px past the prop (beyond its clearance) over which they drift back
const MAX_STEP := 26.0     # px: wider than this is no sidestep
const SLEW := 40.0         # px/s the offset may change (scaled up for people running)
const PROBE := 10.0        # px ahead that must be free too

static func weight(ahead: float, clear: float) -> float:
	## 1 while abreast of the prop, easing to 0 at LOOK in front and at clear + BEHIND once past.
	var far := maxf(LOOK, clear + 1.0)
	if ahead > clear:
		return 1.0 - smoothstep(clear, far, ahead)
	if ahead < -clear:
		return 1.0 - smoothstep(clear, clear + BEHIND, -ahead)
	return 1.0

static func need(base: Vector2, dir: Vector2, obstacles: Array, side: int) -> Dictionary:
	## How far to one side (+1 = walker's right, -1 = left) to get past everything in the way, including whatever
	## the first sidestep would run into. {full: px needed abreast, now: px wanted at this distance, at: ahead px}.
	var right := dir.rotated(PI * 0.5)
	var full := 0.0
	var now := 0.0
	var at := 0.0
	var changed := true
	while changed:
		changed = false
		for o in obstacles:
			var rel: Vector2 = (o["pos"] as Vector2) - base
			var ahead := rel.dot(dir)
			var clear := float(o["radius"]) + BODY
			var w := weight(ahead, clear)
			if w <= 0.001:
				continue
			var lat := rel.dot(right) * float(side)
			if full > lat - clear + 0.01 and full < lat + clear - 0.01:
				full = lat + clear
				now = maxf(now, full * w)
				at = ahead
				changed = true
	return {"full": full, "now": now, "at": at}

static func _open(p: Vector2, free: Callable) -> bool:
	return not free.is_valid() or bool(free.call(p))

static func plan(base: Vector2, dir: Vector2, obstacles: Array, side: int, free: Callable = Callable()) -> Dictionary:
	## -> {offset: wanted sideways offset (px), side: latched side, 0 when the way is clear or there is no way round}.
	var none := {"offset": Vector2.ZERO, "side": 0}
	if dir == Vector2.ZERO or obstacles.is_empty():
		return none
	var right := dir.rotated(PI * 0.5)
	var ways: Array = []
	for s: int in [1, -1]:
		var n := need(base, dir, obstacles, s)
		if float(n["full"]) <= 0.0:
			if side == 0 or side == s:
				return none   # nothing in the way
			continue
		if float(n["full"]) > MAX_STEP:
			continue
		var shift := right * float(s) * float(n["now"])
		var abreast := base + dir * maxf(float(n["at"]), 0.0) + right * float(s) * float(n["full"])
		if _open(base + shift, free) and _open(base + dir * PROBE + shift, free) and _open(abreast, free):
			ways.append({"offset": shift, "side": s, "full": n["full"]})
	if ways.is_empty():
		return none
	var best: Dictionary = ways[0]
	for w in ways:
		if int(w["side"]) == side:
			best = w
			break
		if float(w["full"]) < float(best["full"]) - 0.5:
			best = w
	return {"offset": best["offset"], "side": best["side"]}

static func ease_offset(base: Vector2, off: Vector2, want: Vector2, delta: float, rate: float = SLEW, free: Callable = Callable()) -> Vector2:
	## Slide the offset toward what is wanted without ever putting the walker on a blocked cell.
	var next := off.move_toward(want, rate * delta)
	if _open(base + next, free):
		return next
	if _open(base + off, free):
		return off
	var back := off.move_toward(Vector2.ZERO, rate * 3.0 * delta)
	return back if _open(base + back, free) else Vector2.ZERO

static func steer(e: Dictionary, base: Vector2, dir: Vector2, obstacles: Array, delta: float, free: Callable = Callable(), rate: float = SLEW) -> Vector2:
	## One tick for a walker's own state `e` (keys "off", "side"): returns the offset to draw it at, base + offset.
	var p := plan(base, dir, obstacles, int(e.get("side", 0)), free)
	e["side"] = p["side"]
	e["off"] = ease_offset(base, e.get("off", Vector2.ZERO), p["offset"], delta, rate, free)
	return e["off"]

static func obstacle(state: Dictionary) -> Dictionary:
	## A PropPhysics state as something to walk round; {} while it is flying or sliding fast.
	if float(state["z"]) > 4.0 or (state["vel"] as Vector2).length() > 40.0:
		return {}
	var r := float(PropPhysics.KINDS[state["kind"]]["radius"])
	return {"pos": state["pos"], "radius": r + (2.0 if bool(state["down"]) else 0.0)}
