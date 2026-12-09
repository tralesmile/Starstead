extends BaseTest

func test_one_festival_each_season_on_day_13() -> void:
	var seen := {}
	for day in range(1, 113):
		var f := FestivalModel.on(day)
		if not f.is_empty():
			seen[f["id"]] = day
	check_eq(seen.size(), 4, "four festivals a year")
	check_eq(seen["seed_fair"], 13, "spring day 13")
	check_eq(seen["frost_feast"], 97, "winter day 13")

func test_notice_the_day_before_and_on_the_day() -> void:
	check(FestivalModel.notice(12).begins_with("Tomorrow"), "eve")
	check(FestivalModel.notice(13).contains("today"), "day")
	check_eq(FestivalModel.notice(14), "", "quiet after")

func test_show_takes_only_its_category() -> void:
	check(FestivalModel.fits("crop", "turnip_gold"), "gold crops count")
	check(not FestivalModel.fits("crop", "wood"), "wood is no crop")
	check(FestivalModel.fits("fish", "carp"), "fish")
	check(FestivalModel.fits("dish", "pumpkin_pie"), "dish")

func test_quality_raises_the_score() -> void:
	check(FestivalModel.score("turnip_gold") > FestivalModel.score("turnip_silver"), "gold beats silver")
	check(FestivalModel.score("turnip_silver") > FestivalModel.score("turnip"), "silver beats plain")

func test_a_gold_pumpkin_wins_and_a_plain_turnip_can_lose() -> void:
	var losses := 0
	for year in 6:
		var day := 69 + 112 * year
		check_eq(FestivalModel.judge(day, "pumpkin_gold")["place"], 1, "gold pumpkin wins year %d" % year)
		if FestivalModel.judge(day, "turnip")["place"] > 1:
			losses += 1
	check(losses >= 4, "a plain turnip rarely wins")

func test_enter_once_keeps_the_item_and_counts_ribbons() -> void:
	var m := FestivalModel.new()
	var bag := Inventory.new(8)
	bag.add("pumpkin_gold", 1)
	check_eq(m.why_not(69, 100.0, bag, "pumpkin_gold"), "closed", "before 10:00")
	var r := m.enter(69, 300.0, bag, "pumpkin_gold")
	check(r["ok"], "entered")
	check_eq(r["money"], 300, "first prize")
	check_eq(bag.count("pumpkin_gold"), 1, "you take it home")
	check_eq(m.ribbons, 1, "ribbon")
	check_eq(m.enter(69, 300.0, bag, "pumpkin_gold")["why"], "entered", "once a day")
	check_eq(FestivalModel.entries(bag, "crop"), ["pumpkin_gold"] as Array[String], "listed")

func test_one_treat_a_festival() -> void:
	var m := FestivalModel.new()
	check_eq(m.treat(13, 300.0, 5)["why"], "money", "broke")
	check(m.treat(13, 300.0, 100)["ok"], "bought")
	check_eq(m.treat(13, 300.0, 100)["why"], "had", "only one")
	var n := FestivalModel.new()
	n.from_dict(m.to_dict())
	check_eq(n.to_dict(), m.to_dict(), "round trip")

func test_fireworks_arc_is_frame_rate_independent_and_falls() -> void:
	var a := FestivalMath.fly(Vector2(30, -200), 1.0, 0.6)
	check(a.y < -100.0, "climbs")
	var s := FestivalMath.spark(3, 9, 0.2)
	var late := FestivalMath.spark(3, 9, 1.5)
	check(late.y > s.y, "sparks fall in the end")
	check_eq(FestivalMath.spark_alpha(FestivalMath.SPARK_LIFE), 0.0, "gone")
	for n in 20:
		var b := FestivalMath.burst_at(n)
		check(b.y < -110.0 and b.y > -260.0, "bursts overhead")

