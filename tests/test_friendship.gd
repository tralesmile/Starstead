extends BaseTest

func test_data_names_real_residents_and_items() -> void:
	var items: Dictionary = DataDB.load_json("items")
	var homes: Dictionary = Household.cfg()["homes"]
	var names := []
	for h in homes:
		for m in homes[h]:
			names.append(String(m["name"]))
	for who in Friendship.cfg()["residents"]:
		check(who in names, "%s lives nowhere" % who)
		var r: Dictionary = Friendship.cfg()["residents"][who]
		var all: Array = r["loved"] + r["liked"] + r["disliked"]
		for id in all:
			check(items.has(id), "%s: unknown item %s" % [who, id])
			check(all.count(id) == 1, "%s lists %s twice" % [who, id])
		for t in r["rewards"]:
			for id in t["items"]:
				check(items.has(id), "%s reward: unknown item %s" % [who, id])

func test_one_hello_a_day_counts() -> void:
	var f := Friendship.new()
	check(f.greet("Dev Rao", 1) == 12, "first hello should count")
	check(f.greet("Dev Rao", 1) == 0, "second hello the same day should not")
	check(f.greet("Dev Rao", 2) == 12, "next day counts again")
	check(f.greet("a tenant", 1) == 0, "strangers have no hearts")

func test_gift_limits_per_day_and_week() -> void:
	var f := Friendship.new()
	check(f.give("Dev Rao", "kale", 1)["ok"], "first gift")
	check(not f.give("Dev Rao", "kale", 1)["ok"], "one a day")
	check(f.give("Dev Rao", "kale", 2)["ok"], "second this week")
	check(not f.give("Dev Rao", "kale", 3)["ok"], "two a week")
	check(f.give("Dev Rao", "kale", 8)["ok"], "a new week")

func test_tastes_quality_and_grudges() -> void:
	check(Friendship.reaction("Dev Rao", "kale_soup") == "loved", "loved")
	check(Friendship.reaction("Dev Rao", "kale_gold") == "liked", "gold kale is still kale")
	check(Friendship.reaction("Margaux Delacroix", "gold_bar") == "loved", "a gold BAR is not gold-quality 'bar'")
	check(Friendship.gift_points("Dev Rao", "kale_gold", false) > Friendship.gift_points("Dev Rao", "kale_silver", false), "gold beats silver")
	check(Friendship.gift_points("Dev Rao", "kale_silver", false) > Friendship.gift_points("Dev Rao", "kale", false), "silver beats plain")
	check(Friendship.gift_points("Dev Rao", "jerky", false) < 0, "disliked costs")
	var f := Friendship.new()
	check(not f.give("Dev Rao", "kale", 1, true)["ok"], "a robbed household refuses ordinary gifts")
	check(f.gift_refusal("Dev Rao", 1) == "", "a refusal must not use up the day")
	var r := f.give("Dev Rao", "kale_soup", 1, true)
	check(r["ok"] and int(r["delta"]) == 40, "a loved gift gets through at half value")

func test_points_stay_in_range_and_rewards_are_owed_once() -> void:
	var f := Friendship.new()
	f.add("Dev Rao", -50)
	check(f.points_of("Dev Rao") == 0, "no negative hearts")
	f.add("Dev Rao", 5000)
	check(f.hearts("Dev Rao") == 8, "capped at eight")
	var seen := []
	while not f.due_reward("Dev Rao").is_empty():
		var t := int(f.due_reward("Dev Rao")["hearts"])
		seen.append(t)
		f.claim("Dev Rao", t)
	check(seen == [2, 4, 6], "each tier once, in order: %s" % [seen])

func test_welcome_gift_forgives_a_scare() -> void:
	var m := CityMemory.new()
	m.near_miss(3, 600.0, "Dev Rao")
	check(m.remark("Dev Rao", 3) != "", "upset first")
	check(m.forgive("Dev Rao"), "there was something to forgive")
	check(m.remark("Dev Rao", 3) == "", "no longer upset")
	check(not m.forgive("Dev Rao"), "nothing left")

func test_save_round_trip_through_json() -> void:
	var f := Friendship.new()
	f.greet("Dev Rao", 4)
	f.give("Dev Rao", "kale_soup", 4)
	f.claim("Dev Rao", 2)
	var g := Friendship.new()
	g.from_dict(JSON.parse_string(JSON.stringify(f.to_dict())))
	check(g.points_of("Dev Rao") == f.points_of("Dev Rao"), "points")
	check(not g.give("Dev Rao", "kale", 4)["ok"], "today's gift remembered")
	check(2 in g.claimed["Dev Rao"], "claimed tier stays an int")
	check(g.known["Dev Rao"]["kale_soup"] == "loved", "taste remembered")

func test_gift_list_fits_the_screen_and_scrolls() -> void:
	check(Rect2(0, 0, 640, 360).encloses(Friendship.PANEL.grow(6)), "panel on screen")
	check(Friendship.PANEL.encloses(Friendship.row_rect(Friendship.ROWS - 1)), "last row inside the panel")
	check(Friendship.row_at(Friendship.row_rect(3).get_center(), 5) == 3, "click hits its row")
	check(Friendship.row_at(Friendship.row_rect(6).get_center(), 5) == -1, "empty rows ignore clicks")
	var top := 0
	for sel in 25:
		top = Friendship.scroll_for(sel, 25, top)
		check(sel >= top and sel < top + Friendship.ROWS, "selection %d off screen" % sel)

func test_hud_date_names_the_weekday() -> void:
	var c := GameClock.new()
	c.day = 6
	check_eq(HudText.hud_date(c), "Sat Spring 6")
	var f := ThemeDB.fallback_font
	c.day = 24 + 3 * GameClock.DAYS_PER_SEASON - GameClock.DAYS_PER_SEASON
	for day in range(1, 4 * GameClock.DAYS_PER_SEASON + 1):
		c.day = day
		var w := f.get_string_size(HudText.hud_date(c), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + f.get_string_size("23:59", HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
		check(w + 33 + 6 + 4 <= 160.0, "day %d: date and time collide (%d px)" % [day, int(w)])

func test_tools_are_never_offered() -> void:
	var defs: Dictionary = DataDB.load_json("items")
	var slots := [{"id": "kale", "n": 3}, {"id": "axe_iron", "n": 1}, null, {"id": "kale", "n": 2}]
	check(Friendship.giftable(slots, defs) == ["kale"], "only the kale, once")
