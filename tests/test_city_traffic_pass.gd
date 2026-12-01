extends BaseTest
## Drivers pull out round a vehicle left in their lane, and only when there is room.

const DT := 1.0 / 30.0

func test_lateral_swings_out_holds_and_returns() -> void:
	var plan := {"s0": 100.0, "s1": 300.0, "off": -40.0}
	check_eq(CityTraffic.lateral(plan, 90.0), 0.0)
	check(absf(CityTraffic.lateral(plan, 135.0) + 20.0) < 0.01, "half way out at half the ramp")
	check_eq(CityTraffic.lateral(plan, 220.0), -40.0)
	check(absf(CityTraffic.lateral(plan, 335.0) + 20.0) < 0.01)
	check_eq(CityTraffic.lateral(plan, 400.0), 0.0)
	check_eq(CityTraffic.lateral({}, 150.0), 0.0)

## A car on `id` driving at a stalled vehicle `ahead` px down the route; returns {sim, car, wreck}.
func _setup(id: String, start: float, ahead: float) -> Dictionary:
	var sim := CityTraffic.new()
	var ri := sim.route_index(id)
	var car := sim.spawn(1, ri, start, 80.0, "sedan")
	var wreck: Vector2 = sim.pose(ri, start + ahead)["pos"]
	return {"sim": sim, "car": car, "wreck": wreck}

## Runs for `seconds`; returns the closest the car's centre ever came to the wreck and how far it strayed off the road.
func _drive(a: Dictionary, seconds: float, people: Array = [], parked: Array = []) -> Dictionary:
	var closest := INF
	var off_road := 0
	var passed := false
	var biggest_jump := 0.0
	var last: Vector2 = a["car"]["pos"]
	for i in int(seconds / DT):
		a["sim"].step(DT, people, [a["wreck"]], 1.0, parked)
		if not a["sim"].cars.has(a["car"]):
			break
		var at: Vector2 = a["car"]["pos"]
		closest = minf(closest, at.distance_to(a["wreck"]))
		biggest_jump = maxf(biggest_jump, at.distance_to(last))
		last = at
		passed = passed or not (a["car"]["pass"] as Dictionary).is_empty()
		if not CityTraffic.on_road(at):
			off_road += 1
	return {"closest": closest, "off_road": off_road, "passed": passed, "jump": biggest_jump}

## A route start and gap with no junction or corner anywhere near the swing.
func _clear_spot(sim: CityTraffic, id: String) -> float:
	var ri := sim.route_index(id)
	var s := 12.0
	while s < float(sim.routes[ri]["len"]) - 460.0:
		var ok := true
		for j in sim.routes[ri]["juncs"]:
			if s - 10.0 < float(j["s1"]) and s + 390.0 > float(j["s0"]):
				ok = false
		if ok:
			return s
		s += 20.0
	return -1.0

func test_driver_waits_then_goes_round_on_the_avenue() -> void:
	var start := _clear_spot(CityTraffic.new(), "ave_north")
	check(start >= 0.0, "the avenue has a clear stretch")
	var a := _setup("ave_north", start, 170.0)
	var r := _drive(a, 4.0)
	check(not r["passed"], "patient first")
	check(float(a["car"]["pos"].distance_to(a["wreck"])) > CityTraffic.PASS_MIN_GAP, "stands back far enough to pull out")
	r = _drive(a, 14.0)
	check(r["passed"], "then pulls out")
	check(r["closest"] > 30.0, "never drives through it: closest %f" % r["closest"])
	check_eq(r["off_road"], 0)
	check(r["jump"] < 4.0, "no sideways teleport: %f" % r["jump"])
	check(not a["sim"].cars.has(a["car"]) or float(a["car"]["s"]) > start + 290.0, "got well past")
	if a["sim"].cars.has(a["car"]):
		check_eq(a["car"]["pass"], {}, "back in lane")

func test_somebody_in_the_other_lane_keeps_the_car_waiting() -> void:
	var start := _clear_spot(CityTraffic.new(), "ave_north")
	var a := _setup("ave_north", start, 170.0)
	var beside: Vector2 = (a["wreck"] as Vector2) + Vector2(-40.0, 0.0)
	var other: Vector2 = (a["wreck"] as Vector2) + Vector2(40.0, 0.0)
	var r := _drive(a, 16.0, [beside, other])
	check(not r["passed"], "no way round past a person")

func test_one_way_street_uses_an_empty_parking_row_but_not_a_full_one() -> void:
	var start := _clear_spot(CityTraffic.new(), "st12")
	check(start >= 0.0, "the street has a clear stretch")
	var free := _setup("st12", start, 170.0)
	var r := _drive(free, 18.0)
	check(r["passed"], "empty kerb row: goes round")
	check(r["closest"] > 26.0, "closest %f" % r["closest"])
	check_eq(r["off_road"], 0)
	var full := _setup("st12", start, 170.0)
	var parked: Array = []
	for k in range(-3, 6):
		for side in [-32.0, 32.0]:
			parked.append((full["wreck"] as Vector2) + Vector2(k * 48.0, side))
	check(not _drive(full, 18.0, [], parked)["passed"], "parked on both kerbs: waits")

func test_a_wreck_that_drives_off_is_not_chased_through() -> void:
	var start := _clear_spot(CityTraffic.new(), "ave_north")
	var a := _setup("ave_north", start, 170.0)
	_drive(a, 4.0)
	a["wreck"] = (a["wreck"] as Vector2) + Vector2(0, -600.0)
	var r := _drive(a, 3.0)
	check(not r["passed"], "it left on its own")
	check(float(a["car"]["speed"]) > 20.0, "drives on")
