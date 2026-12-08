extends BaseTest

func test_only_moving_feet_scare_fish() -> void:
	check(FishStartle.radius(0.0, false) == 0.0, "standing still is quiet")
	check(FishStartle.radius(60.0, true) < FishStartle.radius(60.0, false), "creeping is quieter than walking")
	check(FishStartle.radius(200.0, false) > FishStartle.radius(90.0, false), "running reaches furthest")
	check(FishStartle.scares(Vector2(100, 0), Vector2.ZERO, 200.0, false), "a runner scares at 100 px")
	check(not FishStartle.scares(Vector2(100, 0), Vector2.ZERO, 90.0, false), "a walker does not")

func test_dart_points_away_and_dies_down() -> void:
	var v := FishStartle.dart(Vector2(10, 0), Vector2.ZERO)
	check(v.x > 0.0 and is_equal_approx(v.length(), FishStartle.BURST), "away at burst speed")
	var s: Array = FishStartle.step(v, 1.0)
	check(s[1].length() < FishStartle.BURST * 0.2, "drag slows it within a second")
	check(s[0].x > 20.0 and s[0].x < FishStartle.BURST / FishStartle.DRAG, "bounded travel")

func test_dart_is_frame_rate_independent() -> void:
	var one := Vector2.ZERO
	var v := Vector2(150, 0)
	for i in 10:
		var s: Array = FishStartle.step(v, 0.1)
		one += s[0]
		v = s[1]
	var big: Array = FishStartle.step(Vector2(150, 0), 1.0)
	check(one.distance_to(big[0]) < 0.01, "ten small steps equal one big one")

func test_water_stays_nervous_for_a_while() -> void:
	FishStartle.forget()
	check(not FishStartle.nervous(Vector2.ZERO, 5.0), "calm to start with")
	FishStartle.remember(Vector2(20, 0), 5.0)
	check(FishStartle.nervous(Vector2.ZERO, 8.0), "nervous soon after, nearby")
	check(not FishStartle.nervous(Vector2(600, 0), 8.0), "far water is calm")
	check(not FishStartle.nervous(Vector2.ZERO, 5.0 + FishStartle.MEMORY + 0.1), "calm again later")
	FishStartle.forget()

func test_spooked_water_bites_slower() -> void:
	var table: Dictionary = DataDB.load_json("fish")
	var a := Fishing.new(5)
	var b := Fishing.new(5)
	a.cast(-3.0, table, 0)
	b.cast(-3.0, table, 0, {}, {"spooked": true})
	check(is_equal_approx(b.timer, a.timer * FishStartle.BITE_MULT), "wait is longer")
