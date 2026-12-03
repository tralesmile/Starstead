extends BaseTest

func test_leap_off_crater_dust_throws_a_bigger_plume() -> void:
	var firm := MoonWalk.leap_dust(1.0)
	var deep := MoonWalk.leap_dust(MoonWalk.DUST_MIN)
	check_eq(int(firm["n"]), 12)
	check(int(deep["n"]) > int(firm["n"]))
	check(float(deep["strength"]) > float(firm["strength"]) * 1.5)
	check_eq(MoonWalk.leap_dust(0.0)["n"], deep["n"], "clamped at the deepest dust")
	check_eq(MoonWalk.leap_dust(1.5)["n"], 12, "never below the firm-ground plume")

func test_grain_colour_follows_the_site_tint() -> void:
	var plain := MoonWalk.grain_color(Color.WHITE)
	var cold := MoonWalk.grain_color(Color(0.88, 0.95, 1.08))
	var warm := MoonWalk.grain_color(Color(1.0, 0.96, 0.9))
	check(cold.b > cold.r and cold.r < plain.r, "cool dust at Shackleton")
	check(warm.r > warm.b, "warm dust at Tycho")
	check(cold.b <= 1.0 and cold.a == plain.a)

func test_ice_glints_are_deterministic_short_flashes() -> void:
	var a := MoonWalk.glint_points(7, 50, 56, 36)
	check_eq(a.size(), 50)
	check_eq(a, MoonWalk.glint_points(7, 50, 56, 36), "same seed same spots")
	for g in a:
		var p: Vector2 = g["pos"]
		check(p.x > 0.0 and p.x < 56 * 32.0 and p.y > 0.0 and p.y < 36 * 32.0, "inside the site")
	var lit := 0
	for i in 260:
		if MoonWalk.glint_alpha(i * 0.01, 0.0) > 0.0:
			lit += 1
	check(lit > 20 and lit < 45, "flash is about 12 percent of the cycle, got %d of 260" % lit)
	check(MoonWalk.glint_alpha(0.06 * 2.6, 0.0) > 0.99, "peaks mid flash")
	check_eq(MoonWalk.glint_alpha(1.5, 0.0), 0.0)

func test_glints_follow_the_sun() -> void:
	var sun := MoonWalk.sun_angle(6.0)
	check(absf(MoonWalk.sun_angle(30.0) - sun) < 0.0001, "a day wraps")
	check(MoonWalk.sun_gain(sun, sun) > 0.999, "facing the sun burns brightest")
	check(absf(MoonWalk.sun_gain(sun + PI, sun) - 0.3) < 0.0001, "turned away keeps a dim 30 percent")
	var best := 0.0
	var worst := 1.0
	for i in 40:
		var g := MoonWalk.sun_gain(MoonWalk.glint_face(i), sun)
		best = maxf(best, g)
		worst = minf(worst, g)
	check(best > 0.9 and worst < 0.5, "facets are spread around the circle")
	check_eq(MoonWalk.glint_face(5), MoonWalk.glint_face(5))
