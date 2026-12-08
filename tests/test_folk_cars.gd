extends BaseTest

func _car(c: Vector2i, heading: float = 0.0) -> Rect2:
	return FolkCars.footprint((Vector2(c) + Vector2(0.5, 0.5)) * 32.0, heading)

func test_footprint_follows_heading() -> void:
	var a := FolkCars.footprint(Vector2.ZERO, 0.0)
	check(is_equal_approx(a.size.x, 74.0) and is_equal_approx(a.size.y, 50.0), str(a))
	check(FolkCars.footprint(Vector2.ZERO, PI).size.is_equal_approx(a.size))
	var b := FolkCars.footprint(Vector2.ZERO, PI / 2.0)
	check(is_equal_approx(b.size.x, 50.0) and is_equal_approx(b.size.y, 74.0), str(b))

func test_goes_round_and_arrives_at_any_frame_rate() -> void:
	var rects := [FolkCars.footprint(Vector2.ZERO, 0.0)]
	var goal := Vector2(90, 2)
	var ends: Array = []
	for fps in [15, 30, 144]:
		var p := Vector2(-90, 2)
		var at_two := Vector2.ZERO
		for i in fps * 12:
			var n := FolkCars.step(p, goal, rects, 30.0 / fps)
			check(not FolkCars.inside(n, rects), "inside the car at %s" % str(n))
			check(n.distance_to(p) <= 30.0 / fps + 0.001, "jumped")
			p = n
			if i == fps * 2 - 1:
				at_two = p
		check(p.distance_to(goal) < 0.5, "arrived at %d fps: %s" % [fps, str(p)])
		ends.append(at_two)
	check((ends[0] as Vector2).distance_to(ends[2]) < 2.0, "frame rate changes the way: %s" % str(ends))

func test_dead_centre_approach_does_not_dither() -> void:
	var rects := [FolkCars.footprint(Vector2.ZERO, 0.0)]
	var p := Vector2(-60, 0)
	var side := 0.0
	for i in 600:
		p = FolkCars.step(p, Vector2(60, 0), rects, 0.5)
		if absf(p.y) > 1.0:
			if side == 0.0:
				side = signf(p.y)
			check(signf(p.y) == side, "changed sides")
	check(p.distance_to(Vector2(60, 0)) < 0.5)

func test_eases_out_when_parked_on() -> void:
	var rects := [FolkCars.footprint(Vector2.ZERO, 0.0)]
	var p := Vector2(5, 8)
	var steps := 0
	while FolkCars.inside(p, rects) and steps < 200:
		var n := FolkCars.step(p, p, rects, FolkCars.EJECT / 60.0)
		check(n.distance_to(p) <= FolkCars.EJECT / 60.0 + 0.001, "popped out")
		p = n
		steps += 1
	check(not FolkCars.inside(p, rects), "still under the car")
	check(steps > 10 and p.y > 0.0, "left by the near side: %s in %d" % [str(p), steps])
	# a wall on the near side: out the other way
	var free := func(q: Vector2) -> bool: return q.y < 10.0
	check(FolkCars.nearest_outside(Vector2(0, 8), rects, free).y < 10.0)

func test_clear_goal() -> void:
	var rects := [FolkCars.footprint(Vector2.ZERO, 0.0)]
	check_eq(FolkCars.clear_goal(Vector2(100, 0), Vector2.RIGHT, rects), Vector2(100, 0))
	var far := FolkCars.clear_goal(Vector2(-10, 0), Vector2.RIGHT, rects)
	check(far.x > 36.0 and absf(far.y) < 0.01, "on past it: %s" % str(far))
	var beside := FolkCars.clear_goal(Vector2(0, 20), Vector2.ZERO, rects)
	check(not FolkCars.inside(beside, rects) and beside.y > 24.0)

