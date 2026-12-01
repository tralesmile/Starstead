extends BaseTest

func test_water_is_blended_between_cells() -> void:
	var sdf := func(c: Vector2i) -> float: return 1.0 if c.x < 5 else -1.0   # water from cell 5 on
	check(not BowMath.in_water(Vector2(4.5 * 32.0, 48.0), sdf), "centre of the last land cell")
	check(BowMath.in_water(Vector2(5.5 * 32.0, 48.0), sdf), "centre of the first water cell")
	check(not BowMath.in_water(Vector2(4.9 * 32.0, 48.0), sdf))
	check(BowMath.in_water(Vector2(5.1 * 32.0, 48.0), sdf))

func test_crown_rises_then_falls_back() -> void:
	for i in ArrowSplashFx.DROPS:
		check(ArrowSplashFx.drop_pos(i, 0.1, Vector2.RIGHT).y < 0.0, "drop %d thrown up" % i)
		check(ArrowSplashFx.drop_alive(i, 0.1))
		check(not ArrowSplashFx.drop_alive(i, ArrowSplashFx.CROWN_TIME), "all back in the water")

func test_rings_spread_and_fade() -> void:
	check_eq(ArrowSplashFx.ring(1, 0.0), Vector2.ZERO, "second ring waits")
	var a := ArrowSplashFx.ring(0, 0.2)
	var b := ArrowSplashFx.ring(0, 0.7)
	check(b.x > a.x and b.y < a.y)
	for i in ArrowSplashFx.RINGS:
		check_eq(ArrowSplashFx.ring(i, ArrowSplashFx.LIFE), Vector2.ZERO)

func test_shaft_dips_floats_then_sinks() -> void:
	check(float(ArrowSplashFx.shaft(0.0)["tilt"]) > 0.9, "nose-in")
	var float_s := ArrowSplashFx.shaft(1.2)
	check(float(float_s["tilt"]) < 0.01 and float(float_s["alpha"]) == 1.0, "floating flat")
	check(float(ArrowSplashFx.shaft(ArrowSplashFx.LIFE)["alpha"]) < 0.01, "gone under")

func test_plop_sound_exists() -> void:
	check(SfxSynth.samples("plop").size() > 1000)
