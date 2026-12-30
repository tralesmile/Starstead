extends BaseTest

func test_amount_window() -> void:
	check_eq(MistMath.amount(1, 0.0, 450.0), 0.0, "none in summer")
	check_eq(MistMath.amount(2, 0.5, 450.0), 0.0, "none in rain")
	check_eq(MistMath.amount(2, 0.0, 300.0), 0.0, "none before 05:30")
	check_eq(MistMath.amount(2, 0.0, 600.0), 0.0, "none after 09:30")
	check(MistMath.amount(2, 0.0, 450.0) > 0.99, "peak at 07:30")
	check(MistMath.amount(2, 0.0, 360.0) < MistMath.amount(2, 0.0, 420.0), "builds up")

func test_visible_count() -> void:
	check(not MistMath.visible(0, 0.0) and MistMath.visible(MistMath.COUNT - 1, 1.0), "count follows amount")

func test_fade_and_spread() -> void:
	for i in MistMath.COUNT:
		for k in 80:
			var tt := float(k) * 0.7
			var f := MistMath.fade(i, tt)
			check(f >= 0.0 and f <= 1.0, "fade in range")
			var b := MistMath.base(i, tt)
			check(absf(b.x) <= MistMath.SPREAD and absf(b.y) <= MistMath.SPREAD, "inside spread")
	check(MistMath.row_half(1) > MistMath.row_half(0), "middle row widest")
