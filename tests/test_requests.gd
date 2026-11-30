extends BaseTest

func _bag() -> Inventory:
	return Inventory.new(30, {})

## The first day from `from` whose offer matches.
func _day_for(pred: Callable, from: int = 1) -> int:
	for d in range(from, from + 2000):
		if pred.call(NeighbourRequests.offer(d)):
			return d
	return -1

func test_data_is_obtainable_and_never_sold_by_a_shop() -> void:
	var items: Dictionary = DataDB.load_json("items")
	var res: Dictionary = NeighbourRequests.cfg()["residents"]
	check_eq(res.size(), 8)
	for who in res:
		check(Friendship.is_resident(who), who)
		for w in res[who]:
			var id := String(w["item"])
			check(items.has(id), "unknown item " + id)
			check(not bool(items[id].get("buy", false)) and not items[id].has("buy_price"), "buyable: " + id)
			check(int(w["n"]) >= 1 and int(w["n"]) <= int(items[id]["stack"]), "count " + id)
			check(String(w["ask"]) != "")
			check(Friendship.reaction(who, id) != "disliked", "%s dislikes %s" % [who, id])
	check(int(NeighbourRequests.cfg()["max_accepted"]) <= NeighbourRequests.MAX_SHOWN)

func test_offer_is_deterministic_in_season_and_varied() -> void:
	var crops: Dictionary = DataDB.load_json("crops")
	var fish: Dictionary = DataDB.load_json("fish")
	var people := {}
	for d in range(1, 225):
		var o := NeighbourRequests.offer(d)
		check_eq(NeighbourRequests.offer(d), o, "same day, same offer")
		check(not o.is_empty())
		people[o["who"]] = true
		var s := NeighbourRequests.season_of(d)
		var src: Dictionary = crops if crops.has(o["item"]) else (fish if fish.has(o["item"]) else {})
		if not src.is_empty():
			var seasons: Array = src[o["item"]].get("season", src[o["item"]].get("seasons", []))
			check(seasons.any(func(x): return int(x) == s), "day %d %s out of season" % [d, o["item"]])
	check_eq(people.size(), 8, "everyone asks sooner or later")
	check_eq(NeighbourRequests.season_of(29), 1)
	check(not NeighbourRequests.in_season({"item": "pumpkin"}, 0))
	check(not NeighbourRequests.in_season({"item": "jam", "seasons": [0.0, 1.0]}, 3))

func test_reward_is_between_one_and_a_half_and_two_times_value() -> void:
	var items: Dictionary = DataDB.load_json("items")
	for who in NeighbourRequests.cfg()["residents"]:
		for w in NeighbourRequests.cfg()["residents"][who]:
			var value: float = float(items[w["item"]]["price"]) * int(w["n"])
			var cash := NeighbourRequests.reward_cash(w["item"], int(w["n"]))
			check(cash >= value * 1.5 and cash <= value * 2.0, "%s %d" % [w["item"], cash])

func test_one_offer_a_day_and_a_limit_on_jobs() -> void:
	var q := NeighbourRequests.new()
	check(q.accept(1)["ok"])
	check(q.open_offer(1).is_empty())
	check(not q.accept(1)["ok"], "the same day's offer cannot be taken twice")
	check(q.accept(2)["ok"])
	check(not q.accept(3)["ok"], "two at a time")
	check_eq(q.accepted.size(), 2)
	check(not q.open_offer(3).is_empty(), "still posted while your hands are full")

func test_one_offer_stays_taken_after_delivery() -> void:
	var q := NeighbourRequests.new()
	q.accept(1)
	var r: Dictionary = q.accepted[0]
	var bag := _bag()
	bag.add(r["item"], r["n"])
	check(not q.deliver(r["who"], 1, bag).is_empty())
	check(not q.accept(1)["ok"], "no second job the same day")

func test_lapses_after_its_days_with_no_penalty() -> void:
	var q := NeighbourRequests.new()
	q.accept(10)
	var r: Dictionary = q.accepted[0]
	var days := int(NeighbourRequests.cfg()["days"])
	check_eq(NeighbourRequests.days_left(r, 10), days)
	check_eq(NeighbourRequests.days_left(r, 10 + days - 1), 1)
	var bag := _bag()
	bag.add(r["item"], r["n"])
	check(q.deliverable(r["who"], 10 + days - 1, bag) == 0, "last day still counts")
	check(q.deliver(r["who"], 10 + days, bag).is_empty(), "too late")
	check_eq(NeighbourRequests.held(bag, r["item"]), int(r["n"]), "goods stay yours")
	q.expire(10 + days)
	check(q.accepted.is_empty())

func test_delivery_needs_the_right_person_and_enough() -> void:
	var d := _day_for(func(o): return o["item"] == "turnip")
	var q := NeighbourRequests.new()
	q.accept(d)
	var r: Dictionary = q.accepted[0]
	var other := "Dev Rao" if r["who"] != "Dev Rao" else "Mr. Okafor"
	var bag := _bag()
	bag.add("turnip", int(r["n"]) - 2)
	check(q.deliver(r["who"], d, bag).is_empty(), "not enough")
	bag.add("turnip_gold", 1)
	bag.add("turnip_silver", 4)
	check(q.deliver(other, d, bag).is_empty(), "wrong person")
	var got := q.deliver(r["who"], d, bag)
	check_eq(got["cash"], NeighbourRequests.reward_cash("turnip", r["n"]))
	check_eq(got["points"], int(NeighbourRequests.cfg()["points"]))
	check_eq(bag.count("turnip"), 0, "plain ones go first")
	check_eq(bag.count("turnip_silver"), 2)
	check_eq(bag.count("turnip_gold"), 1, "gold kept")
	check(q.accepted.is_empty())
	check(q.deliver(r["who"], d, bag).is_empty(), "paid once")

