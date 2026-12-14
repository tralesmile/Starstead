extends BaseTest
## Plants blown aside by a passing car (ReedMath wake) and forage kept off lake islets (RegionForage.walkable).

func test_slow_or_far_moves_nothing() -> void:
	check_eq(ReedMath.wake_target(Vector2(0, 20), Vector2.ZERO, Vector2(60, 0)), 0.0, "walking pace")
	check_eq(ReedMath.wake_target(Vector2(0, 80), Vector2.ZERO, Vector2(260, 0)), 0.0, "too far to the side")
	check_eq(ReedMath.wake_target(Vector2(60, 0), Vector2.ZERO, Vector2(260, 0)), 0.0, "well ahead")
	check_eq(ReedMath.wake_target(Vector2(-120, 0), Vector2.ZERO, Vector2(260, 0)), 0.0, "long gone by")

func test_drag_along_and_blow_outward() -> void:
	check(ReedMath.wake_target(Vector2(-10, 20), Vector2.ZERO, Vector2(260, 0)) > 2.0, "dragged east after an eastbound car")
	check(ReedMath.wake_target(Vector2(10, -20), Vector2.ZERO, Vector2(-260, 0)) < -2.0, "dragged west after a westbound car")
	check(ReedMath.wake_target(Vector2(20, 0), Vector2.ZERO, Vector2(0, -260)) > 2.0, "blown right of a northbound car")
	check(ReedMath.wake_target(Vector2(-20, 0), Vector2.ZERO, Vector2(0, -260)) < -2.0, "blown left of it")
	var near := absf(ReedMath.wake_target(Vector2(0, 10), Vector2.ZERO, Vector2(260, 0)))
	var far := absf(ReedMath.wake_target(Vector2(0, 40), Vector2.ZERO, Vector2(260, 0)))
	var slow := absf(ReedMath.wake_target(Vector2(0, 10), Vector2.ZERO, Vector2(140, 0)))
	check(near > far and near > slow, "stronger when close and fast")
	check(near <= ReedMath.WAKE_PX, "bounded")

func _run(fps: float) -> Array:
	var s := Vector2.ZERO
	var at_half := 0.0
	var lowest := 0.0
	var t := 0.0
	var dt := 1.0 / fps
	for i in int(round(3.0 * fps)):
		s = ReedMath.wake_step(s.x, s.y, 6.0 if t < 0.25 - 0.0001 else 0.0, dt)
		t += dt
		lowest = minf(lowest, s.x)
		if i == int(round(0.5 * fps)) - 1:
			at_half = s.x
	return [at_half, lowest, s]

func test_spring_overshoots_then_rests_at_any_frame_rate() -> void:
	var a := _run(30.0)
	var b := _run(120.0)
	check(absf(a[0] - b[0]) < 0.35, "same push at 30 and 120 fps: %f %f" % [a[0], b[0]])
	check(a[1] < -1.0 and b[1] < -1.0, "whips back past upright")
	check_eq(b[2], Vector2.ZERO, "settles to rest")

func test_islets_are_not_walkable_but_the_mainland_is() -> void:
	var dry := {}
	for y in 10:
		for x in 4:
			dry[Vector2i(x, y)] = true      # a shore running off the edge
	for c in [Vector2i(6, 4), Vector2i(7, 4), Vector2i(6, 5)]:
		dry[c] = true                       # an islet in the lake
	var out := RegionForage.walkable(dry, 10, 200)
	check(out.has(Vector2i(3, 5)), "mainland kept")
	check(not out.has(Vector2i(6, 4)), "islet dropped")
	check(RegionForage.walkable(dry, 10, 2).has(Vector2i(6, 4)), "a big enough island counts")
