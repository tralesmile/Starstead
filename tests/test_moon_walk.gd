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
