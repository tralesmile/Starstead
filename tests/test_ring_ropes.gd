extends BaseTest
## Springy ring ropes (RopeMath).

func _run(x: float, fps: float, secs: float) -> Dictionary:
	var s := RopeMath.new_spring(x)
	for i in int(round(secs * fps)):
		RopeMath.step(s, 1.0 / fps)
	return s

func test_spring_is_frame_rate_independent() -> void:
	var a := _run(10.0, 30.0, 0.5)
	for fps in [60.0, 144.0]:
		check(absf(_run(10.0, fps, 0.5).x - a.x) < 0.6, "fps %s: %s vs %s" % [fps, _run(10.0, fps, 0.5).x, a.x])

func test_spring_overshoots_then_settles() -> void:
	var s := RopeMath.new_spring(10.0)
	var low := 0.0
	for i in 240:
		RopeMath.step(s, 1.0 / 60.0)
		low = minf(low, s.x)
	check(low < -4.0, "springy")
	check(RopeMath.resting(s), "settled")

func test_spring_is_bounded_even_after_a_hitch() -> void:
	var s := RopeMath.new_spring(500.0, 90000.0)
	for i in 50:
		RopeMath.step(s, 5.0)
		check(absf(s.x) <= RopeMath.MAX_BEND and absf(s.v) <= RopeMath.MAX_SPEED)

func test_shape_is_pinned_at_posts_and_peaks_at_push() -> void:
	for p in [0.0, 0.2, 0.5, 0.85, 1.0]:
		check(RopeMath.shape(0.0, p) < 0.001 and RopeMath.shape(1.0, p) < 0.001, "posts %s" % p)
		var q := clampf(p, 0.08, 0.92)
		check(absf(RopeMath.shape(q, p) - 1.0) < 0.001, "peak %s" % p)
		var prev := 0.0
		for i in 101:
			var h := RopeMath.shape(i / 100.0, p)
			check(h >= 0.0 and h <= 1.0 and absf(h - prev) < 0.2, "smooth")
			prev = h

func test_rebound_only_for_runners_from_inside() -> void:
	var east := Vector2(1, 0)
	var run := PlayerMath.SPEED * PlayerMath.SPRINT_MULT
	check_eq(RopeMath.rebound(Vector2(PlayerMath.SPEED, 0), east, true), Vector2.ZERO, "walking passes")
	check_eq(RopeMath.rebound(Vector2(run, 0), east, false), Vector2.ZERO, "from outside")
	check_eq(RopeMath.rebound(Vector2(-run, 0), east, true), Vector2.ZERO, "moving away")
	check_eq(RopeMath.rebound(Vector2(0, run), east, true), Vector2.ZERO, "along the rope")
	var r := RopeMath.rebound(Vector2(run, 40), east, true)
	check(r.x <= -RopeMath.REBOUND_MIN and r.x >= -RopeMath.REBOUND_MAX, "back into the ring %s" % r)
	check(absf(r.y - 40.0) < 0.001, "keeps the sideways speed")
	check_eq(RopeMath.rebound(r, east, true), Vector2.ZERO, "never bounces twice")

func _ring() -> Array:
	var world := Node2D.new()
	var ropes := RingRopes.new()
	ropes.setup(world, Rect2(0, 0, 96, 64))
	return [world, ropes]

func test_walker_bends_the_rope_and_slips_through() -> void:
	var ring := _ring()
	var ropes: RingRopes = ring[1]
	var pos := Vector2(48, 32)
	var vel := Vector2(PlayerMath.SPEED, 0)
	var most := 0.0
	for i in 60:
		pos += vel / 60.0
		check_eq(ropes.step(1.0 / 60.0, pos, vel, true), Vector2.ZERO)
		most = maxf(most, ropes.bend_of(RingRopes.EAST))
	check(most > 8.0, "bent %s" % most)
	check(pos.x > 96.0, "out of the ring")
	ropes.free()
	ring[0].free()

func test_sprinter_bounces_off() -> void:
	var ring := _ring()
	var ropes: RingRopes = ring[1]
	var pos := Vector2(48, 32)
	var vel := Vector2(130, 0)
	var back := Vector2.ZERO
	for i in 60:
		pos += vel / 60.0
		back = ropes.step(1.0 / 60.0, pos, vel, true)
		if back != Vector2.ZERO:
			break
	check(back.x < 0.0 and pos.x < 96.0, "bounced %s at %s" % [back, pos])
	ropes.clear()
	ropes.free()
	ring[0].free()
