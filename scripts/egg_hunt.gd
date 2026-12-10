extends RefCounted
class_name EggHunt
## Festival egg hunt: grab hidden eggs before three neighbours beat you to them.

const DT := 1.0 / 120.0
const EGGS := 12
const REACH := 14.0
const NOTICE := 60.0
const FAR := Vector2(-100000, -100000)
const RUN_FROM := Vector2(90.0, 140.0)   # how far off a neighbour starts its dash
const RUN_TIME := Vector2(1.0, 1.5)
const LINGER := 0.7   # a beaten neighbour stands about for a moment
const RIVALS := ["Mr. Okafor", "Mrs. Lindqvist", "Odalys"]
const KIDS := ["Pip", "Wren"]            # children toddle after eggs too: slower, start close, never count as rivals
const KID_FROM := Vector2(40.0, 75.0)
const KID_TIME := Vector2(1.7, 2.4)
const KID_EVERY := Vector2(8.0, 11.0)
const KID_SCALE := 0.9    # kids.png is already child-sized (~35 px); 0.9 lands a touch taller than the old shrunk adult

var eggs: Array = []
var picked: Array = []
var time_left := 45.0
var over := false
var runners: Array = []   # neighbours dashing for an egg: {who, from, egg, t, dur, beaten, done}

var _rng := RandomNumberGenerator.new()
var _acc := 0.0
var _time := 0.0
var _next_take := 0.0
var _order: Array = []
var _turn := 0
var _krng := RandomNumberGenerator.new()   # its own stream, so the neighbours' plan never shifts
var _kid_next := 0.0
var _kid_turn := 0

func _init(seed: int, spots: Array) -> void:
	_rng.seed = seed
	var pool := _shuffled(spots)
	for i in mini(EGGS, pool.size()):
		eggs.append({"pos": pool[i], "colour": _rng.randi_range(0, 2), "taken": "", "wobble": 0.0})
	_order = _shuffled(RIVALS)
	_next_take = _rng.randf_range(4.0, 6.0)
	_krng.seed = seed + 77
	_kid_next = _krng.randf_range(KID_EVERY.x, KID_EVERY.y)

func step(delta: float) -> void:
	step_at(delta, FAR)

func step_at(delta: float, player: Vector2) -> void:
	picked.clear()
	if over:
		return
	_pick(player)
	_acc += delta
	while _acc >= DT - 1e-9 and not over:
		_acc -= DT
		_tick(player)
	for e in eggs:
		var d: float = player.distance_to(e["pos"])
		e["wobble"] = clampf(1.0 - d / NOTICE, 0.05, 1.0) if e["taken"] == "" and d <= NOTICE else 0.0

func score() -> int:
	return _count("you")

func place() -> int:
	var mine := score()
	if mine == 0:
		return 4
	var p := 1
	for r in RIVALS:
		if _count(r) > mine:
			p += 1
	return p

func kid_counts() -> Dictionary:
	var out := {}
	for k in KIDS:
		out[k] = _count(k)
	return out

func rival_counts() -> Dictionary:
	var out := {}
	for r in RIVALS:
		out[r] = _count(r)
	return out

func _count(who: String) -> int:
	var n := 0
	for e in eggs:
		if e["taken"] == who:
			n += 1
	return n

