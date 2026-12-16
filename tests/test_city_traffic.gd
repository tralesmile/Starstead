extends BaseTest
## Port Halden street traffic: the stopping-curve physics, right of way, and a long busy-town simulation.

const DT := 1.0 / 30.0

func _run(sim: CityTraffic, seconds: float, people: Array = [], obstacles: Array = []) -> void:
	for i in int(seconds / DT):
		sim.step(DT, people, obstacles)

func test_stop_speed_matches_stop_distance() -> void:
	for d in [1.0, 20.0, 90.0, 300.0]:
		check(absf(CityTraffic.stop_dist(CityTraffic.stop_speed(d)) - d) < 0.01, "round trip at %s" % d)
	check_eq(CityTraffic.stop_speed(-5.0), 0.0)

func test_car_stops_on_its_line_without_overshoot() -> void:
	var speed := 110.0
	var left := 200.0
	var worst_decel := 0.0
	for i in 600:
		var d := CityTraffic.drive(speed, 110.0, left, DT)
		worst_decel = maxf(worst_decel, (speed - float(d["speed"])) / DT)
		speed = d["speed"]
		left -= float(d["move"])
		check(left >= -0.001, "overshot the line by %s" % -left)
	check_eq(speed, 0.0, "standing at the end")
	check(left < 3.0, "stopped %s px short" % left)
	check(worst_decel <= CityTraffic.HARD_BRAKE + 0.01, "braked harder than tyres can: %s" % worst_decel)

func test_open_road_accelerates_to_cruise() -> void:
	var speed := 0.0
	for i in 300:
		speed = CityTraffic.drive(speed, 90.0, INF, DT)["speed"]
	check_eq(speed, 90.0)

func test_every_route_is_on_asphalt_and_never_in_a_parking_row_ahead() -> void:
	var sim := CityTraffic.new()
	check_eq(sim.routes.size(), 2 + 3 * 5)
	for r in sim.routes:
		var s := 0.0
		while s < float(r["len"]):
			var p: Vector2 = RoadTraffic.sample(r["pts"], s)["pos"]
			var cell := Vector2i((p / 32.0).floor())
			check(CityModel.is_asphalt(cell), "%s leaves the road at %s" % [r["id"], cell])
			s += 16.0

func test_parked_cars_are_out_of_the_moving_lane() -> void:
	var sim := CityTraffic.new()
	for day in range(1, 15):
		for slot in CarTheft.slots(day):
			var at := (Vector2(slot["cell"]) + Vector2(0.5, 0.5)) * 32.0
			for r in sim.routes:
				var s := 0.0
				while s < float(r["len"]):
					check(sim.path_gap(sim.route_index(r["id"]), s, [at]) > CityTraffic.CAR_GAP or CityModel.AVENUE.has_point(slot["cell"]), "parked car at %s blocks %s" % [slot["cell"], r["id"]])
					s += 24.0

func test_waits_at_a_zebra_then_drives_on() -> void:
	var sim := CityTraffic.new()
	var ri := sim.route_index("st-1")   # westbound main street: zebra at x 195..197
	var zeb := Rect2(195 * 32.0, -32.0, 64.0, 96.0)
	var walker := Vector2(zeb.get_center().x, -20.0)   # on the stripes but not in the lane
	var car := sim.spawn(1, ri, (CityTraffic.EAST_X - zeb.end.x) - 220.0, 100.0, "sedan")
	check(not car.is_empty(), "spawned")
	_run(sim, 8.0, [walker])
	check_eq(car["speed"], 0.0, "standing")
	check_eq(car["why"], "zebra")
	var nose: float = (car["pos"] as Vector2).x - CarBody.HALF_LEN
	check(nose >= zeb.end.x - 1.0, "nose %s stays behind the stripes (%s)" % [nose, zeb.end.x])
	check(nose - zeb.end.x < 14.0, "waits close to the stripes, %s short" % (nose - zeb.end.x))
	_run(sim, 6.0)
	check((car["pos"] as Vector2).x < zeb.position.x, "drove on once it was clear")

func test_stops_for_somebody_in_the_lane() -> void:
	var sim := CityTraffic.new()
	var ri := sim.route_index("st12")
	var car := sim.spawn(1, ri, 200.0, 100.0, "sedan")
	var person := (car["pos"] as Vector2) + Vector2(230, 0)
	_run(sim, 8.0, [person])
	var short: float = person.x - (car["pos"] as Vector2).x
	check_eq(car["why"], "person")
	check(short >= CityTraffic.PERSON_GAP - 1.0 and short < CityTraffic.PERSON_GAP + 4.0, "stops short by %s" % short)

