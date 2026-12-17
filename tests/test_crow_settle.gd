extends BaseTest

func _all(_p: Vector2) -> bool:
	return true

func test_open_ground_keeps_the_designed_spots() -> void:
	for s in CrowMath.settle(Vector2(500, 500), _all):
		check_eq(s, Vector2.ZERO)

func test_birds_leave_the_car_and_stay_apart() -> void:
	var anchor := Vector2(500, 500)
	var car := anchor + Vector2(62, 0)   # parked right on the waiting spots
	var covered := 0
	for st in CrowMath.STARTS:
		covered += 1 if CrowMath.on_car(anchor + st, car) else 0
	check(covered >= 3, "the case really is blocked")
	var shifts := CrowMath.settle(anchor, func(p: Vector2) -> bool: return not CrowMath.on_car(p, car))
	var at: Array[Vector2] = []
	for i in CrowMath.COUNT:
		var p: Vector2 = anchor + CrowMath.STARTS[i] + shifts[i]
		check(not CrowMath.on_car(p, car), "bird %d on the car" % i)
		for q in at:
			check(p.distance_to(q) >= CrowMath.BIRD_GAP)
		at.append(p)

func test_nowhere_free_leaves_the_flock_as_designed() -> void:
	var shifts := CrowMath.settle(Vector2.ZERO, func(_p: Vector2) -> bool: return false)
	check_eq(shifts.size(), CrowMath.COUNT)
	check_eq(shifts[0], Vector2.ZERO)

func test_the_climb_goes_clear_of_a_car_parked_where_the_spawn_has_it() -> void:
	var anchor := Vector2(912, 1043)
	var car := Vector2(1008, 1011)
	check(CrowMath.flight_hits(anchor, CrowMath.settle(anchor, _all), car) > 0, "the old flight did cross it")
	var free := func(p: Vector2) -> bool: return not CrowMath.on_car(p, car)
	var plan := CrowMath.settle_clear(anchor, free, car)
	var shifts: Array = plan["shift"]
	check_eq(CrowMath.flight_hits(anchor, shifts, car, plan["bias"]), 0)
	for i in CrowMath.COUNT:
		check((CrowMath.STARTS[i] + shifts[i]).y <= 80.0, "waiting above the hotbar, not under it")

func test_no_car_nearby_means_nothing_moves() -> void:
	var plan := CrowMath.settle_clear(Vector2(500, 500), _all, Vector2(5000, 5000))
	check_eq(plan["bias"], 0.0)
	for s in plan["shift"]:
		check_eq(s, Vector2.ZERO)

func test_birds_wait_clear_of_the_stall_clutter() -> void:
	var anchor := Vector2(500, 500)
	var props: Array = [anchor + Vector2(30, 24), anchor + Vector2(62, 24)]
	check(not CrowMath.clear_of(anchor + CrowMath.STARTS[0], props), "the case really is blocked")
	var shifts := CrowMath.settle(anchor, func(p: Vector2) -> bool: return CrowMath.clear_of(p, props))
	for i in CrowMath.COUNT:
		check(CrowMath.clear_of(anchor + CrowMath.STARTS[i] + shifts[i], props), "bird %d in the clutter" % i)

func test_birds_stay_above_the_bottom_hud() -> void:
	check(CrowMath.in_view(Vector2(40, 50), Vector2.ZERO))
	check(not CrowMath.in_view(Vector2(40, 73), Vector2.ZERO))
