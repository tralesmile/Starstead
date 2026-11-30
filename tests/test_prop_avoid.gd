extends BaseTest

const DT := 1.0 / 60.0

func _obs(at: Vector2, radius: float = 7.0) -> Dictionary:
	return {"pos": at, "radius": radius}

func _walk(obstacles: Array, free: Callable = Callable(), y: float = 0.0, speed: float = CityFolk.SPEED) -> Dictionary:
	## Walk east along y from x = -80 to 120, steering; returns what happened.
	var e := {}
	var base := Vector2(-80, y)
	var prev := base
	var out := {"max": 0.0, "near": INF, "jump": 0.0, "flips": 0, "end": Vector2.ZERO, "sides": [], "blocked": 0, "first": 0.0}
	var last_sign := 0.0
	while base.x < 120.0:
		base.x += speed * DT
		var off := PropAvoid.steer(e, base, Vector2.RIGHT, obstacles, DT, free)
		var pos := base + off
		if free.is_valid() and not bool(free.call(pos)):
			out["blocked"] += 1
		out["jump"] = maxf(out["jump"], pos.distance_to(prev))
		prev = pos
		out["max"] = maxf(out["max"], off.length())
		for o in obstacles:
			out["near"] = minf(out["near"], pos.distance_to(o["pos"]) - float(o["radius"]))
		if absf(off.y) > 0.5:
			if last_sign != 0.0 and signf(off.y) != last_sign:
				out["flips"] += 1
			last_sign = signf(off.y)
	out["end"] = e["off"]
	out["side_y"] = last_sign
	return out

func test_goes_round_a_prop_and_comes_back() -> void:
	var r := _walk([_obs(Vector2(0, 2))])
	check(r["max"] > 8.0, "sidesteps")
	check(r["near"] > 3.0, "clears the prop %s" % r["near"])
	check(r["side_y"] < 0.0, "passes on the side away from it")
	check((r["end"] as Vector2).length() < 0.01, "back on the path")
	check(r["jump"] < (CityFolk.SPEED + PropAvoid.SLEW) * DT + 0.01, "no teleport")
	check_eq(r["flips"], 0, "never changes its mind")

func test_dead_ahead_prefers_the_right_without_jitter() -> void:
	var r := _walk([_obs(Vector2(0, 0))])
	check(r["side_y"] > 0.0, "walking east, right is south")
	check_eq(r["flips"], 0)

func test_a_clear_lane_is_left_alone() -> void:
	var r := _walk([_obs(Vector2(0, 30))])
	check_eq(r["max"], 0.0)

func test_never_onto_blocked_cells() -> void:
	var wall := func(p: Vector2) -> bool: return p.y < 4.0   # only north (and the line itself) is open
	var r := _walk([_obs(Vector2(0, 0))], wall)
	check_eq(r["blocked"], 0)
	check(r["side_y"] < 0.0, "takes the open side")

func test_boxed_in_walks_straight_on_without_shaking() -> void:
	var alley := func(p: Vector2) -> bool: return absf(p.y) < 3.0
	var r := _walk([_obs(Vector2(0, 1))], alley)
	check_eq(r["blocked"], 0)
	check(r["max"] < 3.0, "no room: no sidestep")
	check_eq(r["flips"], 0)

func test_a_row_of_props_is_passed_in_one_move() -> void:
	var row := [_obs(Vector2(0, -2), 5.0), _obs(Vector2(4, 11), 5.0), _obs(Vector2(20, -1), 5.0)]
	var r := _walk(row)
	check_eq(r["flips"], 0)
	check(r["near"] > 2.0, "does not dodge one into the next %s" % r["near"])

func test_runners_also_get_round() -> void:
	var e := {}
	var base := Vector2(-80, 0)
	var near := INF
	while base.x < 60.0:
		base.x += 66.0 * DT
		var pos := base + PropAvoid.steer(e, base, Vector2.RIGHT, [_obs(Vector2(0, 1))], DT, Callable(), PropAvoid.SLEW * 2.2)
		near = minf(near, pos.distance_to(Vector2(0, 1)))
	check(near > 9.0, "clear at a run %s" % near)

func test_ease_offset_holds_rather_than_enter_a_wall() -> void:
	var wall := func(p: Vector2) -> bool: return p.y < 10.0
	var off := PropAvoid.ease_offset(Vector2.ZERO, Vector2(0, 9.9), Vector2(0, 20), DT, PropAvoid.SLEW, wall)
	check_eq(off, Vector2(0, 9.9))

func test_flying_props_are_not_steered_round() -> void:
	var s := PropPhysics.rest("bin", Vector2.ZERO)
	var standing := PropAvoid.obstacle(s)
	s["down"] = true
	check(float(PropAvoid.obstacle(s)["radius"]) > float(standing["radius"]), "a lying one is wider")
	s["z"] = 12.0
	check(PropAvoid.obstacle(s).is_empty())
