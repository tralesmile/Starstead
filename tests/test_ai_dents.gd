extends BaseTest

func test_hit_side_maps_to_local_normal_for_any_heading() -> void:
	# struck from the car's left (world) while it faces east: the left side (-y local) gets the mark
	for h in [0.0, PI * 0.5, PI, -PI * 0.5, 0.7, -2.3]:
		var fwd := Vector2.from_angle(h)
		var right := fwd.rotated(PI * 0.5)
		# striker ahead of the nose: away points backwards; the mark lands on the nose (+x)
		var nose := CarDents.mark_for(AiDents.local_normal(h, -fwd), 1)
		check(nose.x > 0.99, "nose hit at heading %.2f -> %s" % [h, nose])
		var tail := CarDents.mark_for(AiDents.local_normal(h, fwd), 1)
		check(tail.x < -0.99, "rear-ended at heading %.2f -> %s" % [h, tail])
		var rs := CarDents.mark_for(AiDents.local_normal(h, -right), 2)
		check(rs.y > 0.99, "hit from the right at heading %.2f -> %s" % [h, rs])
		var ls := CarDents.mark_for(AiDents.local_normal(h, right), 2)
		check(ls.y < -0.99, "hit from the left at heading %.2f -> %s" % [h, ls])
		check(AiDents.local_normal(h, -right * 7.0).is_normalized(), "unit normal")

func test_zero_direction_is_safe() -> void:
	check_eq(AiDents.local_normal(1.0, Vector2.ZERO), Vector2(-1, 0), "no direction: a nose knock")

func test_nudge_leaves_no_mark_a_crash_does() -> void:
	check(not AiDents.marks(46.0), "the slowest counted touch is a nudge")
	check(not AiDents.marks(100.0), "a 100 px/s bump stays clean")
	check(AiDents.marks(140.0), "a real crash marks")
	check_eq(CarDents.add([], Vector2(1, 0), AiDents.damage(60.0), 1).size(), 0, "nudge damage below MIN_HIT")
	check_eq(CarDents.add([], Vector2(1, 0), AiDents.damage(200.0), 1).size(), 1, "crash damage marks")
	check(AiDents.damage(400.0) > AiDents.damage(200.0), "harder hits hurt more")

func test_old_scrapes_are_deterministic_and_rare() -> void:
	var worn := 0
	for s in 1000:
		var a := AiDents.old_marks(s)
		check_eq(str(a), str(AiDents.old_marks(s)), "serial %d same marks every time" % s)
		check_eq(a.is_empty(), not AiDents.worn(s), "marks only on worn serials")
		if not a.is_empty():
			worn += 1
			check(a.size() <= 2, "one or two old marks (%d)" % a.size())
			for m in a:
				check(float(m["depth"]) <= AiDents.OLD_DEPTH, "old marks are light scrapes")
	check(worn >= 110 and worn <= 190, "about 15%% of cars are scuffed (%d of 1000)" % worn)
	check(AiDents.worn(AiDents.first_worn(40)), "first_worn finds one")
