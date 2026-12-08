class_name FishShadow
extends Sprite2D
## A fish shadow that wanders inside water (stays where sdf < -0.8), tail animated, and darts away from
## running feet (FishStartle), leaving a ring on the surface.

static var walker := Vector2(-99999, -99999)   # set by Main each frame
static var walker_speed := 0.0
static var walker_sneaking := false

var gen: WorldGen
var origin := Vector2i.ZERO   # chunk origin cell (streamed chunks query their own local sdf)
var target := Vector2.ZERO
var rng := RandomNumberGenerator.new()
var dart_v := Vector2.ZERO
var ring_t := -1.0
var ring_at := Vector2.ZERO
var _t := 0.0

func setup(tex: Texture2D, g: WorldGen, cell: Vector2i, s: int) -> void:
	texture = tex
	hframes = 4
	gen = g
	rng.seed = s
	position = Vector2(cell) * 32.0 + Vector2(16, 16)
	z_index = -6
	_pick()

func _water(p: Vector2, depth: float) -> bool:
	var c := Vector2i(floori(p.x / 32), floori(p.y / 32))
	return gen.sdf_at(c.x - origin.x, c.y - origin.y) < depth

func _pick() -> void:
	for i in 10:
		var p := position + Vector2(rng.randf_range(-80, 80), rng.randf_range(-60, 60))
		if _water(p, -0.8):
			target = p
			return
	target = position

func startle(from: Vector2) -> void:
	dart_v = FishStartle.dart(position, from)
	ring_t = 0.0
	ring_at = position
	FishStartle.remember(position, FishStartle.now())

func _process(delta: float) -> void:
	_t += delta
	if ring_t >= 0.0:
		ring_t += delta
		if ring_t > 0.9:
			ring_t = -1.0
		queue_redraw()
	var darting := dart_v.length() > FishStartle.CALM_SPEED
	frame = int(_t * (16.0 if darting else 6.0)) % 4
	if not darting and FishStartle.scares(position, walker, walker_speed, walker_sneaking):
		startle(walker)
		darting = true
	if darting:
		var moved: Array = FishStartle.step(dart_v, delta)
		dart_v = moved[1]
		var next: Vector2 = position + moved[0]
		if _water(next, -0.4):
			position = next
		else:   # the bank: slide along it instead of leaving the water
			dart_v = dart_v.orthogonal() * (1.0 if rng.randf() < 0.5 else -1.0)
		flip_h = dart_v.x < 0
		if dart_v.length() <= FishStartle.CALM_SPEED:
			_pick()
		return
	var to := target - position
	if to.length() < 2.0:
		_pick()
		return
	var v := to.normalized() * FishStartle.CALM_SPEED * delta
	position += v
	flip_h = v.x < 0

func _draw() -> void:
	if ring_t < 0.0:
		return
	var k := ring_t / 0.9
	draw_set_transform(ring_at - position, 0.0, Vector2(1.0, 0.55))
	draw_arc(Vector2.ZERO, 4.0 + 18.0 * k, 0.0, TAU, 20, Color(0.85, 0.97, 1.0, 0.7 * (1.0 - k)), 1.5)
	if k > 0.25:
		draw_arc(Vector2.ZERO, 18.0 * (k - 0.25), 0.0, TAU, 16, Color(0.85, 0.97, 1.0, 0.45 * (1.0 - k)), 1.0)
