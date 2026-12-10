extends BaseTest

func test_knock_marks_the_side_that_hit() -> void:
	# a wall ahead pushes back along -x: the mark sits on the nose
	var front := CarDents.mark_for(Vector2(-1, 0), 3)
	check(front.x > 0.99, "front hit marks the nose %s" % front)
	var right := CarDents.mark_for(Vector2(0, -1), 5)
	check(right.y > 0.99, "a wall on the right marks the right side %s" % right)
	check(absf(right.x) <= 0.85, "spread along the panel stays on it")

func test_small_taps_leave_nothing_and_close_hits_merge() -> void:
	check_eq(CarDents.add([], Vector2(1, 0), 1.0, 1).size(), 0, "a tap leaves no mark")
	var a := CarDents.add([], Vector2(1, 0), 6.0, 1)
	check_eq(a.size(), 1, "a real hit marks")
	var b := CarDents.add(a, Vector2(1, 0.1), 6.0, 2)
	check_eq(b.size(), 1, "a hit beside it deepens the same dent")
	check(float(b[0]["depth"]) > float(a[0]["depth"]), "deeper")
	check_eq(a.size(), 1, "add does not change its input")

func test_marks_are_capped_keeping_the_worst() -> void:
	var l: Array = []
	for i in 20:
		l = CarDents.add(l, CarDents.mark_for(-Vector2.from_angle(float(i) * 0.9), i), 4.0 + float(i), i)
	check(l.size() <= CarDents.MAX_MARKS, "capped")
	var worst := 0.0
	for m in l:
		worst = maxf(worst, float(m["depth"]))
	check(worst >= 0.9, "the worst dent is kept")

func test_seeded_matches_health_and_is_deterministic() -> void:
	check_eq(CarDents.seeded(100.0, 4).size(), 0, "a new car is clean")
	var s := CarDents.seeded(30.0, 4)
	check(s.size() >= 4, "a battered car shows several marks (%d)" % s.size())
	check_eq(str(s), str(CarDents.seeded(30.0, 4)), "same seed, same marks")

func test_hidden_panels_and_glass() -> void:
	# heading east (0): the left side (-y) faces up the screen, behind the roof
	check(not CarDents.shows(Vector2(0, -1), 0.0), "far side hidden")
	check(CarDents.shows(Vector2(0, 1), 0.0), "near side shows")
	check_eq(CarDents.cracks(80.0), 0, "clean glass")
	check_eq(CarDents.cracks(30.0), 1, "cracked")
	check_eq(CarDents.cracks(10.0), 2, "shattered")
