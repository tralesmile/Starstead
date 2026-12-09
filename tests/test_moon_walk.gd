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

func test_aurora_columns_drift_and_stay_in_range() -> void:
	var lo := 9.0
	var hi := 0.0
	for i in 200:
		var k := MoonWalk.aurora_column(i % 3, i / 200.0, float(i) * 0.7)
		check(float(k["alpha"]) >= 0.0 and float(k["alpha"]) <= 0.8, "alpha in range")
		check(float(k["height"]) > 20.0 and float(k["base"]) < 0.0, "hangs above the rim")
		lo = minf(lo, float(k["alpha"]))
		hi = maxf(hi, float(k["alpha"]))
	check(hi - lo > 0.2, "bright folds and dim gaps")
	check(MoonWalk.aurora_column(0, 0.3, 0.0)["alpha"] != MoonWalk.aurora_column(0, 0.3, 12.0)["alpha"], "moves with time")

func test_ice_grip_and_sliding() -> void:
	check_eq(MoonWalk.ice_grip(1.0), 1.0, "plain regolith keeps full grip")
	check_eq(MoonWalk.ice_grip(0.5), 0.4, "slickest ice")
	check(MoonWalk.ice_grip(0.7) < 1.0 and MoonWalk.ice_grip(0.7) > 0.4, "Kryos in between")
	check_eq(MoonWalk.ice_grip(5.0), 1.0, "clamped")
	var rego := MoonWalk.new()
	var ice := MoonWalk.new()
	ice.grip_mult = MoonWalk.ice_grip(0.5)
	var v1 := Vector2(80, 0)
	var v2 := Vector2(80, 0)
	for i in 30:   # let go of the stick for half a second
		v1 = rego.step(v1, Vector2.ZERO, 1.0 / 60.0, 100.0)
		v2 = ice.step(v2, Vector2.ZERO, 1.0 / 60.0, 100.0)
	check(v2.length() > v1.length(), "you slide further on ice")

func test_landing_digs_in_harder_at_speed() -> void:
	check(absf(MoonWalk.land_brake(0.0) - MoonWalk.LAND_SOFT) < 0.001, "still hop")
	check(absf(MoonWalk.land_brake(500.0) - MoonWalk.LAND_HARD) < 0.001, "flat out")
	var last := 2.0
	for sp in range(0, 160, 10):
		var k := MoonWalk.land_brake(float(sp))
		check(k <= last + 1e-6, "monotonic at %d" % sp)
		last = k
	check(MoonWalk.land_squash(120.0) > MoonWalk.land_squash(20.0), "harder landing crouches longer")
	var w := MoonWalk.new()
	w.leap(Vector2(120, 0), Vector2.RIGHT)
	var v := Vector2(120, 0)
	for i in 400:
		v = w.step(v, Vector2.ZERO, 1.0 / 60.0, 100.0)
		if w.landed:
			break
	check(w.landed and w.land_speed > 60.0, "records landing speed %.0f" % w.land_speed)
	check(v.length() < w.land_speed * 0.8, "kept less than 80% of the speed")
