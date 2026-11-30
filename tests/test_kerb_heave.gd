extends BaseTest

func test_kick_grows_with_speed() -> void:
	check_eq(CarBody.kerb_kick(10.0), 0.0)
	check(CarBody.kerb_kick(90.0) > 0.0)
	check(CarBody.kerb_kick(150.0) > CarBody.kerb_kick(90.0))
	check_eq(CarBody.kerb_kick(400.0), 1.0)

func _peak(state: Dictionary) -> Array:
	var s := state
	var hi := 0.0
	var lo := 0.0
	for i in 120:
		s = CarBody.step(s, Vector2.ZERO, 1.0 / 60.0)
		hi = maxf(hi, float(s["heave"]))
		lo = minf(lo, float(s["heave"]))
	return [hi, lo, s]

func test_full_thump_lifts_bounces_and_settles() -> void:
	var r := _peak(CarBody.bump(CarBody.rest(), 1.0, true))
	check(r[0] >= 2.0 and r[0] <= CarBody.MAX_HEAVE, "rise %s" % r[0])
	check(r[1] < -0.5, "drops below rest once: %s" % r[1])
	check(absf(float(r[2]["heave"])) < 0.1, "settles")
	check(CarBody.heave_offset({"heave": 3.0}).y < 0.0, "up is up on screen")

func test_front_and_rear_axles_pitch_opposite_ways() -> void:
	var f := CarBody.step(CarBody.bump(CarBody.rest(), 1.0, true), Vector2.ZERO, 0.05)
	var b := CarBody.step(CarBody.bump(CarBody.rest(), 1.0, false), Vector2.ZERO, 0.05)
	check(float(f["pitch"]) < 0.0 and float(b["pitch"]) > 0.0)

func test_slow_roll_stays_flat() -> void:
	var r := _peak(CarBody.bump(CarBody.rest(), CarBody.kerb_kick(20.0), true))
	check_eq(r[0], 0.0)
