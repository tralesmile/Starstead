extends BaseTest

func test_bump_impact_head_on_only() -> void:
	var sprint := Vector2(PlayerMath.SPEED * 1.8, 0)
	check_eq(PlayerMath.bump_impact(sprint, Vector2.ZERO), sprint.length())
	check_eq(PlayerMath.bump_impact(sprint, Vector2(sprint.x * 0.8, 20)), 0.0)   # glancing slide
	check_eq(PlayerMath.bump_impact(Vector2(PlayerMath.SPEED, 0), Vector2.ZERO), 0.0)   # walking never stumbles

func test_stumble_scales_and_eases() -> void:
	check_eq(PlayerMath.stumble(0.0)["stagger"], 0.0)
	var a := PlayerMath.stumble(80.0)
	var b := PlayerMath.stumble(160.0)
	check(float(b["stagger"]) > float(a["stagger"]))
	check(float(b["shake"]) > float(a["shake"]))
	check(int(b["dust"]) >= int(a["dust"]))
	check_eq(PlayerMath.stagger_mult(0.0, 0.4), 1.0)
	check_eq(PlayerMath.stagger_mult(0.4, 0.4), 0.55)
	var mid := PlayerMath.stagger_mult(0.2, 0.4)
	check(mid > 0.55 and mid < 1.0)

func test_ice_shelf_grip_and_speed() -> void:
	check(PlayerMath.on_ice(3, -0.1))
	check(not PlayerMath.on_ice(3, 0.5))          # land
	check(not PlayerMath.on_ice(3, -1.0))         # beyond the guaranteed shelf
	check(not PlayerMath.on_ice(1, -0.1))         # summer water is just water
	check(PlayerMath.ice_grip(3, -0.1) < PlayerMath.snow_grip(3, true))   # slipperier than an icy path
	check_eq(PlayerMath.ice_grip(0, -0.1), 1.0)
	check(PlayerMath.ice_speed(3, -0.1) > PlayerMath.terrain_factor(-0.1, false))   # firmer than wading

func test_ice_scratch_fades_and_scales() -> void:
	check(PrintMath.ice_alpha(0.0) > 0.7)
	check_eq(PrintMath.ice_alpha(PrintMath.ICE_LIFE), 0.0)
	check(PrintMath.ice_alpha(6.0) < PrintMath.ice_alpha(1.0))
	check(PrintMath.scratch_len(200.0) > PrintMath.scratch_len(40.0))
	check(PrintMath.scratch_len(1000.0) <= 11.0)

func test_tired_grip_eases_in() -> void:
	check_eq(PlayerMath.tired_grip(80.0), 1.0)
	check_eq(PlayerMath.tired_grip(25.0), 1.0)
	check_eq(PlayerMath.tired_grip(0.0), 0.75)
	var m := PlayerMath.tired_grip(12.5)
	check(m > 0.75 and m < 1.0)

func test_gust_shove_downwind_only_in_storm() -> void:
	check_eq(PlayerMath.gust_shove(0.5, 0.0, 1.0), Vector2.ZERO)
	check_eq(PlayerMath.gust_shove(1.0, 0.0, 0.0), Vector2.ZERO)
	var s := PlayerMath.gust_shove(1.0, 0.0, 1.0)
	check(absf(s.x - 26.0) < 0.01 and absf(s.y) < 0.01)
	check(PlayerMath.gust_shove(1.0, 0.0, 1.0, 1.0).length() < s.length())
	check(PlayerMath.gust_shove(0.8, 0.0, 1.0).length() < s.length())

func test_gust_shove_braced_when_crouching() -> void:
	var s := PlayerMath.gust_shove(1.0, 0.0, 1.0)
	var b := PlayerMath.gust_shove(1.0, 0.0, 1.0, 0.0, true)
	check(absf(b.x - s.x * 0.5) < 0.01)

func test_turn_grip_bites_less_on_hard_turns_at_speed() -> void:
	var run := Vector2(PlayerMath.SPEED * 1.4, 0.0)
	check_eq(PlayerMath.turn_grip(run, Vector2.RIGHT), 1.0)
	check_eq(PlayerMath.turn_grip(Vector2.ZERO, Vector2.LEFT), 1.0)
	check_eq(PlayerMath.turn_grip(Vector2(20.0, 0.0), Vector2.LEFT), 1.0)
	check(absf(PlayerMath.turn_grip(run, Vector2.LEFT) - 0.7) < 0.01)
	var g := PlayerMath.turn_grip(run, Vector2.DOWN)
	check(g < 1.0 and g > 0.7)

