extends BaseTest
## The Halden cells: booking, bail, sitting it out, the lock and the guard.

func test_only_two_stars_or_more_means_a_cell() -> void:
	check(not JailModel.jails(1), "one star is a street fine")
	check(JailModel.jails(2) and JailModel.jails(5), "two or more is a cell")

func test_book_and_release() -> void:
	var j := JailModel.new()
	check(not j.held(), "free at the start")
	j.book(3)
	check(j.held() and j.hours == 9.0, "three stars, nine hours")
	j.release()
	check(not j.held() and j.hours == 0.0, "released")

func test_bail_takes_cash_then_bank() -> void:
	var r := JailModel.pay(100, 500, 250)
	check(r["ok"] and r["cash"] == 0 and r["bank"] == 350, "cash first, then bank")
	r = JailModel.pay(100, 50, 250)
	check(not r["ok"] and r["cash"] == 100 and r["bank"] == 50, "nothing moves when short")
	var j := JailModel.new()
	j.book(2)
	check(j.bail_cost(0) == 400, "twice the street fine")
	check(j.bail_cost(100) < 400, "an honest name gets a discount")

func test_serving_runs_the_clock_or_rolls_to_morning() -> void:
	var j := JailModel.new()
	j.book(2)
	var s := j.serve(60.0)
	check(not s["next_day"] and s["minutes"] == 420.0, "six hours from 07:00")
	s = j.serve(700.0)
	check(s["next_day"] and s["minutes"] == float(JailModel.MORNING), "a late sentence lets you out in the morning")

func test_guard_round_warns_before_he_looks() -> void:
	check(JailModel.guard_state(0.0) == "away", "starts away")
	check(JailModel.guard_state(JailModel.AWAY + 0.1) == "coming", "boots first")
	check(JailModel.guard_state(JailModel.AWAY + JailModel.COMING + 0.1) == "watching", "then he looks")
	var last := JailModel.guard_near(0.0)
	for i in 600:
		var n := JailModel.guard_near(i / 60.0)
		check(absf(n - last) < 0.08, "he walks, never jumps (t=%f)" % (i / 60.0))
		last = n

func test_three_good_presses_open_the_door() -> void:
	var j := JailModel.new()
	j.book(2)
	var results: Array = []
	for i in JailModel.PINS:
		results.append(j.press(float(JailModel.PIN_AT[i]) * JailModel.SWEEP * 0.5, 0))
	check(results == ["pin", "pin", "out"], "pin, pin, out: %s" % str(results))

func test_wrong_press_drops_one_pin() -> void:
	var j := JailModel.new()
	j.book(2)
	j.press(float(JailModel.PIN_AT[0]) * JailModel.SWEEP * 0.5, 0)
	check(j.press(0.0, 0) == "slip" and j.pins == 0, "the marker was nowhere near")

func test_caught_twice_takes_the_spoon() -> void:
	var j := JailModel.new()
	j.book(2)
	var look := JailModel.AWAY + JailModel.COMING + 0.2
	check(j.press(look, 5) == "caught" and j.hours == 6.0 + JailModel.EXTRA_HOURS, "caught adds hours")
	check(j.can_pick(), "one more go")
	j.press(look, 5)
	check(not j.can_pick() and j.press(0.0, 5) == "", "no more picking")

func test_skill_widens_the_sweet_spot() -> void:
	check(JailModel.band(8) > JailModel.band(0), "wider with street skill")
	check(JailModel.band(99) <= 0.17, "but capped")

func test_held_survives_a_save() -> void:
	var j := JailModel.new()
	check(j.to_dict().is_empty(), "free saves nothing")
	j.book(4)
	j.press(JailModel.AWAY + JailModel.COMING + 0.2, 0)
	var k := JailModel.new()
	k.from_dict(JSON.parse_string(JSON.stringify(j.to_dict())))
	check(k.stars == 4 and k.hours == j.hours and k.caught == 1, "same sentence after loading")
	check(k.to_dict() == j.to_dict(), "stable")
