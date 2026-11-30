extends BaseTest

func test_soil_stays_dry_until_the_first_drop_lands() -> void:
	check_eq(PourMath.tile_soak(0.0), 0.0, "pour just started")
	check_eq(PourMath.tile_soak(PourMath.FLIGHT), 0.0, "first drop only just arriving")

func test_soil_darkens_steadily_and_ends_fully_wet() -> void:
	var last := 0.0
	var t := 0.0
	while t <= PourMath.soak_duration() + 0.05:
		var k := PourMath.tile_soak(t)
		check(k >= last and k <= 1.0, "never lightens at %.2f" % t)
		last = k
		t += 1.0 / 60.0
	check(is_equal_approx(PourMath.tile_soak(PourMath.soak_duration()), 1.0), "fully wet at the end")

func test_early_drops_soak_first() -> void:
	var t := PourMath.FLIGHT + 0.1
	check(PourMath.drop_soak(0, t) > PourMath.drop_soak(PourMath.DROPS_PER_CELL - 1, t), "first drop is ahead of the last")
