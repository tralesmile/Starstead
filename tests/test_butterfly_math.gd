extends BaseTest

func test_amount_window() -> void:
	check_eq(ButterflyMath.amount(0, 0.0, 400.0), 0.0, "none at dawn")
	check_eq(ButterflyMath.amount(1, 0.5, 720.0), 0.0, "none in rain")
	check_eq(ButterflyMath.amount(2, 0.0, 720.0), 0.0, "none in autumn")
	check_eq(ButterflyMath.amount(3, 0.0, 720.0), 0.0, "none in winter")
	check_eq(ButterflyMath.amount(1, 0.0, 1100.0), 0.0, "none at evening")
	check_eq(ButterflyMath.amount(0, 0.0, 780.0), 1.0, "full at midday")
	check(ButterflyMath.amount(0, 0.0, 510.0) < ButterflyMath.amount(0, 0.0, 540.0), "fades in")

func test_visible_count_follows_amount() -> void:
	var n := 0
	for i in ButterflyMath.COUNT:
		if ButterflyMath.visible(i, 1.0):
			n += 1
	check_eq(n, ButterflyMath.COUNT, "all out at full")
	check(not ButterflyMath.visible(0, 0.0), "none at zero")
	check(ButterflyMath.visible(0, 0.4) and not ButterflyMath.visible(4, 0.4), "first appear first")

func test_path_stays_near_and_wings_flap() -> void:
	for i in ButterflyMath.COUNT:
		var lo := 1.0
		var hi := 0.0
		for k in 400:
			var tt := float(k) * 0.05
			var b := ButterflyMath.base(i, tt)
			check(absf(b.x) <= ButterflyMath.SPREAD and absf(b.y) <= ButterflyMath.SPREAD, "inside spread")
			var w := ButterflyMath.wing(i, tt)
			lo = minf(lo, w)
			hi = maxf(hi, w)
		check(lo < 0.2 and hi > 0.9, "wings open and close")
