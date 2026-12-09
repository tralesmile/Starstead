extends RefCounted
class_name EggHunt
## Festival egg hunt: grab hidden eggs before three neighbours beat you to them.

const DT := 1.0 / 120.0
const EGGS := 12
const REACH := 14.0
const NOTICE := 60.0
const FAR := Vector2(-100000, -100000)
const RIVALS := ["Mr. Okafor", "Mrs. Lindqvist", "Odalys"]

var eggs: Array = []
var picked: Array = []
var time_left := 45.0
var over := false

var _rng := RandomNumberGenerator.new()
var _acc := 0.0
var _time := 0.0
var _next_take := 0.0
var _order: Array = []
var _turn := 0

func _init(seed: int, spots: Array) -> void:
	_rng.seed = seed
	var pool := _shuffled(spots)
	for i in mini(EGGS, pool.size()):
		eggs.append({"pos": pool[i], "colour": _rng.randi_range(0, 2), "taken": "", "wobble": 0.0})
	_order = _shuffled(RIVALS)
	_next_take = _rng.randf_range(4.0, 6.0)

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
		# Neighbours never snatch an egg from under your nose.
		var free: Array = []
		for i in eggs.size():
			if eggs[i]["taken"] == "" and player.distance_to(eggs[i]["pos"]) > NOTICE:
				free.append(i)
		if not free.is_empty():
			var i: int = free[_rng.randi_range(0, free.size() - 1)]
			eggs[i]["taken"] = _order[_turn % _order.size()]
			eggs[i]["wobble"] = 0.0
			_turn += 1
	if time_left <= 1e-6 or _count("") == 0:
		time_left = maxf(0.0, time_left) if time_left > 1e-6 else 0.0
		over = true
