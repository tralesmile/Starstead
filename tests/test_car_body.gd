extends BaseTest

func _run_for(acc: Vector2, secs: float, dt: float, from: Dictionary = {}) -> Dictionary:
	var s: Dictionary = CarBody.rest() if from.is_empty() else from
	var t := 0.0
	while t < secs:
		s = CarBody.step(s, acc, dt)
		t += dt
	return s

func test_frames_cover_the_circle() -> void:
	check_eq(CarBody.frame_for(0.0), 0, "east")
	check_eq(CarBody.frame_for(PI * 0.5), 8, "south")
	check_eq(CarBody.frame_for(PI), 16, "west")
	check_eq(CarBody.frame_for(-PI * 0.5), 24, "north")
	check_eq(CarBody.frame_for(TAU - 0.01), 0, "wraps")

func test_braking_dives_and_power_squats() -> void:
	var brake := _run_for(Vector2(-300, 0), 1.5, 1.0 / 60.0)
	check(float(brake["pitch"]) > 1.5, "nose dives forward under braking")
	var go := _run_for(Vector2(200, 0), 1.5, 1.0 / 60.0)
	check(float(go["pitch"]) < -1.0, "squats back on power")

func test_leans_out_of_corners() -> void:
	var right_turn := _run_for(Vector2(0, 250), 1.5, 1.0 / 60.0)
	check(float(right_turn["roll"]) < -1.5, "pulled right, the body leans left")
	var off := CarBody.lean_offset(right_turn, 0.0)
	check(off.y < 0.0, "left of an east-bound car is up the screen")

func test_acceleration_axes() -> void:
	var a := CarBody.accel(Vector2(100, 0), Vector2(90, 0), 0.0, 0.1)
	check(a.x < -99.0 and absf(a.y) < 0.001, "slowing is negative along the nose")
	var b := CarBody.accel(Vector2(100, 0), Vector2(100, 10), 0.0, 0.1)
	check(b.y > 99.0, "heading east, pulling down the screen is to the right")
	check(CarBody.accel(Vector2(400, 0), Vector2.ZERO, 0.0, 1.0 / 60.0).length() <= CarBody.ACC_LIMIT + 0.1, "wall hits are limited")

func test_spring_rocks_then_settles_and_stays_bounded() -> void:
	var dived := _run_for(Vector2(-900, 900), 0.4, 0.1)
	check(absf(float(dived["pitch"])) <= CarBody.MAX_LEAN and absf(float(dived["roll"])) <= CarBody.MAX_LEAN, "bounded at 10 fps")
	var s := dived
	var went_past := false
	for i in 40:
		s = CarBody.step(s, Vector2.ZERO, 1.0 / 60.0)
		if float(s["pitch"]) < -0.05:
			went_past = true
	check(went_past, "rocks back past level once")
	s = _run_for(Vector2.ZERO, 2.0, 1.0 / 60.0, s)
	check(absf(float(s["pitch"])) < 0.05 and absf(float(s["roll"])) < 0.05, "settles")

func test_reach_from_any_side() -> void:
	check(CarBody.in_reach(Vector2(40, 0), 0.0), "from the bumper")
	check(CarBody.in_reach(Vector2(0, 28), 0.0), "from the door")
	check(not CarBody.in_reach(Vector2(0, 44), 0.0), "not from across the lane")
	check(CarBody.in_reach(Vector2(0, 40), PI * 0.5), "turns with the car")
	for off in CarBody.exit_spots(1.1):
		check(not CarBody.in_footprint(off, 1.1, 5.0), "exit is clear of the body")
		check(CarBody.in_reach(off, 1.1), "and still in reach to get back in")

func test_passing_is_not_a_hit_but_contact_is() -> void:
	var gap := RoadTraffic.LANE * 2.0
	check(not CarBody.touching(Vector2(0, 0), 0.0, Vector2(10, gap), PI, 3.0), "next lane")
	check(CarBody.touching(Vector2(0, 0), 0.0, Vector2(55, 0), PI, 3.0), "head on")
	check(CarBody.touching(Vector2(0, 0), 0.0, Vector2(0, 40), PI * 0.5, 3.0), "nose into a side")
	check(not CarBody.touching(Vector2(0, 0), 0.0, Vector2(80, 0), 0.0, 3.0), "clear")
	check(RoadTraffic.STOP_GAP > CarBody.HALF_LEN * 2.0 + 8.0, "queued cars do not overlap")
