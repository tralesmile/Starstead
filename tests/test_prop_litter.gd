extends BaseTest

const DT := 1.0 / 60.0

func _run(bit: Dictionary, blocked: Callable = Callable()) -> Dictionary:
	var clinks := 0
	var top := 0.0
	for i in 600:
		bit = LitterMath.step(bit, DT, blocked)
		clinks += 1 if float(bit["clink"]) > 0.0 else 0
		top = maxf(top, float(bit["z"]))
		check(float(bit["z"]) >= 0.0, "never under the ground")
		if blocked.is_valid():
			check(not bool(blocked.call(bit["pos"])), "never in a wall")
		if not LitterMath.moving(bit):
			break
	return {"bit": bit, "clinks": clinks, "top": top}

func test_a_burst_has_paper_cans_and_a_core() -> void:
	var a := LitterMath.burst(Vector2(10, 10), Vector2(150, 0), 7)
	var kinds := {}
	for b in a:
		kinds[b["kind"]] = true
	check_eq(kinds.size(), 3)
	check_eq(a, LitterMath.burst(Vector2(10, 10), Vector2(150, 0), 7), "same seed, same spill")

func test_bits_fly_out_settle_near_and_stop() -> void:
	var spread: Array = []
	for b in LitterMath.burst(Vector2.ZERO, Vector2(150, 0), 3):
		var r := _run(b)
		check(not LitterMath.moving(r["bit"]), "settles")
		check(r["top"] > LitterMath.LIP, "tossed up")
		var d: float = (r["bit"]["pos"] as Vector2).length()
		check(d > 8.0 and d < 160.0, "lands near the bin %s" % d)
		spread.append(r["bit"]["pos"])
	check((spread[0] as Vector2).distance_to(spread[-1]) > 20.0, "fans out")

func test_cans_clink_and_paper_does_not() -> void:
	var at := {"pos": Vector2.ZERO, "vel": Vector2(80, 0), "z": 10.0, "vz": 100.0, "turn": 0.0, "spin": 9.0, "clink": 0.0}
	var can := at.duplicate()
	can["kind"] = LitterMath.CAN
	var paper := at.duplicate()
	paper["kind"] = LitterMath.PAPER
	var c := _run(can)
	var p := _run(paper)
	check(c["clinks"] >= 1, "a can bounces")
	check_eq(p["clinks"], 0, "paper just lands")
	check((c["bit"]["pos"] as Vector2).x > (p["bit"]["pos"] as Vector2).x, "the can skids further")

func test_walls_stop_litter() -> void:
	var wall := func(p: Vector2) -> bool: return p.x > 15.0
	for b in LitterMath.burst(Vector2.ZERO, Vector2(220, 0), 5):
		_run(b, wall)

func test_frames_stay_on_the_sheet() -> void:
	for b in LitterMath.burst(Vector2.ZERO, Vector2(100, 40), 9):
		var f := LitterMath.frame(b)
		check(f >= 0 and f < 6 and f / 2 == int(b["kind"]))

func test_only_a_bin_going_over_spills_once() -> void:
	var up := PropPhysics.rest("bin", Vector2.ZERO)
	var over := up.duplicate()
	over["down"] = true
	check(LitterMath.spills(up, over))
	check(not LitterMath.spills(over, over), "not again while it lies there")
	check(not LitterMath.spills(up, up))
	var cone := PropPhysics.rest("cone", Vector2.ZERO)
	var cone_over := cone.duplicate()
	cone_over["down"] = true
	check(not LitterMath.spills(cone, cone_over))

func test_road_traffic_never_comes_near_the_loose_props() -> void:
	## Why traffic cars do not knock props over: on the game's road net (world seed 1) no road passes within 400 px.
	## If this fails, a road now reaches the city props: give RoadTrafficView a PropPhysics.hit pass.
	var roads: Array = []
	for pl in RoadNet.new(1).polylines:
		roads.append(RoadTraffic.to_px(pl))
	roads.append(RoadTraffic.to_px(RoadTraffic.spine_polyline(RoadNet.SPINE_X0, RoadNet.SPINE_X1, RoadNet.spine_y)))
	var nearest := INF
	for p in PropPhysics.layout():
		for pts: PackedVector2Array in roads:
			for i in pts.size() - 1:
				nearest = minf(nearest, Geometry2D.get_closest_point_to_segment(p["pos"], pts[i], pts[i + 1]).distance_to(p["pos"]))
	check(nearest > 400.0, "nearest road %d px" % int(nearest))
