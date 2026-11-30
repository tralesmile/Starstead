extends BaseTest
## The Earth gate (docs/EARTH_MAP.md): home -> bank -> lap -> mine one ore -> home in under 15 real minutes.
## Travel time is a calculation from the real speeds along the real RoadNet paths; drivability is checked against
## the real collision shapes that ChunkView builds. Run with --only=earth_gate to see the GATE report lines.

const CELL := 8.0          # drivability grid, px
const CAR_R := 13.0        # half the car's width (collider 52x26)
const CORRIDOR := 96.0     # a driver may stray this far from the road centre line
const SPAWN_BANK_DOOR := Vector2(187.5, -1.5) * 32.0

func _roads() -> RoadNet:
	return RoadNet.new(1)

func test_shore_grid_matches_lambda_version() -> void:
	var s := ChunkStream.new(1)
	for ch in [Vector2i(4, 4), Vector2i(1, 5), Vector2i(3, 2), Vector2i(6, 5), Vector2i(0, 6)]:
		var g := s.gen_for(ch)
		var slow := ShoreMath.blocked_rects(func(t: Vector2i) -> float: return g.sdf_at(clampi(t.x, 0, 63), clampi(t.y, 0, 63)), 64, func(_t: Vector2i) -> bool: return false)
		var fast := ShoreMath.blocked_rects_grid(g.sdf, 64)
		check(slow == fast, "shore rects differ in chunk %s (%d vs %d)" % [ch, slow.size(), fast.size()])

func test_stream_spreads_work_and_finishes_the_screen_at_once() -> void:
	var w := World.new()
	w.build(1)
	var far := Vector2(96.0, 32.0) * 32.0   # inside chunk (4,4), nothing built yet: a teleport
	w.stream_update(far)
	for ch in World.urgent_chunks(far):
		check(ch == ChunkGrid.HOME or w.chunk_views.has(ch), "chunk on screen not built at once: %s" % ch)
	var before := w.chunk_views.size()
	w.stream_update(far)
	check(w.chunk_views.size() - before <= 1, "more than one chunk finished in a background frame")
	for i in 200:
		w.stream_update(far)
	for ch in ChunkGrid.window(ChunkGrid.chunk_of_pos(far)):
		check(ch == ChunkGrid.HOME or w.chunk_views.has(ch), "chunk %s never streamed in" % ch)
	w.free()

## --- travel time ---
const WALK := PlayerMath.SPEED * PlayerMath.PATH_FACTOR
const SPRINT := WALK * PlayerMath.SPRINT_MULT

static func _foot_seconds(px: float, sprint_budget: Array) -> float:
	## Sprint while the energy lasts (sprint_budget[0] = seconds of sprint left), then walk.
	var s := minf(float(sprint_budget[0]), px / SPRINT)
	sprint_budget[0] = float(sprint_budget[0]) - s
	return s + (px - s * SPRINT) / WALK

func _mine_walk_px() -> float:
	## Worst day of a season: shortest floor walk from the mine entrance to a spot beside the nearest ore.
	var worst := 0
	for day in range(1, 29):
		var m := CaveModel.generate(day)
		var seen := {m.entrance: 0}
		var q: Array[Vector2i] = [m.entrance]
		var found := -1
		var i := 0
		while i < q.size() and found < 0:
			var c := q[i]
			i += 1
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + o
				if m.ores.has(n):
					found = int(seen[c])
					break
				if m.is_floor(n) and not seen.has(n):
					seen[n] = int(seen[c]) + 1
					q.append(n)
		check(found >= 0, "no reachable ore on day %d" % day)
		worst = maxi(worst, found)
	return worst * 32.0

