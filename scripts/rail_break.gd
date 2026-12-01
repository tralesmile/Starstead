class_name RailBreak
extends RefCounted
## Pure maths for a fence rail snapping: two halves and a burst of splinters in 2.5D (a ground position plus a
## height above the grass). They fly off with the mount, spin, fall, bounce with damping and come to rest.
## Looks only: no collision and no race timing. No autoload use.

const GRAVITY := 420.0        # px/s^2
const BOUNCE := 0.42          # share of the falling speed given back on landing
const GROUND_KEEP := 0.6      # share of the ground speed kept through a landing
const SPIN_KEEP := 0.55
const MIN_BOUNCE := 30.0      # a slower landing than this stays down
const FRICTION := 240.0       # px/s^2 sliding through the grass
const SPIN_FRICTION := 18.0   # rad/s^2
const MAX_CARRY := 220.0      # px/s: the most the mount can fling anything
const SPLINTERS := 18
const SPLINTER_DRAG := 2.2    # 1/s: light chips lose speed in the air
const SUBSTEP := 1.0 / 60.0

static func piece(pos: Vector2, h: float, vel: Vector2, vz: float, angle: float, spin: float, length: float, drag: float = 0.0) -> Dictionary:
	return {"pos": pos, "h": maxf(h, 0.0), "vel": vel, "vz": vz, "angle": angle, "spin": spin, "len": length,
		"drag": drag, "bounces": 0, "rest": false}

static func carry(mount_vel: Vector2) -> Vector2:
	return mount_vel.limit_length(MAX_CARRY)

## The rail from ground point a to ground point b, h px up, snapped in the middle. [half at a, half at b].
static func halves(a: Vector2, b: Vector2, h: float, mount_vel: Vector2, seed_v: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v
	var along := (b - a).normalized()
	var v := carry(mount_vel)
	var turn := 1.0 if along.cross(v) >= 0.0 else -1.0
	var out: Array = []
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var vel := v.rotated(rng.randf_range(-0.2, 0.2)) * rng.randf_range(0.45, 0.68) + along * side * rng.randf_range(24.0, 46.0)
		out.append(piece(a.lerp(b, 0.25 + 0.5 * i), h, vel, rng.randf_range(70.0, 125.0), along.angle(),
			side * turn * rng.randf_range(7.0, 13.0), a.distance_to(b) * 0.5))
	return out

## Small chips thrown from the break point, mostly onward with the mount.
static func splinters(at: Vector2, h: float, mount_vel: Vector2, seed_v: int, count: int = SPLINTERS) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_v + 101
	var v := carry(mount_vel)
	var out: Array = []
	for i in count:
		var burst := Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(20.0, 85.0)
		out.append(piece(at + Vector2(rng.randf_range(-3.0, 3.0), rng.randf_range(-2.0, 2.0)), h + rng.randf_range(-3.0, 3.0),
			v * rng.randf_range(0.25, 0.9) + burst, rng.randf_range(40.0, 170.0), rng.randf() * TAU,
			rng.randf_range(-22.0, 22.0), rng.randf_range(2.0, 5.0), SPLINTER_DRAG))
	return out

## Advances one piece in place. Long frames are cut into substeps so a hitch cannot change the landing much.
static func step(p: Dictionary, dt: float) -> void:
	var left := clampf(dt, 0.0, 0.25)
	while left > 0.00001 and not bool(p["rest"]):
		var s := minf(left, SUBSTEP)
		_tick(p, s)
		left -= s

static func _tick(p: Dictionary, dt: float) -> void:
	var vel: Vector2 = p["vel"]
	var vz: float = p["vz"]
	var h: float = p["h"]
	var spin: float = p["spin"]
	var airborne := h > 0.0 or vz > 0.0
	if airborne:
		vz -= GRAVITY * dt
		h += vz * dt
		vel *= exp(-float(p["drag"]) * dt)
	p["pos"] = (p["pos"] as Vector2) + vel * dt
	p["angle"] = float(p["angle"]) + spin * dt
	if airborne and h <= 0.0:
		h = 0.0
		if -vz > MIN_BOUNCE:
			vz = -vz * BOUNCE
			p["bounces"] = int(p["bounces"]) + 1
		else:
			vz = 0.0
		vel *= GROUND_KEEP
		spin *= SPIN_KEEP
	elif not airborne:
		vel = vel.move_toward(Vector2.ZERO, FRICTION * dt)
		spin = move_toward(spin, 0.0, SPIN_FRICTION * dt)
		if vel.is_zero_approx() and is_zero_approx(spin):
			p["rest"] = true
	p["vel"] = vel
	p["vz"] = vz
	p["h"] = h
	p["spin"] = spin

## The two ends of a piece relative to its ground position, on screen (height lifts it up the screen).
static func ends(p: Dictionary) -> Array[Vector2]:
	var half := Vector2.from_angle(float(p["angle"])) * float(p["len"]) * 0.5
	var lift := Vector2(0, -float(p["h"]))
	var out: Array[Vector2] = [lift - half, lift + half]
	return out

## Which of a fence's n pieces (counted from end a) the step from -> to went through; the middle one if it missed.
static func hit_segment(a: Vector2, b: Vector2, from: Vector2, to: Vector2, n: int) -> int:
	var hit: Variant = Geometry2D.segment_intersects_segment(from, to, a, b)
	if hit == null:
		return n / 2
	return clampi(int(a.distance_to(hit) / maxf(a.distance_to(b), 0.001) * n), 0, n - 1)
