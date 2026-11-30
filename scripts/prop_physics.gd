class_name PropPhysics
extends RefCounted
## Pure physics for loose street furniture (cones, bins, crates) in Port Halden: a car clips one and sends it
## tumbling on a ballistic toss, it skids to rest with sliding friction, bounces off walls, and the heavier it is
## the less it flies and the more it slows the car. Left alone and out of sight, the city sets it back up.

# mass relative to the car (= 10), slide px/s^2 of ground friction, wall/ground restitution, radius px, toss = lift
const KINDS := {
	"cone": {"mass": 0.25, "slide": 190.0, "wall": 0.55, "radius": 5.0, "toss": 0.42},
	"bin": {"mass": 0.9, "slide": 240.0, "wall": 0.4, "radius": 7.0, "toss": 0.28},
	"crate": {"mass": 1.8, "slide": 320.0, "wall": 0.25, "radius": 8.0, "toss": 0.16},
}
const CAR_MASS := 10.0
const GRAVITY := 520.0
const BOUNCE := 0.35          # how much of the fall comes back on landing
const MIN_HIT := 12.0         # px/s into the prop: slower than this it is only nudged aside
const TOPPLE_SPEED := 55.0    # px/s: hit harder than this and it goes over
const MAX_SPEED := 420.0
const RIGHT_AFTER := 20.0     # s at rest before the city may put it back
const RIGHT_DIST := 380.0     # px: only when nobody is looking (a zoom 1.5 screen is about 215 px half-wide)

static func rest(kind: String, home: Vector2) -> Dictionary:
	return {"kind": kind, "home": home, "pos": home, "vel": Vector2.ZERO, "z": 0.0, "vz": 0.0,
		"angle": 0.0, "spin": 0.0, "down": false, "idle": 0.0}

static func overlap(prop: Vector2, radius: float, car: Vector2, heading: float, half_len: float, half_wid: float) -> Dictionary:
	## {} when clear, else {normal: unit vector pushing the prop out of the car's footprint, depth: px}.
	var local := (prop - car).rotated(-heading)
	var near := Vector2(clampf(local.x, -half_len, half_len), clampf(local.y, -half_wid, half_wid))
	var d := local - near
	var dist := d.length()
	if dist > 0.01:
		if dist >= radius:
			return {}
		return {"normal": (d / dist).rotated(heading), "depth": radius - dist}
	var gap_x := half_len - absf(local.x)
	var gap_y := half_wid - absf(local.y)
	var n := Vector2(1.0 if local.x >= 0.0 else -1.0, 0.0) if gap_x < gap_y else Vector2(0.0, 1.0 if local.y >= 0.0 else -1.0)
	return {"normal": n.rotated(heading), "depth": minf(gap_x, gap_y) + radius}

static func hit(state: Dictionary, car: Vector2, heading: float, car_vel: Vector2, half_len: float, half_wid: float) -> Dictionary:
	## One car-prop contact. -> {state, car_factor (multiply the car's velocity), strength 0..1, struck: bool}.
	var k: Dictionary = KINDS[state["kind"]]
	var out := {"state": state, "car_factor": 1.0, "strength": 0.0, "struck": false}
	if float(state["z"]) > 14.0:
		return out   # flying over the bonnet
	var c := overlap(state["pos"], float(k["radius"]), car, heading, half_len, half_wid)
	if c.is_empty():
		return out
	var s := state.duplicate()
	var n: Vector2 = c["normal"]
	s["pos"] = (s["pos"] as Vector2) + n * float(c["depth"])
	s["idle"] = 0.0
	var closing := (car_vel - (s["vel"] as Vector2)).dot(n)
	out["state"] = s
	if closing <= 0.0:
		return out
	var m := float(k["mass"])
	var share := CAR_MASS / (CAR_MASS + m)
	if closing < MIN_HIT:
		s["vel"] = (s["vel"] as Vector2) + n * closing
		return out
	var kick := closing * share * (1.0 + float(k["wall"]))
	s["vel"] = ((s["vel"] as Vector2) + n * kick).limit_length(MAX_SPEED)
	s["vz"] = maxf(float(s["vz"]), closing * float(k["toss"]))
	var side := signf(Vector2.from_angle(heading).cross(n))
	s["spin"] = (side if side != 0.0 else 1.0) * closing * 0.06 / (0.5 + m)
	if closing >= TOPPLE_SPEED:
		s["down"] = true
	out["car_factor"] = 1.0 - clampf(m / (CAR_MASS + m) * 0.7 * clampf(closing / maxf(car_vel.length(), 1.0), 0.0, 1.0), 0.0, 0.3)
	out["strength"] = clampf(closing / 220.0, 0.0, 1.0)
	out["struck"] = true
	return out

