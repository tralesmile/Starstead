extends BaseTest
## PLAYTEST question 6 (money/energy pacing over one day), checked by a scripted sensible new player (DayOneSim).

func _sim() -> Dictionary:
	return DayOneSim.new().run()

func test_new_game_values_match_the_source() -> void:
	# DayOneSim copies the values GameState/Main set (tests cannot load them): fail if the game changes them.
	var gs := FileAccess.get_file_as_string("res://scripts/game_state.gd")
	check(gs.contains("var money: int = %d" % DayOneSim.START_MONEY), "start money matches GameState")
	var main := FileAccess.get_file_as_string("res://scripts/main.gd")
	check(main.contains("GameState.bag.add(\"turnip_seed\", %d)" % int(DayOneSim.STARTER_BAG["turnip_seed"])), "starter seeds match Main")
	check(main.contains("GameState.bag.add(\"turnip\", %d)" % int(DayOneSim.STARTER_BAG["turnip"])), "starter turnips match Main")

func test_day_plays_out() -> void:
	var r := _sim()
	check_eq(int(r.planted), DayOneSim.FIELD_TILES, "all starter seeds planted")
	check_eq(int(r.actions.get("watering_can", 0)), DayOneSim.FIELD_TILES, "wood for a can, and the field watered")
	check(int(r.actions.get("job_farmhand", 0)) == 1, "a day-1 job is open and affordable in the morning")
	check(float(r.bed_min) < float(GameClock.DAY_LENGTH_MIN), "home before the 02:00 pass-out")

func test_day_one_earns_and_buys_seeds() -> void:
	var r := _sim()
	var items = DataDB.load_json("items")
	check(int(r.earned) > 0, "something is earned on day 1")
	check(int(r.actions.get("sell", 0)) > 0, "something sellable was gathered on day 1")
	check(int(r.earned) >= Shop.buy_price(items, DayOneSim.SEED), "takings alone buy another seed packet")
	check(int(r.seeds_bought) >= 1, "the evening shop visit restocks seeds")
	check(int(r.money) > DayOneSim.START_MONEY, "the purse grew")

func test_energy_runs_low_but_not_before_midday() -> void:
	var r := _sim()
	check(float(r.energy_out_min) >= (12 - GameClock.DAY_START_HOUR) * 60.0, "energy lasts until midday (out at %s)" % r.energy_out)
	check(float(r.energy) <= Energy.MAX * 0.3, "energy matters: under 30%% left by bed (%d)" % int(r.energy))
	check(float(r.energy) >= 0.0, "never below zero")

func test_no_day_one_exploit() -> void:
	# Ten days of a day-1 routine must not clear Grandma's debt (story.json): the debt is a season's goal.
	var r := _sim()
	var story = DataDB.load_json("story")
	check(int(r.earned) * 10 < int(story.debt_total), "day-1 takings x10 stay below the debt ($%d/day)" % int(r.earned))

func test_deterministic() -> void:
	var a := _sim()
	var b := _sim()
	check_eq(a.money, b.money)
	check_eq(a.energy, b.energy)
	check_eq(a.energy_out, b.energy_out)
	check_eq(JSON.stringify(a.timeline), JSON.stringify(b.timeline))

func test_afternoon_is_not_idle() -> void:
	# Run 112: after energy runs out there are wild finds on the meadow that cost nothing (WildForage).
	var r := _sim()
	check(int(r.actions.get("forage", 0)) >= WildForage.SPOTS - 1, "the tired afternoon forages (%d finds)" % int(r.actions.get("forage", 0)))

func test_afternoon_has_energy_free_social_play() -> void:
	var r := _sim()
	check_eq(int(r.greets), 3, "three neighbours greeted")
	check(int(r.gifts) >= 1, "a gift is given from the bag")
	check(int(r.friend_points) >= 36 + 15, "hellos plus a gift earn friendship points (%d)" % int(r.friend_points))
	check(float(r.bed_min) < float(GameClock.DAY_LENGTH_MIN), "still home before the 02:00 pass-out")
