extends BaseTest

func test_arrow_sparks_on_the_side_it_came_in() -> void:
	check(BowMath.spark_point(Vector2(5, 0), Vector2(100, 0)).is_equal_approx(Vector2(92, 0)))
	check(BowMath.spark_point(Vector2(0, -3), Vector2(0, 50)).is_equal_approx(Vector2(0, 58)))
	check(BowMath.spark_point(Vector2.ZERO, Vector2(4, 4)).is_equal_approx(Vector2(4, 4)), "no NaN")

func test_puffs_are_short_and_fly_back() -> void:
	for kind in ["wood", "ground", "paw", "skid"]:
		var s := PuffMath.style(kind)
		check(float(s["life"]) <= 0.5, kind)
		var mean := Vector2.ZERO
		for i in int(s["chips"]):
			mean += PuffMath.chip_pos(i, int(s["chips"]), Vector2.LEFT, float(s["speed"]), 0.1)
		check(mean.x < 0.0, "thrown back: " + kind)
		check(PuffMath.dust_radius(4.0, 0, 1.0) > PuffMath.dust_radius(4.0, 0, 0.0))
	check(float(PuffMath.style("wood")["len"]) > 0.0 and float(PuffMath.style("ground")["len"]) == 0.0, "only wood splinters")
	check_eq(PuffMath.alpha(1.0), 0.0)
