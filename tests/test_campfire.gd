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

func test_smoke_rises_and_leans_more_with_height() -> void:
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var a := 0.0
	var low_x := 0.0
	for i in 120:
		var r: Array = CampfireMath.smoke_step(p, v, a, 1.0 / 60.0, 20.0, 0.0)
		p = r[0]
		v = r[1]
		a += 1.0 / 60.0
		if i == 29:
			low_x = p.x
	check(p.y < -30.0, "rises: %s" % p)
	check(p.x > low_x * 2.0, "leans further downwind as it climbs: %s vs %s" % [p.x, low_x])
	check(CampfireMath.shear(0.0) < CampfireMath.shear(100.0))
	check_eq(CampfireMath.shear(1000.0), 1.0)

func test_smoke_step_frame_rate_independent() -> void:
	var one: Array = CampfireMath.smoke_step(Vector2.ZERO, Vector2(0, -5), 0.0, 0.7, 15.0, 0.0)
	var p := Vector2.ZERO
	var v := Vector2(0, -5)
	for i in 7:
		var r: Array = CampfireMath.smoke_step(p, v, i * 0.1, 0.1, 15.0, 0.0)
		p = r[0]
		v = r[1]
	check(p.distance_to(one[0]) < 0.01, "%s vs %s" % [p, one[0]])

func test_smoke_swells_and_fades() -> void:
	check(CampfireMath.smoke_radius(2.0) > CampfireMath.smoke_radius(0.1))
	check(CampfireMath.smoke_radius(100.0) <= 9.0)
	check(CampfireMath.smoke_alpha(0.0, 3.0, 0.0) == 0.0)
	check(CampfireMath.smoke_alpha(0.5, 3.0, 0.0) > CampfireMath.smoke_alpha(2.5, 3.0, 0.0))
	check(CampfireMath.smoke_alpha(1.0, 3.0, 1.0) > CampfireMath.smoke_alpha(1.0, 3.0, 0.0), "wet logs smoke thicker")
	check(CampfireMath.smoke_alpha(0.5, 3.0, 0.0) > 0.4, "dry smoke still reads by day")
	check(CampfireMath.smoke_grey(0.0) > CampfireMath.smoke_grey(1.0), "wet smoke is darker")
	check(CampfireMath.smoke_rate(1.0) > CampfireMath.smoke_rate(0.0))

func test_rain_dims_the_fire_and_hisses() -> void:
	check_eq(CampfireMath.fire_strength(0.0), 1.0)
	check(CampfireMath.fire_strength(1.0) > 0.4 and CampfireMath.fire_strength(1.0) < 0.5)
	check_eq(CampfireMath.hiss_rate(0.1), 0.0)
	check(CampfireMath.hiss_rate(1.0) > CampfireMath.hiss_rate(0.5))

func test_roast_picks_a_skewer_recipe_from_the_bag() -> void:
	var recipes: Dictionary = DataDB.load_json("recipes")
	var inv := Inventory.new(10)
	check_eq(CampfireMath.roast_pick(inv, recipes), "")
	inv.add("egg", 1)
	check_eq(CampfireMath.roast_pick(inv, recipes), "", "no pan for eggs")
	inv.add("raw_meat", 1)
	check_eq(CampfireMath.roast_pick(inv, recipes), "grilled_meat")
	inv.add("potato", 1)
	check_eq(CampfireMath.roast_pick(inv, recipes), "baked_potato", "sorted, so the pick is stable")
	check(CookModel.cook(inv, recipes["baked_potato"]))
	check_eq(inv.count("baked_potato"), 1)

func test_roast_tint_browns() -> void:
	check_eq(CampfireMath.roast_tint(0.0), Color(1, 1, 1))
	check(CampfireMath.roast_tint(1.0).b < CampfireMath.roast_tint(0.5).b)

