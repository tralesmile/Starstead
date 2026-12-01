extends BaseTest

func _stops() -> Array:
	return BusModel.make_stops(Vector2i(96, -157), {"farmland": Vector2i(96, 96), "lumber": Vector2i(-96, -32), "vance": Vector2i(288, -96)}, Vector2i(38, 32))

func test_stops_cover_the_map() -> void:
	var ids := []
	for s in _stops():
		ids.append(s["id"])
	for id in ["home", "city", "harbour", "circuit", "mine", "farmland", "lumber", "vance"]:
		check(id in ids)

func test_fare_grows_with_distance_and_has_minimum() -> void:
	check_eq(BusModel.fare(Vector2i(0, 0), Vector2i(0, 0)), BusModel.MIN_FARE)
	check(BusModel.fare(Vector2i(0, 0), Vector2i(200, 0)) > BusModel.fare(Vector2i(0, 0), Vector2i(50, 0)))
	check_eq(BusModel.fare(Vector2i(0, 0), Vector2i(90, 0)), BusModel.fare(Vector2i(90, 0), Vector2i(0, 0)))

func test_service_hours_and_wait() -> void:
	check(BusModel.in_service(0.0))             # 06:00
	check(BusModel.in_service(16.0 * 60.0 + 59.0))  # 22:59
	check(not BusModel.in_service(17.0 * 60.0))   # 23:00
	check_eq(BusModel.wait_minutes(0.0), 0)
	check_eq(BusModel.wait_minutes(1.0), 29)
	check_eq(BusModel.wait_minutes(29.5), 1)
	check_eq(BusModel.wait_minutes(30.0), 0)

func test_options_block_locked_and_poor() -> void:
	var rows := BusModel.options(_stops(), "home", 20, func(cell: Vector2i) -> bool: return cell.x < 250)
	check_eq(rows.size(), _stops().size() - 1)
	var by := {}
	for r in rows:
		by[r["id"]] = r
	check_eq(by["vance"]["why"], "road closed")
	check(not by["vance"]["ok"])
	check(by["farmland"]["ok"] == (20 >= by["farmland"]["fare"]))
	var broke := BusModel.options(_stops(), "home", 0, func(_c: Vector2i) -> bool: return true)
	for r in broke:
		check(not r["ok"])

func test_ride_is_never_faster_than_waiting_and_arrival_adds_wait() -> void:
	var a := Vector2i(0, 0)
	var b := Vector2i(180, 0)
	check_eq(BusModel.ride_minutes(a, b), 40)
	check_eq(BusModel.arrival_minutes(1.0, a, b), 1.0 + 29.0 + 40.0)

func test_nearest_stop_reach() -> void:
	var st := _stops()
	var cell := Vector2(st[1]["cell"]) + Vector2(1.0, 0.5)
	check_eq(BusModel.nearest_stop(st, cell, BusStopsView.REACH)["id"], "city")
	check(BusModel.nearest_stop(st, Vector2(0, 0), BusStopsView.REACH).is_empty())

const NEW_CITY := ["city_bank", "city_garage", "city_hall"]

func _city_stops() -> Array:
	return _stops().filter(func(s): return String(s["id"]).begins_with("city"))

func _shelter_art(cell: Vector2i) -> Rect2:
	## Everything BusStopsView draws that touches the ground: shadow, posts, bench, roof (px).
	return Rect2(Vector2(cell) * 32.0 + Vector2(-8, -2), Vector2(62, 34))

func test_port_halden_has_several_stops() -> void:
	var ids := _city_stops().map(func(s): return s["id"])
	check(ids.size() >= 3)
	for id in NEW_CITY:
		check(id in ids, id)

