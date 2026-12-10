extends BaseTest
## Run 110: brake to a stop, keep holding, then reverse (VehicleMath.reverse_hold/reverse_ok/is_reversing, step allow_reverse).

func _drive(v0: float, hold_s: float, dt: float) -> float:
	## Hold the brake from forward speed v0 for hold_s seconds; returns the final forward speed.
	var vel := Vector2.RIGHT * v0
	var t := 0.0
	var timer := 0.0
	var steps := int(round(hold_s / dt))
	for i in steps:
		timer = VehicleMath.reverse_hold(timer, -1.0, vel.x, dt)
		var r := VehicleMath.step(vel, 0.0, -1.0, 0.0, false, dt, 1.0, 1.0, VehicleMath.reverse_ok(timer))
		vel = r["vel"]
		t += dt
	return vel.x

func test_braking_stops_without_shooting_backwards() -> void:
	# 150 px/s stops in ~0.36 s at BRAKE 420; just after the stop the car must still be at rest
	var v := _drive(150.0, 0.5, 1.0 / 60.0)
	check(absf(v) < 1.0, "stopped, not reversing yet (%.2f)" % v)

func test_holding_on_backs_up() -> void:
	var v := _drive(150.0, 1.6, 1.0 / 60.0)
	check(v < -20.0, "backing up after the wait (%.2f)" % v)

func test_from_rest_waits_the_delay() -> void:
	var early := _drive(0.0, VehicleMath.REVERSE_DELAY * 0.6, 1.0 / 60.0)
	var late := _drive(0.0, VehicleMath.REVERSE_DELAY + 0.4, 1.0 / 60.0)
	check(absf(early) < 0.5, "still waiting (%.2f)" % early)
	check(late < -5.0, "reversing (%.2f)" % late)

func test_frame_rate_independent() -> void:
	var a := _drive(150.0, 1.5, 1.0 / 30.0)
	var b := _drive(150.0, 1.5, 1.0 / 120.0)
	check(absf(a - b) < 8.0, "30 vs 120 fps: %.2f vs %.2f" % [a, b])

func test_release_resets_and_backing_up_is_kept() -> void:
	var t := VehicleMath.reverse_hold(0.2, -1.0, 0.0, 0.1)
	check(is_equal_approx(t, 0.3), "counts while stopped")
	check(VehicleMath.reverse_hold(t, 0.0, 0.0, 0.1) == 0.0, "letting go resets")
	check(VehicleMath.reverse_hold(t, -1.0, 40.0, 0.1) == 0.0, "still rolling forward: braking, no count")
	check(VehicleMath.reverse_ok(VehicleMath.reverse_hold(0.0, -1.0, -30.0, 0.01)), "already rolling back: reverse stays on")

func test_default_step_still_reverses() -> void:
	# other callers (race rivals, tests) keep the old instant reverse
	var r := VehicleMath.step(Vector2.ZERO, 0.0, -1.0, 0.0, false, 0.1)
	check((r["vel"] as Vector2).x < 0.0, "default allows reverse")

func test_reverse_lamps_only_when_backing() -> void:
	check(VehicleMath.is_reversing(-1.0, -20.0), "backing up")
	check(not VehicleMath.is_reversing(-1.0, 30.0), "braking forward is not reverse")
	check(not VehicleMath.is_reversing(0.0, -20.0), "rolling back without the gear")

func test_reverse_lamp_sits_inboard_of_the_tail() -> void:
	var tail := CarLamps.spot(VehicleStyles.SEDAN, 0.4, false, true)
	var other := CarLamps.spot(VehicleStyles.SEDAN, 0.4, false, false)
	var rev := CarLamps.reverse_spot(VehicleStyles.SEDAN, 0.4, true)
	check(rev.distance_to(tail) > 1.0 and rev.distance_to(tail) < tail.distance_to(other) * 0.5, "between tail and centre")

func _beeps(fps: float, secs: float) -> int:
	var t := -1.0
	var n := 0
	for i in int(secs * fps):
		var prev := t
		t = maxf(t, 0.0) + (0.0 if prev < 0.0 else 1.0 / fps)
		if CarLamps.beep_due(prev, t):
			n += 1
	return n

func test_van_reversing_beeper() -> void:
	# Run 112: a work van beeps the moment it backs up, then once every BEEP_PERIOD, whatever the frame rate.
	check(CarLamps.beep_due(-1.0, 0.0), "first beep at once")
	check(not CarLamps.beep_due(0.0, 0.5), "quiet between beeps")
	check(CarLamps.beep_due(0.85, 0.95), "next beep after one period")
	check(not CarLamps.beep_due(-1.0, -1.0), "not reversing: silent")
	var expect := 1 + int(floor(3.0 / CarLamps.BEEP_PERIOD))
	check(absi(_beeps(30.0, 3.0) - expect) <= 1 and _beeps(30.0, 3.0) == _beeps(144.0, 3.0), "same beeps at 30 and 144 fps (%d, %d)" % [_beeps(30.0, 3.0), _beeps(144.0, 3.0)])
	check(CarLamps.has_beeper("van") and not CarLamps.has_beeper("sedan"), "vans only")
	check(SfxSynth.stream("reverse_beep") != null, "the beep is synthesised")
