extends BaseTest

func test_amount_window() -> void:
	check_eq(GoldenMath.amount(0.0, 900.0), 0.0, "none at 15:00")
	check_eq(GoldenMath.amount(0.5, 1110.0), 0.0, "none in rain")
	check_eq(GoldenMath.amount(0.0, 1300.0), 0.0, "gone by 20:00")
	check(GoldenMath.amount(0.0, 1110.0) > 0.99, "peak 18:30")
	check(GoldenMath.amount(0.0, 1050.0) < GoldenMath.amount(0.0, 1090.0), "fades in")
	check(GoldenMath.amount(0.0, 1190.0) < GoldenMath.amount(0.0, 1150.0), "fades out")

func test_glow_never_pops() -> void:
	for i in GoldenMath.COUNT:
		for k in 200:
			var g := GoldenMath.glow(i, float(k) * 0.05)
			check(g >= 0.0 and g <= 1.0, "glow in range")
	check(GoldenMath.glow(2, 0.0 - 2.0 * 0.0) >= 0.0, "defined")

func test_base_stays_near_and_drifts_up() -> void:
	for i in GoldenMath.COUNT:
		for k in 40:
			var b := GoldenMath.base(i, float(k) * 0.9)
			check(absf(b.x) <= GoldenMath.SPREAD + 15.0 and absf(b.y) <= GoldenMath.SPREAD * 0.7 + 23.0, "inside spread")
	# within one life the mote moves up
	var t0 := 0.31
	check(GoldenMath.base(1, t0 + 1.0).y < GoldenMath.base(1, t0).y or GoldenMath.phase(1, t0 + 1.0) < GoldenMath.phase(1, t0), "rises")