func test_city_shelters_keep_clear() -> void:
	var taken := CityFolk.blocked_cells()   # props, the fountain basin and buildings
	for st in _city_stops():
		var id: String = st["id"]
		var cell: Vector2i = st["cell"]
		var art := _shelter_art(cell)
		for c in BusModel.shelter_cells(cell):
			check(CityModel.RECT.has_point(c), id)
			check(not CityModel.is_asphalt(c), "%s on the road" % id)
			check_eq(CityModel.zebra(c), 0, "%s on a crossing" % id)
			check(not taken.has(c), "%s on a prop or building %s" % [id, c])
		for r in CityTraffic.zebras():
			check(not art.intersects(r), "%s over a zebra" % id)
		for line in CityTraffic.route_lines():
			var len_px := RoadTraffic.length(line["pts"])
			var d := 0.0
			while d <= len_px:
				var p: Vector2 = RoadTraffic.sample(line["pts"], d)["pos"]
				if art.grow(14.0).has_point(p):
					check(false, "%s in lane %s at %s" % [id, line["id"], p])
					break
				d += 8.0
		for r in CarTheft.ROWS:   # every kerb slot, whichever day fills it (a parked car body is about 58 x 30)
			for x in CarTheft.XS:
				var car := Rect2((Vector2(x, r) + Vector2(0.5, 0.5)) * 32.0 - Vector2(29, 15), Vector2(58, 30))
				check(not art.intersects(car), "%s on parked car slot %d,%d" % [id, x, r])
		for b in CityModel.buildings():
			var door := (Vector2(b["door"]) + Vector2(0.5, 0.5)) * 32.0
			check(not art.grow(16.0).has_point(door), "%s at the door of %s" % [id, b["id"]])
			check((Vector2(b["door"]) - Vector2(cell)).length() > BusStopsView.REACH + 1.0, "%s steals E from %s" % [id, b["id"]])
		for p in CityModel.props():
			var feet := (Vector2(p["cell"]) + Vector2(0.5, 0.5)) * 32.0
			check(not art.has_point(feet), "%s over %s" % [id, p["kind"]])
		for p in PropPhysics.layout():
			check(not art.grow(6.0).has_point(p["pos"]), "%s over a loose %s" % [id, p["kind"]])
		# the sign sticks up out of the right-hand cell: nothing standing in the cell above it
		check(not taken.has(cell + Vector2i(1, -1)), "%s sign over a prop or building" % id)

func test_city_stops_are_apart_and_reachable_on_foot() -> void:
	var blocked := CityFolk.blocked_cells()
	for p in PropPhysics.layout():
		blocked[Vector2i((Vector2(p["pos"]) / 32.0).floor())] = true
	var stops := _city_stops()
	for st in stops:
		for c in BusModel.shelter_cells(st["cell"]):
			blocked[c] = true   # reachable without walking through any shelter
	var seen := {CityModel.SPAWN: true}
	var queue: Array[Vector2i] = [CityModel.SPAWN]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if CityModel.RECT.has_point(n) and not blocked.has(n) and not seen.has(n):
				seen[n] = true
				queue.append(n)
	for a in stops:
		var arrive := Vector2i((BusModel.arrive_pos(a["cell"]) / 32.0).floor())
		check(seen.has(arrive), "%s not reachable at %s" % [a["id"], arrive])
		check(not CityModel.is_asphalt(arrive), "%s drops you in the road" % a["id"])
		# standing where you step off picks this stop
		check_eq(BusModel.nearest_stop(_stops(), BusModel.arrive_pos(a["cell"]) / 32.0, BusStopsView.REACH).get("id", ""), a["id"])
		for b in stops:
			if a["id"] != b["id"]:
				check(Vector2(a["cell"]).distance_to(Vector2(b["cell"])) > BusStopsView.REACH * 2.0, "%s too near %s" % [a["id"], b["id"]])

func _at(hour: int, minute: float = 0.0) -> float:
	return float((hour - 6) * 60) + minute