func test_grudge_halves_friendship_only() -> void:
	var q := NeighbourRequests.new()
	q.accept(1)
	var r: Dictionary = q.accepted[0]
	var bag := _bag()
	bag.add(r["item"], r["n"])
	var got := q.deliver(r["who"], 1, bag, true)
	check_eq(got["cash"], r["cash"])
	check_eq(got["points"], int(r["points"]) / 2)

func test_save_and_load_through_json() -> void:
	var q := NeighbourRequests.new()
	q.accept(4)
	q.accept(5)
	var back := NeighbourRequests.new()
	back.from_dict(JSON.parse_string(JSON.stringify(q.to_dict())))
	check_eq(back.to_dict(), q.to_dict())
	check(not back.accept(5)["ok"], "taken day survives")
	back.from_dict({})
	check(back.accepted.is_empty() and back.taken_day == 0, "old saves load clean")
	back.from_dict({"accepted": [{"who": "nobody", "item": "turnip"}, {"who": "Dev Rao", "item": "unobtanium"}]})
	check(back.accepted.is_empty())

func test_game_state_saves_and_loads_requests() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/game_state.gd")   # GameState cannot compile in tests
	check(src.contains("\"requests\": requests.to_dict()"), "saved")
	check(src.contains("requests.from_dict(d.get(\"requests\""), "loaded")

func test_page_summaries() -> void:
	var f := Friendship.new()
	var cap := int(Friendship.cfg()["gifts_per_week"])
	check_eq(NeighbourRequests.gifts_left(f, "Dev Rao", 1), cap)
	f.give("Dev Rao", "kale", 1)
	check_eq(NeighbourRequests.gifts_left(f, "Dev Rao", 2), cap - 1)
	check_eq(NeighbourRequests.gifts_left(f, "Dev Rao", 8), cap, "new week")
	f.give("Dev Rao", "wood", 2)
	var t := NeighbourRequests.tastes(f, "Dev Rao")
	check_eq(t["found"], 1, "neutral things are not tastes")
	check_eq(t["liked"], ["Kale"])

func test_page_layout_fits_the_screen() -> void:
	var screen := Rect2(0, 0, 640, 360)
	var panel := NeighbourRequests.PANEL
	check(screen.encloses(panel.grow(6)))
	var rects: Array = [NeighbourRequests.offer_rect()]
	for i in NeighbourRequests.MAX_SHOWN:
		rects.append(NeighbourRequests.accepted_rect(i))
	check_eq(Friendship.cfg()["residents"].size(), NeighbourRequests.RESIDENTS)
	for i in NeighbourRequests.RESIDENTS:
		rects.append(NeighbourRequests.resident_rect(i))
	for i in rects.size():
		check(panel.encloses(rects[i]), "inside %d" % i)
		for j in i:
			check(not (rects[i] as Rect2).intersects(rects[j]), "overlap %d %d" % [i, j])
	check(NeighbourRequests.resident_rect(NeighbourRequests.RESIDENTS - 1).end.y + 24 <= panel.end.y, "two footer lines fit")
	check_eq(NeighbourRequests.entry_at(NeighbourRequests.offer_rect().get_center()), 0)
	check_eq(NeighbourRequests.entry_at(NeighbourRequests.resident_rect(7).get_center()), 8)
	check_eq(NeighbourRequests.entry_at(Vector2(5, 5)), -1)

func test_friends_key_is_free_and_rebindable() -> void:
	var d := KeyBinds.defaults()
	check_eq(d["neighbours"], KEY_O)
	check_eq(KeyBinds.refusal("neighbours", KEY_O), "")
	check(["O", "Friends"] in KeyLegend.rows("foot"))

func test_every_asker_can_be_reached_and_homebodies_post_again() -> void:
	var askers := {}
	for day in range(1, 600):
		var o := NeighbourRequests.offer(day)
		check(not o.is_empty(), "an offer on day %d" % day)
		check(NeighbourRequests.can_meet(String(o["who"])), "%s can be met" % o["who"])
		askers[o["who"]] = true
	check_eq(askers.size(), 8, "homebodies answer their doors, so everyone posts jobs")

func test_offers_respect_progress() -> void:
	var gated := {"egg": "chicken", "milk": "cow", "cheese": "cow", "wool": "sheep", "goat_cheese": "goat", "copper_bar": "mine"}
	for day in range(1, 400):
		var fresh := NeighbourRequests.offer(day, [])
		check(not fresh.is_empty(), "a new farmer still gets an offer on day %d" % day)
		check(not gated.has(fresh.get("item", "")), "day %d asks a new farmer for %s" % [day, fresh.get("item", "")])
		var hens := NeighbourRequests.offer(day, ["chicken"])
		check(not gated.has(hens.get("item", "")) or hens["item"] == "egg", "only eggs open up with hens")
	check_eq(NeighbourRequests.progress([{"id": "cow"}], false), ["cow"])
	check_eq(NeighbourRequests.progress([], true), ["mine"])

func test_the_posted_offer_does_not_swap_during_the_day() -> void:
	var day := -1
	for d in range(1, 400):
		if NeighbourRequests.offer(d, []) != NeighbourRequests.offer(d):
			day = d
			break
	check(day > 0, "some day differs with progress")
	var q := NeighbourRequests.new()
	var first := q.open_offer(day, [])
	check_eq(q.open_offer(day, ["*"]), first, "taming something at noon keeps the morning's offer")
	var again := NeighbourRequests.new()
	again.from_dict(JSON.parse_string(JSON.stringify(q.to_dict())))
	check_eq(again.open_offer(day, ["*"]), first, "and so does loading")
	check(bool(again.accept(day, ["*"])["ok"]))
	check_eq(again.accepted[0]["who"], first["who"])
