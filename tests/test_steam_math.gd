extends BaseTest

func test_amount_window() -> void:
	check_eq(SteamMath.amount(0.0, 0.0, 740.0), 0.0, "dry ground gives none")
	check_eq(SteamMath.amount(0.8, 0.5, 740.0), 0.0, "none while it rains")
	check_eq(SteamMath.amount(0.8, 0.0, 600.0), 0.0, "none before the rain ends")
	check(SteamMath.amount(0.8, 0.0, 735.0) > 0.7, "strong soon after the rain")
	check_eq(SteamMath.amount(0.8, 0.0, 850.0), 0.0, "gone by 20:00")
	check(SteamMath.amount(0.8, 0.0, 724.0) < SteamMath.amount(0.8, 0.0, 740.0), "fades in")
	check(SteamMath.amount(0.4, 0.0, 740.0) < SteamMath.amount(0.9, 0.0, 740.0), "wetter ground, more steam")

func test_phase_and_alpha() -> void:
	for i in SteamMath.COUNT:
		for k in 30:
			var p := SteamMath.phase(i, float(k) * 0.9)
			check(p >= 0.0 and p < 1.0, "phase in range")
	check_eq(SteamMath.alpha(0.0), 0.0, "starts clear")
	check_eq(SteamMath.alpha(1.0), 0.0, "ends clear")
	check_eq(SteamMath.alpha(0.25), 1.0, "peak at a quarter")

func test_lift_and_base() -> void:
	check_eq(SteamMath.lift(0.0), 0.0, "starts at the ground")
	check_eq(SteamMath.lift(1.0), SteamMath.RISE, "tops out at RISE")
	check(SteamMath.lift(0.5) > SteamMath.RISE * 0.5, "eases out")
	for i in SteamMath.COUNT:
		var b := SteamMath.base(i, 12.0)
		check(absf(b.x) <= SteamMath.SPREAD and absf(b.y) <= SteamMath.SPREAD, "base inside the window")
	check(SteamMath.base(3, 0.0) == SteamMath.base(3, 0.1), "stable within a life")