static func moving(state: Dictionary) -> bool:
	return (state["vel"] as Vector2) != Vector2.ZERO or float(state["z"]) > 0.0 or float(state["vz"]) != 0.0

static func step(state: Dictionary, delta: float, blocked: Callable = Callable()) -> Dictionary:
	## Fly, land, bounce, skid and stop. `blocked(pos) -> bool` marks walls and water.
	var s := state.duplicate()
	if not moving(s):
		s["idle"] = float(s["idle"]) + delta
		return s
	var k: Dictionary = KINDS[s["kind"]]
	var z := float(s["z"])
	var vz := float(s["vz"])
	var vel: Vector2 = s["vel"]
	if z > 0.0 or vz > 0.0:
		vz -= GRAVITY * delta
		z += vz * delta
		if z <= 0.0:
			z = 0.0
			vz = -vz * BOUNCE if vz < -60.0 else 0.0
			vel *= 0.8   # a landing scrubs off some speed
	else:
		vel = vel.move_toward(Vector2.ZERO, float(k["slide"]) * delta)
		s["spin"] = move_toward(float(s["spin"]), 0.0, 14.0 * delta)
	var pos: Vector2 = s["pos"]
	for axis in 2:   # one axis at a time, so it slides along a wall instead of sticking
		var next := pos
		next[axis] += vel[axis] * delta
		if blocked.is_valid() and bool(blocked.call(next)):
			vel[axis] = -vel[axis] * float(k["wall"])
			s["spin"] = -float(s["spin"]) * 0.5
		else:
			pos = next
	s["pos"] = pos
	s["vel"] = vel
	s["z"] = z
	s["vz"] = vz
	s["angle"] = fposmod(float(s["angle"]) + float(s["spin"]) * delta, TAU)
	if vel == Vector2.ZERO and z == 0.0 and vz == 0.0:
		s["spin"] = 0.0
	return s

static func may_right(state: Dictionary, watcher: Vector2) -> bool:
	if (state["pos"] as Vector2) == (state["home"] as Vector2) and not bool(state["down"]):
		return false
	return float(state["idle"]) >= RIGHT_AFTER and watcher.distance_to(state["pos"]) > RIGHT_DIST and watcher.distance_to(state["home"]) > RIGHT_DIST

static func layout() -> Array:
	## Where the loose things stand: {kind, pos in px}. All on Port Halden pavement, clear of doors and lamps.
	var out: Array = []
	var put := func(kind: String, cell: Vector2i, off: Vector2) -> void:
		out.append({"kind": kind, "pos": Vector2(cell) * 32.0 + off})
	for x in [197, 198, 199]:   # roadworks cones along the kerb
		put.call("cone", Vector2i(x, 2), Vector2(8, 9))
		put.call("cone", Vector2i(x, 2), Vector2(24, 9))
	for y in [5, 6, 7]:
		put.call("cone", Vector2i(194, y), Vector2(10, 16))
	for x in [172, 183, 188, 200, 210]:
		put.call("bin", Vector2i(x, -2), Vector2(12, 16))
	for x in [173, 182]:
		put.call("bin", Vector2i(x, 2), Vector2(16, 14))
	put.call("crate", Vector2i(171, -2), Vector2(16, 18))
	put.call("crate", Vector2i(205, -2), Vector2(10, 18))
	put.call("crate", Vector2i(205, -2), Vector2(26, 20))
	return out
