extends BaseTest

func test_amount_window() -> void:
	check_eq(SnowGlintMath.amount(0, 0.0, 780.0), 0.0, "none in spring")
	check_eq(SnowGlintMath.amount(3, 0.5, 780.0), 0.0, "none in rain")
	check_eq(SnowGlintMath.amount(3, 0.0, 1100.0), 0.0, "none in the evening")
	check_eq(SnowGlintMath.amount(3, 0.0, 600.0), 0.0, "none before 11:00")
	check(SnowGlintMath.amount(3, 0.0, 780.0) > 0.99, "peak at 13:00")
	check(SnowGlintMath.amount(3, 0.0, 690.0) < SnowGlintMath.amount(3, 0.0, 740.0), "builds up")

func test_visible_count() -> void:
	check(not SnowGlintMath.visible(0, 0.0), "none at zero")
	check(SnowGlintMath.visible(SnowGlintMath.COUNT - 1, 1.0), "all at full")

func test_bounded_and_brief() -> void:
	for i in SnowGlintMath.COUNT:
		var s := SnowGlintMath.spot(i)
		check(absf(s.x) <= SnowGlintMath.SPREAD and absf(s.y) <= SnowGlintMath.SPREAD, "spot inside spread")
		var lit := 0
		for k in 200:
			var f := SnowGlintMath.flash(i, float(k) * 0.1)
			check(f >= 0.0 and f <= 1.0, "flash range")
			if f > 0.05:
				lit += 1
		check(lit > 0 and lit < 70, "twinkles briefly, not constantly")