func test_rest_passes_an_hour_and_stops_before_bedtime() -> void:
	check_eq(CampfireMath.rest_minutes(0.0), 60.0)
	check_eq(CampfireMath.rest_minutes(GameClock.DAY_LENGTH_MIN - 30.0), 20.0)
	check_eq(CampfireMath.rest_minutes(GameClock.DAY_LENGTH_MIN - 5.0), 0.0)
	check_eq(CampfireMath.rest_gain(60.0, 10.0), CampfireMath.REST_GAIN)
	check_eq(CampfireMath.rest_gain(60.0, float(Energy.MAX) - 3.0), 3.0)
	check_eq(CampfireMath.rest_gain(60.0, float(Energy.MAX)), 0.0)

# --- run 108: rain puts an unroofed fire out ---

func test_full_rain_puts_a_fire_out_in_about_three_hours() -> void:
	check(not CampfireMath.is_out(CampfireMath.soak_step(0.0, 1.0, 170.0)), "still burning at 2 h 50")
	check(CampfireMath.is_out(CampfireMath.soak_step(0.0, 1.0, 180.0)), "out at 3 h")
	check(not CampfireMath.is_out(CampfireMath.soak_step(0.0, 0.6, 180.0)), "a lighter rain takes longer")
	check(CampfireMath.soak_step(0.0, 0.6, 180.0) > 0.0)
	check_eq(CampfireMath.soak_step(0.0, 0.3, 600.0), 0.0, "a drizzle under 0.3 never soaks the logs")

func test_soaked_logs_dry_in_two_hours() -> void:
	check_eq(CampfireMath.soak_step(1.0, 0.0, 120.0), 0.0)
	check(absf(CampfireMath.soak_step(1.0, 0.1, 60.0) - 0.5) < 0.001)
	check_eq(CampfireMath.soak_step(0.2, 0.0, 999.0), 0.0, "never below dry")
	check_eq(CampfireMath.soak_step(0.9, 1.0, 999.0), 1.0, "never above soaked")

func test_soak_step_frame_rate_independent() -> void:
	for rain in [1.0, 0.7, 0.1]:
		var one := CampfireMath.soak_step(0.25, rain, 95.0)
		var s := 0.25
		for i in 57:
			s = CampfireMath.soak_step(s, rain, 95.0 / 57.0)
		check(absf(s - one) < 1e-4, "rain %s: %s vs %s" % [rain, s, one])

func test_soak_clock_step_ignores_day_wrap_and_caps_jumps() -> void:
	check_eq(CampfireMath.clock_step(100.0, 101.5), 1.5)
	check_eq(CampfireMath.clock_step(1190.0, 0.0), 0.0, "a new day is not a jump back")
	check_eq(CampfireMath.clock_step(0.0, 600.0), 120.0)

func test_relight_only_when_the_rain_eases() -> void:
	check(CampfireMath.relight_ok(0.0))
	check(CampfireMath.relight_ok(0.45))
	check(not CampfireMath.relight_ok(0.5))
	check(not CampfireMath.relight_ok(1.0))
	check(not CampfireMath.is_out(CampfireMath.RELIGHT_SOAK), "a relit fire burns on damp logs")

func test_doused_flag_saves_and_loads() -> void:
	var b := BuildModel.new(DataDB.load_json("build"))
	b.placed[Vector2i(3, 4)] = "campfire"
	b.placed[Vector2i(5, 4)] = "campfire"
	b.placed[Vector2i(1, 1)] = "door"
	b.bolts[Vector2i(1, 1)] = true
	b.doused[Vector2i(3, 4)] = true
	var d := b.to_dict()
	check_eq(String(d["3,4"]), "campfire|out")
	check_eq(String(d["5,4"]), "campfire")
	var b2 := BuildModel.new(DataDB.load_json("build"))
	b2.from_dict(d)
	check(b2.doused.has(Vector2i(3, 4)))
	check(not b2.doused.has(Vector2i(5, 4)))
	check(b2.bolts.has(Vector2i(1, 1)))
	check_eq(b2.to_dict(), d, "to_dict -> from_dict -> to_dict is identical")