func _shuffled(list: Array) -> Array:
	var out := list.duplicate()
	for i in range(out.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp = out[i]
		out[i] = out[j]
		out[j] = tmp
	return out

func _pick(player: Vector2) -> void:
	for i in eggs.size():
		if eggs[i]["taken"] == "" and player.distance_to(eggs[i]["pos"]) <= REACH:
			eggs[i]["taken"] = "you"
			eggs[i]["wobble"] = 0.0
			picked.append(i)
	if _count("") == 0:
		over = true

func _tick(player: Vector2) -> void:
	_time += DT
	time_left = maxf(0.0, time_left - DT)
	if _time >= _next_take:
		_next_take += _rng.randf_range(5.4, 6.8)
		# Neighbours never snatch an egg from under your nose, and each dashes for a different one.
		var free: Array = []
		for i in eggs.size():
			if eggs[i]["taken"] == "" and player.distance_to(eggs[i]["pos"]) > NOTICE and not _reserved(i):
				free.append(i)
		if not free.is_empty():
			var i: int = free[_rng.randi_range(0, free.size() - 1)]
			var ang := _rng.randf_range(0.0, TAU)
			var far := _rng.randf_range(RUN_FROM.x, RUN_FROM.y)
			runners.append({"who": _order[_turn % _order.size()], "from": eggs[i]["pos"] + Vector2.from_angle(ang) * far, "egg": i, "t": 0.0,
				"dur": _rng.randf_range(RUN_TIME.x, RUN_TIME.y), "beaten": false, "done": false})
			_turn += 1
	if _time >= _kid_next:
		_kid_next += _krng.randf_range(KID_EVERY.x, KID_EVERY.y)
		# Children are polite: they only chase eggs well away from you.
		var kfree: Array = []
		for i in eggs.size():
			if eggs[i]["taken"] == "" and player.distance_to(eggs[i]["pos"]) > NOTICE * 1.5 and not _reserved(i):
				kfree.append(i)
		if not kfree.is_empty():
			var ki: int = kfree[_krng.randi_range(0, kfree.size() - 1)]
			runners.append({"who": KIDS[_kid_turn % KIDS.size()], "kid": true, "from": eggs[ki]["pos"] + Vector2.from_angle(_krng.randf_range(0.0, TAU)) * _krng.randf_range(KID_FROM.x, KID_FROM.y), "egg": ki, "t": 0.0,
				"dur": _krng.randf_range(KID_TIME.x, KID_TIME.y), "beaten": false, "done": false})
			_kid_turn += 1
	for r in runners:
		r["t"] += DT
		if r["t"] >= r["dur"] and not r["done"]:
			r["done"] = true
			var e: Dictionary = eggs[r["egg"]]
			if e["taken"] == "":
				e["taken"] = r["who"]
				e["wobble"] = 0.0
			else:
				r["beaten"] = true
	runners = runners.filter(func(r: Dictionary) -> bool: return r["t"] < r["dur"] + LINGER)
	if time_left <= 1e-6 or _count("") == 0:
		time_left = maxf(0.0, time_left) if time_left > 1e-6 else 0.0
		over = true

func _reserved(i: int) -> bool:
	for r in runners:
		if r["egg"] == i:
			return true
	return false

## Where a dashing neighbour is now, and the way it faces (0 down, 1 left, 2 up, 3 right).
func runner_pos(r: Dictionary) -> Vector2:
	var k := clampf(float(r["t"]) / float(r["dur"]), 0.0, 1.0)
	return (r["from"] as Vector2).lerp(eggs[r["egg"]]["pos"], dash(k))

static func facing_of(dir: Vector2) -> int:
	if absf(dir.x) > absf(dir.y):
		return 3 if dir.x > 0.0 else 1
	return 0 if dir.y > 0.0 else 2

const SPEED_UP := 0.25   # share of the dash spent getting up to speed
const BRAKE := 0.2       # share spent planting the feet and stopping

## Fraction of the way covered after fraction k of a dash's time: a trapezoid of speed (push off, run, brake),
## so a neighbour starts from a stand, never glides, and stops at the egg instead of sliding through it.
static func dash(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	var vmax := 1.0 / (1.0 - SPEED_UP * 0.5 - BRAKE * 0.5)
	if k < SPEED_UP:
		return vmax * k * k / (2.0 * SPEED_UP)
	if k <= 1.0 - BRAKE:
		return vmax * (SPEED_UP * 0.5 + (k - SPEED_UP))
	var rest := 1.0 - k
	return 1.0 - vmax * rest * rest / (2.0 * BRAKE)
