extends BaseTest
## Washing line (ClotheslineMath): wind holds the cloth downwind, it swings past and settles, rain weighs it
## down, a passer-by stirs it, and the swing is the same at 30 and 120 fps.

func _run(fps: int, seconds: float, rest: float, wet: bool) -> Array:
	var g := ClotheslineMath.garment()
	var peak := 0.0
	for i in int(seconds * fps):
		ClotheslineMath.step(g, 1.0 / fps, rest, wet)
		peak = maxf(peak, float(g["a"]))
	return [float(g["a"]), peak]

func test_wind_holds_it_downwind() -> void:
	var calm := ClotheslineMath.target(14.0, 1.0, false)
	var gust := ClotheslineMath.target(14.0, 2.3, false)
	check(calm > 0.05 and gust > calm * 1.5, "calm %f gust %f" % [calm, gust])
	check(ClotheslineMath.target(-14.0, 1.0, false) < 0.0, "west")
	check(ClotheslineMath.target(14.0, 1.0, true) < calm, "wet hangs straighter")
	check(ClotheslineMath.target(9000.0, 2.3, false) <= ClotheslineMath.MAX_ANGLE, "capped")

func test_swings_past_then_settles() -> void:
	var dry := _run(60, 4.0, 0.4, false)
	check(dry[1] > 0.5, "overshoots, peak %f" % dry[1])
	check(absf(dry[0] - 0.4) < 0.03, "settles %f" % dry[0])
	check(_run(60, 4.0, 0.4, true)[1] < dry[1], "wet overshoots less")

func test_same_at_any_frame_rate() -> void:
	var a: float = _run(30, 0.7, 0.5, false)[0]
	var b: float = _run(120, 0.7, 0.5, false)[0]
	check(absf(a - b) < 0.02, "30 %f 120 %f" % [a, b])

func test_walking_through_stirs_it() -> void:
	var g := ClotheslineMath.garment()
	ClotheslineMath.brush(g, 2.0, Vector2(100, 0), 0.1)
	check(g["w"] > 0.5, "dragged along %f" % g["w"])
	var u := ClotheslineMath.garment()
	ClotheslineMath.brush(u, -4.0, Vector2(0, -100), 0.1)
	check(u["w"] < 0.0, "parted away from you")
	var far := ClotheslineMath.garment()
	ClotheslineMath.brush(far, 30.0, Vector2(100, 0), 0.1)
	check(far["w"] == 0.0, "out of reach")

func test_passing_car_draught() -> void:
	var g := ClotheslineMath.garment()
	ClotheslineMath.wake(g, 40.0, Vector2(-220, 0), 0.2)
	check(g["w"] < -0.5, "pulled after the car %f" % g["w"])
	var slow := ClotheslineMath.garment()
	ClotheslineMath.wake(slow, 40.0, Vector2(30, 0), 0.2)
	check(slow["w"] == 0.0, "a crawl moves no air")

func test_flutter_needs_wind_and_dry_cloth() -> void:
	check(ClotheslineMath.flutter(0.1, 0.0, 15.0, false) == 0.0, "calm")
	check(ClotheslineMath.flutter(0.1, 0.0, 80.0, false) != 0.0, "stiff wind")
	check(ClotheslineMath.flutter(0.1, 0.0, 80.0, true) == 0.0, "wet")

func test_spot_is_clear_and_near_the_door() -> void:
	var door := Vector2i(20, 20)
	var free := func(c: Vector2i) -> bool: return c.x >= 23
	var s := ClotheslineMath.find_spot(door, free)
	check(s.x >= 23 and Vector2(s - door).length() < 8.0, "spot %s" % s)
	check(ClotheslineMath.find_spot(door, func(_c: Vector2i) -> bool: return false) == Vector2i(-1, -1), "none")
