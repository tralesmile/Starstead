extends BaseTest

func test_slow_or_wide_cars_are_ignored() -> void:
	check(CarDodge.threat(Vector2(60, 0), Vector2.ZERO, Vector2(50, 0)).is_empty(), "crawling car")
	check(CarDodge.threat(Vector2(60, 40), Vector2.ZERO, Vector2(200, 0)).is_empty(), "passes wide")
	check(CarDodge.threat(Vector2(-60, 0), Vector2.ZERO, Vector2(200, 0)).is_empty(), "driving away")
	check(CarDodge.threat(Vector2(149, 0), Vector2.ZERO, Vector2(100, 0)).is_empty(), "too long until it arrives")

func test_threat_points_off_the_line_to_their_own_side() -> void:
	var t := CarDodge.threat(Vector2(90, 6), Vector2.ZERO, Vector2(200, 0))
	check(not t.is_empty())
	check((t["side"] as Vector2).is_equal_approx(Vector2(0, 1)), "keeps to own side")
	check_eq(snappedf(float(t["gap"]), 0.01), 6.0)
	var head_on := CarDodge.threat(Vector2(0, 90), Vector2.ZERO, Vector2(0, 200))
	check(absf((head_on["side"] as Vector2).x) > 0.99, "dead centre still picks a side")

func test_every_landing_clears_the_bodywork() -> void:
	for gap in [0.0, 5.0, 12.0, 20.0, 27.0]:
		var who := Vector2(90, gap)
		var t := CarDodge.threat(who, Vector2.ZERO, Vector2(220, 0))
		var to := CarDodge.landing(who, t)
		check(absf(to.y) >= CarBody.HALF_WID + 4.0, "gap %s lands at %s" % [gap, to.y])

func test_walls_send_them_the_other_way_or_keep_them_put() -> void:
	var who := Vector2(90, 6)
	var t := CarDodge.threat(who, Vector2.ZERO, Vector2(220, 0))
	var wall_below := func(p: Vector2) -> bool: return p.y <= 6.0
	var to := CarDodge.landing(who, t, wall_below)
	check(to.y <= -(CarBody.HALF_WID + 4.0), "crosses over and still clears: %s" % to.y)
	var boxed := func(_p: Vector2) -> bool: return false
	check_eq(CarDodge.landing(who, t, boxed), who)

func test_hop_arc_leaves_and_lands_on_the_ground() -> void:
	check_eq(CarDodge.hop_height(0.0), 0.0)
	check_eq(CarDodge.hop_height(1.0), 0.0)
	check_eq(CarDodge.hop_height(0.5), CarDodge.HOP_HEIGHT)
	var a := Vector2(10, 10)
	var b := Vector2(10, 40)
	check_eq(CarDodge.hop_pos(a, b, 0.0), a)
	check_eq(CarDodge.hop_pos(a, b, 1.0), b)
	check(CarDodge.hop_pos(a, b, 0.5).y > 25.0, "fast off the mark")

func test_step_lands_once_then_finishes() -> void:
	var hop := CarDodge.start(Vector2.ZERO, Vector2(0, 30))
	var landed := 0
	var done := false
	for i in 200:
		var r := CarDodge.step(hop, 1.0 / 60.0)
		landed += 1 if r["landed"] else 0
		if r["done"]:
			done = true
			check_eq(r["pos"], Vector2(0, 30))
			break
	check_eq(landed, 1)
	check(done)

func test_clear_in_time_at_town_speed() -> void:
	## A car at 150 px/s spotted at the notice range arrives after the hop is over.
	var t := CarDodge.threat(Vector2(140, 0), Vector2.ZERO, Vector2(150, 0))
	check(not t.is_empty())
	check(float(t["eta"]) > CarDodge.HOP_SECS, "eta %s" % t["eta"])
