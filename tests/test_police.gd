extends BaseTest

func test_speed_scales_and_escapable() -> void:
	check(PoliceModel.speed(1) < 100.0)
	check(PoliceModel.speed(5) > PoliceModel.speed(1))

func test_step_and_arrest() -> void:
	var p := PoliceModel.step(Vector2.ZERO, Vector2(100, 0), 1, 1.0)
	check_eq(p, Vector2(PoliceModel.speed(1), 0))
	check(PoliceModel.arrests(Vector2(5, 0), Vector2.ZERO))
	check(not PoliceModel.arrests(Vector2(50, 0), Vector2.ZERO))

func test_spawn_ring_and_sight() -> void:
	var pts := PoliceModel.spawn_positions(Vector2(100, 100), 4)
	check_eq(pts.size(), 4)
	for q in pts:
		check_eq(snappedf((q - Vector2(100, 100)).length(), 0.01), PoliceModel.SPAWN_RING)
	check(not PoliceModel.sees(Vector2(1000, 0), Vector2.ZERO))
	check(PoliceModel.witnessed([Vector2(50, 0)], Vector2.ZERO))
	check(not PoliceModel.witnessed([], Vector2.ZERO))

func test_officer_goes_round_a_parked_car_at_any_frame_rate() -> void:
	var cars := [FolkCars.footprint(Vector2.ZERO, 0.0)]
	var target := Vector2(64, 6)
	var arrived: Array = []
	for fps in [20, 60, 144]:
		var p := Vector2(-70, 6)
		var secs := 0.0
		while not PoliceModel.arrests(p, target) and secs < 6.0:
			var n := PoliceModel.step_round(p, target, 1, 1.0 / fps, cars)
			check(not FolkCars.inside(n, cars), "inside the car at %s" % str(n))
			check(n.distance_to(p) <= PoliceModel.speed(1) / fps + 0.001, "jumped")
			p = n
			secs += 1.0 / fps
		check(secs < 6.0, "got there")
		arrived.append(secs)
	check(absf(arrived[0] - arrived[2]) < 0.12, "same time: %s" % str(arrived))
	check(arrived[1] > 120.0 / PoliceModel.speed(1), "the car costs the officer time")

func test_officer_still_reaches_you_in_or_against_a_car() -> void:
	var cars := [FolkCars.footprint(Vector2.ZERO, 0.0)]
	for target in [Vector2.ZERO, Vector2(35, 0), Vector2(0, 24)]:
		var p := Vector2(-90, 0)
		for i in 600:
			p = PoliceModel.step_round(p, target, 2, 1.0 / 60.0, cars)
		check(PoliceModel.arrests(p, target), "reached %s from %s" % [str(target), str(p)])
	check(PoliceModel.step_round(Vector2(-200, 90), Vector2(200, 90), 1, 0.1, cars) == PoliceModel.step(Vector2(-200, 90), Vector2(200, 90), 1, 0.1), "no detour when clear")