func test_old_saves_load_lit_and_removal_clears_out() -> void:
	var b := BuildModel.new(DataDB.load_json("build"))
	b.from_dict({"3,4": "campfire", "1,1": "door|bolt"})
	check(b.doused.is_empty(), "old saves have no out flag: every fire burns")
	check_eq(String(b.placed[Vector2i(3, 4)]), "campfire")
	check(b.bolts.has(Vector2i(1, 1)))
	b.doused[Vector2i(3, 4)] = true
	b.from_dict({"1,1": "door|out"})
	check(b.doused.is_empty(), "only a fire can be out")
	b.from_dict({"3,4": "campfire|out"})
	check(b.remove_piece(Vector2i(3, 4), Inventory.new(10)))
	check(b.doused.is_empty(), "removing the fire forgets it was out")

func test_sit_drops_and_settles_with_a_bounce() -> void:
	var h := 0.0
	var v := 0.0
	var peak := 0.0
	for i in 60:   # one second of frames
		var r: Array = CampfireMath.sit_step(h, v, 1.0, 1.0 / 60.0)
		h = r[0]
		v = r[1]
		peak = maxf(peak, h)
	check(peak > 1.02 and peak < 1.35, "a small settle bump past the ground: %f" % peak)
	check(CampfireMath.sit_settled(h, v, 1.0), "settled after a second: %f %f" % [h, v])

func test_sit_is_frame_rate_independent() -> void:
	var one: Array = CampfireMath.sit_step(0.0, 0.0, 1.0, 0.25)
	var h := 0.0
	var v := 0.0
	for i in 23:
		var r: Array = CampfireMath.sit_step(h, v, 1.0, 0.25 / 23.0)
		h = r[0]
		v = r[1]
	check(absf(h - float(one[0])) < 0.05, "%f vs %f" % [h, one[0]])

func test_sit_offset_and_facing() -> void:
	check_eq(CampfireMath.sit_offset(1.0), 0.0)
	check_eq(CampfireMath.sit_offset(0.0), -CampfireMath.SIT_DROP)
	check(CampfireMath.sit_offset(1.1) > 0.0, "overshoot dips below the seat")
	check_eq(CampfireMath.facing_to(Vector2.ZERO, Vector2(30, 5)), 3)
	check_eq(CampfireMath.facing_to(Vector2.ZERO, Vector2(-30, 5)), 1)
	check_eq(CampfireMath.facing_to(Vector2.ZERO, Vector2(3, -20)), 2)
	check_eq(CampfireMath.facing_to(Vector2.ZERO, Vector2(3, 20)), 0)

func test_idle_pose_breathes_only_when_seated() -> void:
	var stand := CampfireMath.idle_pose(0.9, 0.0, 3)
	check(is_equal_approx(float(stand["scale_y"]), 1.0) and is_equal_approx(float(stand["skew"]), 0.0), "standing: still")
	var lo := 10.0
	var hi := 0.0
	for i in 72:
		var sy := float(CampfireMath.idle_pose(i * 0.05, 1.0, 0)["scale_y"])
		lo = minf(lo, sy)
		hi = maxf(hi, sy)
	check(hi > 1.02 and lo < 0.98 and hi < 1.04, "about a pixel of chest rise over one breath (%.3f..%.3f)" % [lo, hi])
	var a := float(CampfireMath.idle_pose(1.3, 1.0, 0)["scale_y"])
	var b := float(CampfireMath.idle_pose(1.3 + CampfireMath.BREATH_PERIOD, 1.0, 0)["scale_y"])
	check(is_equal_approx(a, b), "periodic")

func test_idle_pose_leans_toward_the_fire() -> void:
	check(float(CampfireMath.idle_pose(0.5, 1.0, 3)["skew"]) > 0.03, "fire to the right: lean right")
	check(float(CampfireMath.idle_pose(0.5, 1.0, 1)["skew"]) < -0.03, "fire to the left: lean left")
	check(float(CampfireMath.idle_pose(0.5, 1.0, 0)["skew"]) == 0.0, "facing the camera: upright")
	check(absf(float(CampfireMath.idle_pose(0.5, 1.0, 3)["skew"])) <= CampfireMath.WARM_LEAN + 0.001, "bounded")
