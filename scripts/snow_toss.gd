extends RefCounted
class_name SnowToss
## Festival snowball throw: aim, charge and knock down four targets with seven balls in the wind.

const DT := 1.0 / 120.0
const GRAVITY := 420.0
const DRAG := 0.35
const GROUND := 170.0
const HIT_RADIUS := 14.0
const HIT_RISE := 18.0
const THROWER := Vector2(46, 170)
const HAND := Vector2(52, 145)
const MIN_SPEED := 160.0
const MAX_SPEED := 480.0
const CHARGE_RATE := 0.9
const WIND_MAX := 55.0
const SLIDE := 22.0
const PUFF_LIFE := 0.5
const KIDS := ["Pip", "Wren"]   # children lob their own little snowballs now and then: short, often wide, never scored
const KID_SPOTS := [Vector2(96, 186), Vector2(132, 179)]   # their feet, a step in front of you
const KID_HAND := Vector2(8, -26)   # the raised hand of the kids.png release pose at KID_SCALE
const KID_EVERY := Vector2(2.2, 4.0)
const KID_FLIGHT := Vector2(0.85, 1.25)   # seconds a lob is meant to take
const KID_SHORT := Vector2(0.72, 1.04)    # small arms: most lobs fall short
const KID_SCALE := 0.9    # kids.png is already child-sized (~35 px); 0.9 lands a touch taller than the old shrunk adult

var angle := 0.7
var charge := 0.0
var charging := false
var balls_left := 7
var wind := 0.0
var targets: Array = []
var ball: Dictionary = {}
var puffs: Array = []
var over := false
var kids_on := true        # tests switch the children off to prove they change nothing
var kid_balls: Array = []  # {who, pos, vel}
var kid_puffs: Array = []  # {pos, t}: small, and they never knock anything down
var kid_throw: Array = [9.0, 9.0]   # seconds since each child last threw
var kid_thrown := 0
var kid_bonks := 0

var _krng := RandomNumberGenerator.new()   # its own stream, so the targets and the wind never shift
var _kid_next := 0.0
var _kid_turn := 0
var _rng := RandomNumberGenerator.new()
var _acc := 0.0
var _time := 0.0
var _charge_dir := 1.0

func _init(seed: int) -> void:
	_rng.seed = seed
	var slider := _rng.randi_range(1, 2)
	var first := _rng.randi_range(0, 1)
	for i in 4:
		var x := 215.0 + 43.0 * i + _rng.randf_range(-8.0, 8.0)
		var y := _rng.randf_range(100.0, 170.0)
		var move := 0.0
		if i == slider:
			move = 18.0 if _rng.randf() < 0.5 else -18.0
		var points := 10 + roundi((x - 190.0) / 20.0) + (10 if i == slider else 0)
		targets.append({"pos": Vector2(x, y), "home": x, "kind": "snowman" if (i + first) % 2 == 0 else "cans",
			"down": false, "points": points, "move": move})
	_new_wind()
	_krng.seed = seed + 77
	_kid_next = _krng.randf_range(1.0, 2.2)

func aim(d: float) -> void:
	angle = clampf(angle + d, 0.1, 1.35)

func start_charge() -> void:
	if over or charging or balls_left <= 0 or not ball.is_empty():
		return
	charging = true
	charge = 0.0
	_charge_dir = 1.0

func release() -> void:
	if not charging:
		return
	charging = false
	balls_left -= 1
	ball = {"pos": HAND, "vel": _launch_velocity()}

func step(delta: float) -> void:
	_acc += delta
	while _acc >= DT - 1e-9:
		_acc -= DT
		_tick()