func test_rope_is_tied_at_both_ends_and_sags() -> void:
	var a := Vector2(0, 0)
	var b := Vector2(100, 0)
	check_eq(FestivalMath.rope(a, b, 0.0, 12.0, 3.0, 1.0), a, "left knot")
	check_eq(FestivalMath.rope(a, b, 1.0, 12.0, 3.0, 1.0), b, "right knot")
	check(FestivalMath.rope(a, b, 0.5, 12.0, 0.0, 0.0).y > 6.0, "belly hangs")

func test_the_game_pays_once_a_festival_and_keeps_the_best() -> void:
	var m := FestivalModel.new()
	var r := m.finish_game(13, 1, 9)
	check(r["paid"] and r["record"], "first round pays")
	check_eq(r["money"], 200, "first prize")
	r = m.finish_game(13, 1, 11)
	check(not r["paid"] and r["record"], "later rounds only count for the record")
	check(not m.finish_game(14, 1, 50)["paid"], "no fair, no prize")
	var n := FestivalModel.new()
	n.from_dict(m.to_dict())
	check_eq(n.to_dict(), m.to_dict(), "round trip")

func test_every_festival_has_a_game_and_the_next_one_is_found() -> void:
	for f in FestivalModel.cfg()["list"]:
		check(String(f["game"]["rules"]).length() > 0, "rules for %s" % f["id"])
	check_eq(FestivalModel.next_from(1)["day"], 13, "first fair")
	check_eq(FestivalModel.next_from(14)["day"], 41, "summer next")
	check_eq(FestivalModel.next_from(13)["in_days"], 0, "today")
	check_eq(FestivalModel.next_from(98)["day"], 125, "wraps into next year")

func test_the_calendar_marks_today_and_the_fair() -> void:
	var cells := CalendarPage.cells(40)
	check_eq(cells.size(), 28, "four weeks")
	check_eq(cells[0]["day"], 29, "summer starts")
	check_eq(cells[11]["number"], 12, "numbered from one")
	check(cells[11]["today"], "day 40 is the 12th")
	check_eq(cells[12]["festival"], "Lantern Night", "flagged")
	check(cells[5]["weekend"] and not cells[4]["weekend"], "weekends")
	check_eq(CalendarPage.heading(113), "Calendar  -  Spring, year 2", "years")
	check(CalendarPage.note(40).begins_with("Tomorrow"), "eve note")
	for i in 28:
		check(JournalPages.WINDOW.encloses(CalendarPage.cell_rect(i)), "cell %d inside the window" % i)

func test_neighbours_talk_about_a_near_fair_only() -> void:
	check_eq(FestivalModel.chatter(5, "Odalys"), "", "too early")
	for day in [10, 11, 12, 13]:
		for who in ["Odalys", "Mr. Okafor", "2", "4", "6"]:
			var line := FestivalModel.chatter(day, who)
			check(line.length() > 0 and not line.contains("%"), "%s on day %d" % [who, day])

func test_spectators_shuffle_aside_and_drift_back() -> void:
	var home := Vector2(100, 100)
	var off := FestivalMath.crowd_shuffle(Vector2.ZERO, home, Vector2(90, 100), 0.1)
	check(off.x > 0.0, "pushed away from a player on the left")
	check(is_zero_approx(off.y), "straight along the line")
	for i in 60:
		off = FestivalMath.crowd_shuffle(off, home, Vector2(95, 100), 0.1)
	check(off.length() <= FestivalMath.CROWD_MAX + 0.001, "never further than the cap")
	for i in 60:
		off = FestivalMath.crowd_shuffle(off, home, Vector2(900, 900), 0.1)
	check(off.length() < 0.1, "back home once the player has left")
	var a := FestivalMath.crowd_shuffle(Vector2.ZERO, home, Vector2(90, 100), 0.1)
	var b := FestivalMath.crowd_shuffle(FestivalMath.crowd_shuffle(Vector2.ZERO, home, Vector2(90, 100), 0.05), home, Vector2(90, 100), 0.05)
	check(absf(a.x - b.x) < 2.0, "similar at 10 and 20 fps")
	check_eq(FestivalMath.crowd_shuffle(Vector2.ZERO, home, home, 0.1).is_finite(), true, "standing on a spot is safe")
