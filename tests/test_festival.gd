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
