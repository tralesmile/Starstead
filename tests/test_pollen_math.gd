extends BaseTest

func test_amount_window() -> void:
	check_eq(PollenMath.amount(1, 0.0, 780.0), 0.0, "none in summer")
	check_eq(PollenMath.amount(0, 0.5, 780.0), 0.0, "none in rain")
	check_eq(PollenMath.amount(0, 0.0, 500.0), 0.0, "none before 10:00")
	check_eq(PollenMath.amount(0, 0.0, 1000.0), 0.0, "none after 16:00")
	check(PollenMath.amount(0, 0.0, 780.0) > 0.99, "peak at 13:00")
	check(PollenMath.amount(0, 0.0, 640.0) < PollenMath.amount(0, 0.0, 700.0), "builds up")

func test_visible_count() -> void:
	check(not PollenMath.visible(0, 0.0) and PollenMath.visible(PollenMath.COUNT - 1, 1.0), "count follows amount")

func test_fade_and_spread() -> void:
	for i in PollenMath.COUNT:
		for k in 80:
			var tt := float(k) * 0.9
			var f := PollenMath.fade(i, tt)
			check(f >= 0.0 and f <= 1.0, "fade in range")
			var b := PollenMath.base(i, tt)
			check(absf(b.x) <= PollenMath.SPREAD and absf(b.y) <= PollenMath.SPREAD, "inside spread")
