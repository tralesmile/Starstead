class_name BoarCharge
extends RefCounted
## Pure rules for an angry boar's charge: it plants and paws the ground (WINDUP), its aim locks part-way through,
## it lunges straight along that line (CHARGE, side-steppable), then stands winded (RECOVER, the punish window).
## The caller passes `free` (the same ground check animals walk with), so a lunge never crosses walls or water.

enum {IDLE, WINDUP, CHARGE, RECOVER}

const TRIGGER := 72.0       # px: an angry boar this close starts to wind up
const WINDUP_TIME := 0.75   # s
const LOCK_AT := 0.65       # share of the wind-up after which the line is fixed (the last 0.26 s)
const LUNGE_SPEED := 250.0  # px/s
const LUNGE_DIST := 112.0   # px (3.5 tiles): carries on past where the player stood
const HIT_RADIUS := 15.0    # px between the boar's path and the player's feet
const RECOVER_TIME := 0.9   # s
const COOLDOWN := 0.7       # s after recovering before the next wind-up
const KEEP_OFF := 26.0      # px: between charges it closes in no nearer than this
const PAW_TIMES := [0.08, 0.32, 0.56]   # s into the wind-up: a hoof scrapes back and kicks up dust
const SUBSTEP := 4.0        # px: ground is checked this finely along the lunge

static func new_state() -> Dictionary:
	return {"phase": IDLE, "t": 0.0, "cd": 0.0, "dir": Vector2.RIGHT, "left": 0.0, "struck": false}

static func busy(s: Dictionary) -> bool:
	return int(s["phase"]) != IDLE

static func cancel(s: Dictionary) -> void:
	s["phase"] = IDLE
	s["t"] = 0.0
	s["cd"] = COOLDOWN

static func progress(s: Dictionary) -> float:
	## 0..1 through the wind-up, -1 otherwise (drives TelegraphMark).
	return clampf(float(s["t"]) / WINDUP_TIME, 0.0, 1.0) if int(s["phase"]) == WINDUP else -1.0

static func step(s: Dictionary, dt: float, pos: Vector2, target: Vector2, angry: bool, free: Callable) -> Dictionary:
	## Advances the state. Returns {pos, paw, lunged, hit, bumped}; the caller moves the boar to pos and applies damage on hit.
	var out := {"pos": pos, "paw": false, "lunged": false, "hit": false, "bumped": false}
	match int(s["phase"]):
		IDLE:
			s["cd"] = maxf(0.0, float(s["cd"]) - dt)
			if angry and float(s["cd"]) <= 0.0 and pos.distance_to(target) <= TRIGGER:
				s["phase"] = WINDUP
				s["t"] = 0.0
				s["dir"] = _aim(pos, target, s["dir"])
		WINDUP:
			var was := float(s["t"])
			s["t"] = was + dt
			for p in PAW_TIMES:
				if was < float(p) and float(s["t"]) >= float(p):
					out["paw"] = true
			if was < WINDUP_TIME * LOCK_AT:
				s["dir"] = _aim(pos, target, s["dir"])
			if float(s["t"]) >= WINDUP_TIME:
				s["phase"] = CHARGE
				s["t"] = 0.0
				s["left"] = LUNGE_DIST
				s["struck"] = false
				out["lunged"] = true
		CHARGE:
			s["t"] = float(s["t"]) + dt
			var travel := minf(LUNGE_SPEED * dt, float(s["left"]))
			var at := pos
			while travel > 0.001:
				var d := minf(SUBSTEP, travel)
				var nx: Vector2 = at + (s["dir"] as Vector2) * d
				if free.is_valid() and not bool(free.call(nx)):
					out["bumped"] = true
					s["left"] = 0.0
					break
				if not s["struck"] and Geometry2D.get_closest_point_to_segment(target, at, nx).distance_to(target) <= HIT_RADIUS:
					s["struck"] = true
					out["hit"] = true
				at = nx
				travel -= d
				s["left"] = float(s["left"]) - d
			out["pos"] = at
			if float(s["left"]) <= 0.001:
				s["phase"] = RECOVER
				s["t"] = 0.0
		RECOVER:
			s["t"] = float(s["t"]) + dt
			if float(s["t"]) >= RECOVER_TIME:
				cancel(s)
	return out

static func _aim(pos: Vector2, target: Vector2, old: Vector2) -> Vector2:
	var d := target - pos
	return old if d.length() < 0.001 else d.normalized()

static func pose(s: Dictionary) -> Dictionary:
	## Sprite look in whole pixels: {shift (added to the sprite), scale (used outside the wind-up), frame}.
	var t := float(s["t"])
	var dir: Vector2 = s["dir"]
	match int(s["phase"]):
		WINDUP:
			var k := progress(s)
			var back := -dir * 4.0 * minf(k * 2.0, 1.0)   # rears back off the line it will take
			var shake := (1.0 if fposmod(t * 18.0, 1.0) < 0.5 else -1.0) * (1.0 if k < LOCK_AT else 2.0)
			return {"shift": (back + Vector2(shake, 0)).round(), "scale": Vector2.ONE, "frame": int(t * 8.0) % 2}
		CHARGE:
			return {"shift": Vector2.ZERO, "scale": Vector2(1.18, 0.88), "frame": int(t * 16.0) % 2}
		RECOVER:
			var pant := 0.04 * sin(t * 16.0)
			return {"shift": Vector2.ZERO, "scale": Vector2(1.08 - pant, 0.88 + pant), "frame": 0}
	return {"shift": Vector2.ZERO, "scale": Vector2.ONE, "frame": 0}