func test_travel_time_report() -> void:
	var roads := _roads()
	var legs := GateRoute.legs(roads)
	var L := {}
	for l in legs:
		L[l["name"]] = GateRoute.length(l["pts"])
		check(float(L[l["name"]]) > 500.0, "leg %s is missing a road" % l["name"])
	var names: Array = L.keys()
	var mine_walk := _mine_walk_px() * 2.0
	var mine_fixed := 4.0 + 3.0 * 1.0   # enter/leave fades; 3 pickaxe hits on copper/coal, 1 s each with aiming
	var mine := mine_walk / WALK + mine_fixed
	var bank_fixed := 12.0               # in the door, to the teller, use the counter, out
	var race_fixed := 6.0                # buy/check licence, line up, read the result
	var ledger_px := SPAWN_BANK_DOOR.distance_to(Vector2(186.5, -13.5) * 32.0) * 2.0 * 1.3
	var ledger := ledger_px / WALK + 8.0   # first visit only: the Town Hall ledger opens the Highlands road
	# on foot (the lap cannot be raced on foot: RaceView only starts from the driver's seat)
	var budget := [Energy.MAX / PlayerMath.SPRINT_DRAIN - 5.0]   # 5 s of sprint energy kept for mining
	var foot := 0.0
	var walk_only := 0.0
	for n in names:
		var t := _foot_seconds(float(L[n]), budget)
		walk_only += float(L[n]) / WALK
		print("GATE foot  %-22s %5d cells  %6.1f s (walk only %6.1f s)" % [n, int(L[n] / 32.0), t, L[n] / WALK])
		foot += t
	var extra := bank_fixed + mine + ledger
	print("GATE foot  TOTAL %.1f min (walk only %.1f min); no real race on foot" % [(foot + extra) / 60.0, (walk_only + extra) / 60.0])
	# car: top speed on road; "careful" = 70% of it on average (corners, traffic, sidewalks)
	var car := 0.0
	var car_slow := 0.0
	var drive_px := 0.0
	for n in names:
		var t := float(L[n]) / VehicleMath.MAX_SPEED + 1.0   # +1 s to pull away
		print("GATE car   %-22s %6.1f s (careful %6.1f s)" % [n, t, float(L[n]) / (VehicleMath.MAX_SPEED * 0.7) + 1.0])
		car += t
		car_slow += float(L[n]) / (VehicleMath.MAX_SPEED * 0.7) + 1.0
		drive_px += float(L[n])
	var car_extra := bank_fixed + race_fixed + mine + ledger + 5 * 3.0   # 5 stops: get out, walk to the door, get in
	var fuel_need := drive_px / VehicleMath.MAX_SPEED * (0.03 + VehicleMath.FUEL_BURN)
	print("GATE car   TOTAL %.1f min (careful %.1f min); bank %.0f s, race extra %.0f s, ledger %.0f s, mine %.0f s" % [(car + car_extra) / 60.0, (car_slow + car_extra) / 60.0, bank_fixed, race_fixed, ledger, mine])
	print("GATE car   fuel needed at full throttle %.1f of a %.0f tank" % [fuel_need, VehicleMath.FUEL_MAX])
	check(fuel_need * 1.2 < VehicleMath.FUEL_MAX, "one tank must cover the round trip with 20%% to spare (needs %.1f)" % fuel_need)
	# bus: ride is instant in real time (only the game clock moves). Stops: home, city, circuit, mine.
	var home_door := Vector2(GateRoute.HOME_CELL) * 32.0
	var stops := BusModel.make_stops(roads.cave_mouth, roads.hubs, GateRoute.HOME_CELL)
	var at := {}
	for s in stops:
		at[s["id"]] = (Vector2(s["cell"]) + Vector2(1.0, 1.8)) * 32.0
	var mouth := (Vector2(roads.cave_mouth) + Vector2(0.5, 1.8)) * 32.0
	var wk := func(a: Vector2, b: Vector2) -> float: return a.distance_to(b) * 1.3 / WALK   # 1.3 = not a straight line
	var bus_legs := [
		["home -> bank", wk.call(home_door, at["home"]) + 6.0 + wk.call(at["city"], SPAWN_BANK_DOOR)],
		["bank -> circuit start", wk.call(SPAWN_BANK_DOOR, at["city"]) + 6.0 + wk.call(at["circuit"], CircuitModel.start_px())],
		["lap on foot (no race)", float(L["one lap"]) / WALK],
		["circuit -> mine", wk.call(CircuitModel.start_px(), at["circuit"]) + 6.0 + wk.call(at["mine"], mouth)],
		["mine -> home", wk.call(mouth, at["mine"]) + 6.0 + wk.call(at["home"], home_door)]]
	var bus := bank_fixed + mine + ledger
	for b in bus_legs:
		print("GATE bus   %-22s %6.1f s" % [b[0], b[1]])
		bus += float(b[1])
	var fares := BusModel.fare(stops[0]["cell"], stops[1]["cell"])
	var cells := {}
	for s in stops:
		cells[s["id"]] = s["cell"]
	fares += BusModel.fare(cells["city"], cells["circuit"]) + BusModel.fare(cells["circuit"], cells["mine"]) + BusModel.fare(cells["mine"], cells["home"])
	print("GATE bus   TOTAL %.1f min, fares $%d; no real race without the car" % [bus / 60.0, fares])
	print("GATE mount horse top speed %.0f px/s, gallops about 8 s then tires (not totalled)" % (160.0 * 1.6))
	check((car_slow + car_extra) / 60.0 < 15.0, "careful drive is over 15 minutes")

