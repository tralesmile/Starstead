extends BaseTest

func _run(state: Dictionary, speed: float, rough: float, seconds: float, fps: int) -> Dictionary:
	var s := state
	for i in roundi(seconds * fps):
		s = BumperMath.step(s, speed, rough, 1.0 / fps)
	return s

func test_only_loose_when_damaged_on_nose_or_tail() -> void:
	var nose := CarDents.add([], Vector2(1, 0.5), 22.0, 1)
	var tail := CarDents.add([], Vector2(-1, -0.5), 22.0, 1)
	check_eq(BumperMath.update_code(0, 100.0, nose), 0, "a sound car keeps its bumpers")
	check_eq(BumperMath.update_code(0, 35.0, nose), 1, "nose, right side hangs")
	check_eq(BumperMath.update_code(0, 35.0, tail), -2, "tail, left side hangs")
	check_eq(BumperMath.update_code(0, 35.0, CarDents.add([], Vector2(0.2, 1), 22.0, 1)), 0, "a side hit leaves both on")
	check_eq(BumperMath.update_code(0, 35.0, CarDents.add([], Vector2(1, 0), 4.0, 1)), 0, "a soft knock does not")
	check_eq(BumperMath.update_code(1, 35.0, tail), 1, "the same bumper stays loose")
	check_eq(BumperMath.update_code(1, 100.0, nose), 0, "repair removes it")

func test_saved_cars_keep_their_bumper() -> void:
	var ws := {"car": {"bumper": -2.0}}
	check_eq(BumperMath.saved_code(ws, 1, 30.0), -2, "the saved one wins")
	check_eq(BumperMath.saved_code({"car": {}}, 1, 30.0), 1, "old save: from the seeded dents")
	check_eq(BumperMath.saved_code({"car": {"bumper": "x"}}, 1, 30.0), 1, "bad value ignored")
	check_eq(BumperMath.saved_code(ws, 0, 100.0), 0, "never on a sound car")

func test_settles_at_rest_and_rings_first() -> void:
	var s := BumperMath.rest()
	s["a"] = 0.1
	var over := 0.0
	var x := s
	for i in 120:
		x = BumperMath.step(x, 0.0, 1.0, 1.0 / 120.0)
		over = maxf(over, float(x["a"]) - BumperMath.REST)
	check(over > 0.15, "under-damped: it overshoots (%f)" % over)
	x = _run(x, 0.0, 1.0, 4.0, 60)
	check(absf(float(x["a"]) - BumperMath.REST) < 0.005 and absf(float(x["v"])) < 0.05, "parked it comes to rest")

func test_frame_rate_independent() -> void:
	var start := BumperMath.kerb_kick(BumperMath.rest(), 1.0)
	var a := _run(start, 200.0, 0.8, 3.0, 30)
	var b := _run(start, 200.0, 0.8, 3.0, 120)
	check(absf(float(a["a"]) - float(b["a"])) < 0.001, "angle %f / %f" % [a["a"], b["a"]])
	check(absf(float(a["v"]) - float(b["v"])) < 0.01, "velocity")

func test_bounded_under_hard_shaking() -> void:
	var s := BumperMath.rest()
	var lo := 1.0
	var hi := 0.0
	var clacks := 0
	var sparks := 0
	for i in 900:
		if i % 40 == 0:
			s = BumperMath.kerb_kick(s, 1.0) if i % 80 == 0 else BumperMath.crash_kick(s, 400.0)
		s = BumperMath.step(s, 320.0, 1.0, 1.0 / 60.0)
		lo = minf(lo, float(s["a"]))
		hi = maxf(hi, float(s["a"]))
		clacks += 1 if float(s["clack"]) > 0.0 else 0
		sparks += 1 if s["spark"] else 0
	check(lo >= 0.0 and hi <= 1.0, "stays between body and road (%f..%f)" % [lo, hi])
	check(clacks > 0, "it clacks")
	check(sparks > 0 and sparks < 45, "sparks now and then (%d in 15 s)" % sparks)

func test_quiet_when_parked_and_no_slow_sparks() -> void:
	var s := BumperMath.rest()
	for i in 300:
		s = BumperMath.step(s, 0.0, 1.0, 1.0 / 60.0)
		check(float(s["clack"]) == 0.0 and not s["spark"], "parked: silent")

func test_bar_stays_on_its_end_of_the_car() -> void:
	for code in [1, -1, 2, -2]:
		for f in CarBody.DIRS:
			var h := f * TAU / CarBody.DIRS
			for u in [0.0, 0.5, 1.0]:
				var p := BumperMath.point(code, h, 29.0, 1.0, u)
				check(p.length() < 40.0, "near the car %s" % p)
				var along := (p + Vector2(0, 5.0 * 0.85)).dot(Vector2.from_angle(h)) * (1.0 if absi(code) == 1 else -1.0)
				check(along > 18.0, "on the right end %f" % along)
	check(BumperMath.end_shows(1, PI * 0.5) and not BumperMath.end_shows(1, -PI * 0.5), "nose hidden when pointing away")
	check(BumperMath.end_shows(2, -PI * 0.5) and not BumperMath.end_shows(0, 0.0), "tail shows then")
