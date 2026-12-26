extends BaseTest

func test_amount_window() -> void:
	check_eq(BatMath.amount(1, 0.0, 1100.0), 0.0, "none before dusk")
	check_eq(BatMath.amount(1, 0.5, 1230.0), 0.0, "none in rain")
	check_eq(BatMath.amount(3, 0.0, 1230.0), 0.0, "none in winter")
	check_eq(BatMath.amount(1, 0.0, 1320.0), 0.0, "none late")
	check_eq(BatMath.amount(2, 0.0, 1230.0), 1.0, "full at 20:30")
	check(BatMath.amount(0, 0.0, 1180.0) < BatMath.amount(0, 0.0, 1200.0), "fades in")

func test_visible_and_path() -> void:
	check(not BatMath.visible(0, 0.0) and BatMath.visible(3, 1.0), "count follows amount")
	for i in BatMath.COUNT:
		var lo := 1.0
		var hi := 0.0
		for k in 400:
			var tt := float(k) * 0.03
			var b := BatMath.base(i, tt)
			check(absf(b.x) <= BatMath.SPREAD and absf(b.y) <= BatMath.SPREAD, "inside spread")
			var w := BatMath.wing(i, tt)
			lo = minf(lo, w)
			hi = maxf(hi, w)
		check(lo < 0.2 and hi > 0.9, "wings beat")
