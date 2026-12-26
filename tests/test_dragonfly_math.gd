extends BaseTest

func test_amount_window() -> void:
	check_eq(DragonflyMath.amount(1, 0.0, 480.0), 0.0, "none early")
	check_eq(DragonflyMath.amount(1, 0.5, 780.0), 0.0, "none in rain")
	check_eq(DragonflyMath.amount(0, 0.0, 780.0), 0.0, "none in spring")
	check_eq(DragonflyMath.amount(2, 0.0, 780.0), 0.0, "none in autumn")
	check_eq(DragonflyMath.amount(1, 0.0, 1200.0), 0.0, "none at night")
	check_eq(DragonflyMath.amount(1, 0.0, 840.0), 1.0, "full in the afternoon")
	check(DragonflyMath.amount(1, 0.0, 570.0) < DragonflyMath.amount(1, 0.0, 600.0), "fades in")

func test_density_follows_amount() -> void:
	var full := 0
	var part := 0
	for cx in 30:
		for cy in 30:
			if DragonflyMath.present(cx, cy, 1.0):
				full += 1
			if DragonflyMath.present(cx, cy, 0.5):
				part += 1
				check(DragonflyMath.present(cx, cy, 1.0), "a fly present at half stays at full")
	check(full > 200 and full < 420, "about a third of cells: %d" % full)
	check(part < full and part > 0, "fewer at half amount")
	check(not DragonflyMath.present(3, 4, 0.0), "none at zero")

func test_stays_near_anchor_and_cell() -> void:
	for cx in range(-3, 4):
		for cy in range(-3, 4):
			var a := DragonflyMath.anchor(cx, cy)
			check(a.x >= float(cx) * 64.0 and a.x <= float(cx + 1) * 64.0, "anchor x in cell")
			check(a.y >= float(cy) * 64.0 and a.y <= float(cy + 1) * 64.0, "anchor y in cell")
			for k in 120:
				var o := DragonflyMath.offset(cx, cy, float(k) * 0.1)
				check(o.length() <= DragonflyMath.HOVER + 2.0, "stays within hover radius")

func test_holds_then_darts() -> void:
	var held := 0
	var darts := 0
	var prev := DragonflyMath.offset(2, 5, 0.0)
	for k in range(1, 600):
		var tt := float(k) * 0.01
		var o := DragonflyMath.offset(2, 5, tt)
		var step := o.distance_to(prev)
		if DragonflyMath.darting(2, 5, tt):
			darts += 1
		elif step < 0.3:
			held += 1
		prev = o
	check(darts > 20, "darts happen")
	check(held > 300, "mostly hovers")

func test_frame_rate_independent() -> void:
	check_eq(DragonflyMath.offset(1, 1, 7.3), DragonflyMath.offset(1, 1, 7.3), "pure function of time")
	check(DragonflyMath.wing(1.0, 0, 0) >= 0.0 and DragonflyMath.wing(1.0, 0, 0) <= 1.0, "wing in range")
