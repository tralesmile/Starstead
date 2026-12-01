extends BaseTest

func _m() -> StoryModel:
	var m := StoryModel.new(DataDB.load_json("story"))
	for q in m.quests:
		for s in q["steps"]:
			if s["id"] == FinaleSpots.LIGHT_STEP:
				return m
			m.done[s["id"]] = true
	return m

func test_finale_chain() -> void:
	var m := _m()
	check_eq(m.active()["step"]["id"], FinaleSpots.LIGHT_STEP)
	check_eq(m.notify("claim_mine").size(), 0, "pages come in order")
	check_eq(m.notify("claim_light").size(), 1)
	check_eq(m.notify("claim_mine").size(), 1)
	check_eq(m.active()["step"]["id"], FinaleSpots.LAUNCH_STEP)
	check_eq(m.current_act(), "Act 2: Earth City")
	check_eq(m.notify("launch_seen").size(), 1)
	check_eq(m.active()["step"]["id"], "ship_site", "Act 3 goes straight on to your own rocket")
	check_eq(m.current_act(), "Act 3: The Moon")

func test_spots_are_reachable() -> void:
	var c := FinaleSpots.LIGHT_CELL
	check(HarbourModel.is_quay(c), "the tin lies on the pier")
	for p in HarbourModel.props():
		check(p["cell"] != c, "no prop on the tin")
	var blocked := VanceYard.solid_cells()
	check(not blocked.has(FinaleSpots.WATCH_CENTRE), "you can stand at the watching spot")
	check(not blocked.has(FinaleSpots.ROCKET_CELL))
	check(VanceYard.PAD.has_point(FinaleSpots.ROCKET_CELL), "test rocket stands on the pad")
	check(FinaleSpots.can_watch(FinaleSpots.cell_centre(VanceYard.GATE[1])), "the gate itself counts")
	check(CaveModel.MAX_FLOOR >= FinaleSpots.MINE_FLOOR)
	check(not FinaleSpots.mine_found(2))
	check(FinaleSpots.mine_found(4))

func test_launch_waits_for_the_right_moment() -> void:
	var at := FinaleSpots.cell_centre(FinaleSpots.WATCH_CENTRE)
	check_eq(FinaleSpots.launch_blocker(at, 20.9, false, false), "early")
	check_eq(FinaleSpots.launch_blocker(at, 21.0, false, false), "")
	check_eq(FinaleSpots.launch_blocker(at, 1.5, false, false), "")
	check_eq(FinaleSpots.launch_blocker(at, 6.0, false, false), "early")
	check_eq(FinaleSpots.launch_blocker(at, 22.0, true, false), "driving")
	check_eq(FinaleSpots.launch_blocker(at, 22.0, false, true), "wanted")
	check_eq(FinaleSpots.launch_blocker(at + Vector2(900, 0), 22.0, false, false), "far")

func test_rocket_holds_then_climbs_faster() -> void:
	check_eq(LaunchMath.altitude_at(LaunchMath.RELEASE - 0.05), 0.0, "clamps hold")
	check(LaunchMath.accel(LaunchMath.RELEASE + 0.1) > 10.0, "thrust beats gravity")
	check(LaunchMath.accel(LaunchMath.RELEASE + 5.0) > LaunchMath.accel(LaunchMath.RELEASE + 1.0), "lighter = faster")
	var prev := 0.0
	var prev_step := 0.0
	for i in range(1, 12):
		var a := LaunchMath.altitude_at(LaunchMath.RELEASE + i * 0.5)
		check(a - prev >= prev_step, "speeding up")
		prev_step = a - prev
		prev = a
	check(LaunchMath.altitude_at(LaunchMath.LENGTH - 3.0) > LaunchMath.GONE_ALT, "gone before the camera comes home")
	check(LaunchMath.mass(100.0) >= LaunchMath.DRY_MASS)

func test_climb_is_frame_rate_safe() -> void:
	var a := {"alt": 0.0, "vel": 0.0}
	var b := {"alt": 0.0, "vel": 0.0}
	for i in 100:
		LaunchMath.climb(a, i * 0.1, 0.1)
	for i in 600:
		LaunchMath.climb(b, i / 60.0, 1.0 / 60.0)
	check(absf(a["alt"] - b["alt"]) < 2.0, "10 fps and 60 fps agree: %s %s" % [a["alt"], b["alt"]])

func test_shake_falls_with_distance_and_height() -> void:
	var t := LaunchMath.RELEASE
	check(LaunchMath.shake(2.0, 0.0, 0.0) == 0.0, "quiet countdown")
	check(LaunchMath.shake(t, 0.0, 0.0) > LaunchMath.shake(t, 0.0, 400.0))
	check(LaunchMath.shake(t, 0.0, 0.0) > LaunchMath.shake(t, 600.0, 0.0))
	check(LaunchMath.shake(t, 0.0, 0.0) <= LaunchMath.SHAKE_MAX)

func test_smoke_rolls_out_and_stays_above_ground() -> void:
	var p := LaunchMath.puff(0.0, 1.0, 1.0)
	var v0: float = (p["vel"] as Vector2).x
	var alive := true
	var steps := 0
	while alive and steps < 1000:
		alive = LaunchMath.step_puff(p, 0.0, 0.05)
		check((p["pos"] as Vector2).y <= 0.0, "never under the pad")
		steps += 1
	check((p["pos"] as Vector2).x > 60.0, "blast rolls sideways")
	check((p["vel"] as Vector2).x < v0 * 0.1, "drag stops it")
	check(steps < 1000, "puffs die")
	check(LaunchMath.puff_alpha(p) <= 0.01)
	var air := LaunchMath.puff(500.0, 1.0, 0.5)
	check((air["vel"] as Vector2).y > 50.0, "in the air the exhaust is thrown down")

func test_camera_goes_and_comes_back() -> void:
	check_eq(LaunchMath.camera_blend(0.0), 0.0)
	check_eq(LaunchMath.camera_blend(8.0), 1.0)
	check(LaunchMath.camera_blend(LaunchMath.LENGTH) < 0.01)
	check(LaunchMath.camera_rise(2000.0) <= 110.0)