func test_night_timetable() -> void:
	check(not BusModel.next_departure(_at(22, 30))["night"])
	var late := BusModel.next_departure(_at(22, 31))
	check(late["night"])   # nothing leaves by day after 22:30
	check_eq(late["dep"], BusModel.NIGHT_FIRST_MIN)
	check_eq(late["wait"], 29)
	check_eq(BusModel.next_departure(_at(23))["wait"], 0)
	check_eq(BusModel.next_departure(_at(23, 1))["wait"], 59)   # hourly
	check_eq(BusModel.next_departure(_at(24))["dep"], BusModel.NIGHT_LAST_MIN)
	check(BusModel.next_departure(_at(24, 0.5)).is_empty())
	check(BusModel.next_departure(_at(25, 59)).is_empty())
	check_eq(BusModel.next_departure(0.0)["wait"], 0)

func test_night_stops_and_fares() -> void:
	var open := func(_c: Vector2i) -> bool: return true
	var rows := BusModel.options(_stops(), "home", 999, open, true)
	check_eq(rows.map(func(r): return r["id"]), ["city", "harbour"])
	var day := BusModel.options(_stops(), "home", 999, open)
	for r in rows:
		for d in day:
			if d["id"] == r["id"]:
				check(r["fare"] > d["fare"], "night fare is higher")
	check(BusModel.options(_stops(), "mine", 999, open, true).is_empty())
	check(BusModel.options(_stops(), "city_bank", 999, open, true).is_empty())
	check(BusModel.closed_message("mine", _at(23)) != "")
	check_eq(BusModel.closed_message("city", _at(23)), "")
	check_eq(BusModel.closed_message("mine", _at(12)), "")
	check(BusModel.closed_message("home", _at(25)) != "")
	check(BusModel.prompt("home", _at(23, 30)).contains("night bus (next in 30 min)"))
	check(BusModel.prompt("mine", _at(23, 30)).contains("no night bus"))
	check(BusModel.prompt("home", _at(24, 30)).contains("06:00"))
	check(BusModel.quote(_stops(), "home", "mine", 999, open, _at(23)).is_empty())
	check(BusModel.quote(_stops(), "home", "city", 999, open, _at(24, 1)).is_empty())
	check(not BusModel.quote(_stops(), "home", "city", 0, open, _at(23))["ok"])

func test_no_ride_skips_bedtime() -> void:
	## Any bus caught at any minute of the day lands before the day ends; night rides leave an hour to get to bed.
	var open := func(_c: Vector2i) -> bool: return true
	var stops := _stops()
	for m in GameClock.DAY_LENGTH_MIN:
		var now := float(m) + 0.5
		for a in stops:
			for b in stops:
				var t := BusModel.quote(stops, a["id"], b["id"], 9999, open, now)
				if t.is_empty():
					continue
				var arrive: float = t["arrive"]
				if arrive <= now or arrive >= GameClock.DAY_LENGTH_MIN:
					check(false, "%s-%s at %s arrives %s" % [a["id"], b["id"], now, arrive])
					return
				if t["night"] and arrive > _at(25):
					check(false, "night ride %s-%s arrives after 01:00" % [a["id"], b["id"]])
					return

func test_menu_with_every_stop_fits_the_screen() -> void:
	var rows := _stops().size() - 1
	check(rows <= 10, "one number key per row, got %d" % rows)
	check(Rect2(0, 0, 640, 360).encloses(WoodUI.bus_window(rows).grow(6)), str(WoodUI.bus_window(rows)))
	check(WoodUI.BUS_ROW - 3 >= 22.0)   # the number well (21 px, 1 down) stays inside its row
	var font := ThemeDB.fallback_font
	for night in [false, true]:
		var w := font.get_string_size(BusModel.footer(night), HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		check(w <= WoodUI.BUS_W, "footer %s wide" % w)
	for s in _stops():
		check(font.get_string_size(String(s["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x <= 178.0, s["name"])
		var title := font.get_string_size("Bus stop: %s" % s["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		check(title < WoodUI.BUS_W - 100.0, "title runs into the next-bus note: %s" % s["name"])
