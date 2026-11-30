extends BaseTest

func test_days_six_and_seven_are_the_weekend() -> void:
	var out: Array = []
	for d in range(1, 15):
		if Household.is_weekend(d):
			out.append(d)
	check_eq(out, [6, 7, 13, 14])
	check_eq(Household.day_name(1), "Mon")
	check_eq(Household.day_name(7), "Sun")

func test_workers_sleep_in_and_stay_home_in_the_morning() -> void:
	Household.today = 6
	check_eq(Household.state_at("worker", 7.0), "sleep")
	check_eq(Household.state_at("worker", 9.0), "home")
	check_eq(Household.state_at("worker", 12.0), "away")
	check_eq(Household.state_at("homebody", 12.0), "home", "no weekend routine: unchanged")
	Household.today = 1
	check_eq(Household.state_at("worker", 9.0), "away")

func test_weekend_trips_fit_and_nobody_is_in_two_places() -> void:
	Household.today = 7
	var seen_dayoff := false
	for home in Household.cfg()["homes"]:
		for m in Household.members(home):
			var win := Commute.away_window(m["routine"])
			var t: float = win.x
			for l in Commute.legs(home, m):
				check(float(l["t0"]) >= t - 0.0001, "%s %s overlaps" % [m["name"], l["purpose"]])
				check(float(l["t1"]) > float(l["t0"]), "%s %s empty" % [m["name"], l["purpose"]])
				check(l["purpose"] != "lunch" and l["purpose"] != "work", "%s works at the weekend" % m["name"])
				seen_dayoff = seen_dayoff or l["purpose"] == "dayoff"
				t = l["t1"]
			if win.x >= 0.0:
				check(t <= win.y + 0.0001, "%s home late" % m["name"])
	check(seen_dayoff)
	Household.today = 1

func test_weekend_greetings_make_sense() -> void:
	var w := {"state": "play", "purpose": "dayoff", "name": "Dev Rao", "dest": "plaza_west"}
	check_eq(Commute.tag(w), "Dev Rao (day off)")
	check(Commute.going(w).contains("free afternoon"))
	w["state"] = "walk"
	check(Commute.going(w).contains("No work today"))

func test_weekday_plan_is_not_cached_for_the_weekend() -> void:
	var m: Dictionary = Household.members("city_house1")[0]
	Household.today = 1
	var wd := Commute.legs("city_house1", m)
	Household.today = 6
	var we := Commute.legs("city_house1", m)
	Household.today = 1
	check(wd.size() != we.size() or wd[0]["t0"] != we[0]["t0"])
	check_eq(Commute.legs("city_house1", m), wd)

func test_people_at_the_plaza_stand_apart_on_the_paving() -> void:
	Household.today = 6
	var at: Array = Commute.outside(12.0).filter(func(w): return w["state"] == "play")
	Household.today = 1
	check(at.size() >= 3)
	for a in at:
		var c := Vector2i((a["pos"] / 32.0).floor())
		check(CityModel.is_sidewalk(c), "%s stands off the paving at %s" % [a["name"], c])
		for b in at:
			if a["name"] != b["name"]:
				check((a["pos"] as Vector2).distance_to(b["pos"]) > 40.0, "%s crowds %s" % [a["name"], b["name"]])
