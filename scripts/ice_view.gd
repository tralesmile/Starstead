class_name IceView
extends Node2D
## Thaw warning on the winter lake shelf: hairline cracks spread under your boots toward its thin outer edge,
## the ice creaks faster the closer you get, and a hard turn at speed scrapes (IceMath).

signal creak(level: float)
signal scrape(gain: float)

var player: CharacterBody2D
var level := 0.0
var cell := Vector2i.ZERO
var _creak_t := 1.0
var _scrape_t := 0.0
var _last_dir := Vector2.ZERO
var force_level := -1.0   # demo/screens: pin the warning level

func setup(p: CharacterBody2D) -> void:
	player = p
	z_index = 1

func _process(delta: float) -> void:
	if player == null or player.gen == null or player.indoors or GameState.clock.season() % 4 != 3:
		if level != 0.0:
			level = 0.0
			queue_redraw()
		return
	var c := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	var gen = player.gen
	var cs: float = gen.sdf_at(c.x, c.y)
	var ps := ShoreMath.sdf_bilinear(func(v: Vector2i) -> float: return gen.sdf_at(v.x, v.y), player.position / 32.0)
	var nl := IceMath.crack_level(GameState.clock.season(), cs, ps)
	if force_level >= 0.0 and PlayerMath.on_ice(3, cs):
		nl = force_level
	if absf(nl - level) > 0.01 or c != cell:
		level = nl
		cell = c
		queue_redraw()
	_creak_t -= delta
	var gap := IceMath.creak_gap(level)
	if gap != INF and _creak_t <= 0.0:
		_creak_t = gap
		creak.emit(level)
	_scrape_t -= delta
	var v: Vector2 = player.velocity
	if PlayerMath.on_ice(3, cs) and v.length() > 60.0:
		var dir := v.normalized()
		if _scrape_t <= 0.0 and _last_dir != Vector2.ZERO:
			var g := IceMath.scrape_gain(v.length(), dir.dot(_last_dir))
			if g > 0.12:
				_scrape_t = 0.25
				scrape.emit(g)
		_last_dir = dir
	elif v.length() < 20.0:
		_last_dir = Vector2.ZERO

func _draw() -> void:
	var n := IceMath.crack_segments(level)
	if n <= 0:
		return
	var o := (Vector2(cell) + Vector2(0.5, 0.5)) * 32.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell) + 77
	for i in n:
		var a := rng.randf() * TAU
		var p := o + Vector2(rng.randf_range(-6, 6), rng.randf_range(-4, 4))
		var col_dark := Color(0.16, 0.28, 0.46, 0.55 * level)
		var col_lit := Color(0.95, 0.99, 1.0, 0.8 * level)
		for k in 3:
			var q := p + Vector2.from_angle(a + rng.randf_range(-0.7, 0.7)) * rng.randf_range(5.0, 9.0 + 6.0 * level)
			q = q.round()
			draw_line(p.round() + Vector2(0, 1), q + Vector2(0, 1), col_dark, 1.0)
			draw_line(p.round(), q, col_lit, 1.0)
			a += rng.randf_range(-0.9, 0.9)
			p = q