func test_queue_keeps_a_gap() -> void:
	var sim := CityTraffic.new()
	var ri := sim.route_index("st12")
	var a := sim.spawn(1, ri, 400.0, 100.0, "sedan")
	var b := sim.spawn(2, ri, 100.0, 120.0, "sedan")
	var wall := (a["pos"] as Vector2) + Vector2(250, 0)
	_run(sim, 12.0, [], [wall])
	var between: float = (a["pos"] as Vector2).x - (b["pos"] as Vector2).x
	check(between >= CityTraffic.CAR_GAP - 1.0 and between < CityTraffic.CAR_GAP + 6.0, "queue spacing %s" % between)

func test_busy_town_never_deadlocks_or_overlaps() -> void:
	var sim := CityTraffic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var next_id := 0
	var finished := 0
	var worst_block := 0.0
	var closest := INF
	var most_in_box := 0
	var boxes := CityTraffic.junctions()
	for tick in int(900.0 / DT):
		if tick % 27 == 0 and sim.cars.size() < 7:
			var ri := rng.randi() % sim.routes.size()
			var from_start := rng.randf() < 0.7
			next_id += 1
			sim.spawn(next_id, ri, 0.0 if from_start else rng.randf() * float(sim.routes[ri]["len"]) * 0.8, 80.0 + rng.randf() * 40.0, "sedan")
		finished += sim.step(DT, [], []).size()
		if tick % 6 == 0:
			for box in boxes:
				var n := 0
				for c in sim.cars:
					n += 1 if box.has_point(c["pos"]) else 0
				most_in_box = maxi(most_in_box, n)
			for i in sim.cars.size():
				worst_block = maxf(worst_block, float(sim.cars[i]["blocked"]))
				for k in range(i + 1, sim.cars.size()):
					var a: Dictionary = sim.cars[i]
					var b: Dictionary = sim.cars[k]
					if CityTraffic.fade(a["s"], sim.routes[a["route"]]["len"]) > 0.5 and CityTraffic.fade(b["s"], sim.routes[b["route"]]["len"]) > 0.5:
						closest = minf(closest, (a["pos"] as Vector2).distance_to(b["pos"]))
	print("  city sim: finished %d, longest wait %.1f s, closest pair %.1f px, most in a box %d" % [finished, worst_block, closest, most_in_box])
	check(finished > 80, "cars get across town: %d" % finished)
	check(worst_block < 30.0, "nobody waits forever: %.1f s" % worst_block)
	check(closest > 34.0, "cars never drive through each other: %.1f px" % closest)

func test_jam_behind_a_held_crossing_clears_once_it_is_free() -> void:
	var sim := CityTraffic.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var stander := Vector2(189 * 32.0, 16.0)   # somebody parked on the zebra west of the main crossroads
	var next_id := 0
	for tick in int(240.0 / DT):
		if tick % 27 == 0 and sim.cars.size() < 7:
			next_id += 1
			sim.spawn(next_id, rng.randi() % sim.routes.size(), 0.0, 100.0, "sedan", [stander])
		sim.step(DT, [stander] if tick < int(120.0 / DT) else [], [])
	for c in sim.cars:
		check(float(c["blocked"]) < 15.0, "still stuck after the crossing cleared: %s %.0f s" % [sim.routes[c["route"]]["id"], c["blocked"]])

func test_target_count_follows_the_day() -> void:
	check(CityTraffic.target_count(8.0) > CityTraffic.target_count(13.0), "rush hour")
	check(CityTraffic.target_count(2.0) <= 1, "quiet night")

func test_queue_leaves_room_for_tall_bodies() -> void:
	check_eq(VehicleStyles.queue_extra(0.0, "van", "van", CityTraffic.CAR_GAP), 0.0, "side on")
	check_eq(VehicleStyles.queue_extra(-PI / 2.0, "sedan", "sedan", CityTraffic.CAR_GAP), 0.0, "sedans already clear")
	check_eq(VehicleStyles.queue_extra(PI / 2.0, "sedan", "van", CityTraffic.CAR_GAP), 5.0, "southbound behind a van")
	for h in [PI / 2.0, -PI / 2.0]:
		for a in VehicleStyles.ORDER:
			for b in VehicleStyles.ORDER:
				var stand := CityTraffic.CAR_GAP + VehicleStyles.queue_extra(h, a, b, CityTraffic.CAR_GAP)
				var reach := float(VehicleStyles.UP_N[a]) + float(VehicleStyles.DOWN[b]) if h < 0.0 else float(VehicleStyles.UP_S[b]) + float(VehicleStyles.DOWN[a])
				check(stand >= reach + VehicleStyles.PEEK, "%s behind %s: %s" % [a, b, stand])
