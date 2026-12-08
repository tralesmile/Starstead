extends BaseTest

func test_due_once_a_morning_after_takings() -> void:
	check(FreighterVisit.due(300, -1, 5, 0.0), "06:00 after takings")
	check(FreighterVisit.due(300, 4, 5, 479.0), "13:59")
	check(not FreighterVisit.due(300, -1, 5, 480.0), "not from 14:00")
	check(not FreighterVisit.due(0, -1, 5, 60.0), "nothing earned, no ship")
	check(not FreighterVisit.due(300, 5, 5, 60.0), "once a day")

func test_near_the_pad() -> void:
	var base := ShipModel.base_px()
	check(FreighterVisit.near(base + Vector2(80, 0), base), "beside the rocket")
	check(not FreighterVisit.near(base + Vector2(600, 0), base), "far away")

func test_spot_clears_pad_player_and_blocked_ground() -> void:
	var pad := Rect2(Vector2(ShipModel.RECT.position) * 32.0, Vector2(ShipModel.RECT.size) * 32.0)
	var player := pad.get_center()
	var yes := func(_f: Vector2) -> bool: return true
	var spot := FreighterVisit.pick_spot(FreighterVisit.candidates(pad), player, [pad], yes)
	check(spot != Vector2.INF, "found room")
	check(not FreighterVisit.art_rect(spot).intersects(pad), "not on the pad")
	var beside := Vector2(pad.position.x - 50, pad.end.y - 28)
	var near_it := FreighterVisit.pick_spot(FreighterVisit.candidates(pad), beside, [pad], yes)
	check(not FreighterVisit.art_rect(near_it).has_point(beside), "never on the player")
	var east := func(f: Vector2) -> bool: return f.x > pad.end.x
	check(FreighterVisit.pick_spot(FreighterVisit.candidates(pad), beside, [pad], east).x > pad.end.x, "keeps to free ground")
	var no := func(_f: Vector2) -> bool: return false
	check(FreighterVisit.pick_spot(FreighterVisit.candidates(pad), player, [pad], no) == Vector2.INF, "no room, no landing")

func test_descent_brakes_to_a_touch_then_climbs() -> void:
	check_eq(FreighterVisit.height(0.0), FreighterVisit.START_H)
	var last := FreighterVisit.START_H
	var step := 999.0
	for i in 45:
		var h := FreighterVisit.height((i + 1) * 0.1)
		check(h <= last, "only comes down")
		check(last - h <= step + 0.001, "keeps slowing")
		step = last - h
		last = h
	check_eq(FreighterVisit.height(FreighterVisit.TOUCH + 0.1), 0.0)
	check(step < 1.0, "soft touch")
	check(FreighterVisit.height(FreighterVisit.LEAVE_AT + 2.0) > 100.0, "climbs away")
	check_eq(FreighterVisit.ship_alpha(FreighterVisit.GONE_AT), 0.0)
	check(FreighterVisit.height(FreighterVisit.GONE_AT - 0.05) > FreighterVisit.START_H, "gone from sight before it vanishes")

func test_legs_squat_then_rest() -> void:
	check(FreighterVisit.squat(FreighterVisit.TOUCH + 0.1) >= 3.0, "sinks on the legs")
	check_eq(FreighterVisit.squat(FreighterVisit.TOUCH + 3.0), 0.0)

func test_frames_follow_thrust() -> void:
	check_eq(FreighterVisit.frame(0.2), 2)
	check_eq(FreighterVisit.frame(FreighterVisit.TOUCH - 0.2), 1)
	check_eq(FreighterVisit.frame(FreighterVisit.TOUCH + 2.0), 0)
	check_eq(FreighterVisit.frame(FreighterVisit.LEAVE_AT + 2.0), 2)

func test_shadow_grows_on_the_way_down() -> void:
	var high := FreighterVisit.shadow(FreighterVisit.START_H)
	var low := FreighterVisit.shadow(0.0)
	check(low["scale"] > high["scale"] and low["alpha"] > high["alpha"], "bigger and darker")

func test_crates() -> void:
	check_eq(FreighterVisit.crate_count(100), 2)
	check_eq(FreighterVisit.crate_count(900), 3)
	check_eq(FreighterVisit.crate_count(99999), 4)
	check_eq(FreighterVisit.crates_out(FreighterVisit.TOUCH, 4), 0)
	check_eq(FreighterVisit.crates_out(FreighterVisit.LEAVE_AT, 4), 4)
	check_eq(FreighterVisit.crate_drop(0.0), FreighterVisit.DROP_FROM)
	check_eq(FreighterVisit.crate_drop(2.0), 0.0)
	check(FreighterVisit.crate_drop(FreighterVisit.DROP_FALL + 0.09) > 3.0, "one hop")
	check_eq(FreighterVisit.crate_alpha(FreighterVisit.LEAVE_AT + 10.0), 1.0)
	check(not FreighterVisit.over(FreighterVisit.LEAVE_AT + 10.0), "crates stay a while")
	check(FreighterVisit.over(FreighterVisit.LEAVE_AT + 60.0), "then are cleared away")

func test_visit_day_saves_and_old_saves_load() -> void:
	var f := FreightModel.new()
	f.visit_day = 12
	var g := FreightModel.new()
	g.from_dict(JSON.parse_string(JSON.stringify(f.to_dict())))
	check_eq(g.visit_day, 12)
	check_eq(JSON.stringify(g.to_dict()), JSON.stringify(f.to_dict()))
	g.from_dict({"account": 5})
	check_eq(g.visit_day, -1)
