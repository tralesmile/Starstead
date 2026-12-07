class_name FernStalker
extends RefCounted
## Pure rules of the jungle's fern stalkers (unit-tested): ambush hunters that only creep while you look the other
## way. Face one and it freezes. Close enough, it coils (your warning), then pounces in a straight line: step
## aside and it skids past, winded and open to a blow. It will not rush a saddled rider or a player with a tamed
## strider at their side.

const NOTICE := 230.0
const LOOK_CONE := 0.45          # cos of the half angle you "see" (about 63 degrees each side)
const LOOK_RANGE := 300.0
const CREEP := 74.0              # px/s, only while unwatched
const PROWL := 20.0
const POUNCE_RANGE := 84.0
const COIL := 0.5
const POUNCE_SPEED := 270.0
const POUNCE_TIME := 0.42
const POUNCE_HEIGHT := 18.0
const SKID_DECAY := 7.0          # 1/s: how fast the landing slide dies
const WINDED := 2.2
const MAUL_R := 22.0
const MAUL_ENERGY := 12.0
const MAUL_PUSH := 230.0
const HIT_R := 46.0
const LEASH := 440.0
const GUARD_R := 90.0            # a tamed strider this close keeps them off
const LOOT := "raw_meat"
const LOOT_N := 2

var list: Array = []             # {id, home, pos, vel, state, t, face, hit}

func setup(n: int, seed_: int, w: int, h: int, blocked: Callable) -> void:
	list.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var tries := 0
	while list.size() < n and tries < 600:
		tries += 1
		var c := Vector2i(rng.randi_range(4, w - 5), rng.randi_range(3, h - 4))
		if blocked.call(c):
			continue
		var p := Vector2(c) * 32.0 + Vector2(16, 16)
		if list.any(func(s): return (s["home"] as Vector2).distance_to(p) < 320.0):
			continue
		list.append({"id": list.size(), "home": p, "pos": p, "vel": Vector2.ZERO, "state": "lurk", "t": rng.randf() * 6.0, "face": 1, "hit": false})

## Is the stalker inside the player's view cone?
static func watched(stalker: Vector2, player: Vector2, facing: Vector2) -> bool:
	var to := stalker - player
	var d := to.length()
	if d > LOOK_RANGE:
		return false
	if d < 1.0:
		return true
	return facing.normalized().dot(to / d) >= LOOK_CONE

## Height of the leap at time t into the pounce (a parabola, zero at both ends).
static func pounce_height(t: float) -> float:
	var f := clampf(t / POUNCE_TIME, 0.0, 1.0)
	return 4.0 * POUNCE_HEIGHT * f * (1.0 - f)

## Landing slide: the velocity bleeds off exponentially, frame-rate independent.
static func skid(vel: Vector2, delta: float) -> Vector2:
	var v := vel * exp(-SKID_DECAY * delta)
	return Vector2.ZERO if v.length() < 4.0 else v

## One frame. `safe` = by the dome or lander; `guarded` = riding, or a tamed strider beside you.
## `free` takes a site-local px point. Returns events [{kind: "coil"|"pounce"|"maul"|"land"|"spooked", pos, dir}].
func step(delta: float, player: Vector2, facing: Vector2, safe: bool, guarded: bool, airborne: bool, free: Callable) -> Array:
	var ev: Array = []
	for s in list:
		var pos: Vector2 = s["pos"]
		var to := player - pos
		var d := to.length()
		var dir := to / d if d > 0.01 else Vector2.RIGHT
		match s["state"]:
			"lurk":
				s["t"] += delta
				var goal: Vector2 = s["home"] + Vector2(cos(s["t"] * 0.25 + s["id"] * 2.0), sin(s["t"] * 0.21 + s["id"])) * 40.0
				var v: Vector2 = (goal - pos).limit_length(1.0) * PROWL
				_move(s, v * delta, free)
				if absf(v.x) > 4.0:
					s["face"] = 1 if v.x > 0.0 else -1
				s["vel"] = v
				if not safe and not guarded and d < NOTICE and (s["home"] as Vector2).distance_to(player) < LEASH:
					s["state"] = "stalk"
			"stalk":
				s["face"] = 1 if dir.x >= 0.0 else -1
				if safe or guarded or d > NOTICE * 1.4 or (s["home"] as Vector2).distance_to(player) >= LEASH:
					s["state"] = "lurk"
					if guarded and d < NOTICE:
						ev.append({"kind": "spooked", "pos": pos, "dir": -dir})
					continue
				if watched(pos, player, facing):
					s["vel"] = Vector2.ZERO
				elif d <= POUNCE_RANGE:
					s["state"] = "coil"
					s["t"] = 0.0
					s["vel"] = Vector2.ZERO
					ev.append({"kind": "coil", "pos": pos, "dir": dir})
				else:
					s["vel"] = dir * CREEP
					_move(s, dir * CREEP * delta, free)
			"coil":
				s["t"] += delta
				s["face"] = 1 if dir.x >= 0.0 else -1
				if safe or guarded:
					s["state"] = "lurk"
				elif s["t"] >= COIL:
					s["state"] = "pounce"
					s["t"] = 0.0
					s["hit"] = false
					s["vel"] = dir * POUNCE_SPEED   # aimed once: it cannot turn in the air
					ev.append({"kind": "pounce", "pos": pos, "dir": dir})
			"pounce":
				s["t"] += delta
				_move(s, (s["vel"] as Vector2) * delta, free)
				if not s["hit"] and not airborne and not safe and (s["pos"] as Vector2).distance_to(player) <= MAUL_R:
					s["hit"] = true
					ev.append({"kind": "maul", "pos": s["pos"], "dir": (s["vel"] as Vector2).normalized()})
				if s["t"] >= POUNCE_TIME:
					s["state"] = "winded"
					s["t"] = 0.0
					ev.append({"kind": "land", "pos": s["pos"], "dir": (s["vel"] as Vector2).normalized()})
			"winded":
				s["t"] += delta
				s["vel"] = skid(s["vel"], delta)
				_move(s, (s["vel"] as Vector2) * delta, free)
				if s["t"] >= WINDED:
					s["state"] = "lurk"
					s["t"] = 0.0
			"gone":
				pass
	return ev

func _move(s: Dictionary, by: Vector2, free: Callable) -> void:
	var pos: Vector2 = s["pos"]
	if free.call(pos + Vector2(by.x, 0)):
		pos.x += by.x
	if free.call(pos + Vector2(0, by.y)):
		pos.y += by.y
	s["pos"] = pos

## A blow at `at`: lands while it coils or lies winded. Returns the id driven off, or -1.
func strike(at: Vector2) -> int:
	for s in list:
		if (s["state"] == "winded" or s["state"] == "coil") and (s["pos"] as Vector2).distance_to(at) <= HIT_R:
			s["state"] = "gone"
			return int(s["id"])
	return -1

func banish(ids: Array) -> void:
	for s in list:
		if ids.has(int(s["id"])):
			s["state"] = "gone"
