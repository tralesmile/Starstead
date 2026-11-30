extends BaseTest

const DT := 1.0 / 60.0
const VEL := Vector2(150, 0)

func _run(id: String, free: Callable = Callable(), gap: float = 5.0, delta: float = DT) -> Dictionary:
	## Play a whole dodge with the car parked where it was first seen; collects what happened.
	var who := Vector2(AnimalDodge.profile(id)["look"] * 70.0 + 30.0, gap)
	var st := AnimalDodge.start(id, who, Vector2.ZERO, VEL, free)
	var out := {"from": who, "end": who, "top": 0.0, "takeoffs": 0, "lands": 0, "time": 0.0, "first_move": -1.0,
		"first_land": who, "first_land_t": -1.0, "path": [], "done": false}
	if st.is_empty():
		return out
	for i in 900:
		var r := AnimalDodge.step(st, delta, free)
		out["time"] += delta
		out["path"].append(r["pos"])
		out["top"] = maxf(out["top"], r["height"])
		out["takeoffs"] += 1 if r["takeoff"] else 0
		if r["landed"]:
			out["lands"] += 1
			if out["first_land_t"] < 0.0:
				out["first_land_t"] = out["time"]
				out["first_land"] = r["pos"]
		if out["first_move"] < 0.0 and (r["pos"] as Vector2).distance_to(who) > 0.5:
			out["first_move"] = out["time"]
		out["end"] = r["pos"]
		if r["done"]:
			out["done"] = true
			break
	return out

func test_every_species_has_a_profile_and_finishes() -> void:
	var data: Dictionary = DataDB.load_json("animals")["animals"]
	for id in data:
		check(AnimalDodge.PROFILES.has(id), "no profile for %s" % id)
	for id in AnimalDodge.PROFILES:
		var r := _run(id)
		check(r["done"], "%s finishes" % id)
		check_eq(r["takeoffs"], 1, id)
		check(r["lands"] >= 1, "%s lands" % id)

func test_first_jump_clears_the_bodywork_from_any_gap() -> void:
	for id in AnimalDodge.PROFILES:
		for gap in [0.5, 8.0, 18.0, 26.0]:
			var r := _run(id, Callable(), gap)
			check(absf((r["first_land"] as Vector2).y) >= CarBody.HALF_WID + 4.0, "%s gap %s lands at %s" % [id, gap, r["first_land"]])

func test_slow_or_receding_cars_are_ignored() -> void:
	for id in AnimalDodge.PROFILES:
		check(AnimalDodge.start(id, Vector2(60, 0), Vector2.ZERO, Vector2(50, 0)).is_empty(), "crawl " + id)
		check(AnimalDodge.start(id, Vector2(-60, 0), Vector2.ZERO, VEL).is_empty(), "behind " + id)

func test_deer_notice_early_and_boar_holds_its_ground() -> void:
	var who := Vector2(120, 5)
	check(not AnimalDodge.threat("deer", who, Vector2.ZERO, VEL).is_empty())
	check(AnimalDodge.threat("boar", who, Vector2.ZERO, VEL).is_empty(), "boar waits")
	check(not AnimalDodge.threat("boar", Vector2(70, 5), Vector2.ZERO, VEL).is_empty())

func test_cows_and_sheep_react_late() -> void:
	var rabbit: float = _run("rabbit")["first_move"]
	check(float(_run("cow")["first_move"]) > 0.38, "cow dithers")
	check(float(_run("sheep")["first_move"]) > 0.27, "sheep dithers")
	check(rabbit < 0.05, "rabbit is off at once %s" % rabbit)

func test_heights_and_air_time_differ_by_species() -> void:
	var chicken := _run("chicken")
	check(chicken["top"] > 22.0, "chicken goes high")
	check(float(chicken["first_land_t"]) > 0.75, "and floats")
	check(float(_run("rabbit")["top"]) < 9.0, "rabbit stays low")
	check(float(_run("cow")["top"]) < 2.0, "cow keeps its feet")
	check(float(_run("deer")["top"]) > 18.0, "deer bounds")
	var s := AnimalDodge.shape("chicken", 0)
	check(AnimalDodge.height(s, 0.3) > AnimalDodge.height(s, 0.7), "early peak, long fall")
	check_eq(AnimalDodge.height(s, 0.0), 0.0)
	check_eq(AnimalDodge.height(s, 1.0), 0.0)

