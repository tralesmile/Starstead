extends BaseTest

func test_out_only_on_festival_days_in_the_daytime() -> void:
	check(FestKids.out_at(13, 360.0, false), "festival noon: out")
	check(not FestKids.out_at(12, 360.0, false), "the day before: not out")
	check(not FestKids.out_at(14, 360.0, false), "the day after: not out")
	check(not FestKids.out_at(13, 200.0, false), "before the plaza opens")
	check(not FestKids.out_at(13, FestKids.HOME, false), "home for supper")
	check(not FestKids.out_at(13, 900.0, false), "not at night (fireworks)")
	check(not FestKids.out_at(13, 360.0, true), "not while the festival game is on")
	check(FestKids.out_at(97, 300.0, false), "winter festival too")
	check(FestKids.ARRIVE >= float(FestivalModel.cfg()["open_minutes"]), "not before the plaza opens")
	check(FestKids.HOME <= float(FestivalModel.cfg()["fireworks_minutes"]), "gone before the fireworks")

func test_no_teleports_and_never_on_top_of_each_other() -> void:
	var dt := 1.0 / 60.0
	var prev := [FestKids.pos(0, 0.0), FestKids.pos(1, 0.0)]
	var closest := 999.0
	var biggest := 0.0
	for i in range(1, 60 * 60):
		var t := i * dt
		for k in 2:
			var p := FestKids.pos(k, t)
			biggest = maxf(biggest, p.distance_to(prev[k]))
			prev[k] = p
		closest = minf(closest, FestKids.pos(0, t).distance_to(FestKids.pos(1, t)))
	check(biggest < 1.5, "a frame's step stays a run, not a jump (%.2f px)" % biggest)
	check(closest > 12.0, "the two keep a step apart (%.1f px)" % closest)

func test_the_loop_clears_the_centrepiece_and_the_grown_ups() -> void:
	var solid := Rect2(Vector2(5736, 234) + Vector2(-15, -15), Vector2(30, 14)).grow(1.0)   # FestivalGround._prop solid
	var table := Vector2(5840, 190)
	var crowd := [Vector2(-44, -6), Vector2(46, -10), Vector2(-50, 74), Vector2(40, 66), Vector2(112, 8), Vector2(-132, -2), Vector2(16, -28), Vector2(-16, 72)]   # FestivalGround.CROWD
	var plaza := Rect2(5656, 154, 384, 112)   # FestivalGameView.PLAZA
	for i in 600:
		var t := i * 0.05
		for k in 2:
			var p := FestKids.pos(k, t)
			check(not solid.has_point(p), "kid %d clear of the centrepiece at t=%.2f" % [k, t])
			check(plaza.has_point(p), "kid %d inside the plaza" % k)
			for pole in [Vector2(5694, 184), Vector2(5694, 266)]:   # FestivalGround.POLES: the lantern hangs 9 px east
				check(absf(p.x - pole.x) > 20.0, "kid %d out from under the pole lantern" % k)
			for c in crowd:
				check(p.distance_to(table + c) > 18.0, "kid %d clear of the neighbour at %s" % [k, table + c])

func test_rest_faces_each_other_and_stands_still() -> void:
	var t := FestKids.RUN + 1.0
	check(not FestKids.running(t), "breather")
	check_eq(FestKids.column(0, t), 0, "idle frame")
	check_eq(FestKids.bob(1, t), 0.0, "feet on the ground")
	check(FestKids.pos(0, t).is_equal_approx(FestKids.pos(0, t + 1.0)), "stands still")
	var d := FestKids.pos(1, t) - FestKids.pos(0, t)
	var f := FestKids.facing(0, t)
	var want := (3 if d.x > 0.0 else 1) if absf(d.x) > absf(d.y) else (0 if d.y > 0.0 else 2)
	check_eq(f, want, "Pip looks at Wren")
	check(FestKids.column(0, 1.0) >= 1, "running uses the walk frames")

func test_breathers_are_in_front_of_the_centrepiece() -> void:
	for n in 4:
		var t := n * (FestKids.RUN + FestKids.REST) + FestKids.RUN + 0.5
		for k in 2:
			check(FestKids.pos(k, t).y > 234.0 + 8.0, "kid %d rests south of (in front of) the centrepiece, not hidden behind it" % k)
