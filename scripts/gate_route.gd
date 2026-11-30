class_name GateRoute
extends RefCounted
## The Earth gate walk (docs/EARTH_MAP.md): homestead -> Halden Bank -> race circuit -> Highlands mine -> home,
## along the real RoadNet paths. Pure: used by tests/test_earth_gate.gd and --stream-bench.
## Points are world pixels on road centre lines (a road is 2 cells wide, so its centre is waypoint + (1,1) cells).

const HOME_CELL := Vector2i(32, 32)

static func _px(x: float, y: float) -> Vector2:
	return Vector2(x, y) * 32.0

static func spine(x0: int, x1: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var d := 1 if x1 >= x0 else -1
	var x := x0
	while (x1 - x) * d > 0:
		out.append(_px(x + 0.5, RoadNet.spine_y(x) + 1.0))
		x += 2 * d
	out.append(_px(x1 + 0.5, RoadNet.spine_y(x1) + 1.0))
	return out

static func branch(roads: RoadNet, id: String) -> PackedVector2Array:
	## Junction on the spine -> branch hub.
	var out := PackedVector2Array()
	for p in roads.polylines:
		if (p[p.size() - 1] as Vector2i) == (roads.hubs.get(id, Vector2i(RoadNet.NO_CELL, 0)) as Vector2i):
			for c in p:
				out.append((Vector2(c) + Vector2(1, 1)) * 32.0)
	return out

static func _rev(a: PackedVector2Array) -> PackedVector2Array:
	var b := a.duplicate()
	b.reverse()
	return b

static func legs(roads: RoadNet) -> Array:
	## [{name, pts}]: the driveable line of each leg, in order. Doors are reached on foot from the leg ends.
	var city := spine(HOME_CELL.x, 192)
	city.append_array([_px(192.5, 30.0), _px(192.5, 0.5), _px(187.5, 0.5)])
	var cb := branch(roads, "circuit")
	var hb := branch(roads, "highlands")
	var cj := floori(cb[0].x / 32.0) - 1
	var hj := floori(hb[0].x / 32.0) - 1
	var to_circ := PackedVector2Array([_px(187.5, 0.5), _px(192.5, 0.5), _px(192.5, 30.0)])
	to_circ.append_array(spine(192, cj))
	to_circ.append_array(cb)
	to_circ.append(CircuitModel.start_px())
	var lap := PackedVector2Array([CircuitModel.start_px()])
	for i in range(1, 49):
		lap.append(CircuitModel.point_at(TAU * i / 48.0) * 32.0)
	var to_cave := PackedVector2Array([CircuitModel.start_px()])
	to_cave.append_array(_rev(cb))
	to_cave.append_array(spine(cj, hj))
	to_cave.append_array(hb)
	var mouth := (Vector2(roads.cave_mouth) + Vector2(0.5, 1.8)) * 32.0
	to_cave.append(mouth)
	var back := PackedVector2Array([mouth])
	back.append_array(_rev(hb))
	back.append_array(spine(hj, HOME_CELL.x))
	return [{"name": "home -> bank", "pts": city}, {"name": "bank -> circuit start", "pts": to_circ},
		{"name": "one lap", "pts": lap}, {"name": "circuit -> mine", "pts": to_cave}, {"name": "mine -> home", "pts": back}]

static func length(pts: PackedVector2Array) -> float:
	return RoadTraffic.length(pts)
