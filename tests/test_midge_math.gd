extends BaseTest

func test_amount_window() -> void:
	check_eq(MidgeMath.amount(0, 0.0, 1185.0), 0.0, "none in spring")
	check_eq(MidgeMath.amount(1, 0.5, 1185.0), 0.0, "none in rain")
	check_eq(MidgeMath.amount(1, 0.0, 900.0), 0.0, "none in the afternoon")
	check_eq(MidgeMath.amount(1, 0.0, 1300.0), 0.0, "none after 21:30")
	check(MidgeMath.amount(1, 0.0, 1185.0) > 0.99, "peak at 19:45")
	check(MidgeMath.amount(1, 0.0, 1100.0) < MidgeMath.amount(1, 0.0, 1150.0), "builds up")

func test_visible_count() -> void:
	check(not MidgeMath.visible(0, 0.0), "none at zero")
	check(MidgeMath.visible(MidgeMath.SWARMS - 1, 1.0), "all at full")

func test_positions_bounded() -> void:
	for s in MidgeMath.SWARMS:
		for k in 60:
			var tt := float(k) * 1.7
			var c := MidgeMath.centre(s, tt)
			check(absf(c.x) <= MidgeMath.SPREAD and absf(c.y) <= MidgeMath.SPREAD, "centre inside spread")
			for j in MidgeMath.PER:
				var p := MidgeMath.speck(s, j, tt)
				check(absf(p.x) <= 12.0 and absf(p.y) <= 12.0, "speck near centre")
