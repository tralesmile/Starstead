extends BaseTest

func test_amount_only_winter_dry_morning() -> void:
	check_eq(FrostMath.amount(1, 0.0, 400.0), 0.0, "none in summer")
	check_eq(FrostMath.amount(3, 0.5, 400.0), 0.0, "none in rain")
	check_eq(FrostMath.amount(3, 0.0, 280.0), 0.0, "none before 05:00")
	check_eq(FrostMath.amount(3, 0.0, 700.0), 0.0, "melted by 11:00")
	check(FrostMath.amount(3, 0.0, 360.0) > 0.7, "strong at dawn")
	check(FrostMath.amount(3, 0.0, 600.0) < FrostMath.amount(3, 0.0, 450.0), "melts as the sun climbs")

func test_glint_range_and_longer_than_dew() -> void:
	var lit := 0
	for k in 100:
		var g := FrostMath.glint(2, float(k) * 0.05)
		check(g >= 0.0 and g <= 1.0, "in range")
		if g > 0.5:
			lit += 1
	check(lit > 10 and lit < 60, "soft long shimmer")

func test_base_stays_in_spread() -> void:
	for i in FrostMath.COUNT:
		for k in 20:
			var b := FrostMath.base(i, float(k) * 1.9)
			check(absf(b.x) <= FrostMath.SPREAD + 0.01 and absf(b.y) <= FrostMath.SPREAD * 0.7 + 0.01, "inside spread")
