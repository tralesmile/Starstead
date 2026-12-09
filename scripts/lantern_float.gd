extends RefCounted
class_name LanternFloat
## Festival night pond: float three lanterns across the current onto the moon's reflection.

const DT := 1.0 / 120.0
const START := Vector2(200, 168)
const RELAX := 0.8
const MIN_SPEED := 30.0
const MAX_SPEED := 180.0
const CHARGE_RATE := 0.8
const RADIUS := 10.0
const REST_SPEED := 4.0
const REST_AFTER := 0.6
const MAX_AGE := 7.0
const COUNT := 3

var target := Vector2.ZERO
var aim := 0.0
var charge := 0.0
var charging := false
var lanterns: Array = []
var time := 0.0
var over := false

var _acc := 0.0
var _charge_dir := 1.0
var _current := Vector2.ZERO
var _gust_phase := Vector2.ZERO

func _init(seed: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	target = Vector2(rng.randf_range(110.0, 290.0), rng.randf_range(60.0, 100.0))
	_current = Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-1.5, 1.5))
	_gust_phase = Vector2(rng.randf_range(0.0, TAU), rng.randf_range(0.0, TAU))

func drift(t: float) -> Vector2:
	var gust := maxf(0.0, sin(t * 0.7 + _gust_phase.x))
	return _current * (1.0 + 0.8 * gust * gust) + Vector2(0.0, sin(t * 1.3 + _gust_phase.y) * 0.8)

func turn(d: float) -> void:
	aim = clampf(aim + d, -1.0, 1.0)

func start_charge() -> void:
	if charging or lanterns.size() >= COUNT or _afloat():
		return
	charging = true
	charge = 0.0
	_charge_dir = 1.0

func release() -> void:
	if not charging:
		return
	charging = false
	var v := Vector2(sin(aim), -cos(aim)) * lerpf(MIN_SPEED, MAX_SPEED, charge)
	lanterns.append({"pos": START, "vel": v, "resting": false, "age": 0.0, "calm": 0.0})

func step(delta: float) -> void:
	_acc += delta
	while _acc >= DT - 1e-9:
		_acc -= DT
		_tick()

func score() -> int:
	var total := 0.0
	for l in lanterns:
		if l["resting"]:
			total += maxf(0.0, 100.0 - target.distance_to(l["pos"]))
	return roundi(total)

func place() -> int:
	var s := score()
	if s >= 210:
		return 1
	if s >= 140:
		return 2
	return 3 if s >= 60 else 4

func _afloat() -> bool:
	for l in lanterns:
		if not l["resting"]:
			return true
	return false

func _tick() -> void:
	time += DT
	if charging:
		charge += _charge_dir * CHARGE_RATE * DT
		if charge >= 1.0:
			charge = 1.0
			_charge_dir = -1.0
		elif charge <= 0.0:
			charge = 0.0
			_charge_dir = 1.0
	var water := drift(time)
	var rested := 0
	for l in lanterns:
		if l["resting"]:
			rested += 1
			continue
		var v: Vector2 = l["vel"]
		v = water + (v - water) * exp(-RELAX * DT)
		var p: Vector2 = l["pos"] + v * DT
		# Resting lanterns are anchored, so the moving one takes the whole bump.
		for o in lanterns:
			if is_same(o, l):
				continue
			var gap: Vector2 = p - o["pos"]
			var d := gap.length()
			if d < RADIUS * 2.0:
				var n := gap / d if d > 0.001 else Vector2.DOWN
				p = o["pos"] + n * RADIUS * 2.0
				var into := v.dot(n)
				if into < 0.0:
					v -= n * into * 1.5
		if p.x < 20.0 or p.x > 380.0:
			v.x = absf(v.x) * (0.5 if p.x < 20.0 else -0.5)
			p.x = clampf(p.x, 20.0, 380.0)
		if p.y < 45.0 or p.y > 175.0:
			v.y = absf(v.y) * (0.5 if p.y < 45.0 else -0.5)
			p.y = clampf(p.y, 45.0, 175.0)
		l["pos"] = p
		l["vel"] = v
		l["age"] += DT
		l["calm"] = l["calm"] + DT if (v - water).length() < REST_SPEED else 0.0
		if l["calm"] >= REST_AFTER or l["age"] >= MAX_AGE:
			l["resting"] = true
			l["vel"] = Vector2.ZERO
			rested += 1
	over = rested >= COUNT
