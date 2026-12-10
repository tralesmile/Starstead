extends BaseTest

func test_hole_only_on_winter_shelf() -> void:
	check(IceMath.hole(3, -0.5))
	check(not IceMath.hole(1, -0.5))
	check(not IceMath.hole(3, -0.9))
	check(not IceMath.hole(3, 0.5))

func test_crack_level_ramps_to_the_edge() -> void:
	check_eq(IceMath.crack_level(3, -0.5, -0.5), 0.0)
	var mid := IceMath.crack_level(3, -0.5, -0.62)
	check(mid > 0.1 and mid < 0.9)
	check_eq(IceMath.crack_level(3, -0.5, -0.8), 1.0)
	check_eq(IceMath.crack_level(1, -0.5, -0.8), 0.0)   # no ice in summer
	check_eq(IceMath.crack_level(3, -0.9, -0.9), 0.0)   # not on the shelf

func test_creaks_quicken_and_pitch_up() -> void:
	check(IceMath.creak_gap(0.0) == INF)
	check(IceMath.creak_gap(0.3) > IceMath.creak_gap(0.9))
	check(IceMath.creak_gap(1.0) < 0.6)
	check(IceMath.creak_pitch(1.0) > IceMath.creak_pitch(0.0))
	check_eq(IceMath.crack_segments(0.0), 0)
	check_eq(IceMath.crack_segments(1.0), 6)

func test_scrape_needs_speed_and_turn() -> void:
	check_eq(IceMath.scrape_gain(40.0, 1.0), 0.0)
	check(IceMath.scrape_gain(180.0, -1.0) > IceMath.scrape_gain(180.0, 1.0))
	check(IceMath.scrape_gain(180.0, -1.0) <= 1.0)

func test_ice_hole_slows_bites() -> void:
	var t: Dictionary = DataDB.load_json("fish")
	var f := Fishing.new(7)
	var base := Fishing.new(7)
	check(base.cast(-0.5, t, 3, {}, {"hour": 12.0}))
	check(f.cast(-0.5, t, 3, {}, {"hour": 12.0, "ice": true}))
	check(absf(f.timer - base.timer * IceMath.BITE_MULT) < 0.001)
	check(f.bar_size > base.bar_size)

func test_ice_fish_only_through_a_hole() -> void:
	var t: Dictionary = DataDB.load_json("fish")
	var open_water := {}
	var hole := {}
	for i in 40:
		open_water[Fishing.pick_fish(t, "shallow", 3, i / 40.0, false, false)] = true
		hole[Fishing.pick_fish(t, "shallow", 3, i / 40.0, false, true)] = true
	check(not open_water.has("frost_char") and not open_water.has("burbot"), "no ice fish without a hole")
	check(hole.has("frost_char") and hole.has("burbot"), "both ice fish bite through a hole")
	check(hole.has("minnow"), "minnows still bite")
	for i in 20:   # not in summer even with ice flagged
		var f := Fishing.pick_fish(t, "shallow", 1, i / 20.0, false, true)
		check(f != "frost_char" and f != "burbot")
	check(DataDB.load_json("items").has("frost_char") and DataDB.load_json("items").has("burbot"), "sellable items exist")

func test_stress_breaks_only_at_the_edge() -> void:
	var s := 0.0
	for i in 100:   # 10 s on the middle of the shelf: never breaks
		s = IceMath.stress_step(s, 0.5, 0.1)
	check_eq(s, 0.0)
	var t := 0.0
	while not IceMath.breaks(s) and t < 5.0:
		s = IceMath.stress_step(s, 1.0, 0.05)
		t += 0.05
	check(t > 0.9 and t < 1.3, "about STRESS_TIME at the very edge (%f)" % t)
	s = 0.6
	s = IceMath.stress_step(s, 0.3, 0.5)   # stepping back heals
	check(s < 0.6)
	# frame-rate independent: same time to break at 30 vs 120 fps
	var a := 0.0
	var ta := 0.0
	while not IceMath.breaks(a):
		a = IceMath.stress_step(a, 0.9, 1.0 / 30.0)
		ta += 1.0 / 30.0
	var b := 0.0
	var tb := 0.0
	while not IceMath.breaks(b):
		b = IceMath.stress_step(b, 0.9, 1.0 / 120.0)
		tb += 1.0 / 120.0
	check(absf(ta - tb) < 0.05)

func test_plunge_drops_bobs_and_settles() -> void:
	check_eq(IceMath.plunge_sink(0.0), 0.0)
	var peak := 0.0
	for i in 60:
		peak = maxf(peak, IceMath.plunge_sink(i * 0.02))
	check(peak > IceMath.SINK * 0.95 and peak < IceMath.SINK * 1.1, "first overshoot near SINK (%f)" % peak)
	var end := IceMath.plunge_sink(IceMath.PLUNGE_T)
	check(absf(end - IceMath.SINK / 1.1) < 0.5, "floats at the settle depth")
	check(absf(IceMath.climb_height(0.0) + end) < 0.01, "climb starts from the sunk depth")
	check_eq(IceMath.climb_height(1.0), 0.0)
	check(IceMath.climb_height(0.6) > 0.0, "hops up over the lip")

func test_chill_slows_then_dries() -> void:
	check(absf(IceMath.chill_mult(IceMath.CHILL_T) - IceMath.CHILL_SLOW) < 0.001)
	check_eq(IceMath.chill_mult(0.0), 1.0)
	check(IceMath.chill_mult(IceMath.CHILL_T * 0.5) > IceMath.CHILL_SLOW)
	check_eq(IceMath.shiver(0.0, 1.234), 0.0)
	check(absf(IceMath.shiver(IceMath.CHILL_T, 0.04)) <= 1.0)

