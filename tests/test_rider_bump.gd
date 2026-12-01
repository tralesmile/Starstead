extends BaseTest
## Cross-country bumping (RiderBump): soft bodies, the weighted shove, hops, and seeded full races.

const DT := 1.0 / 60.0

## A rival well past the standing start, on the top straight, running at race pace.
func _runner(i: int, dist: float) -> Dictionary:
	var r := CrossCountry.rider(i)
	r["dist"] = dist
	r["spd"] = 160.0
	return r

func _me(pos: Vector2, vel: Vector2, hop: float = 0.0, mass: float = 450.0) -> Dictionary:
	return {"pos": pos, "vel": vel, "hop": hop, "mass": mass}

func test_footprint_and_hops() -> void:
	check(RiderBump.overlap(Vector2.ZERO, Vector2(RiderBump.BODY, 0)) == 0.0, "just touching")
	check(RiderBump.overlap(Vector2.ZERO, Vector2(0, RiderBump.BODY * 0.7)) == 0.0, "shallower north-south")
	check(RiderBump.overlap(Vector2.ZERO, Vector2(10, 0)) > RiderBump.BODY - 11.0, "deep")
	check(RiderBump.passes_over(HopMath.PEAK, 0.0) and RiderBump.passes_over(0.0, HopMath.PEAK), "over the top, either way")
	check(not RiderBump.passes_over(0.0, 0.0) and not RiderBump.passes_over(HopMath.PEAK, HopMath.PEAK), "level bodies touch")

func test_nobody_overlaps_at_the_start_line() -> void:
	var ll := CrossCountry.lap_length()
	var spots: Array = [CrossCountry.start_pos() + Vector2(-10, 4)]
	var riders: Array = []
	for i in CrossCountry.RIVALS.size():
		riders.append(CrossCountry.rider(i))
		spots.append(CrossCountry.rider_pos(riders[i], ll))
	for a in spots.size():
		for b in range(a + 1, spots.size()):
			check(RiderBump.overlap(spots[a], spots[b]) == 0.0, "%d and %d at the line" % [a, b])
	var res := RiderBump.step(riders, _me(spots[0], Vector2.ZERO), ll, DT)
	check((res["hits"] as Array).is_empty() and res["push"] == Vector2.ZERO, "a quiet start")

func test_heavier_mount_pushes_more() -> void:
	check(absf(RiderBump.share(450.0, 450.0) - 0.5) < 0.001, "even")
	var ll := CrossCountry.lap_length()
	var knocks: Array = []
	var slides: Array = []
	for mass in [200.0, 450.0, 600.0]:
		var r := _runner(1, 100.0)
		var side: Vector2 = RiderBump.frame(r, ll)[1]
		var at := CrossCountry.rider_pos(r, ll) - side * 12.0
		var res := RiderBump.step([r], _me(at, side * 90.0, 0.0, mass), ll, DT)
		check((res["hits"] as Array).size() == 1, "a real bump at mass %.0f" % mass)
		var k: Vector2 = res["hits"][0]["knock"]
		check(k.dot(-side) > 0.0, "you are pushed away from them")
		knocks.append(k.length())
		slides.append(float(r["off"]))
	check(knocks[0] > knocks[1] and knocks[1] > knocks[2], "the heavier you are, the less you give: %s" % [knocks])
	check(slides[2] > slides[0] and slides[0] > 0.0, "and the further they go: %s" % [slides])

func test_cooldown_and_brushes() -> void:
	var ll := CrossCountry.lap_length()
	var r := _runner(1, 100.0)
	var side: Vector2 = RiderBump.frame(r, ll)[1]
	var fwd: Vector2 = RiderBump.frame(r, ll)[0]
	var brush := RiderBump.step([r], _me(CrossCountry.rider_pos(r, ll) - side * 12.0, fwd * 160.0), ll, DT)
	check((brush["hits"] as Array).is_empty() and (brush["push"] as Vector2).length() > 0.0, "side by side at one pace: a soft push, no bump")
	var count := 0
	for i in 20:
		var res := RiderBump.step([r], _me(CrossCountry.rider_pos(r, ll) - side * 12.0, side * 90.0), ll, DT)
		count += (res["hits"] as Array).size()
	check(count == 1, "one bump per cooldown, got %d" % count)

