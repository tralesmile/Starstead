extends BaseTest

func test_heat_only_close_to_a_fire() -> void:
	var fires := [CampfireMath.fire_pos(Vector2i(10, 10))]
	check_eq(CampfireMath.heat_at(fires[0] + Vector2(20, 10), fires), 2)
	check_eq(CampfireMath.heat_at(fires[0] + Vector2(100, 0), fires), 0)
	check_eq(CampfireMath.heat_at(Vector2.ZERO, []), 0)

func test_campfire_dries_like_a_stove() -> void:
	var c := IceMath.dry_step(IceMath.CHILL_T, 1.0, CampfireMath.heat_at(Vector2(16, 23), [CampfireMath.fire_pos(Vector2i.ZERO)]))
	check_eq(c, IceMath.CHILL_T - 6.0)

func test_embers_rise_and_slow_as_they_cool() -> void:
	var r: Array = CampfireMath.ember_step(Vector2.ZERO, Vector2.ZERO, 0.0, 0.3, 0.0)
	check(r[0].y < -1.0, "rises")
	check(r[1].y < 0.0)
	var late: Array = CampfireMath.ember_step(Vector2.ZERO, Vector2(0, -20), 3.0, 1.0, 0.0)
	check(absf(late[1].y) < 5.0, "a cold ember has lost its lift: %s" % late[1])

func test_embers_drift_downwind() -> void:
	var r: Array = CampfireMath.ember_step(Vector2.ZERO, Vector2.ZERO, 0.0, 1.0, 30.0)
	check(r[0].x > 10.0)
	var l: Array = CampfireMath.ember_step(Vector2.ZERO, Vector2.ZERO, 0.0, 1.0, -30.0)
	check(l[0].x < -10.0)
	check(absf(r[1].x) <= 30.0 + 0.001, "never faster than the wind")

func test_ember_path_is_frame_rate_independent() -> void:
	var one: Array = CampfireMath.ember_step(Vector2.ZERO, Vector2(12, -5), 0.0, 0.5, 20.0)
	var p := Vector2.ZERO
	var v := Vector2(12, -5)
	var a := 0.0
	for i in 37:   # ragged frames adding to 0.5 s
		var h := 0.5 / 37.0
		var s: Array = CampfireMath.ember_step(p, v, a, h, 20.0)
		p = s[0]
		v = s[1]
		a += h
	check(p.distance_to(one[0]) < 0.5, "%s vs %s" % [p, one[0]])

func test_drag_settles_to_terminal_speed() -> void:
	var r: Array = CampfireMath.ember_step(Vector2.ZERO, Vector2(200, 200), 100.0, 5.0, 0.0)
	check(r[1].length() < 0.5)

func test_flicker_stays_in_band() -> void:
	for i in 200:
		var f := CampfireMath.flicker(i * 0.037, 1.3)
		check(f >= 0.77 and f <= 1.19, str(f))

func test_ember_glow_fades_out() -> void:
	check_eq(CampfireMath.ember_glow(0.0, 1.0), 1.0)
	check_eq(CampfireMath.ember_glow(1.0, 1.0), 0.0)
	check(CampfireMath.ember_glow(0.3, 1.0) > CampfireMath.ember_glow(0.6, 1.0))

func test_campfire_is_a_build_piece() -> void:
	var d: Dictionary = DataDB.load_json("build")
	check("campfire" in BuildModel.PIECES)
	check(bool(d["campfire"].get("fire", false)))
	check(BuildPalette.entries().any(func(e): return e["id"] == "campfire"))
