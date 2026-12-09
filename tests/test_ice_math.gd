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