func test_no_bump_while_hopping_over() -> void:
	var ll := CrossCountry.lap_length()
	for who in 2:
		var r := _runner(1, 100.0)
		if who == 1:
			r["hop"] = HopMath.DUR * 0.5
		var res := RiderBump.step([r], _me(CrossCountry.rider_pos(r, ll) + Vector2(0, 6), Vector2(0, -90), HopMath.PEAK if who == 0 else 0.0), ll, DT)
		check((res["hits"] as Array).is_empty() and res["push"] == Vector2.ZERO and float(r["block"]) == 1.0, "nothing touches (case %d)" % who)

func test_running_into_the_back_costs_the_one_behind() -> void:
	var ll := CrossCountry.lap_length()
	var r := _runner(1, 100.0)
	var fwd: Vector2 = RiderBump.frame(r, ll)[0]
	var res := RiderBump.step([r], _me(CrossCountry.rider_pos(r, ll) - fwd * 22.0, fwd * 230.0), ll, DT)
	check((res["hits"] as Array).size() == 1 and bool(res["hits"][0]["rear"]), "you ran into them")
	check(float(r["slow"]) == 0.0, "they lose nothing")
	r = _runner(1, 100.0)
	res = RiderBump.step([r], _me(CrossCountry.rider_pos(r, ll) + fwd * 22.0, fwd * 40.0), ll, DT)
	check((res["hits"] as Array).size() == 1 and not bool(res["hits"][0]["rear"]), "they ran into you")
	check(float(r["slow"]) > 0.0 and float(r["block"]) < 1.0, "so they are checked")

func test_soft_knock_never_piles_up() -> void:
	var k := Vector2.ZERO
	for i in 10:
		k = RiderBump.soft_knock(k, Vector2(30, 0))
	check(k.is_equal_approx(Vector2(30, 0)), "a floor, not a sum: %s" % k)
	check(RiderBump.soft_knock(Vector2(100, 0), Vector2(30, 0)) == Vector2(100, 0), "a bigger shove is left alone")

func test_rival_steers_round_a_parked_rider_and_comes_home() -> void:
	var ll := CrossCountry.lap_length()
	for i in CrossCountry.RIVALS.size():
		for start in [120.0, ll * 0.2, ll * 0.37, ll * 0.5, ll * 0.76]:
			var r := _runner(i, start)
			var park := CrossCountry.point((start + 220.0) / ll, float(CrossCountry.RIVALS[i]["lane"]))
			var worst := 0.0
			var jump := 0.0
			var widest := 0.0
			var t := 5.0
			while t < 11.0:
				t += DT
				var was := float(r["off"])
				CrossCountry.step_rider(r, 180.0, t, DT, 3, ll)
				RiderBump.step([r], _me(park, Vector2.ZERO), ll, DT)
				jump = maxf(jump, absf(float(r["off"]) - was))
				widest = maxf(widest, absf(float(r["off"])))
				worst = maxf(worst, RiderBump.overlap(CrossCountry.rider_pos(r, ll), park))
			check(float(r["dist"]) > start + 500.0, "rival %d from %.0f gets by" % [i, start])
			check(worst < 9.0, "rival %d from %.0f barely touches: %.1f" % [i, start, worst])
			check(jump < 3.5, "eased, no pop: %.2f px in a step" % jump)
			check(widest > 8.0 and widest <= RiderBump.OFF_MAX, "it moved over: %.1f" % widest)
			check(absf(float(r["off"])) < 1.0, "and came home: %.2f" % float(r["off"]))

func test_two_rivals_on_one_spot_ease_apart() -> void:
	var ll := CrossCountry.lap_length()
	var a := _runner(1, 300.0)
	var b := _runner(2, 300.0)
	a["off"] = 20.0    # both at lane 60
	b["off"] = -20.0
	var jump := 0.0
	for s in 30:
		var was := float(a["off"])
		RiderBump.step([a, b], {}, ll, DT)
		jump = maxf(jump, absf(float(a["off"]) - was))
	check(RiderBump.overlap(CrossCountry.rider_pos(a, ll), CrossCountry.rider_pos(b, ll)) < 6.0, "apart within half a second")
	check(jump < 4.0, "no pop: %.2f" % jump)
	for s in 240:
		RiderBump.step([a, b], {}, ll, DT)
	check(absf(float(a["off"])) < 1.0 and absf(float(b["off"])) < 1.0, "home again")

