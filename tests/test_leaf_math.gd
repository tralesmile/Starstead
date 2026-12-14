extends BaseTest
## Autumn leaves and seeds on the wind (LeafMath).

const WIND := Vector2(20, 0)

func _fly(f: Dictionary, fps: float, secs: float, wind: Vector2 = WIND) -> Dictionary:
	var clock := 0.0
	for i in int(round(secs * fps)):
		LeafMath.step(f, 1.0 / fps, wind, clock)
		clock += 1.0 / fps
	return f

func _leaf(h: float = 60.0, kind: int = LeafMath.LEAF) -> Dictionary:
	return LeafMath.shed(Vector2(100, 100), h, 0.3, kind)

func test_same_flight_at_30_and_120_fps() -> void:
	var a := _fly(_leaf(), 30.0, 3.0)
	var b := _fly(_leaf(), 120.0, 3.0)
	check((a.pos as Vector2).distance_to(b.pos) < 0.5, "ground point")
	check(absf(float(a.h) - float(b.h)) < 0.5, "height")
	var la := _fly(_leaf(), 30.0, 12.0, Vector2(45, 0))
	var lb := _fly(_leaf(), 120.0, 12.0, Vector2(45, 0))
	check((la.pos as Vector2).distance_to(lb.pos) < 2.0, "lands, skims and lifts alike")

func test_sinks_slowly_drifts_downwind_and_lands() -> void:
	var f := _leaf()
	var fastest := 0.0
	var clock := 0.0
	for i in 120:
		LeafMath.step(f, 1.0 / 60.0, WIND, clock)
		clock += 1.0 / 60.0
		fastest = maxf(fastest, -float(f.vh))
	check(float(f.h) > 0.0, "still falling after 2 s")
	check(fastest <= float(LeafMath.TERMINAL[0]) * 1.6 + 0.1, "never past terminal speed")
	check((f.pos as Vector2).x > 110.0, "carried downwind")
	_fly(f, 60.0, 8.0, Vector2(4, 0))
	check_eq(float(f.h), 0.0, "landed")

func test_seed_falls_slower() -> void:
	var leaf := _fly(_leaf(), 60.0, 2.0)
	var seed_ := _fly(_leaf(60.0, LeafMath.SEED), 60.0, 2.0)
	check(float(seed_.h) > float(leaf.h) + 5.0, "seed hangs")

func test_lies_still_in_calm_air_then_fades() -> void:
	var f := _leaf(0.0)
	_fly(f, 60.0, 5.0, Vector2(5, 0))
	check((f.pos as Vector2).distance_to(Vector2(100, 100)) < 0.01, "a calm day leaves it be")
	check(not LeafMath.done(f))
	check_eq(LeafMath.alpha(f), 1.0)
	f.rest = LeafMath.lie_time(f)
	check(LeafMath.done(f), "gone in the end")
	check_eq(LeafMath.alpha(f), 0.0)

func test_strong_air_skims_and_lifts_the_litter() -> void:
	var f := _leaf(0.0)
	var top := 0.0
	var clock := 0.0
	for i in 600:
		LeafMath.step(f, 1.0 / 60.0, Vector2(70, 0), clock)
		clock += 1.0 / 60.0
		top = maxf(top, float(f.h))
	check(top > 3.0, "a gust lifts it")
	check((f.pos as Vector2).x > 160.0, "and it travels")

func test_a_stuck_leaf_waits() -> void:
	var f := _leaf(0.0)
	f.stuck = 4.0
	_fly(f, 60.0, 3.0, Vector2(80, 0))
	check((f.pos as Vector2).distance_to(Vector2(100, 100)) < 0.01 and float(f.h) == 0.0)

func test_gusts_come_and_go() -> void:
	var lo := 9.0
	var hi := 0.0
	for i in 400:
		var g := LeafMath.gust(float(i) * 0.05, Vector2.ZERO, WIND)
		lo = minf(lo, g)
		hi = maxf(hi, g)
	check(lo > 0.4 and lo < 0.9, "lull %f" % lo)
	check(hi > LeafMath.LIFT_GUST and hi < 2.4, "peak %f" % hi)
	check(LeafMath.base_wind(1.0, 0.0).length() > LeafMath.base_wind(0.0, 0.0).length() * 2.0, "storms blow harder")

func test_walker_and_car_stir_the_litter() -> void:
	var still := _leaf(0.0)
	check(not LeafMath.stir(still, Vector2(95, 100), Vector2.ZERO, 14.0), "standing moves nothing")
	check(not LeafMath.stir(still, Vector2(50, 100), Vector2(80, 0), 14.0), "out of reach")
	check(not LeafMath.stir(_leaf(40.0), Vector2(95, 100), Vector2(80, 0), 14.0), "passes under a high leaf")
	var walk := _leaf(0.0)
	var drive := _leaf(0.0)
	check(LeafMath.stir(walk, Vector2(95, 100), Vector2(80, 0), 14.0))
	check(LeafMath.stir(drive, Vector2(95, 100), Vector2(240, 0), 30.0))
	check((walk.vel as Vector2).x > 0.0 and float(walk.vh) > 0.0, "flicked forward and up")
	check(float(drive.vh) > float(walk.vh), "a car throws higher")
