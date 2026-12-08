extends BaseTest
## Neighbours walking in (MatchWalk) and shooting the loose ball (KickBall.shoot / strike).

func _open(_c: Vector2i) -> bool:
	return false

func _wall(c: Vector2i) -> bool:
	return c.x == 3 and c.y >= -3 and c.y <= 3

func _never(_c: Vector2i) -> bool:
	return false

func test_walkers_go_round_a_wall() -> void:
	var p := MatchWalk.path(Vector2i(8, 0), Vector2i(0, 0), _wall)
	check(p.size() > 1, "there is a way round")
	for pt in p:
		check(not _wall(Vector2i(floori(pt.x / 32.0), floori(pt.y / 32.0))), "never through the wall")
	check(MatchWalk.length(p) > 8.0 * 32.0, "the way round is longer than straight")

func test_routes_start_far_and_end_at_the_bench() -> void:
	for i in 4:
		var p := MatchWalk.route(Vector2i(5, 5), i, _open)
		check(p[p.size() - 1] == MatchWalk.cell_px(Vector2i(5, 5)), "ends at the bench")
		check(p[0].distance_to(p[p.size() - 1]) > 5.0 * 32.0, "starts well away")
	check(MatchWalk.route(Vector2i(5, 5), 0, _open)[0] != MatchWalk.route(Vector2i(5, 5), 1, _open)[0], "from different sides")

func test_point_at_runs_along_the_path() -> void:
	var p := PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(10, 10)])
	check(MatchWalk.length(p) == 20.0, "length")
	check(MatchWalk.point_at(p, 5.0) == Vector2(5, 0), "half way along the first leg")
	check(MatchWalk.point_at(p, 15.0) == Vector2(10, 5), "round the corner")
	check(MatchWalk.point_at(p, 99.0) == Vector2(10, 10), "stops at the end")

func test_meter_fills_then_drains() -> void:
	check(KickBall.meter(0.0) == 0.0 and is_equal_approx(KickBall.meter(KickBall.FILL), 1.0), "fills")
	check(is_equal_approx(KickBall.meter(KickBall.FILL * 1.5), 0.5), "drains")

func _fly(from: Vector2, err: float) -> Array:
	var b := KickBall.new()
	b.reset(from)
	var hoop := Vector2(100, 100)
	b.shoot(hoop, 38.0, KickBall.need_power(hoop.distance_to(from)) + err)
	var seen: Array = []
	for i in 240:
		var e := b.step(1.0 / 60.0, _never, _never)
		if e != "":
			seen.append(e)
	return seen

func test_good_power_drops_through_from_any_spot() -> void:
	for from in [Vector2(100, 160), Vector2(40, 200), Vector2(220, 130), Vector2(100, 260)]:
		check(_fly(from, 0.0).has("basket"), "swish from %s" % from)

func test_bad_power_misses() -> void:
	check(not _fly(Vector2(100, 200), -0.3).has("basket"), "short")
	check(not _fly(Vector2(100, 200), 0.3).has("basket"), "long")
	check(_fly(Vector2(100, 200), 10.0 / KickBall.OVERSHOOT).has("rim"), "a bit long clips the iron")

func test_shot_flies_over_solid_things_then_lands_normally() -> void:
	var b := KickBall.new()
	b.reset(Vector2(100, 260))
	b.shoot(Vector2(100, 100), 38.0, KickBall.need_power(160.0))
	var bench := func(c: Vector2i) -> bool: return c.y == 6   # a row of bleachers in the way
	var scored := false
	for i in 120:
		if b.step(1.0 / 60.0, bench, _never) == "basket":
			scored = true
	check(scored and not b.shot, "over the bleachers and in")

func test_harder_strike_goes_further_and_higher() -> void:
	var soft := KickBall.new()
	var hard := KickBall.new()
	soft.kind = 1
	hard.kind = 1
	soft.strike(Vector2.RIGHT, 0.2)
	hard.strike(Vector2.RIGHT, 1.0)
	check(hard.vel.x > soft.vel.x and hard.vz > soft.vz, "more power, more pace and lift")
