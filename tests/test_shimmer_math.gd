extends BaseTest

func test_amount_window() -> void:
	check_eq(ShimmerMath.amount(0, 0.0, 840.0), 0.0, "none in spring")
	check_eq(ShimmerMath.amount(1, 0.5, 840.0), 0.0, "none in rain")
	check_eq(ShimmerMath.amount(1, 0.0, 600.0), 0.0, "none before 11:00")
	check_eq(ShimmerMath.amount(1, 0.0, 1100.0), 0.0, "none after 17:00")
	check(ShimmerMath.amount(1, 0.0, 840.0) > 0.99, "peak at 14:00")
	check(ShimmerMath.amount(1, 0.0, 700.0) < ShimmerMath.amount(1, 0.0, 780.0), "builds up")

func test_visible_count() -> void:
	check(not ShimmerMath.visible(0, 0.0) and ShimmerMath.visible(ShimmerMath.COUNT - 1, 1.0), "count follows amount")

func test_fade_and_rise() -> void:
	for i in ShimmerMath.COUNT:
		for k in 80:
			var tt := float(k) * 0.23
			var f := ShimmerMath.fade(i, tt)
			check(f >= 0.0 and f <= 1.0, "fade in range")
			var b := ShimmerMath.base(i, tt)
			check(absf(b.x) <= ShimmerMath.SPREAD and absf(b.y) <= ShimmerMath.SPREAD, "inside spread")
	var i := 2
	if ShimmerMath.phase(i, 0.6) > ShimmerMath.phase(i, 0.1):
		check(ShimmerMath.base(i, 0.6).y < ShimmerMath.base(i, 0.1).y, "rises")