## --- drivability against the real collision shapes ---
func _collect(n: Node, at: Vector2, out: Array) -> void:
	var p := at + ((n as Node2D).position if n is Node2D else Vector2.ZERO)
	if n is CollisionShape2D and not (n as CollisionShape2D).disabled and (n as CollisionShape2D).shape is RectangleShape2D and n.get_parent() is StaticBody2D:
		var sz: Vector2 = ((n as CollisionShape2D).shape as RectangleShape2D).size
		var label := ""
		for s in n.get_parent().get_children():
			if s is Sprite2D and (s as Sprite2D).texture != null and label == "":
				label = (s as Sprite2D).texture.resource_path.get_file()
		out.append([Rect2(p - sz * 0.5, sz), label if label != "" else "shore/building"])
	for c in n.get_children():
		_collect(c, p, out)

func _real_obstacles(legs: Array) -> Array:
	var w := World.new()
	w.build(1)
	# TownView cannot compile in the test runner (it uses GameState), so its building colliders are rebuilt here
	# from the same models: a (w*32-6) x 36 box, 20 px above the sprite's bottom centre (TownView._make).
	var npcs: Dictionary = DataDB.load_json("npcs")
	var ok := func(c: Vector2i) -> bool:
		return c.x > 1 and c.y > 1 and c.x < 62 and c.y < 62 and w.gen.sdf_at(c.x, c.y) >= 2.0 and w.gen.tile_at(c.x, c.y) < WorldGen.PATH and not (c in w.gen.trees) and not (c in w.gen.rocks) and not (c in w.gen.bushes)
	var home: Array = npcs["npcs"][0]["home"]
	var blocked: Array = []
	var stall := w.stall_cell()
	for dx in range(-1, 4):
		for dy in range(-1, 3):
			blocked.append(stall + Vector2i(dx, dy))
	for d in w.gen.dock:
		for dx in range(-2, 3):
			for dy in range(-2, 3):
				blocked.append(d + Vector2i(dx, dy))
	var at_home := stall + Vector2i(4, -3) if stall.x >= 0 else Vector2i(int(home[0]), int(home[1]))
	var buildings: Array = TownModel.layout(npcs["places"], at_home, ok, blocked)
	print("GATE homestead buildings: ", buildings.map(func(b): return [b["id"], b["cell"]]))
	buildings.append_array(CityModel.buildings())
	buildings.append_array(CircuitModel.buildings())
	for b in buildings:
		var body := StaticBody2D.new()
		body.position = TownModel.sprite_bottom_center(b)
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = Vector2(float(b["w"]) * 32.0 - 6.0, 36.0)
		cs.shape = rs
		cs.position = Vector2(0, -20)
		body.add_child(cs)
		w.add_child(body)
	CityView.build(w, [])
	var need := {}
	for l in legs:
		var pts: PackedVector2Array = l["pts"]
		for i in pts.size() - 1:
			var n := int(pts[i].distance_to(pts[i + 1]) / 64.0) + 1
			for k in n + 1:
				var q := pts[i].lerp(pts[i + 1], float(k) / n)
				for o in [Vector2.ZERO, Vector2(CORRIDOR, CORRIDOR), Vector2(-CORRIDOR, -CORRIDOR), Vector2(CORRIDOR, -CORRIDOR), Vector2(-CORRIDOR, CORRIDOR)]:
					var ch := ChunkGrid.chunk_of_pos(q + o)
					if ch != ChunkGrid.HOME and ChunkGrid.in_world(ch):
						need[ch] = true
	for ch in need:
		var v := ChunkView.new()
		v.build(w, w.stream.gen_for(ch))
	var out: Array = []
	_collect(w, Vector2.ZERO, out)
	for c in w.layer.get_used_cells():
		out.append([Rect2(Vector2(c) * 32.0, Vector2(32, 32)), "deep water"])
	w.free()
	check(out.size() > 500, "obstacle collection came back nearly empty: the drive test would pass vacuously")
	return out

