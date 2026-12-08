extends BaseTest
## Player-built sports venues (VenueModel, BuildModel blueprints) and the loose ball on them (KickBall).

func _build(name: String) -> BuildModel:
	var bm := BuildModel.new(DataDB.load_json("build"))
	var bag := Inventory.new()
	var cost := bm.blueprint_cost(name)
	for id in cost:
		bag.add(id, int(cost[id]))
	check_eq(bm.blueprint_short(name, bag), "")
	check_eq(bm.stamp(name, Vector2i.ZERO, bag), BuildModel.BLUEPRINTS[name].cells.size())
	return bm

func _never(_c: Vector2i) -> bool:
	return false

func test_each_blueprint_makes_a_working_venue_with_two_stands() -> void:
	for name in ["court", "pitch", "ring"]:
		var bm := _build(name)
		var found := VenueModel.find_venues(bm.placed, bm.under)
		check_eq(found.size(), 1)
		check_eq(found[0]["type"], name)
		check(found[0]["valid"], "%s is complete" % name)
		check_eq(found[0]["stands"].size(), 2)

func test_a_station_without_surface_is_unfinished() -> void:
	var placed := {Vector2i(0, 0): "hoop", Vector2i(0, 1): "court_floor", Vector2i(5, 5): "court_floor"}
	var v := VenueModel.judge(placed, {}, Vector2i(0, 0))
	check(not v["valid"] and v["cells"].size() == 1 and v["missing"] == 8)
	check(VenueModel.judge(placed, {}, Vector2i(5, 5)).is_empty())

func test_a_station_may_stand_on_its_surface_and_survives_saving() -> void:
	var bm := BuildModel.new(DataDB.load_json("build"))
	var bag := Inventory.new()
	for id in ["wood", "stone", "fibre"]:
		bag.add(id, 99)
	check_eq(bm.place(Vector2i.ZERO, "turf", 9.0, false, bag), "")
	check_eq(bm.place(Vector2i.ZERO, "goal", 9.0, false, bag), "")
	var again := BuildModel.new(DataDB.load_json("build"))
	again.from_dict(bm.to_dict())
	check_eq(again.placed[Vector2i.ZERO], "goal")
	check_eq(again.under[Vector2i.ZERO], "turf")

func test_match_day_hours_week_and_takings() -> void:
	check_eq(VenueModel.why_not_match(10, 12.0, 0, 0, 80.0), "")
	check_eq(VenueModel.why_not_match(10, 12.0, 5, 0, 80.0), "week")
	check_eq(VenueModel.why_not_match(12, 12.0, 5, 0, 80.0), "")
	check_eq(VenueModel.why_not_match(1, 7.0, 0, 0, 80.0), "early")
	check_eq(VenueModel.why_not_match(1, 20.0, 0, 0, 80.0), "dark")
	check_eq(VenueModel.why_not_match(1, 20.0, 0, 2, 80.0), "")
	check_eq(VenueModel.why_not_match(1, 12.0, 0, 0, 5.0), "tired")
	check_eq(VenueModel.takings("court", 0, 0.0), 40)
	check(VenueModel.takings("court", 2, 0.0) > VenueModel.takings("court", 0, 0.0))
	check(VenueModel.takings("court", 2, 1.0) > VenueModel.takings("court", 2, 0.0))
	check_eq(VenueModel.takings("pitch", 6, 1.0), VenueModel.takings("pitch", 20, 1.0))

func test_walking_knocks_the_ball_on_and_it_comes_to_rest() -> void:
	var b := KickBall.new()
	b.kind = 1
	b.reset(Vector2(100, 100))
	check(not b.push(Vector2(100, 160), Vector2(0, -80)), "out of reach")
	check(not b.push(Vector2(90, 100), Vector2(-80, 0)), "walking away")
	check(b.push(Vector2(90, 100), Vector2(80, 0)))
	check(b.vel.x > 80.0 and b.z == 0.0)
	for i in 600:
		b.step(1.0 / 60.0, _never, _never)
	check(b.resting() and b.pos.x > 150.0 and b.pos.x < 320.0, "rolled to %s" % b.pos)

func test_running_kicks_it_harder_and_into_the_air() -> void:
	var walk := KickBall.new()
	var run := KickBall.new()
	for b: KickBall in [walk, run]:
		b.kind = 1
		b.reset(Vector2.ZERO)
	walk.push(Vector2(-10, 0), Vector2(80, 0))
	run.push(Vector2(-10, 0), Vector2(160, 0))
	check(run.vel.x > walk.vel.x and run.vz > 0.0)
	var peak := 0.0
	var bounced := false
	for i in 120:
		bounced = run.step(1.0 / 60.0, _never, _never) == "bounce" or bounced
		peak = maxf(peak, run.z)
	check(peak > 8.0 and bounced)

func test_ball_comes_back_off_a_wall_and_never_enters_it() -> void:
	var b := KickBall.new()
	b.kind = 0
	b.reset(Vector2(16, 16))
	b.vel = Vector2(200, 0)
	var wall := func(c: Vector2i) -> bool: return c.x >= 3
	var hit := false
	for i in 120:
		hit = b.step(1.0 / 60.0, wall, _never) == "wall" or hit
		check(b.pos.x <= 96.0 - KickBall.RADIUS + 0.01)
	check(hit and b.pos.x < 80.0)

func test_goal_only_through_the_front() -> void:
	var goal := func(c: Vector2i) -> bool: return c == Vector2i(0, 0)
	var front := KickBall.new()
	front.reset(Vector2(16, 80))
	front.vel = Vector2(0, -200)
	var scored := false
	for i in 60:
		scored = front.step(1.0 / 60.0, _never, goal) == "goal" or scored
	check(scored)
	var side := KickBall.new()
	side.reset(Vector2(80, 16))
	side.vel = Vector2(-200, 0)
	for i in 60:
		check(side.step(1.0 / 60.0, _never, goal) != "goal")
	check(side.pos.x >= 32.0)

func test_frame_rate_does_not_change_where_it_stops() -> void:
	var stops := []
	for fps in [30.0, 144.0]:
		var b := KickBall.new()
		b.kind = 1
		b.reset(Vector2.ZERO)
		b.vel = Vector2(180, 40)
		b.vz = 90.0
		for i in int(fps * 6.0):
			b.step(1.0 / fps, _never, _never)
		stops.append(b.pos)
	check(stops[0].distance_to(stops[1]) < 3.0, "%s" % [stops])

func test_every_build_cost_is_a_real_item() -> void:
	var items: Dictionary = DataDB.load_json("items")
	var defs: Dictionary = DataDB.load_json("build")
	for piece in BuildModel.PIECES:
		check(defs.has(piece), "%s has a definition" % piece)
		for id in defs[piece].cost:
			check(items.has(id), "%s costs a real item: %s" % [piece, id])
