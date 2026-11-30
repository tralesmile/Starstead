extends BaseTest

const DT := 1.0 / 60.0

func _settle(s: Dictionary, blocked: Callable = Callable()) -> Dictionary:
	for i in 600:
		s = PropPhysics.step(s, DT, blocked)
		if not PropPhysics.moving(s):
			break
	return s

func _ram(kind: String, speed: float) -> Dictionary:
	return PropPhysics.hit(PropPhysics.rest(kind, Vector2(32, 3)), Vector2.ZERO, 0.0, Vector2(speed, 0), 29.0, 16.0)

func test_a_clear_car_touches_nothing() -> void:
	var r := PropPhysics.hit(PropPhysics.rest("cone", Vector2(80, 0)), Vector2.ZERO, 0.0, Vector2(200, 0), 29.0, 16.0)
	check(not r["struck"], "out of reach")
	check_eq(r["car_factor"], 1.0, "no slowdown")

func test_footprint_turns_with_the_car() -> void:
	check(not PropPhysics.overlap(Vector2(0, 30), 5.0, Vector2.ZERO, 0.0, 29.0, 16.0).size() > 0, "beside an east-bound car")
	check(PropPhysics.overlap(Vector2(0, 30), 5.0, Vector2.ZERO, PI * 0.5, 29.0, 16.0).size() > 0, "ahead of a south-bound one")

func test_light_things_fly_further_and_slow_the_car_less() -> void:
	var cone := _ram("cone", 200.0)
	var crate := _ram("crate", 200.0)
	check(cone["struck"] and crate["struck"], "both struck")
	var a := _settle(cone["state"])
	var b := _settle(crate["state"])
	check((a["pos"] as Vector2).x > (b["pos"] as Vector2).x + 20.0, "cone goes further")
	check(float(cone["car_factor"]) > float(crate["car_factor"]), "crate costs more speed")
	check(float(crate["car_factor"]) >= 0.7, "never a dead stop")
	check(a["down"] and b["down"], "both go over")

func test_a_hit_leaves_the_car_clear_and_the_prop_ahead() -> void:
	var r := _ram("bin", 150.0)
	check(PropPhysics.overlap(r["state"]["pos"], 6.9, Vector2.ZERO, 0.0, 29.0, 16.0).is_empty(), "pushed out of the bodywork")
	check((r["state"]["vel"] as Vector2).x > 150.0, "leaves faster than the car")
	var again := PropPhysics.hit(r["state"], Vector2.ZERO, 0.0, Vector2(150, 0), 29.0, 16.0)
	check(not again["struck"], "not hit twice for one contact")

func test_a_crawl_only_nudges_it() -> void:
	var r := _ram("cone", 8.0)
	check(not r["struck"], "no clatter")
	check(not bool(r["state"]["down"]), "stays upright")

func test_it_lands_skids_and_stops() -> void:
	var s := _settle(_ram("cone", 220.0)["state"])
	check(not PropPhysics.moving(s), "comes to rest")
	check_eq(s["z"], 0.0, "on the ground")
	check_eq(s["spin"], 0.0, "stops turning")

func test_it_bounces_off_a_wall_and_never_enters_it() -> void:
	var wall := func(p: Vector2) -> bool: return p.x > 70.0
	var s: Dictionary = _ram("cone", 250.0)["state"]
	var back := false
	for i in 400:
		s = PropPhysics.step(s, DT, wall)
		check((s["pos"] as Vector2).x <= 70.0, "stays outside the wall")
		back = back or (s["vel"] as Vector2).x < 0.0
	check(back, "rebounds")

func test_the_city_only_rights_it_out_of_sight() -> void:
	var s := _settle(_ram("bin", 180.0)["state"])
	s["idle"] = PropPhysics.RIGHT_AFTER + 1.0
	check(not PropPhysics.may_right(s, s["pos"]), "not while you watch")
	check(PropPhysics.may_right(s, Vector2(5000, 0)), "once you are gone")
	s["idle"] = 1.0
	check(not PropPhysics.may_right(s, Vector2(5000, 0)), "not straight away")

func test_layout_is_on_open_pavement_away_from_doors() -> void:
	var blocked := CityFolk.blocked_cells()
	var doors := {}
	for b in CityModel.buildings():
		doors[b["door"]] = true
	var seen: Array = PropPhysics.layout()
	check(seen.size() >= 15, "enough to notice")
	for p in seen:
		var c := Vector2i((p["pos"] as Vector2 / 32.0).floor())
		check(CityModel.is_sidewalk(c), "pavement %s" % c)
		check(not blocked.has(c), "free cell %s" % c)
		check(not doors.has(c), "not in a doorway %s" % c)
