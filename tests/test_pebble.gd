extends BaseTest

func _stone(speed: float = 130.0) -> Dictionary:
	return PebbleMath.make(Vector2.ZERO, Vector2(speed, 0), 0.5, 0.5, 0.5)

func test_loose_ground() -> void:
	check(PebbleMath.loose(WorldGen.DIRT, 0) and PebbleMath.loose(WorldGen.PATH + 2, 1))
	check(not PebbleMath.loose(WorldGen.GRASS, 0), "grass")
	check(not PebbleMath.loose(WorldGen.ASPHALT, 0), "asphalt")
	check(not PebbleMath.loose(WorldGen.WATER_SHALLOW, 0), "water")
	check(not PebbleMath.loose(WorldGen.PATH, 3) and not PebbleMath.loose(WorldGen.PATH, 7), "snow")

func test_counts() -> void:
	check(PebbleMath.step_count(true, 0.9) > PebbleMath.step_count(false, 0.1))
	check_eq(PebbleMath.step_count(false, 0.9), 0)
	check_eq(PebbleMath.wheel_rate(90.0), 0.0)
	check(PebbleMath.wheel_rate(250.0) > PebbleMath.wheel_rate(130.0))
	check(PebbleMath.wheel_rate(2000.0) <= 24.0)

func test_kick_goes_behind_and_scales() -> void:
	for side in [0.0, 0.5, 1.0]:
		var k := PebbleMath.kick(Vector2(130, 0), side, 0.5, 0.5)
		check((k["vel"] as Vector2).x < 0.0, "thrown backwards")
		check(float(k["vz"]) > 0.0)
	var slow := PebbleMath.kick(Vector2(0, 90), 0.5, 0.5, 0.5)
	var fast := PebbleMath.kick(Vector2(0, 300), 0.5, 0.5, 0.5)
	check((fast["vel"] as Vector2).length() > (slow["vel"] as Vector2).length() and float(fast["vz"]) > float(slow["vz"]))

func test_bounces_lower_then_rolls_and_stops() -> void:
	var p := _stone()
	var peaks: Array = []
	var prev_vz: float = p["vz"]
	for i in 600:
		PebbleMath.step(p, 1.0 / 120.0)
		if prev_vz > 0.0 and float(p["vz"]) <= 0.0 and float(p["z"]) > 0.0:
			peaks.append(float(p["z"]))
		prev_vz = p["vz"]
		check(float(p["z"]) >= 0.0, "never under ground")
	check(peaks.size() >= 2, "bounces")
	check(peaks.size() >= 2 and peaks[1] < peaks[0] * 0.3, "restitution")
	check_eq(p["vel"], Vector2.ZERO)
	check(not PebbleMath.airborne(p))

func test_frame_rate_independent() -> void:
	var a := _stone(250.0)
	var b := _stone(250.0)
	for i in 10:
		PebbleMath.step(a, 0.1)
	for i in 144:
		PebbleMath.step(b, 1.0 / 144.0)
	check((a["pos"] as Vector2).distance_to(b["pos"]) < 1.5, "same landing %s %s" % [a["pos"], b["pos"]])

func test_rests_then_fades() -> void:
	var p := _stone()
	check_eq(PebbleMath.alpha(p), 1.0)
	PebbleMath.step(p, 6.0)
	check_eq(PebbleMath.alpha(p), 0.0)

func test_cap() -> void:
	var list: Array = []
	for i in PebbleMath.MAX_LIVE + 25:
		PebbleMath.add(list, {"n": i})
	check_eq(list.size(), PebbleMath.MAX_LIVE)
	check_eq(list[0]["n"], 25, "oldest dropped first")