func test_two_cars_bumper_to_bumper() -> void:
	var rects := [_car(Vector2i(0, 0)), _car(Vector2i(2, 0))]
	var p := Vector2(-40, 16)
	var goal := Vector2(150, 16)
	for i in 900:
		p = FolkCars.step(p, goal, rects, 0.5)
		check(not FolkCars.inside(p, rects), "inside at %s" % str(p))
	check(p.distance_to(goal) < 0.5, "arrived: %s" % str(p))

func test_parked_cars_clear_zebras_and_spots() -> void:
	var spots := CityFolk.spots()
	for r in CarTheft.ROWS:
		for x in CarTheft.XS:
			var rect := _car(Vector2i(x, r))
			for zx in [188, 189, 195, 196]:
				var strip := Rect2(zx * 32.0, r * 32.0, 32.0, 32.0)
				check(not rect.grow(-FolkCars.BODY - 1.0).intersects(strip), "car %d,%d on a zebra" % [x, r])
			for s in spots:
				for lane in [-1.0, 0.0, 1.0]:
					check(not FolkCars.covered(CityFolk.cell_px(s["cell"], lane), [rect]), "kerb car takes spot %s" % str(s["cell"]))
	check(FolkCars.covered(Vector2.ZERO, [FolkCars.footprint(Vector2(0, 3), 0.0)]), "a car on the spot takes it")

func test_seeded_walk_past() -> void:
	## Many walkers along real routes while cars stand at every kerb slot and a few are left on the pavements and
	## crossings: nobody is ever inside one, nobody jumps, everybody arrives.
	var rng := RandomNumberGenerator.new()
	rng.seed = 991
	var blocked := CityFolk.blocked_cells()
	var grid := CityFolk.build_grid(blocked)
	var spots := CityFolk.spots()
	var free := func(q: Vector2) -> bool: return not blocked.has(Vector2i(floori(q.x / 32.0), floori(q.y / 32.0)))
	var cars: Array = []
	for r in CarTheft.ROWS:
		for x in CarTheft.XS:
			cars.append(_car(Vector2i(x, r)))
	for c in [Vector2i(188, 0), Vector2i(195, 12), Vector2i(180, -2), Vector2i(200, 2), Vector2i(190, 6), Vector2i(183, 15)]:
		cars.append(_car(c))
	cars.append(_car(Vector2i(194, 9), PI / 2.0))
	var walked := 0
	var met := 0
	var inside_frames := 0
	var jumps := 0
	var lost := 0
	var dt := 1.0 / 20.0
	while walked < 60:
		var a: Dictionary = spots[rng.randi() % spots.size()]
		var b: Dictionary = spots[rng.randi() % spots.size()]
		var path := CityFolk.route(grid, a["cell"], b["cell"])
		if path.size() < 2:
			continue
		walked += 1
		var lane := rng.randf_range(-1.0, 1.0)
		var p := FolkCars.nearest_outside(CityFolk.cell_px(path[0], lane), cars, free)
		var frames := int(path.size() * 32.0 * 2.5 / (CityFolk.SPEED * dt)) + 200
		var detoured := false
		while not path.is_empty() and frames > 0:
			frames -= 1
			var near := FolkCars.near(cars, p)
			while path.size() > 1 and FolkCars.inside(CityFolk.cell_px(path[0], lane), near):
				path.pop_front()
			var target := FolkCars.nearest_outside(CityFolk.cell_px(path[0], lane), near, free)
			detoured = detoured or FolkCars.blocked(p, target, near)
			var n := FolkCars.step(p, target, near, CityFolk.SPEED * dt, free)
			if FolkCars.inside(n, cars):
				inside_frames += 1
			if n.distance_to(p) > CityFolk.SPEED * dt + 0.001:
				jumps += 1
			p = n
			if p.distance_to(target) < 0.5:
				path.pop_front()
		if not path.is_empty():
			lost += 1
		if detoured:
			met += 1
	check_eq(inside_frames, 0, "frames inside a car")
	check_eq(jumps, 0, "jumps")
	check_eq(lost, 0, "walkers who never arrived")
	check(met >= 10, "only %d walks met a car: the test is too easy" % met)
