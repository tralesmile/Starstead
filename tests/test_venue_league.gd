extends BaseTest
## The neighbour league on your own venues (VenueLeague) and its results card.

func test_every_venue_type_has_three_named_rivals() -> void:
	for type in VenueModel.data()["types"]:
		var rivals: Array = VenueLeague.data()["types"][type]["rivals"]
		check_eq(rivals.size(), 3)
		for r in rivals:
			check(String(r["name"]) != "" and float(r["skill"]) > 0.25 and float(r["skill"]) < 0.9, "%s rival" % type)

func test_your_score_against_their_skill_decides() -> void:
	check_eq(VenueLeague.judge(0.8, 0.5), "win")
	check_eq(VenueLeague.judge(0.6, 0.5), "draw")
	check_eq(VenueLeague.judge(0.4, 0.5), "draw")
	check_eq(VenueLeague.judge(0.2, 0.5), "loss")

func test_a_perfect_season_wins_prize_trophy_and_sharper_rivals() -> void:
	var l := VenueLeague.new()
	var before := l.skill("court", 1)
	check_eq(l.next_opponent("court"), "Ife Okafor")
	var a := l.play("court", 1.0)
	check_eq(a["result"], "win")
	check_eq(a["champion"], "")
	check_eq(a["next"], "Dev Rao")
	l.play("court", 1.0)
	var c := l.play("court", 1.0)
	check_eq(c["champion"], VenueLeague.YOU)
	check_eq(c["prize"], 300)
	check_eq(c["table"][0]["pts"], 9)
	check_eq(l.titles("court"), 1)
	check_eq(l.titles("pitch"), 0)
	check(l.skill("court", 1) > before)
	check_eq(l.standings("court")[0]["p"], 0)   # fresh season
	check_eq(l.next_opponent("court"), "Ife Okafor")

func test_a_forfeited_season_pays_nothing() -> void:
	var l := VenueLeague.new()
	var c := {}
	for i in 3:
		c = l.play("ring", 0.0)
		check_eq(c["result"], "loss")
	check(c["champion"] != VenueLeague.YOU and c["champion"] != "")
	check_eq(c["prize"], 0)
	check_eq(l.titles("ring"), 0)

func test_the_other_fixture_is_seeded_and_everyone_plays_each_round() -> void:
	var a := VenueLeague.new()
	var b := VenueLeague.new()
	var x := a.play("pitch", 0.6)
	var y := b.play("pitch", 0.6)
	check_eq(str(x), str(y))
	for row in x["table"]:
		check_eq(row["p"], 1)
	check(x["other"][0] != x["rival"] and x["other"][1] != x["rival"])

func test_skill_is_capped() -> void:
	var l := VenueLeague.new()
	l.from_dict({"court": {"titles": 50}})
	check(l.skill("court", 3) <= float(VenueLeague.data()["max_skill"]) + 0.0001)
	check_eq(VenueLeague.judge(1.0, l.skill("court", 3)), "win")

func test_save_roundtrip_is_stable() -> void:
	var l := VenueLeague.new()
	l.play("court", 0.8)
	l.play("ring", 1.0)
	var text := JSON.stringify(l.to_dict())
	var again := VenueLeague.new()
	again.from_dict(JSON.parse_string(text))
	check_eq(JSON.stringify(again.to_dict()), text)
	check_eq(str(again.play("court", 0.4)), str(l.play("court", 0.4)))

func test_the_card_fits_the_screen() -> void:
	check(Rect2(0, 0, 640, 360).encloses(VenueLeagueView.PANEL))
