extends BaseTest

func test_leap_off_crater_dust_throws_a_bigger_plume() -> void:
	var firm := MoonWalk.leap_dust(1.0)
	var deep := MoonWalk.leap_dust(MoonWalk.DUST_MIN)
	check_eq(int(firm["n"]), 12)
	check(int(deep["n"]) > int(firm["n"]))
	check(float(deep["strength"]) > float(firm["strength"]) * 1.5)
	check_eq(MoonWalk.leap_dust(0.0)["n"], deep["n"], "clamped at the deepest dust")
	check_eq(MoonWalk.leap_dust(1.5)["n"], 12, "never below the firm-ground plume")
