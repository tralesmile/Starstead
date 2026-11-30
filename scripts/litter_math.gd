class_name LitterMath
extends RefCounted
## Pure physics for the rubbish that bursts out of a knocked-over bin: each bit is tossed on a small ballistic arc,
## bounces, skids and settles. Paper flutters down slowly, cans clink and slide far, apple cores thud.

const PAPER := 0
const CAN := 1
const CORE := 2
# gravity px/s^2, air drag 1/s, bounce, ground slide friction px/s^2
const KINDS := [
	{"gravity": 170.0, "drag": 2.2, "bounce": 0.0, "slide": 150.0},
	{"gravity": 520.0, "drag": 0.2, "bounce": 0.5, "slide": 95.0},
	{"gravity": 520.0, "drag": 0.3, "bounce": 0.28, "slide": 210.0},
]
const BURST := [PAPER, CAN, CORE, PAPER, CAN, PAPER]
const LIP := 10.0          # px: the height they leave the bin's mouth at
const SETTLE_VZ := 35.0    # px/s: a slower landing does not bounce again

static func burst(at: Vector2, push: Vector2, seed_value: int) -> Array:
	## One bit per BURST entry, fanned out mostly the way the bin was hit. Deterministic for a seed.
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var ahead := push.angle() if push.length() > 1.0 else 0.0
	var force := clampf(push.length() / 200.0, 0.4, 1.2)
	var out: Array = []
	for i in BURST.size():
		var a := ahead + lerpf(-2.1, 2.1, (i + rng.randf()) / BURST.size())
		var speed := rng.randf_range(45.0, 105.0) * force
		out.append({"kind": BURST[i], "pos": at, "vel": Vector2.from_angle(a) * speed, "z": LIP,
			"vz": rng.randf_range(80.0, 150.0), "turn": rng.randf_range(0.0, 4.0), "spin": rng.randf_range(7.0, 14.0), "clink": 0.0})
	return out

static func moving(b: Dictionary) -> bool:
	return float(b["z"]) > 0.0 or float(b["vz"]) != 0.0 or (b["vel"] as Vector2) != Vector2.ZERO

static func step(bit: Dictionary, delta: float, blocked: Callable = Callable()) -> Dictionary:
	## -> a new bit. "clink" is the landing speed (px/s) on the tick it strikes the ground hard enough to bounce, else 0.
	var b := bit.duplicate()
	b["clink"] = 0.0
	if not moving(b):
		return b
	var k: Dictionary = KINDS[b["kind"]]
	var z := float(b["z"])
	var vz := float(b["vz"])
	var vel: Vector2 = b["vel"]
	if z > 0.0 or vz > 0.0:
		vz -= (float(k["gravity"]) + vz * float(k["drag"])) * delta
		vel *= maxf(1.0 - float(k["drag"]) * delta, 0.0)
		z += vz * delta
		if z <= 0.0:
			z = 0.0
			var fall := -vz
			vz = fall * float(k["bounce"])
			if vz < SETTLE_VZ:
				vz = 0.0
			else:
				b["clink"] = fall
			vel *= 0.75
	else:
		vel = vel.move_toward(Vector2.ZERO, float(k["slide"]) * delta)
	var pos: Vector2 = b["pos"]
	for axis in 2:
		var next := pos
		next[axis] += vel[axis] * delta
		if blocked.is_valid() and bool(blocked.call(next)):
			vel[axis] = -vel[axis] * 0.35
		else:
			pos = next
	if z > 0.0 or vel.length() > 12.0:   # tumbling in the air, rolling on the ground
		b["turn"] = float(b["turn"]) + float(b["spin"]) * delta * (1.0 if z > 0.0 else vel.length() / 80.0)
	b["pos"] = pos
	b["vel"] = vel
	b["z"] = z
	b["vz"] = vz
	return b

static func frame(b: Dictionary) -> int:
	## Sheet frame (litter.png: two poses per kind).
	return int(b["kind"]) * 2 + (int(float(b["turn"])) % 2)

static func spills(before: Dictionary, after: Dictionary) -> bool:
	## A bin bursts at the moment it goes over, once until the city stands it up again.
	return String(after["kind"]) == "bin" and bool(after["down"]) and not bool(before["down"])
