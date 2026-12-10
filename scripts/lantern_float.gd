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
const KIDS := ["Pip", "Wren"]   # children set their own small lanterns afloat from the bank: never scored, never in your way
const KID_SPOTS := [Vector2(150, 194), Vector2(252, 194)]   # their feet on the bank, either side of you
const KID_LAUNCH := -22.0   # a lantern leaves their hands this far above the feet
const KID_RADIUS := 6.0
const KID_SCALE := 0.9    # kids.png is already child-sized (~35 px); 0.9 lands a touch taller than the old shrunk adult
const KID_SPEED := Vector2(38.0, 78.0)

var target := Vector2.ZERO
var aim := 0.0
var charge := 0.0
var charging := false
var lanterns: Array = []
var time := 0.0
var over := false
var kids_on := true          # tests switch the children off to prove they change nothing
var kid_lanterns: Array = [] # {who, pos, vel, resting, age, calm, r}
var kid_wait: Array = []     # seconds until each child lets go of theirs

var _krng := RandomNumberGenerator.new()   # its own stream, so the pond's current and moon never shift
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
	_krng.seed = seed + 77
	kid_wait = [_krng.randf_range(0.6, 1.6), _krng.randf_range(2.2, 3.6)]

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
		if l["resting"] or _float(l, lanterns, water):
			rested += 1
	over = rested >= COUNT
	if kids_on:
		_kids_tick(water)

## One lantern's step on the current: relax toward the water, bump off the others (anchored), bounce off the banks.
## Returns true when it has just come to rest.
func _float(l: Dictionary, others: Array, water: Vector2) -> bool:
	var v: Vector2 = l["vel"]
	v = water + (v - water) * exp(-RELAX * DT)
	var p: Vector2 = l["pos"] + v * DT
	# Resting lanterns are anchored, so the moving one takes the whole bump.
	for o in others:
		if is_same(o, l):
			continue
		var gap: Vector2 = p - o["pos"]
		var d := gap.length()
		var reach: float = float(l.get("r", RADIUS)) + float(o.get("r", RADIUS))
		if d < reach:
			var n := gap / d if d > 0.001 else Vector2.DOWN
			p = o["pos"] + n * reach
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
		return true
	return false

## The children's lanterns: same water, they bump off yours, but yours never feel them (purely for show).
func _kids_tick(water: Vector2) -> void:
	for i in KIDS.size():
		if kid_wait[i] > 0.0:
			kid_wait[i] -= DT
			if kid_wait[i] <= 0.0:
				var a := _krng.randf_range(-0.45, 0.45) + (0.2 if i == 0 else -0.2)
				var from: Vector2 = KID_SPOTS[i] + Vector2(0, KID_LAUNCH)
				kid_lanterns.append({"who": KIDS[i], "pos": from, "vel": Vector2(sin(a), -cos(a)) * _krng.randf_range(KID_SPEED.x, KID_SPEED.y),
					"resting": false, "age": 0.0, "calm": 0.0, "r": KID_RADIUS})
	var all: Array = lanterns + kid_lanterns
	for l in kid_lanterns:
		if not l["resting"]:
			_float(l, all, water)

## Seconds since child i let their lantern go (negative while still holding it).
func kid_since(i: int) -> float:
	for l in kid_lanterns:
		if l["who"] == KIDS[i]:
			return l["age"]
	return -1.0
