extends BaseTest

const HOME := "city_house1"

func _pane() -> Array:   # a 12x12 window with a one pixel cross of mullions, top-left at (18, 64)
	var out: Array = []
	for y in 12:
		for x in 12:
			if x != 6 and y != 6:
				out.append(Vector2i(18 + x, 64 + y))
	return out

func test_figure_never_leaves_the_glass() -> void:
	var glass := _pane()
	for i in 41:
		var x := -0.8 + i * 0.065
		for dip in 2:
			for p in WindowLife.covered(glass, x, dip, false):
				check(p in glass, "pixel %s outside the glass at x %f" % [p, x])

func test_figure_reads_in_the_middle_and_is_gone_outside() -> void:
	var glass := _pane()
	var adult := WindowLife.covered(glass, 0.5, 0, false).size()
	var kid := WindowLife.covered(glass, 0.5, 0, true).size()
	check(adult > 40 and adult < glass.size(), "adult covers part of the pane: %d" % adult)
	check(kid > 15 and kid < adult, "a child is smaller: %d" % kid)
	check_eq(WindowLife.covered(glass, -WindowLife.OUTSIDE, 0, false).size(), 0)
	check_eq(WindowLife.covered(glass, 1.0 + WindowLife.OUTSIDE, 0, false).size(), 0)
	check_eq(WindowLife.covered(glass, WindowLife.HIDDEN, 0, false).size(), 0)

func test_walk_is_smooth_and_pauses() -> void:
	for cycle in 40:
		var p := WindowLife.plan(HOME, 0, 20.0, cycle, 2)
		if not p["show"]:
			check_eq(WindowLife.x_at(p, 3.0), WindowLife.HIDDEN)
			continue
		var total := float(p["delay"]) + float(p["walk_in"]) + float(p["stand"]) + float(p["walk_out"])
		check(total < WindowLife.period(HOME, 0), "a visit fits in the cycle")
		var last := WindowLife.HIDDEN
		var s := 0.0
		while s < total:
			var x := WindowLife.x_at(p, s)
			if x != WindowLife.HIDDEN and last != WindowLife.HIDDEN:
				check(absf(x - last) < 0.08, "no jumps: %f" % absf(x - last))
			last = x
			s += 0.1
		var mid := float(p["delay"]) + float(p["walk_in"]) + float(p["stand"]) * 0.5
		check_eq(WindowLife.x_at(p, mid), float(p["stop"]))
		check_eq(WindowLife.bob(p, mid), 0)
		check(int(p["window"]) < 2, "window index in range")

func test_differs_per_house_and_hour() -> void:
	var a: Array = []
	var b: Array = []
	var c: Array = []
	var shown := 0
	for cycle in 20:
		a.append(WindowLife.plan(HOME, 0, 20.0, cycle, 2))
		b.append(WindowLife.plan("city_house3", 0, 20.0, cycle, 2))
		c.append(WindowLife.plan(HOME, 0, 21.0, cycle, 2))
		shown += 1 if a[cycle]["show"] else 0
	check(a != b, "houses differ")
	check(a != c, "hours differ")
	check_eq(a[3], WindowLife.plan(HOME, 0, 20.7, 3, 2))
	check(shown > 5 and shown < 20, "sometimes there, not always: %d" % shown)
	check(not WindowLife.plan(HOME, 0, 20.0, 1, 0)["show"], "no lit window, nobody shows")

func test_only_after_dark() -> void:
	check_eq(WindowLife.strength(0.0), 0.0)
	check_eq(WindowLife.strength(1.0), 1.0)

func test_real_sprites_have_glass() -> void:
	var house: Image = (load("res://assets/sprites/house.png") as Texture2D).get_image()
	for wp in [Vector2i(20, 70), Vector2i(68, 70)]:
		var g := WindowLife.glass_at(house, wp)
		check(not g.is_empty(), "house window at %s" % wp)
		var r := WindowLife.bounds(g)
		check(r.size.x <= 16 and r.size.y <= 20, "one window only: %s" % r)
	for n in ["apartment_a", "apartment_b"]:
		var img: Image = (load("res://assets/sprites/%s.png" % n) as Texture2D).get_image()
		var first := WindowLife.glass_at(img, Vector2i(20, 40))
		check(not first.is_empty(), "%s first window" % n)
		check(WindowLife.bounds(first).size.y <= 22, "one storey only")
