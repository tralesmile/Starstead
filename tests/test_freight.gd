extends BaseTest

func _built(sites: Array) -> FreightModel:
	var f := FreightModel.new()
	for s in sites:
		f.build(s, 99999)
	return f

func test_every_outpost_has_known_goods_and_market() -> void:
	for site in FreightModel.outpost_ids():
		var o := FreightModel.outpost(site)
		check(not o.is_empty(), site + " has data")
		check(not TradeModel.market(o["market"]).is_empty(), site + " market exists")
		for id in o["yields"]:
			check(FreightModel.price_of(id) > 0, id + " has a price")
	for m in FreightModel.data()["markets"]:
		check(not TradeModel.market(m).is_empty(), str(m) + " exists")

func test_build_costs_and_refusals() -> void:
	var f := FreightModel.new()
	check(f.why_not_build("marius", 10) == "money", "too poor")
	var r := f.build("marius", 5000)
	check(r["ok"] and r["cost"] == 4000, "built for its price")
	check(f.why_not_build("marius", 99999) == "built", "only once")
	check(f.why_not_build("nowhere", 99999) == "unknown", "unknown site")

func test_crate_fills_and_is_capped() -> void:
	var f := _built(["shackleton"])
	f.day_tick(Inventory.new(5))
	check(f.crate_count("shackleton") == 6, "one night")
	for i in 30:
		f.day_tick(Inventory.new(5))
	check(f.crate_count("shackleton") == 36, "capped at six nights")
	check(f.account == 0, "nothing sells without an order")

func test_route_needs_outpost_and_buys_one_freighter() -> void:
	var f := FreightModel.new()
	check(f.cycle_route("kryos", 99999)["why"] == "outpost", "no outpost")
	f.build("kryos", 99999)
	check(f.cycle_route("kryos", 100)["why"] == "money", "freighter costs money")
	check(f.cycle_route("kryos", 2000)["cost"] == 1500, "first order buys it")
	check(f.cycle_route("kryos", 0)["ok"], "changing it is free")
	check(f.route_count() == 1, "one order")

func test_route_cycle_skips_own_board_and_returns_to_held() -> void:
	var seen := []
	var at := FreightModel.next_route("marius", "")
	while at != "":
		seen.append(at)
		at = FreightModel.next_route("marius", at)
	check(seen.size() == FreightModel.destinations("marius").size(), "all boards once")
	check(not "crater_marius" in seen, "not its own board")

func test_shipping_pays_board_price_less_fee() -> void:
	var f := _built(["shackleton"])
	f.routes["shackleton"] = "halden"
	var got := f.day_tick(Inventory.new(5))
	var want := roundi(70 * 1.30 * 0.85 * 6)   # Port Halden pays +30% for moon goods, 15% freight fee
	check(got == want, "got %d want %d" % [got, want])
	check(f.account == got and f.earned == got and f.crate_count("shackleton") == 0, "banked, crate shipped")
	check(f.collect() == got and f.account == 0 and f.earned == got, "collect empties the account only")

func test_two_holds_on_one_board_glut_it() -> void:
	var one := _built(["shackleton"])
	one.routes["shackleton"] = "halden"
	var two := _built(["marius"])
	two.routes["marius"] = "halden"
	var both := _built(["marius", "shackleton"])
	both.routes = {"marius": "halden", "shackleton": "halden"}
	var apart := one.day_tick(Inventory.new(5)) + two.day_tick(Inventory.new(5))
	check(both.day_tick(Inventory.new(5)) < apart, "the second lunar ice sells for less")

func test_home_chest_ships_only_wanted_goods_up_to_the_hold() -> void:
	var chest := Inventory.new(10)
	chest.add("turnip", 30)
	chest.add("wood", 20)
	var f := FreightModel.new()
	f.cycle_route(FreightModel.HOME, 5000)
	f.routes[FreightModel.HOME] = "halden"
	var got := f.day_tick(chest)
	check(chest.count("turnip") == 30 - 12, "twelve units a night")
	check(chest.count("wood") == 20, "unwanted goods stay")
	check(got > 0, "paid")

func test_take_crate_keeps_what_does_not_fit() -> void:
	var f := _built(["marius"])
	f.day_tick(Inventory.new(5))
	var bag := Inventory.new(1)
	var taken := f.take_crate("marius", bag)
	check(taken > 0 and f.crate_count("marius") == 8 - taken, "rest waits in the crate")

func test_outposts_pay_back_in_weeks_not_days() -> void:
	for site in FreightModel.outpost_ids():
		var best := 0
		for m in FreightModel.destinations(site):
			best = maxi(best, FreightModel.night_value(site, m))
		var nights := float(FreightModel.outpost(site)["cost"] + 1500) / best
		check(nights > 8.0 and nights < 35.0, "%s pays back in %.1f nights" % [site, nights])

func test_save_round_trip() -> void:
	var f := _built(["verdance", "sirocco"])
	f.cycle_route("verdance", 99999)
	f.day_tick(Inventory.new(5))
	var d: Dictionary = JSON.parse_string(JSON.stringify(f.to_dict()))
	var g := FreightModel.new()
	g.from_dict(d)
	check(JSON.stringify(g.to_dict()) == JSON.stringify(f.to_dict()), "same after load")

func test_lift_spools_then_accelerates() -> void:
	check(FreightModel.lift_height(0.5) == 0.0, "on the pad while spooling")
	var a := FreightModel.lift_height(1.2)
	var b := FreightModel.lift_height(1.7)
	var c := FreightModel.lift_height(2.2)
	check(c - b > b - a and a > 0.0, "speeding up")
	check(absf(FreightModel.spool_shake(0.3)) <= 2.0 and FreightModel.spool_shake(1.0) == 0.0, "shudder only on the pad")

func test_plot_is_found_on_every_world_clear_of_the_house() -> void:
	for site in FreightModel.outpost_ids():
		var m := MoonModel.new(site)
		m.carried = true
		m.set_day(3)
		check(m.depot_rect.has_area(), site + " has a plot")
		check(not m.depot_rect.intersects(m.module_rect), site + " plot clear of the house")
		for x in range(m.depot_rect.position.x, m.depot_rect.end.x):
			check(not m.solid(Vector2i(x, m.depot_rect.end.y)), site + " doorstep open")
		m.depot_built = true
		check(m.solid(m.depot_rect.position), "the works are solid")

func test_ending_pages_follow_the_road_taken() -> void:
	var honest := EndingView.text_pages({"days": 90, "honest": 30, "street": 2, "outposts": 3, "freight": 7000})
	var street := EndingView.text_pages({"days": 90, "honest": 1, "street": 20, "outposts": 1, "freight": 7000})
	check(honest.size() == 4 and honest[1] != street[1], "two roads")
	check("1 outpost " in street[2] and "3 outposts" in honest[2], "plural")

func test_story_ends_after_the_network() -> void:
	var s := StoryModel.new(DataDB.load_json("story"))
	for q in s.quests:
		for st in q["steps"]:
			if not q["id"] in ["freight", "starstead"]:
				s.done[str(st["id"])] = true
	check(String(s.active()["step"]["id"]) == "freight_outpost", "freight comes next")
	s.poll({"stats": {"outposts": 3, "routes": 1, "freight": 6000}})
	check(String(s.active()["step"]["id"]) == "starstead_end", "network done")
	check(s.notify("ending").size() == 1 and s.finished(), "the story can finish")
