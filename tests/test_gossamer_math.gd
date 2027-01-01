extends BaseTest

func test_amount_window() -> void:
	check_eq(GossamerMath.amount(1, 0.0, 510.0), 0.0, "none in summer")
	check_eq(GossamerMath.amount(2, 0.5, 510.0), 0.0, "none in rain")
	check_eq(GossamerMath.amount(2, 0.0, 720.0), 0.0, "none at noon")
	check_eq(GossamerMath.amount(2, 0.0, 300.0), 0.0, "none before 06:30")
	check(GossamerMath.amount(2, 0.0, 510.0) > 0.99, "peak at 08:30")
	check(GossamerMath.amount(2, 0.0, 420.0) < GossamerMath.amount(2, 0.0, 480.0), "builds up")

func test_visible_count() -> void:
	check(not GossamerMath.visible(0, 0.0), "none at zero")
	check(GossamerMath.visible(GossamerMath.COUNT - 1, 1.0), "all at full")

func test_bounded() -> void:
	for i in GossamerMath.COUNT:
		for k in 60:
			var tt := float(k) * 2.3
			var b := GossamerMath.base(i, tt)
			check(absf(b.x) <= GossamerMath.SPREAD and absf(b.y) <= GossamerMath.SPREAD, "base inside spread")
			var tp := GossamerMath.tip(i, tt)
			check(tp.x >= 3.0 and tp.x <= 6.0 and absf(tp.y) <= 3.0, "tip short")
			var g := GossamerMath.glint(i, tt)
			check(g >= 0.35 and g <= 1.0, "glint range")
