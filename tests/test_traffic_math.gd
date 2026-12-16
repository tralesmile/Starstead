extends BaseTest
## AI car sound and spray rules (TrafficMath).

func test_loudness_falls_with_distance_and_rises_with_speed() -> void:
	check(TrafficMath.level(TrafficMath.HEAR + 1.0, 150.0) == 0.0, "out of earshot")
	check(TrafficMath.level(80.0, 150.0) > TrafficMath.level(200.0, 150.0), "closer is louder")
	check(TrafficMath.level(80.0, 150.0) > TrafficMath.level(80.0, 0.0), "moving is louder than idle")
	check(TrafficMath.level(80.0, 0.0) > 0.0, "idle murmurs")
	check(TrafficMath.volume_db(0.0) == EngineMath.SILENT_DB, "silent")
	check(TrafficMath.volume_db(1.0) < EngineMath.volume_db(1.0), "under your own engine")

func test_doppler_bends_up_then_down() -> void:
	var to_ear := Vector2(100, 0)
	var coming := TrafficMath.doppler(to_ear, Vector2(150, 0), Vector2.ZERO)
	var going := TrafficMath.doppler(to_ear, Vector2(-150, 0), Vector2.ZERO)
	check(coming > 1.1 and going < 0.9, "coming %.2f going %.2f" % [coming, going])
	check(TrafficMath.doppler(to_ear, Vector2(0, 150), Vector2.ZERO) == 1.0, "abeam: no bend")
	check(TrafficMath.doppler(to_ear, Vector2.ZERO, Vector2(-150, 0)) > 1.0, "walking toward it")
	check(TrafficMath.doppler(Vector2.ZERO, Vector2(150, 0), Vector2.ZERO) == 1.0, "on top of it")
	check(TrafficMath.doppler(to_ear, Vector2(5000, 0), Vector2.ZERO) <= 1.0 + TrafficMath.BEND_MAX, "capped")

func test_nearest_voices() -> void:
	var spots := [Vector2(300, 0), Vector2(50, 0), Vector2(900, 0), Vector2(100, 0), Vector2(200, 0)]
	check(TrafficMath.nearest(Vector2.ZERO, spots) == [1, 3, 4], "three closest, in order")
	check(TrafficMath.nearest(Vector2(5000, 0), spots).is_empty(), "nobody near")
