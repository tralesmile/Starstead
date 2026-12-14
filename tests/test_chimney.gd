extends BaseTest

func _run(seconds: float, frames: int, heat: float = 0.5, day: int = 1) -> ChimneyMath:
	var m := ChimneyMath.new()
	for i in frames:
		m.advance(seconds / frames, day, 0.0, heat)
	return m

func test_plume_is_frame_rate_independent() -> void:
	var slow := _run(6.0, 120)    # 20 fps
	var fast := _run(6.0, 864)    # 144 fps
	check_eq(slow.puffs.size(), fast.puffs.size())
	for i in slow.puffs.size():
		check((slow.puffs[i][0] as Vector2).distance_to(fast.puffs[i][0]) < 0.01, "%s vs %s" % [slow.puffs[i][0], fast.puffs[i][0]])

func test_drag_step_is_exact_in_still_shear() -> void:
	var high := Vector2(0, -200)   # above the shear layer, age long past cooling: the air is the same all the way
	var one := ChimneyMath.puff_step(high, Vector2(30, -40), 100.0, 0.5, 12.0)
	var p := high
	var v := Vector2(30, -40)
	for i in 10:
		var r := ChimneyMath.puff_step(p, v, 100.0 + i * 0.05, 0.05, 12.0)
		p = r[0]
		v = r[1]
	check(p.distance_to(one[0]) < 0.001, "%s vs %s" % [p, one[0]])

func test_puffs_climb_and_bend_with_the_days_wind() -> void:
	for day in [1, 2, 3, 4, 5, 6]:
		var m := _run(6.0, 360, 0.5, day)
		var old: Vector2 = m.puffs[0][0]
		var c := cos(PlayerMath.wind_angle(day))
		check(old.y < -25.0, "rises: %s" % old)
		if absf(c) > 0.5:
			check(signf(old.x) == signf(c), "day %d leans downwind: %s" % [day, old])

func test_storm_bends_harder() -> void:
	var calm := 0.0
	var storm := 0.0
	for i in 100:
		calm += absf(ChimneyMath.wind_x(1, 0.0, i * 0.2))
		storm += absf(ChimneyMath.wind_x(1, 1.0, i * 0.2))
	check(storm > calm * 2.0)
	check(ChimneyMath.shear(0.0) < ChimneyMath.shear(100.0))

func test_gusts_stay_in_range_and_vary() -> void:
	var lo := 1.0
	var hi := -1.0
	for i in 400:
		var g := ChimneyMath.gust(i * 0.1)
		lo = minf(lo, g)
		hi = maxf(hi, g)
	check(lo >= -1.0 and hi <= 1.0)
	check(hi - lo > 1.2)

func test_cold_times_smoke_more() -> void:
	var summer_noon := ChimneyMath.demand(1, 13.0, 0.0)
	check(summer_noon < 0.15, str(summer_noon))
	check(ChimneyMath.demand(0, 7.0, 0.0) > ChimneyMath.demand(0, 13.0, 0.0))
	check(ChimneyMath.demand(0, 20.0, 0.0) > ChimneyMath.demand(0, 13.0, 0.0))
	check(ChimneyMath.demand(3, 13.0, 0.0) > ChimneyMath.demand(2, 13.0, 0.0))
	check(ChimneyMath.demand(3, 7.0, 0.0) > 0.95)
	check(absf(ChimneyMath.demand(0, 23.99, 0.0) - ChimneyMath.demand(0, 0.0, 0.0)) < 0.02, "no jump at midnight")

func test_puffs_swell_and_thin() -> void:
	check(ChimneyMath.radius(1.0, 0.5) > ChimneyMath.radius(0.1, 0.5) + 2.0)
	check(ChimneyMath.radius(1.0, 1.0) <= 7.0)
	check_eq(ChimneyMath.alpha(0.0, 0.5), 0.0)
	check(ChimneyMath.alpha(0.2, 0.5) > ChimneyMath.alpha(0.8, 0.5))
	check(ChimneyMath.alpha(1.0, 0.5) < 0.001)
	check(ChimneyMath.alpha(0.2, 1.0) <= 0.62, "a light plume")

func test_puff_count_is_bounded() -> void:
	var m := _run(60.0, 600, 1.0)
	check(m.puffs.size() > 8 and m.puffs.size() <= ChimneyMath.MAX_PUFFS, str(m.puffs.size()))