func preview(n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var p := HAND
	var v := _launch_velocity()
	var done := 0
	for i in n:
		var until := roundi(30.0 * (i + 1) / n) # 30 substeps = 0.25 s
		while done < until:
			v = _fly(v)
			p += v * DT
			done += 1
		out.append(p)
	return out

func score() -> int:
	var total := 0
	for t in targets:
		if t["down"]:
			total += int(t["points"])
	if _down_count() == targets.size():
		total += balls_left * 5
	return total

func place() -> int:
	var n := _down_count()
	if n >= 4:
		return 1
	if n == 3:
		return 2
	return 3 if n >= 1 else 4

func _down_count() -> int:
	var n := 0
	for t in targets:
		if t["down"]:
			n += 1
	return n

func _launch_velocity() -> Vector2:
	return Vector2(cos(angle), -sin(angle)) * lerpf(MIN_SPEED, MAX_SPEED, charge)

func _fly(v: Vector2) -> Vector2:
	return v + (Vector2(wind, GRAVITY) - v * DRAG) * DT

func _new_wind() -> void:
	wind = _rng.randf_range(-WIND_MAX, WIND_MAX)

func _tick() -> void:
	for i in range(puffs.size() - 1, -1, -1):
		puffs[i]["t"] += DT
		if puffs[i]["t"] >= PUFF_LIFE:
			puffs.remove_at(i)
	if kids_on:
		_kids_tick()
	if over:
		return
	if charging:
		charge += _charge_dir * CHARGE_RATE * DT
		if charge >= 1.0:
			charge = 1.0
			_charge_dir = -1.0
		elif charge <= 0.0:
			charge = 0.0
			_charge_dir = 1.0
	for t in targets:
		if t["move"] != 0.0 and not t["down"]:
			var p: Vector2 = t["pos"]
			p.x += float(t["move"]) * DT
			if absf(p.x - float(t["home"])) >= SLIDE:
				p.x = float(t["home"]) + SLIDE * signf(p.x - float(t["home"]))
				t["move"] = -float(t["move"])
			t["pos"] = p
	if not ball.is_empty():
		_move_ball()
	if ball.is_empty() and (balls_left <= 0 or _down_count() == targets.size()):
		over = true
		charging = false

func _move_ball() -> void:
	var from: Vector2 = ball["pos"]
	var v := _fly(ball["vel"])
	var to := from + v * DT
	ball["vel"] = v
	ball["pos"] = to
	if sweep(from, to):
		return
	if to.y >= GROUND:
		_burst(Vector2(to.x, GROUND))
	elif to.x > 420.0 or to.x < -20.0:
		_end_throw()

## Hit test along the whole segment so fast balls cannot tunnel; knocks the first target met.
func sweep(from: Vector2, to: Vector2) -> bool:
	var hit := hit_on(from, to)
	if hit.is_empty():
		return false
	targets[int(hit["i"])]["down"] = true
	_burst(hit["at"])
	return true

## The first standing target the segment meets, as {i, at}, or {} (changes nothing).
func hit_on(from: Vector2, to: Vector2) -> Dictionary:
	var best := -1
	var best_d := INF
	var at := to
	for i in targets.size():
		if targets[i]["down"]:
			continue
		var c: Vector2 = targets[i]["pos"] + Vector2(0, -HIT_RISE)
		var q := Geometry2D.get_closest_point_to_segment(c, from, to)
		if q.distance_to(c) <= HIT_RADIUS and from.distance_to(q) < best_d:
			best = i
			best_d = from.distance_to(q)
			at = q
	if best < 0:
		return {}
	return {"i": best, "at": at}

## Lob that would land on `aim` from `from` in `secs` with no air (the children's rough guess).
static func lob(from: Vector2, aim_at: Vector2, secs: float) -> Vector2:
	var d := aim_at - from
	return Vector2(d.x / secs, (d.y - 0.5 * GRAVITY * secs * secs) / secs)

func kid_hand(i: int) -> Vector2:
	return KID_SPOTS[i] + KID_HAND

func _kids_tick() -> void:
	_time += DT
	for i in kid_throw.size():
		kid_throw[i] += DT
	for i in range(kid_puffs.size() - 1, -1, -1):
		kid_puffs[i]["t"] += DT
		if kid_puffs[i]["t"] >= PUFF_LIFE:
			kid_puffs.remove_at(i)
	if not over and _time >= _kid_next:
		_kid_next = _time + _krng.randf_range(KID_EVERY.x, KID_EVERY.y)
		var standing: Array = []
		for t in targets:
			if not t["down"]:
				standing.append(t)
		if not standing.is_empty():
			var k := _kid_turn % KIDS.size()
			var tg: Dictionary = standing[_krng.randi_range(0, standing.size() - 1)]
			var v := lob(kid_hand(k), tg["pos"] + Vector2(0, -HIT_RISE), _krng.randf_range(KID_FLIGHT.x, KID_FLIGHT.y))
			kid_balls.append({"who": KIDS[k], "pos": kid_hand(k), "vel": v * _krng.randf_range(KID_SHORT.x, KID_SHORT.y)})
			kid_throw[k] = 0.0
			kid_thrown += 1
			_kid_turn += 1
	for i in range(kid_balls.size() - 1, -1, -1):
		var b: Dictionary = kid_balls[i]
		var from: Vector2 = b["pos"]
		var v := _fly(b["vel"])
		var to := from + v * DT
		b["vel"] = v
		b["pos"] = to
		var hit := hit_on(from, to)
		if not hit.is_empty():
			kid_bonks += 1
			kid_puffs.append({"pos": hit["at"], "t": 0.0})
			kid_balls.remove_at(i)
		elif to.y >= GROUND:
			kid_puffs.append({"pos": Vector2(to.x, GROUND), "t": 0.0})
			kid_balls.remove_at(i)
		elif to.x > 420.0 or to.x < -20.0:
			kid_balls.remove_at(i)

func _burst(at: Vector2) -> void:
	puffs.append({"pos": at, "t": 0.0})
	_end_throw()

func _end_throw() -> void:
	ball = {}
	_new_wind()
