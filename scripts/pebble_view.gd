class_name PebbleView
extends Node2D
## Loose stones kicked off dirt and paths by feet, hooves and wheels (PebbleMath), with a small ring when one
## drops in water. Follows the player: a car sets player.ext_velocity, a mount raises player.speed_mult.

const RING := 0.4
const TONES := [Color(0.88, 0.76, 0.55), Color(0.66, 0.65, 0.63), Color(0.76, 0.62, 0.43), Color(0.8, 0.79, 0.75)]

var player: Player
var gen: WorldGen
var pebbles: Array = []
var rings: Array = []   # {pos, age}
var _acc := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	z_index = -1          # on the ground, under people and props (like footprints)
	z_as_relative = false
	player.footstep.connect(_on_step)

func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))

## Boards and paving laid over a cell: no loose stones there, and nothing splashes.
func _decked(c: Vector2i) -> bool:
	return gen.has_bridge(c) or c in gen.dock or IsleModel.is_jetty(c) or HarbourModel.is_quay(c)

func _loose_at(p: Vector2) -> bool:
	var c := _cell(p)
	return PebbleMath.loose(gen.tile_at(c.x, c.y), GameState.clock.season()) and not _decked(c) and not CityModel.is_sidewalk(c) and not GameState.build.placed.has(c)

func _on_step() -> void:
	if player.indoors or player.speed_mult > 1.0 or player.ext_velocity != Vector2.ZERO:
		return   # mounts and cars throw by speed in _process
	if _loose_at(player.position):
		var n := PebbleMath.step_count(player.sprinting, _rng.randf())
		_throw(n, player.position + Vector2(0, 1), player.velocity, 3.0)

func _throw(n: int, at: Vector2, mover: Vector2, spread: float) -> void:
	for i in n:
		var from := at + Vector2(_rng.randf_range(-spread, spread), _rng.randf_range(-2.0, 2.0))
		var p := PebbleMath.make(from, mover, _rng.randf(), _rng.randf(), _rng.randf())
		p["tone"] = _rng.randi() % TONES.size()
		p["size"] = [2, 2, 2, 3][_rng.randi() % 4] if mover.length() > 100.0 else 1 + _rng.randi() % 2
		PebbleMath.add(pebbles, p)

func _process(d: float) -> void:
	if player == null:
		return
	visible = not player.indoors
	if player.indoors:
		pebbles.clear()
		rings.clear()
		return
	var driving := player.ext_velocity != Vector2.ZERO
	var mover := player.ext_velocity if driving else player.velocity
	var rate := PebbleMath.wheel_rate(mover.length()) if driving or player.speed_mult > 1.0 else 0.0
	if rate > 0.0 and _loose_at(player.position):
		_acc += rate * d
		var back := -mover.normalized() * (22.0 if driving else 10.0)
		while _acc >= 1.0:
			_acc -= 1.0
			_throw(1, player.position + back + Vector2(0, 3), mover, 9.0 if driving else 5.0)
	var live: Array = []
	for p in pebbles:
		PebbleMath.step(p, d)
		var c := _cell(p["pos"])
		if float(p["z"]) <= 0.0 and WorldGen.is_water(gen.tile_at(c.x, c.y)) and not _decked(c):
			rings.append({"pos": p["pos"], "age": 0.0})
		elif PebbleMath.alpha(p) > 0.0:
			live.append(p)
	pebbles = live
	for r in rings:
		r["age"] += d
	rings = rings.filter(func(r): return float(r["age"]) < RING)
	queue_redraw()

func _draw() -> void:
	for p in pebbles:
		var a := PebbleMath.alpha(p)
		var s: int = p["size"]
		var ground: Vector2 = (p["pos"] as Vector2).round()
		var z := roundf(p["z"])
		if z > 0.0:
			draw_rect(Rect2(ground + Vector2(0, 1), Vector2(s, 1)), Color(0.1, 0.06, 0.03, 0.3))
		var at := ground - Vector2(0, z)
		var top: Color = TONES[p["tone"]]
		var h := maxi(1, s - 1)
		draw_rect(Rect2(at + Vector2(0, 1 - h), Vector2(s, h)), Color(top, a))
		draw_rect(Rect2(at + Vector2(0, 1), Vector2(s, 1)), Color(0.28, 0.2, 0.13, a))   # dark underside
	for r in rings:
		var k: float = float(r["age"]) / RING
		var rad := 2.0 + 5.0 * k
		var col := Color(0.88, 0.96, 1.0, 0.8 * (1.0 - k))
		for i in 8:
			var q := Vector2.from_angle(TAU * float(i) / 8.0) * rad
			draw_rect(Rect2(((r["pos"] as Vector2) + Vector2(q.x, q.y * 0.55)).round(), Vector2(1, 1)), col)
		if k < 0.35:
			draw_rect(Rect2((r["pos"] as Vector2).round() + Vector2(0, -3), Vector2(1, 2)), col)   # the little plip
