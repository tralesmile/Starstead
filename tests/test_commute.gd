extends BaseTest

func _member(home: String, who: String) -> Dictionary:
	for m in Household.members(home):
		if m["name"] == who:
			return m
	return {}

func _everyone() -> Array:
	var out: Array = []
	for home in Household.cfg()["homes"]:
		for m in Household.members(home):
			out.append([home, m])
	return out

func test_every_outgoing_resident_has_a_plan() -> void:
	for e in _everyone():
		var goes: bool = Commute.away_window(e[1]["routine"]).x >= 0.0
		check_eq(not Commute.legs(e[0], e[1]).is_empty(), goes, e[1]["name"])

func test_legs_ordered_inside_away_window() -> void:
	for e in _everyone():
		var legs := Commute.legs(e[0], e[1])
		if legs.is_empty():
			continue
		var win := Commute.away_window(e[1]["routine"])
		var t: float = win.x
		for l in legs:
			check(float(l["t0"]) >= t - 0.0001, "%s %s overlaps" % [e[1]["name"], l["purpose"]])
			check(float(l["t1"]) > float(l["t0"]), "%s %s empty leg" % [e[1]["name"], l["purpose"]])
			t = l["t1"]
		check(t <= win.y, "%s home late" % e[1]["name"])

func test_routes_door_to_door_on_pavement() -> void:
	var blocked := CityFolk.blocked_cells()
	for e in _everyone():
		var legs := Commute.legs(e[0], e[1])
		if legs.is_empty():
			continue
		check_eq(legs[0]["path"][0], Commute.place_cell(e[0]), "leaves own door")
		check_eq(legs[-1]["path"][-1], Commute.place_cell(e[0]), "returns to own door")
		for l in legs:
			if l["kind"] != "walk":
				continue
			var path: Array = l["path"]
			check(path.size() > 1, "no route for " + e[1]["name"])
			for i in path.size():
				check(CityFolk.walkable(path[i], blocked), "off pavement %s" % path[i])
				if i > 0:
					check_eq((path[i] - path[i - 1]).length_squared(), 1)

func test_street_agrees_with_house() -> void:
	for step in 24 * 50:
		var h := step / 50.0
		var out := {}
		for p in Commute.outside(h):
			out[p["home"] + p["name"]] = true
		for home in Household.cfg()["homes"]:
			for m in Household.present(home, h):
				check(not out.has(home + m["name"]), "%s in and out at %.2f" % [m["name"], h])

func test_no_teleports_while_visible() -> void:
	for e in _everyone():
		var prev := {"state": "home"}
		for step in 24 * 200:
			var w := Commute.where(e[0], e[1], step / 200.0)
			var vis: bool = w["state"] == "walk" or w["state"] == "play"
			if vis and (prev["state"] == "walk" or prev["state"] == "play"):
				check((w["pos"] as Vector2).distance_to(prev["pos"]) < 12.0, "%s jumps at %.3f" % [e[1]["name"], step / 200.0])
			prev = w

func test_daily_routines() -> void:
	var okafor := _member("city_house1", "Mr. Okafor")
	check_eq(Commute.where("city_house1", okafor, 7.0)["state"], "home")
	var w := Commute.where("city_house1", okafor, 8.2)
	check_eq(w["state"], "walk")
	check_eq(w["dest"], "city_shop")
	check_eq(Commute.where("city_house1", okafor, 11.0)["state"], "inside")
	check_eq(Commute.where("city_house1", okafor, 12.05)["purpose"], "lunch")
	check_eq(Commute.where("city_house1", okafor, 12.05)["dest"], "city_cafe")
	check_eq(Commute.where("city_house1", okafor, 16.8)["purpose"], "home")
	check_eq(Commute.where("city_house1", okafor, 17.5)["state"], "home")
	check_eq(Commute.where("city_house1", _member("city_house1", "Ife Okafor"), 11.0)["state"], "play")
	var night := _member("city_apt_a", "a night-shift tenant")
	check_eq(Commute.where("city_apt_a", night, 19.2)["purpose"], "out")
	check_eq(Commute.where("city_apt_a", night, 22.75)["purpose"], "home")
	check(Commute.outside(3.0).is_empty())
	check(Commute.outside(8.3).size() >= 4)

func test_greeting_and_nearest() -> void:
	var w := {"name": "Dev Rao", "state": "walk", "dest": "city_hospital", "purpose": "work", "pos": Vector2(100, 100)}
	check_eq(Commute.greeting(w, false), "Dev Rao: Hi! Off to work at the hospital.")
	check(Commute.greeting(w, true).contains("my house"))
	check_eq(Commute.tag(w), "Dev Rao > Hospital")
	w["purpose"] = "home"
	check(Commute.going(w).contains("home"))
	check_eq(Commute.nearest([w], Vector2(120, 100))["name"], "Dev Rao")
	check(Commute.nearest([w], Vector2(200, 100)).is_empty())
