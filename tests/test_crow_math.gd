extends BaseTest

func test_flock_window() -> void:
	check(CrowMath.age(-5.0) < 0.0, "none before the day")
	check(CrowMath.age(CrowMath.WINDOW) < 0.0, "none after the window")
	check(absf(CrowMath.age(CrowMath.WINDOW * 0.5) - 0.5) < 0.001)

func test_birds_climb_and_spread() -> void:
	for i in CrowMath.COUNT:
		check(CrowMath.pos(i, 0.8).y < CrowMath.pos(i, 0.0).y, "bird %d ends up higher on screen" % i)
		check(CrowMath.pos(i, 0.8).x > CrowMath.pos(i, 0.1).x, "bird %d flies right" % i)
	check(absf(CrowMath.ground(0, 0.6).y - CrowMath.ground(4, 0.6).y) > 10.0, "lanes spread")

func test_starts_clear_of_player_and_dock() -> void:
	for i in CrowMath.COUNT:
		check(CrowMath.ground(i, 0.0).x >= 28.0, "bird %d waits east of the player, away from the dock" % i)
		var last := CrowMath.ground(i, 0.0).x
		for k in 101:
			var x := CrowMath.ground(i, float(k) / 100.0).x
			check(x >= last - 0.001, "bird %d never doubles back over the dock" % i)
			last = x

func test_stands_then_takes_off() -> void:
	for i in CrowMath.COUNT:
		var t0 := CrowMath.takeoff(i)
		check(t0 > CrowMath.HOP and t0 < 0.2, "everyone leaves early in the window")
		check(not CrowMath.airborne(i, 0.0), "starts on the ground")
		check(CrowMath.airborne(i, t0 + 0.01), "then leaves")
		check_eq(CrowMath.altitude(i, 0.0), 0.0, "standing")
		check_eq(CrowMath.ground(i, t0), CrowMath.ground(i, 0.0), "no sliding along the ground before take-off")
		check_eq(CrowMath.pos(i, 0.0), CrowMath.ground(i, 0.0), "a standing bird is on its ground point")
		var hop := CrowMath.altitude(i, t0 - CrowMath.HOP * 0.5)
		check(hop > 1.0 and hop <= CrowMath.HOP_HEIGHT, "small hop before leaving")
	check(CrowMath.takeoff(4) < CrowMath.takeoff(0), "one after another")

func test_altitude_climbs_smoothly() -> void:
	for i in CrowMath.COUNT:
		var t0 := CrowMath.takeoff(i)
		var last := 0.0
		for k in range(1, 201):
			var h := CrowMath.altitude(i, t0 + float(k) * 0.002)
			check(h >= last, "bird %d only climbs" % i)
			check(h - last < 3.0, "no jump in height")
			last = h
		check(last > 40.0, "bird %d gets well overhead" % i)
		check_eq(CrowMath.altitude(i, 0.9), last, "then cruises level")

func test_bird_is_raised_over_its_ground_point() -> void:
	for i in CrowMath.COUNT:
		var gap := CrowMath.ground(i, 0.5).y - CrowMath.pos(i, 0.5).y
		check(absf(gap - CrowMath.altitude(i, 0.5)) <= 2.001, "drawn its height above the shadow, give or take the bob")

func test_shadow_shrinks_and_fades_with_height() -> void:
	var low := CrowMath.shadow_size(0.0)
	var high := CrowMath.shadow_size(CrowMath.CRUISE)
	check(high.x < low.x and high.y < low.y, "smaller")
	check(CrowMath.shadow_alpha(CrowMath.CRUISE) < CrowMath.shadow_alpha(0.0), "fainter")
	check_eq(CrowMath.shadow_size(500.0), high, "clamped")
	check(CrowMath.shadow_alpha(500.0) > 0.0, "never vanishes from height alone")

func test_sheet_matches_frames() -> void:
	var tex: Texture2D = load("res://assets/sprites/crow.png")
	check_eq(tex.get_width(), CrowMath.CELL * CrowMath.SHEET_FRAMES, "sheet width")
	check_eq(tex.get_height(), CrowMath.CELL, "sheet height")

func test_alpha_and_frames() -> void:
	check(absf(CrowMath.alpha(0.5) - 1.0) < 0.001)
	check(absf(CrowMath.alpha(1.0)) < 0.001)
	for i in CrowMath.COUNT:
		var f := CrowMath.frame(i, 3.3)
		check(f >= 0 and f < 4, "frame range")

func test_crash_dust() -> void:
	check_eq(VehicleMath.crash_dust(Vector2(0, 30), Vector2(0, -1)), 0, "graze")
	check_eq(VehicleMath.crash_dust(Vector2(200, 0), Vector2(1, 0)), 0, "moving away")
	check(VehicleMath.crash_dust(Vector2(0, -150), Vector2(0, 1)) > 0, "hit")
	check_eq(VehicleMath.crash_dust(Vector2(0, -900), Vector2(0, 1)), 14, "capped")