func test_sneak_grip_is_surer_footed() -> void:
	check_eq(PlayerMath.sneak_grip(false), 1.0)
	check(PlayerMath.sneak_grip(true) > 1.0)

func test_pushoff_grip_is_crisp_from_rest() -> void:
	var up := Vector2.RIGHT
	check(PlayerMath.pushoff_grip(Vector2.ZERO, up) > 1.2)
	check_eq(PlayerMath.pushoff_grip(Vector2.RIGHT * PlayerMath.SPEED, up), 1.0)
	check_eq(PlayerMath.pushoff_grip(Vector2.ZERO, Vector2.ZERO), 1.0)

func test_boots_grip_bites_only_with_boots() -> void:
	check_eq(PlayerMath.boots_grip(0), 1.0)
	check(PlayerMath.boots_grip(1) > 1.0)

func test_heat_slows_only_summer_afternoon() -> void:
	check_eq(PlayerMath.heat_mult(1, 8.0, 0.0), 1.0)
	check_eq(PlayerMath.heat_mult(0, 14.0, 0.0), 1.0)
	check(PlayerMath.heat_mult(1, 14.0, 0.0) < 1.0)
	check(PlayerMath.heat_mult(1, 14.0, 0.0) >= 0.96)
	check(PlayerMath.heat_mult(1, 12.0, 0.0) > PlayerMath.heat_mult(1, 14.0, 0.0))
	check_eq(PlayerMath.heat_mult(1, 14.0, 1.0), 1.0)

func test_cold_stiffens_only_winter_small_hours() -> void:
	check_eq(PlayerMath.cold_mult(0, 3.0, 0.0), 1.0)
	check_eq(PlayerMath.cold_mult(3, 12.0, 0.0), 1.0)
	check(PlayerMath.cold_mult(3, 3.0, 0.0) < 1.0)
	check(PlayerMath.cold_mult(3, 3.0, 0.0) >= 0.96)
	check(PlayerMath.cold_mult(3, 1.0, 0.0) > PlayerMath.cold_mult(3, 3.0, 0.0))
	check(PlayerMath.cold_mult(3, 23.0, 0.0) < 1.0)
	check(PlayerMath.cold_mult(3, 3.0, 1.0) < PlayerMath.cold_mult(3, 3.0, 0.0))

func test_crisp_air_quickens_only_dry_autumn_mornings() -> void:
	check_eq(PlayerMath.crisp_mult(1, 9.0, 0.0), 1.0)
	check_eq(PlayerMath.crisp_mult(2, 14.0, 0.0), 1.0)
	check(PlayerMath.crisp_mult(2, 9.0, 0.0) > 1.0)
	check(PlayerMath.crisp_mult(2, 9.0, 0.0) <= 1.02)
	check(PlayerMath.crisp_mult(2, 8.0, 0.0) < PlayerMath.crisp_mult(2, 9.0, 0.0))
	check_eq(PlayerMath.crisp_mult(2, 9.0, 1.0), 1.0)

func test_chill_slows_only_dry_winter_evenings() -> void:
	check_eq(PlayerMath.chill_mult(2, 20.0, 0.0), 1.0)
	check_eq(PlayerMath.chill_mult(3, 12.0, 0.0), 1.0)
	check_eq(PlayerMath.chill_mult(3, 20.0, 1.0), 1.0)
	check(PlayerMath.chill_mult(3, 20.0, 0.0) < 1.0)
	check(PlayerMath.chill_mult(3, 20.0, 0.0) >= 0.98)
	check(PlayerMath.chill_mult(3, 19.0, 0.0) > PlayerMath.chill_mult(3, 20.0, 0.0))

func test_balmy_lifts_only_dry_summer_dusk() -> void:
	check_eq(PlayerMath.balmy_mult(2, 20.5, 0.0), 1.0)
	check_eq(PlayerMath.balmy_mult(1, 12.0, 0.0), 1.0)
	check_eq(PlayerMath.balmy_mult(1, 20.5, 1.0), 1.0)
	check(PlayerMath.balmy_mult(1, 20.5, 0.0) > 1.0)
	check(PlayerMath.balmy_mult(1, 20.5, 0.0) <= 1.015)
	check(PlayerMath.balmy_mult(1, 19.5, 0.0) < PlayerMath.balmy_mult(1, 20.5, 0.0))

