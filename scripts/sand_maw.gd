class_name SandMaw
extends RefCounted
## Pure rules of the sand maws (unit-tested): blind burrowers that hunt by footfall. Running is loud, walking
## carries a little, creeping (Ctrl) or standing still is silent, and a leap leaves no footfall at all. A maw
## that reaches you boils the sand for a moment, then bursts up: be gone, or hit it while it is showing.

const HEAR_RUN := 230.0
const HEAR_WALK := 130.0
const ROAM_SPEED := 26.0
const HUNT_SPEED := 96.0       # faster than a walk, slower than a sprint
const NEAR := 22.0              # px: close enough to start the boil
const BOIL := 0.7               # warning before the burst
const UP := 0.9                 # time it stands out of the sand, open to a blow
const REST := 3.5               # lies still after a burst
const BITE_R := 34.0
const BITE_WATER := 18.0
const HIT_R := 46.0
const LEASH := 420.0            # px from home before it gives up
const FANG := "maw_fang"

var list: Array = []            # {id, home, pos, state, t, bit}

## Spawns `n` maws on open ground, spread apart. `blocked` takes a cell.
func setup(n: int, seed_: int, w: int, h: int, blocked: Callable) -> void:
	list.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var tries := 0
	while list.size() < n and tries < 500:
		tries += 1
		var c := Vector2i(rng.randi_range(4, w - 5), rng.randi_range(3, h - 4))
		if blocked.call(c):
			continue
		var p := Vector2(c) * 32.0 + Vector2(16, 16)
		var near := false
		for m in list:
			if (m["home"] as Vector2).distance_to(p) < 260.0:
				near = true
		if not near:
			list.append({"id": list.size(), "home": p, "pos": p, "state": "roam", "t": rng.randf() * 6.0, "bit": false})

static func hearing(speed: float, sprinting: bool, creeping: bool, airborne: bool) -> float:
	if airborne or creeping or speed < 12.0:
		return 0.0
	return HEAR_RUN if sprinting else HEAR_WALK

## One frame. `safe` = the player stands by the dome or the lander. `free` takes a px point (not rift/rim).
## Returns events: [{kind: "boil"|"burst"|"bite", pos}].
func step(delta: float, player: Vector2, hear: float, airborne: bool, safe: bool, free: Callable) -> Array:
	var ev: Array = []
	for m in list:
		var pos: Vector2 = m["pos"]
		var d := pos.distance_to(player)
		match m["state"]:
			"roam", "hunt":
				m["t"] += delta
				var v := Vector2.ZERO
				if not safe and hear > 0.0 and d < hear and (m["home"] as Vector2).distance_to(player) < LEASH:
					m["state"] = "hunt"
				if m["state"] == "hunt":
					if safe or (m["home"] as Vector2).distance_to(player) >= LEASH or d > HEAR_RUN * 1.3:
						m["state"] = "roam"
					elif d <= NEAR:
						m["state"] = "boil"
						m["t"] = 0.0
						ev.append({"kind": "boil", "pos": pos})
						continue
					elif hear > 0.0:
						v = (player - pos) / d * HUNT_SPEED
				if m["state"] == "roam":
					var goal: Vector2 = m["home"] + Vector2(cos(m["t"] * 0.35 + m["id"] * 2.0), sin(m["t"] * 0.29 + m["id"])) * 56.0
					v = (goal - pos).limit_length(1.0) * ROAM_SPEED
				var nx := pos + v * delta
				if free.call(nx):
					m["pos"] = nx
			"boil":
				m["t"] += delta
				if m["t"] >= BOIL:
					m["state"] = "up"
					m["t"] = 0.0
					m["bit"] = false
					ev.append({"kind": "burst", "pos": pos})
					if d <= BITE_R and not airborne and not safe:
						m["bit"] = true
						ev.append({"kind": "bite", "pos": pos})
			"up":
				m["t"] += delta
				if m["t"] >= UP:
					m["state"] = "rest"
					m["t"] = 0.0
			"rest":
				m["t"] += delta
				if m["t"] >= REST:
					m["state"] = "roam"
					m["t"] = 0.0
			"gone":
				pass
	return ev

## A weapon or pickaxe blow at `at`: only a maw that is out of the sand can be hit. Returns its id or -1.
func strike(at: Vector2) -> int:
	for m in list:
		if m["state"] == "up" and (m["pos"] as Vector2).distance_to(at) <= HIT_R:
			m["state"] = "gone"
			return int(m["id"])
	return -1

## Maws driven off earlier today stay under.
func banish(ids: Array) -> void:
	for m in list:
		if ids.has(int(m["id"])):
			m["state"] = "gone"
