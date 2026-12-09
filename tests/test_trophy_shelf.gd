extends BaseTest

func test_shelf_is_given_once_on_the_first_win() -> void:
	var f := FestivalModel.new()
	check(not f.shelf_due(2), "no shelf for second place")
	check(f.shelf_due(1), "shelf for the first win")
	check(not f.shelf_due(1), "only once")
	var g := FestivalModel.new()
	g.from_dict(f.to_dict())
	check(not g.shelf_due(1), "given flag is saved")

func test_cups_count_games_with_a_best_score() -> void:
	var f := FestivalModel.new()
	check_eq(f.cups(), 0, "empty")
	f.best = {"seed_fair": 7, "tug": 0, "snowballs": 3}
	check_eq(f.cups(), 2, "zero scores hold no cup")

func test_shelf_is_listed_only_after_it_is_given() -> void:
	var d := HomeDecor.new()
	check(not d.listed("trophy_shelf"), "hidden at first")
	check(d.listed("rug_round"), "normal pieces always listed")
	check(d.give("trophy_shelf"), "given")
	check(d.listed("trophy_shelf"), "listed once owned")
	check(not d.give("trophy_shelf"), "never given twice")
	check_eq(d.cost("trophy_shelf")["money"], 0, "free")

func test_shelf_sprite_follows_cups() -> void:
	check_eq(HomeDecor.sprite_for("trophy_shelf", 0), "decor_trophy_0", "bare")
	check_eq(HomeDecor.sprite_for("trophy_shelf", 9), "decor_trophy_4", "capped")
	check_eq(HomeDecor.sprite_for("rug_round", 3), "decor_rug_round", "others unchanged")
	for n in 5:
		check(ResourceLoader.exists("res://assets/sprites/decor_trophy_%d.png" % n), "sprite %d" % n)