## A whole race. You ride `lane` at `pace` of your mount's top speed. Returns times, overlaps and bumps.
func _race(bumping: bool, lane: float, pace: float, seed_v: int) -> Dictionary:
	var top := PlayerMath.SPEED * 2.0
	var ll := CrossCountry.lap_length()
	var riders := [CrossCountry.rider(0), CrossCountry.rider(1), CrossCountry.rider(2)]
	var pos := CrossCountry.start_pos() + Vector2(-10, 4)
	var vel := Vector2.ZERO
	var move_v := Vector2.ZERO
	var knock := Vector2.ZERO
	var t := 0.0
	var out := {"done": [], "mine": 0.0, "bumps": 0, "rival_worst": 0.0, "my_worst": 0.0, "my_deep": 0.0, "off": 0.0}
	while t < 120.0:
		t += DT
		var a := pos - CrossCountry.centre()
		var f := fposmod((atan2(a.y / CrossCountry.RY, a.x / CrossCountry.RX) + PI / 2.0) / TAU, 1.0)
		var aim := (CrossCountry.point(f + 0.045, lane) - pos).normalized()
		move_v = PlayerMath.accelerate(move_v, aim, DT, top * pace, PlayerMath.ride_grip(2.0))
		knock = HitMath.decay(knock, DT)
		vel = move_v + knock
		pos += vel * DT
		for r in riders:
			CrossCountry.step_rider(r, top, t, DT, seed_v, ll)
		if bumping:
			var res := RiderBump.step(riders, _me(pos, vel), ll, DT)
			knock = RiderBump.soft_knock(knock, res["push"])
			for hit in res["hits"]:
				knock += hit["knock"] as Vector2
				out["bumps"] += 1
				if bool(hit["rear"]):
					move_v *= RiderBump.REAR_KEEP
		var deepest := 0.0
		for i in 3:
			var at := CrossCountry.rider_pos(riders[i], ll)
			deepest = maxf(deepest, RiderBump.overlap(at, pos))
			out["off"] = maxf(out["off"], absf(float(riders[i]["off"])))
			for j in range(i + 1, 3):
				out["rival_worst"] = maxf(out["rival_worst"], RiderBump.overlap(at, CrossCountry.rider_pos(riders[j], ll)))
		out["my_worst"] = maxf(out["my_worst"], deepest)
		if deepest > RiderBump.BODY * 0.35:
			out["my_deep"] += DT
		if riders.all(func(r): return float(r["done"]) >= 0.0):
			break
	out["done"] = riders.map(func(r): return float(r["done"]))
	return out

func test_seeded_full_races() -> void:
	var total_bumps := 0
	for seed_v in [1, 2, 3, 4]:
		for lane in [-48.0, 0.0, 40.0, 80.0]:
			for pace in [0.75, 0.95]:
				var off := _race(false, lane, pace, seed_v)
				var on := _race(true, lane, pace, seed_v)
				total_bumps += on["bumps"]
				var tag := "seed %d lane %.0f pace %.2f" % [seed_v, lane, pace]
				var slip := 0.0
				for i in 3:
					check(on["done"][i] > 0.0, "%s: rival %d finishes" % [tag, i])
					slip = maxf(slip, absf(on["done"][i] - off["done"][i]))
				print("BUMP %s: bumps %d, slip %.2fs, rival overlap %.1f, with you %.1f (was %.1f), deep %.2fs (was %.2fs), widest %.0f" % [tag, on["bumps"], slip, on["rival_worst"], on["my_worst"], off["my_worst"], on["my_deep"], off["my_deep"], on["off"]])
				check(slip < 2.5, "%s: finishing times barely move: %.2f s" % [tag, slip])
				check(on["rival_worst"] < 10.0, "%s: rivals never sink into each other: %.1f" % [tag, on["rival_worst"]])
				check(on["my_worst"] < RiderBump.BODY * 0.65, "%s: nobody rides through you: %.1f" % [tag, on["my_worst"]])
				check(on["my_deep"] < 1.5, "%s: deep contact is brief: %.2f s" % [tag, on["my_deep"]])
	check(total_bumps > 0, "the races really did bump")