func test_rabbit_zig_zags_in_quick_hops() -> void:
	var who := Vector2(90, 5)
	var st := AnimalDodge.start("rabbit", who, Vector2.ZERO, VEL)
	var landings: Array = [who]
	for i in 200:
		var r := AnimalDodge.step(st, DT)
		if r["landed"]:
			landings.append(r["pos"])
	check_eq(landings.size(), 6)
	var turns: Array = []
	for i in range(2, landings.size()):
		var a: Vector2 = landings[i - 1] - landings[i - 2]
		var b: Vector2 = landings[i] - landings[i - 1]
		if i >= 3:
			turns.append(signf(a.angle_to(b)))
	for i in range(1, turns.size()):
		check(turns[i] == -turns[i - 1], "alternates %s" % [turns])
	check((landings[-1] as Vector2).y > CarBody.HALF_WID + 20.0, "ends well off the line")

func test_deer_keeps_fleeing_and_cow_does_not() -> void:
	var deer := _run("deer")
	var cow := _run("cow")
	check_eq(deer["lands"], 3)
	check((deer["end"] as Vector2).distance_to(deer["from"]) > 250.0, "deer got far %s" % deer["end"])
	check((cow["end"] as Vector2).distance_to(cow["from"]) < 50.0, "cow only side-steps")

func test_flight_slows_down() -> void:
	for id in ["rabbit", "deer", "chicken", "sheep"]:
		check(AnimalDodge.run_speed(id, 0.5) < AnimalDodge.run_speed(id, 0.0), id)
	var path: Array = _run("deer")["path"]
	var steps: Array = []
	for i in range(1, path.size()):
		var d: float = (path[i] as Vector2).distance_to(path[i - 1])
		if d > 0.0:
			steps.append(d)
	check(steps[-1] < 0.6, "last stride is slow %s" % steps[-1])

func test_never_crosses_or_lands_on_solid_ground() -> void:
	# a thin fence 40 px to one side, water far to the other: no sample may ever be beyond either
	var pen := func(p: Vector2) -> bool: return p.y < 40.0 and p.y > -75.0 and p.x < 260.0
	for id in AnimalDodge.PROFILES:
		for gap in [-12.0, 0.5, 14.0]:
			for p in _run(id, pen, gap)["path"]:
				check(pen.call(p), "%s gap %s escaped to %s" % [id, gap, p])
	var fence := func(p: Vector2) -> bool: return not (p.y > 30.0 and p.y < 38.0)
	check(not AnimalDodge.path_free(Vector2(0, 0), Vector2(0, 70), fence), "cannot jump a thin fence")

func test_boxed_in_animal_stays() -> void:
	var boxed := func(_p: Vector2) -> bool: return false
	check(AnimalDodge.start("deer", Vector2(90, 5), Vector2.ZERO, VEL, boxed).is_empty())

func test_long_frames_give_the_same_journey() -> void:
	for id in ["rabbit", "deer", "chicken"]:
		var a: Vector2 = _run(id, Callable(), 5.0, DT)["end"]
		var b: Vector2 = _run(id, Callable(), 5.0, 0.1)["end"]
		check(a.distance_to(b) < 6.0, "%s %s vs %s" % [id, a, b])

func test_bumper_eases_a_grounded_animal_aside() -> void:
	var p := Vector2(10, 4)
	for i in 30:
		p = AnimalDodge.shove(p, Vector2.ZERO, 0.0, DT)
	check(not CarBody.in_footprint(p, 0.0, AnimalDodge.SHOVE_GROW - 0.1), "pushed clear %s" % p)
	check(p.y > 0.0, "own side")
	check_eq(AnimalDodge.shove(Vector2(80, 0), Vector2.ZERO, 0.0, DT), Vector2(80, 0))
	var walled := func(q: Vector2) -> bool: return q.y <= 4.0
	check(AnimalDodge.shove(Vector2(10, 4), Vector2.ZERO, 0.0, DT, walled).y < 4.0, "other side when walled")

func test_nudge_carries_the_dodge_along() -> void:
	var st := AnimalDodge.start("cow", Vector2(90, 5), Vector2.ZERO, VEL)
	var to: Vector2 = st["to"]
	AnimalDodge.nudge(st, Vector2(0, 3))
	check_eq(st["to"], to + Vector2(0, 3))
	check_eq(st["pos"], Vector2(90, 8))
