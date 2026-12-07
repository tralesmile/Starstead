extends BaseTest

func test_straight_is_full_speed() -> void:
	check_eq(RaceModel.corner_mult(Vector2.RIGHT, Vector2(50, 0)), 1.0)
	check_eq(RaceModel.corner_mult(Vector2.ZERO, Vector2(50, 0)), 1.0)

func test_right_angle_is_moderate() -> void:
	var m := RaceModel.corner_mult(Vector2.RIGHT, Vector2(0, 40))
	check(m > 0.8 and m < 0.95)

func test_hairpin_is_slow() -> void:
	check(RaceModel.corner_mult(Vector2.RIGHT, Vector2(-30, 1)) <= 0.75)
	check(RaceModel.corner_mult(Vector2.RIGHT, Vector2(-30, 1)) >= 0.7)

func test_monotonic_in_turn_angle() -> void:
	var prev := 2.0
	for i in 19:
		var a := PI * float(i) / 18.0
		var m := RaceModel.corner_mult(Vector2.RIGHT, Vector2.from_angle(a))
		check(m <= prev + 0.00001)
		prev = m

func test_braking_threshold() -> void:
	check(not RaceModel.braking(1.0))
	check(not RaceModel.braking(0.93))
	check(RaceModel.braking(0.92))
	check(RaceModel.braking(0.72))
