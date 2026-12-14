class_name WakeFlecks
extends Node2D
## Petals and grass blades kicked up behind a fast car or galloping mount (FleckMath). World calls burst() when the
## wake first hits a plant; the specks are drawn over the car so the trail reads.

const MAX := 90
var flecks: Array = []
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	z_index = 2
	_rng.seed = 115

func burst(at: Vector2, push: float, mover_vel: Vector2, colour: Color, n: int) -> void:
	for i in n:
		if flecks.size() >= MAX:
			flecks.pop_front()
		var f := FleckMath.launch(at + Vector2(_rng.randf_range(-4, 4), _rng.randf_range(-2, 2)), push, mover_vel, _rng.randf(), _rng.randf())
		f["colour"] = colour if i < 2 else colour.darkened(0.2)
		flecks.append(f)
	queue_redraw()

func _process(dt: float) -> void:
	if flecks.is_empty():
		return
	for f in flecks:
		FleckMath.step(f, dt)
	flecks = flecks.filter(func(f): return not FleckMath.done(f))
	queue_redraw()

func _draw() -> void:
	for f in flecks:
		var a := FleckMath.alpha(f)
		var p := ((f.pos as Vector2) - Vector2(0, float(f.h))).round()
		var turned := int(float(f.t) * 9.0 + float(f.seed)) % 2 == 0   # tumbling: the speck shows flat, then edge on
		var size := Vector2(3, 2) if turned else Vector2(2, 3)
		draw_rect(Rect2((f.pos as Vector2).round(), Vector2(3, 1)), Color(0, 0, 0, 0.22 * a))
		draw_rect(Rect2(p + Vector2(0, 1), size), Color((f.colour as Color).darkened(0.45), a))
		draw_rect(Rect2(p, size), Color(f.colour as Color, a))
