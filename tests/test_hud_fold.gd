extends BaseTest

func test_foot_keys_show_long_enough_then_fold() -> void:
	var f := LegendFold.new()
	f.step("foot", 0.1)
	check(f.is_open())
	f.step("foot", LegendFold.FIRST_FOOT - 1.0)
	check(f.is_open())
	f.step("foot", 2.0)
	check(not f.is_open())

func test_a_new_mode_opens_once_only() -> void:
	var f := LegendFold.new()
	f.step("foot", 0.1)
	f.step("foot", 100.0)
	f.step("car", 0.1)
	check(f.is_open(), "first time in a car")
	f.step("car", LegendFold.FIRST_MODE + 1.0)
	check(not f.is_open())
	f.step("foot", 0.1)
	check(not f.is_open(), "walking keys were already read")
	f.step("car", 0.1)
	check(not f.is_open())

func test_f1_choice_holds_across_modes_and_time() -> void:
	var f := LegendFold.new()
	f.step("foot", 0.1)
	f.toggle()
	check(not f.is_open(), "F1 folds an open panel at once")
	f.step("mount", 0.1)
	check(not f.is_open())
	f.toggle()
	check(f.is_open())
	f.step("mount", 500.0)
	f.step("indoors", 0.1)
	check(f.is_open(), "held open")

func test_plate_hugs_the_longest_line() -> void:
	var r := TextPlate.plate_rect([80.0, 120.0], 15.0, 3.0, 640.0, false)
	check_eq(r.size, Vector2(120.0, 33.0) + TextPlate.PAD * 2.0)
	check_eq(r.position, -TextPlate.PAD)
	var c := TextPlate.plate_rect([100.0], 17.0, 3.0, 640.0, true)
	check_eq(c.get_center().x, 320.0)
	check_eq(TextPlate.plate_rect([0.0], 17.0, 3.0, 640.0, true), Rect2())

func test_wrap_keeps_every_word_within_the_limit() -> void:
	var s := "Goal: water with the can (2), fish at the dock (7), then sleep in your farmhouse bed (E)"
	var w := HudText.wrap(s, 50)
	check(w.split("\n").size() == 2, w)
	for line in w.split("\n"):
		check(line.length() <= 50, line)
	check_eq(w.replace("\n", " "), s)
	check_eq(HudText.wrap("", 50), "")