func test_fresh_lifts_only_dry_spring_afternoons() -> void:
	check_eq(PlayerMath.fresh_mult(1, 17.5, 0.0), 1.0)
	check_eq(PlayerMath.fresh_mult(0, 12.0, 0.0), 1.0)
	check_eq(PlayerMath.fresh_mult(0, 17.5, 1.0), 1.0)
	check(PlayerMath.fresh_mult(0, 17.5, 0.0) > 1.0)
	check(PlayerMath.fresh_mult(0, 17.5, 0.0) <= 1.012)
	check(PlayerMath.fresh_mult(0, 16.5, 0.0) < PlayerMath.fresh_mult(0, 17.5, 0.0))

func test_thaw_lifts_only_dry_winter_middays() -> void:
	check_eq(PlayerMath.thaw_mult(0, 13.0, 0.0), 1.0)
	check_eq(PlayerMath.thaw_mult(3, 20.0, 0.0), 1.0)
	check_eq(PlayerMath.thaw_mult(3, 13.0, 1.0), 1.0)
	check(PlayerMath.thaw_mult(3, 13.0, 0.0) > 1.0)
	check(PlayerMath.thaw_mult(3, 13.0, 0.0) <= 1.01)
	check(PlayerMath.thaw_mult(3, 11.5, 0.0) < PlayerMath.thaw_mult(3, 13.0, 0.0))

func test_dew_grip_only_dry_spring_summer_dawn_off_paths() -> void:
	check_eq(PlayerMath.dew_grip(2, 6.5, 0.0, false), 1.0)
	check_eq(PlayerMath.dew_grip(0, 12.0, 0.0, false), 1.0)
	check_eq(PlayerMath.dew_grip(0, 6.5, 0.0, true), 1.0)
	check_eq(PlayerMath.dew_grip(1, 6.5, 1.0, false), 1.0)
	check(PlayerMath.dew_grip(0, 6.5, 0.0, false) < 1.0)
	check(PlayerMath.dew_grip(0, 6.5, 0.0, false) >= 0.94)
	check(PlayerMath.dew_grip(1, 5.5, 0.0, false) > PlayerMath.dew_grip(1, 6.5, 0.0, false))

func test_leaf_grip_only_wet_autumn() -> void:
	check_eq(PlayerMath.leaf_grip(0, 1.0, true), 1.0)
	check_eq(PlayerMath.leaf_grip(2, 0.0, true), 1.0)
	check(PlayerMath.leaf_grip(2, 1.0, true) < PlayerMath.leaf_grip(2, 1.0, false))
	check(PlayerMath.leaf_grip(2, 1.0, false) < 1.0)
	check(PlayerMath.leaf_grip(2, 1.0, true) >= 0.8)

func test_spring_wet_only_wet_spring_off_paths() -> void:
	check_eq(PlayerMath.spring_wet_speed(1, 1.0, false), 1.0)
	check_eq(PlayerMath.spring_wet_speed(0, 0.0, false), 1.0)
	check_eq(PlayerMath.spring_wet_speed(0, 1.0, true), 1.0)
	check(PlayerMath.spring_wet_speed(0, 1.0, false) < 1.0)
	check(PlayerMath.spring_wet_speed(0, 1.0, false) >= 0.94)

func test_frost_grip_only_dry_winter_mornings() -> void:
	check_eq(PlayerMath.frost_grip(0, 7.0, 0.0, false), 1.0)
	check_eq(PlayerMath.frost_grip(3, 14.0, 0.0, false), 1.0)
	check_eq(PlayerMath.frost_grip(3, 7.0, 1.0, false), 1.0)
	check(PlayerMath.frost_grip(3, 7.0, 0.0, false) < 1.0)
	check(PlayerMath.frost_grip(3, 7.0, 0.0, false) >= 0.92)
	check(PlayerMath.frost_grip(3, 7.0, 0.0, true) > PlayerMath.frost_grip(3, 7.0, 0.0, false))
	check(PlayerMath.frost_grip(3, 9.0, 0.0, false) > PlayerMath.frost_grip(3, 7.0, 0.0, false))