static func _seg_dist(p: Vector2, pts: PackedVector2Array) -> float:
	var best := INF
	for i in pts.size() - 1:
		best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])))
	return best

func _drive(pts: PackedVector2Array, hash_: Dictionary) -> Dictionary:
	## Flood fill for the car's half-width inside the corridor, waypoint to waypoint. {} = through, else where it stops.
	var free_at := func(c: Vector2i) -> bool:
		var p := (Vector2(c) + Vector2(0.5, 0.5)) * CELL
		for e in hash_.get(Vector2i((p / 128.0).floor()), []):
			var r: Rect2 = e[0]
			if p.distance_to(p.clamp(r.position, r.end)) < CAR_R:
				return false
		return true
	# gates: waypoints a car can stand on, at least 384 px apart (a waypoint in water must not decide the result)
	var gates: Array[int] = [0]
	var run := 0.0
	for i in range(1, pts.size()):
		run += pts[i].distance_to(pts[i - 1])
		if i == pts.size() - 1 or (run >= 384.0 and free_at.call(Vector2i((pts[i] / CELL).floor()))):
			gates.append(i)
			run = 0.0
	for g in gates.size() - 1:
		var a := pts[gates[g]]
		var b := pts[gates[g + 1]]
		var seg := pts.slice(gates[g], gates[g + 1] + 1)
		var start := Vector2i((a / CELL).floor())
		var seen := {start: true}
		var q: Array[Vector2i] = [start]
		var ok := false
		var best := a
		var j := 0
		while j < q.size() and not ok:
			var c := q[j]
			j += 1
			var p := (Vector2(c) + Vector2(0.5, 0.5)) * CELL
			if p.distance_to(b) < 64.0:
				ok = true
			if p.distance_to(b) < best.distance_to(b):
				best = p
			for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + o
				if not seen.has(n):
					seen[n] = true
					if _seg_dist((Vector2(n) + Vector2(0.5, 0.5)) * CELL, seg) <= CORRIDOR and free_at.call(n):
						q.append(n)
		if not ok:
			var near := {}
			for e in hash_.get(Vector2i((best / 128.0).floor()), []):
				if (e[0] as Rect2).grow(40.0).has_point(best):
					near[e[1]] = true
			return {"cell": Vector2i((best / 32.0).floor()), "next": Vector2i((b / 32.0).floor()), "near": near.keys()}
	return {}

func test_route_is_drivable() -> void:
	var legs := GateRoute.legs(_roads())
	var hash_ := {}
	for e in _real_obstacles(legs):
		var r: Rect2 = (e[0] as Rect2).grow(CAR_R)
		for y in range(floori(r.position.y / 128.0), floori(r.end.y / 128.0) + 1):
			for x in range(floori(r.position.x / 128.0), floori(r.end.x / 128.0) + 1):
				if not hash_.has(Vector2i(x, y)):
					hash_[Vector2i(x, y)] = []
				hash_[Vector2i(x, y)].append(e)
	for l in legs:
		var res := _drive(l["pts"], hash_)
		print("GATE drive %-22s %s" % [l["name"], "through" if res.is_empty() else "BLOCKED %s" % res])
		check(res.is_empty(), "leg '%s' cannot be driven: %s" % [l["name"], res])

func test_bridge_carries_the_road_without_changing_the_terrain() -> void:
	var g := WorldGen.new(1)
	check(g.bridge.size() > 8, "the homestead road crosses water, so there must be a deck")
	var wet := 0
	for c in g.bridge:
		var dy: int = c.y - RoadNet.spine_y(c.x)
		check(dy >= -1 and dy <= 2, "deck cell off the road: %s" % c)
		if WorldGen.is_water(g.tile_at(c.x, c.y)):
			wet += 1
		check(not (c in g.reeds) and not (c in g.lilies), "water plant through the deck at %s" % c)
	check(wet > 4, "deck should span open water")
	for x in WorldGen.SIZE:   # every spine cell is walkable: dry well inland, or on the deck
		for dy in [0, 1]:
			var c := Vector2i(x, RoadNet.spine_y(x) + dy)
			check(g.sdf_at(c.x, c.y) >= WorldGen.BRIDGE_SHORE or g.has_bridge(c), "road cell %s is wet with no deck" % c)
