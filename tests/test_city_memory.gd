extends BaseTest

func test_three_near_misses_close_together_get_reported() -> void:
	var m := CityMemory.new()
	check(not m.near_miss(1, 100.0))
	check(not m.near_miss(1, 120.0))
	check(m.near_miss(1, 140.0))
	check(not m.near_miss(1, 141.0), "count starts again")

func test_old_misses_are_forgotten() -> void:
	var m := CityMemory.new()
	m.near_miss(1, 0.0)
	m.near_miss(1, 10.0)
	check(not m.near_miss(1, 200.0))
	m.near_miss(1, 210.0)
	check(not m.near_miss(2, 205.0), "yesterday does not count")

func test_scared_resident_remembers_until_tomorrow() -> void:
	var m := CityMemory.new()
	m.near_miss(3, 50.0, "Dev Rao")
	check(m.remark("Dev Rao", 3).contains("ran me over"))
	check(m.remark("Dev Rao", 4) != "")
	check_eq(m.remark("Dev Rao", 5), "")
	check_eq(m.remark("Tamsin Rao", 3), "")

func test_witnessed_crime_beats_the_scare_and_fades() -> void:
	var m := CityMemory.new()
	m.near_miss(3, 50.0, "Dev Rao")
	m.witness("Dev Rao", "car_theft", 3)
	check(m.remark("Dev Rao", 3).contains("take that car today"))
	check(m.remark("Dev Rao", 5).contains("the other day"))
	check_eq(m.remark("Dev Rao", 7), "")

func test_saved_and_loaded_through_json() -> void:
	var m := CityMemory.new()
	m.near_miss(2, 5.0, "a tenant")
	m.witness("Dev Rao", "theft", 2)
	var back := CityMemory.new()
	back.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	check_eq(back.remark("a tenant", 2), m.remark("a tenant", 2))
	check_eq(back.remark("Dev Rao", 2), m.remark("Dev Rao", 2))
	check_eq(back.misses.size(), 1)