func test_bank_cell_is_nearest_dry_land() -> void:
	var sdf := func(c: Vector2i) -> float: return 1.0 if c.x >= 3 else -0.5
	check_eq(IceMath.bank_cell(Vector2i(1, 0), sdf), Vector2i(3, 0))
	var wet := func(_c: Vector2i) -> float: return -1.0
	check_eq(IceMath.bank_cell(Vector2i(5, 5), wet), Vector2i(5, 5))

func test_drying_faster_by_heat() -> void:
	check_eq(IceMath.dry_step(10.0, 1.0, 0), 9.0)
	check_eq(IceMath.dry_step(10.0, 1.0, 1), 7.5)
	check_eq(IceMath.dry_step(10.0, 1.0, 2), 4.0)
	check_eq(IceMath.dry_step(1.0, 1.0, 2), 0.0)   # never below dry
	check_eq(IceMath.dry_step(10.0, 1.0, 9), 4.0)  # clamped heat
	# frame-rate independent: 60 small steps == one big step
	var a := IceMath.CHILL_T
	for i in 60:
		a = IceMath.dry_step(a, 1.0 / 60.0, 2)
	check(absf(a - IceMath.dry_step(IceMath.CHILL_T, 1.0, 2)) < 0.001)
	# a full soak dries in under 8 s at the stove, 45 s outside
	var t := 0.0
	var c := IceMath.CHILL_T
	while c > 0.0 and t < 60.0:
		c = IceMath.dry_step(c, 0.1, 2)
		t += 0.1
	check(t < 8.0, "stove dries in %.1f s" % t)

func test_steam_thicker_by_heat_and_gone_when_dry() -> void:
	check_eq(IceMath.steam_rate(0.0, 2), 0.0)
	check(IceMath.steam_rate(20.0, 2) > IceMath.steam_rate(20.0, 1))
	check(IceMath.steam_rate(20.0, 1) > IceMath.steam_rate(20.0, 0))
	check(IceMath.steam_rate(45.0, 0) > IceMath.steam_rate(5.0, 0))

func test_steam_puff_rises_swells_and_fades() -> void:
	var a := IceMath.steam_puff(0.1, 1.5, 0.3)
	var b := IceMath.steam_puff(1.0, 1.5, 0.3)
	check(b["off"].y < a["off"].y, "rises")
	check(b["r"] > a["r"], "swells")
	check_eq(IceMath.steam_puff(1.5, 1.5, 0.3)["a"], 0.0)
	check_eq(IceMath.steam_puff(0.0, 1.5, 0.3)["a"], 0.0)

func test_open_hole_skips_drilling_slowdown() -> void:
	check_eq(IceMath.bite_mult(true, false), IceMath.BITE_MULT)
	check_eq(IceMath.bite_mult(true, true), 1.0)
	check_eq(IceMath.bite_mult(false, false), 1.0)
	var holes := {Vector2i(5, 5): 3}
	check(IceMath.near_open_hole(Vector2i(6, 4), holes))
	check(not IceMath.near_open_hole(Vector2i(7, 5), holes))
	check(not IceMath.near_open_hole(Vector2i(5, 5), {}))

func test_glacier_pike_only_under_ice_at_dawn() -> void:
	var t: Dictionary = DataDB.load_json("fish")
	check(t.has("glacier_pike") and DataDB.load_json("items").has("glacier_pike") and DataDB.load_json("item_icons").has("glacier_pike"))
	var ctx := {"hour": 6.0, "caught": [], "season": 3, "ice": true}
	check_eq(Fishing.legendary_for(t, "shallow", ctx, 0.01), "glacier_pike")
	check_eq(Fishing.legendary_for(t, "shallow", ctx.merged({"ice": false}, true), 0.01), "", "not in open water")
	check_eq(Fishing.legendary_for(t, "shallow", ctx.merged({"hour": 12.0}, true), 0.01), "", "dawn only")
	check_eq(Fishing.legendary_for(t, "shallow", ctx.merged({"season": 0}, true), 0.01), "", "winter only")
	check_eq(Fishing.legendary_for(t, "shallow", ctx.merged({"caught": ["glacier_pike"]}, true), 0.01), "", "once")
	for i in 40:
		check(Fishing.pick_fish(t, "shallow", 3, i / 40.0, false, true) != "glacier_pike", "never an everyday bite")

func test_pike_shows_only_at_winter_dawn() -> void:
	check(IceMath.pike_window(3, 6.0))
	check(not IceMath.pike_window(3, 12.0))
	check(not IceMath.pike_window(1, 6.0))
	check(not IceMath.pike_window(3, 9.0))

func test_pike_glide_eases_and_fades() -> void:
	var s := IceMath.pike_glide(0.0)
	check_eq(s["a"], 0.0)
	check_eq(s["along"], -1.0)
	var e := IceMath.pike_glide(IceMath.PIKE_LIFE)
	check_eq(e["a"], 0.0)
	check_eq(e["along"], 1.0)
	var m := IceMath.pike_glide(IceMath.PIKE_LIFE * 0.5)
	check_eq(m["a"], 1.0)
	check(absf(m["along"]) < 0.01)
	var prev := -2.0
	for i in 40:   # never doubles back
		var g: float = IceMath.pike_glide(IceMath.PIKE_LIFE * i / 39.0)["along"]
		check(g >= prev - 0.0001)
		prev = g

func test_props_hidden_over_open_holes() -> void:
	check(IceMath.hidden_by_hole(Vector2(10, 10), [Vector2(20, 14)]))
	check(not IceMath.hidden_by_hole(Vector2(100, 10), [Vector2(20, 14)]))
	check(not IceMath.hidden_by_hole(Vector2(10, 10), []))
