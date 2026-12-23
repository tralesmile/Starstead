extends BaseTest

func test_amount_window() -> void:
	check_eq(DewMath.amount(0.0, 300.0), 0.0, "none before 05:30")
	check_eq(DewMath.amount(0.5, 400.0), 0.0, "none in rain")
	check_eq(DewMath.amount(0.0, 600.0), 0.0, "dried by 09:00")
	check(DewMath.amount(0.0, 400.0) > 0.9, "strong at 06:40")
	check(DewMath.amount(0.0, 345.0) < DewMath.amount(0.0, 380.0), "fades in")
	check(DewMath.amount(0.0, 530.0) < DewMath.amount(0.0, 480.0), "fades out")

func test_glint_range_and_flash() -> void:
	var lit := 0
	for k in 100:
		var g := DewMath.glint(3, float(k) * 0.05)
		check(g >= 0.0 and g <= 1.0, "glint in range")
		if g > 0.5:
			lit += 1
	check(lit > 0 and lit < 40, "flashes briefly")

func test_base_stays_in_spread() -> void:
	for i in DewMath.COUNT:
		for k in 20:
			var b := DewMath.base(i, float(k) * 1.7)
			check(absf(b.x) <= DewMath.SPREAD + 0.01 and absf(b.y) <= DewMath.SPREAD * 0.7 + 0.01, "inside spread")
