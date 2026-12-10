extends BaseTest
## Run 112: on the avenue a faster driver goes round a slower car that is moving, then cuts back in.

func test_pass_run_kinematics() -> void:
	check_eq(CityTraffic.pass_run(90.0, 100.0, 90.0), INF, "barely faster: not worth it")
	var run := CityTraffic.pass_run(90.0, 140.0, 70.0)
	var t := (90.0 + CityTraffic.MOVING_TAIL) / 70.0
	check(absf(run - 140.0 * t) < 0.01, "travels v_pass * t")
	check(absf((run) - (90.0 + 70.0 * t + CityTraffic.MOVING_TAIL)) < 0.01, "ends MOVING_TAIL ahead of where the slow car got to")
	check(CityTraffic.pass_run(90.0, 160.0, 70.0) < run, "a bigger speed gap passes in less road")
	var slow_start := CityTraffic.pass_run(90.0, 140.0, 70.0, 60.0)
	check(slow_start > run, "starting slow needs more road than starting at full speed")
	# integrate the same pass numerically: speed up at ACCEL from 60 to 140, stop when MOVING_TAIL ahead
	var me := 0.0
	var him := 90.0
	var v := 60.0
	var h := 1.0 / 1000.0
	while me < him + CityTraffic.MOVING_TAIL:
		v = minf(v + CityTraffic.ACCEL * h, 140.0)
		me += v * h
		him += 70.0 * h
	check(absf(me - slow_start) < 1.5, "closed form matches a numeric run (%.1f vs %.1f)" % [slow_start, me])
	check(CityTraffic.sight_needed(run, 140.0) > run + CityTraffic.MOVING_RAMP, "must also see the oncoming car's closing distance")

## The longest junction-free stretch of a route: [s_start, s_end].
func _stretch(sim: CityTraffic, ri: int) -> Array:
	var cuts: Array = [0.0]
	for j in sim.routes[ri]["juncs"]:
		cuts.append(float(j["s0"]) - 20.0)
		cuts.append(float(j["s1"]) + 20.0)
	cuts.append(float(sim.routes[ri]["len"]))
	var best := [0.0, 0.0]
	for i in range(0, cuts.size() - 1, 2):
		if float(cuts[i + 1]) - float(cuts[i]) > float(best[1]) - float(best[0]):
			best = [float(cuts[i]), float(cuts[i + 1])]
	return best

## A fast car 90 px behind a slow van on the avenue. Returns {sim, fast, slow}.
func _setup(oncoming: bool) -> Dictionary:
	var sim := CityTraffic.new()
	var ri := sim.route_index("ave_north")
	var st := _stretch(sim, ri)
	var s0 := float(st[0]) + 75.0   # past the fade-in at the route start
	var slow := sim.spawn(2, ri, s0 + 90.0, 60.0, "van")
	var fast := sim.spawn(1, ri, s0, 130.0, "sedan")
	if fast.is_empty():   # spawn refuses within SPAWN_CLEAR: place by hand
		fast = {"id": 1, "route": ri, "s": s0, "speed": 60.0, "cruise": 130.0, "pos": sim.pose(ri, s0)["pos"], "heading": sim.pose(ri, s0)["heading"], "blocked": 0.0, "why": "", "stall": 0.0, "style": "sedan", "pass": {}}
		sim.cars.append(fast)
	fast["speed"] = 60.0
	if oncoming:
		var so := sim.route_index("ave_south")
		var at: Vector2 = sim.pose(ri, s0 + 380.0)["pos"]
		var best_s := 0.0
		var best_d := INF
		var s := 0.0
		while s < float(sim.routes[so]["len"]):
			var dd: float = (sim.pose(so, s)["pos"] as Vector2).distance_to(at)
			if dd < best_d:
				best_d = dd
				best_s = s
			s += 4.0
		var on := {"id": 3, "route": so, "s": best_s, "speed": 0.0, "cruise": 0.0, "pos": sim.pose(so, best_s)["pos"], "heading": sim.pose(so, best_s)["heading"], "blocked": 0.0, "why": "", "stall": 999.0, "style": "sedan", "pass": {}}
		sim.cars.append(on)
	return {"sim": sim, "fast": fast, "slow": slow, "ri": ri, "end": float(st[1])}

func _run(a: Dictionary, fps: float, secs: float) -> Dictionary:
	var sim: CityTraffic = a["sim"]
	var fast: Dictionary = a["fast"]
	var slow: Dictionary = a["slow"]
	var passed := false
	var closest := INF
	var off_road := 0
	for i in int(secs * fps):
		sim.step(1.0 / fps, [], [])
		if not sim.cars.has(fast) or not sim.cars.has(slow):
			break
		passed = passed or not (fast["pass"] as Dictionary).is_empty()
		closest = minf(closest, (fast["pos"] as Vector2).distance_to(slow["pos"]))
		if not CityTraffic.on_road(fast["pos"]):
			off_road += 1
	return {"passed": passed, "ahead": float(fast["s"]) - float(slow["s"]), "closest": closest, "off_road": off_road, "back_in": (fast["pass"] as Dictionary).is_empty()}

func test_fast_car_overtakes_a_slow_van_on_the_avenue() -> void:
	var a := _setup(false)
	check(float(a["end"]) - float(a["fast"]["s"]) > 290.0, "a long enough straight to try (%d px)" % int(float(a["end"]) - float(a["fast"]["s"])))
	var r := _run(a, 30.0, 6.0)
	check(r["passed"], "it pulled out")
	check(float(r["ahead"]) > 0.0, "and got ahead of the van (%.0f)" % float(r["ahead"]))
	check(r["back_in"], "and is back in its own lane")
	check(float(r["closest"]) > 34.0, "never touched the van (%.0f px)" % float(r["closest"]))
	check_eq(int(r["off_road"]), 0, "stayed on the asphalt")
	var sim: CityTraffic = a["sim"]
	var first: Dictionary = sim.routes[int(a["ri"])]["juncs"][0]
	check(float(a["fast"]["s"]) > float(first["s1"]) + CityTraffic.TAIL, "went through the first crossing")
	check(sim.holder.get(int(first["i"]), -1) != 1, "the crossing taken for the pass is let go afterwards")

func test_no_pass_into_oncoming_traffic() -> void:
	var a := _setup(true)
	var r := _run(a, 30.0, 4.0)
	check(not (a["sim"] as CityTraffic).holder.values().has(1), "no crossing taken for a pass that never starts")
	check(not r["passed"], "a car standing in the other lane ahead keeps it behind the van")
	check(float(r["ahead"]) < 0.0, "still behind")

func test_pass_is_frame_rate_independent() -> void:
	var lo := _run(_setup(false), 30.0, 6.0)
	var hi := _run(_setup(false), 120.0, 6.0)
	check(lo["passed"] and hi["passed"], "passes at both rates")
	check(absf(float(lo["ahead"]) - float(hi["ahead"])) < 12.0, "ends in nearly the same place (%.1f vs %.1f)" % [float(lo["ahead"]), float(hi["ahead"])])
