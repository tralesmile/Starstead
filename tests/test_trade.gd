extends BaseTest

func _bag() -> Inventory:
	return Inventory.new(30, {})

func _menu(market: MarketModel, day: int) -> ShopMenu:
	var m := ShopMenu.new(DataDB.load_json("items"))
	m.market = market
	m.day = day
	return m

func test_data_is_consistent() -> void:
	var data: Dictionary = DataDB.load_json("trade")
	var items: Dictionary = DataDB.load_json("items")
	for g in data["groups"]:
		for id in data["groups"][g]["items"]:
			check(items.has(id), "group %s: %s is an item" % [g, id])
	for m in data["markets"]:
		for side in ["wants", "gluts"]:
			for g in m[side]:
				check(data["groups"].has(g), "%s %s group %s exists" % [m["id"], side, g])
				check((int(m[side][g]) > 0) == (side == "wants"), "%s %s sign" % [m["id"], g])
				check(absi(int(m[side][g])) <= 35, "premiums stay modest")
		check(m["board"].has("at") or m["board"].has("near"), "%s has a board spot" % m["id"])
		for id in m.get("order", {}).get("pool", []):
			check(TradeModel.tradeable(id), "%s pool: %s may be exported" % [m["id"], id])
			check(TradeModel.pct(m["id"], id) > 0, "%s pool: %s is wanted there" % [m["id"], id])
	check_eq(TradeModel.market_ids("earth").size(), 4)
	check_eq(TradeModel.market_ids("moon"), ["crater_marius", "tycho_ridge", "shackleton_rim", "kryos_flats", "verdance_basin", "sirocco_reach"], "markets are listed per world")

func test_homestead_is_the_stall_price() -> void:
	check(TradeModel.order("homestead", 5).is_empty())
	for id in DataDB.load_json("items"):
		check_eq(TradeModel.pct("homestead", id), 0)
	check_eq(TradeModel.pct("highlands", "tuna"), 30)
	check_eq(TradeModel.pct("halden", "tuna"), -20)
	check(TradeModel.price_line("highlands", "wants").contains("fish +30%"))

## Nothing money can buy (or that is made from it) may ever be exported: no buy-and-resell.
func test_shop_goods_are_refused_everywhere() -> void:
	var items: Dictionary = DataDB.load_json("items")
	for id in items:
		if bool(items[id].get("buy", false)) or items[id].has("buy_price") or id in TradeModel.DEALER_GOODS:
			check(not TradeModel.tradeable(id), "%s is bought, so never exported" % id)
			for mid in TradeModel.market_ids():
				var t := TradeModel.new()
				var bag := _bag()
				bag.add(id, 1)
				check(not t.sell_spot(bag, _menu(MarketModel.new(), 3), mid, id)["ok"], "%s spot refuses %s" % [mid, id])
	check(not TradeModel.tradeable("scarecrow"), "crafted from bought wood")
	check(not TradeModel.tradeable("arrow"), "crafted from bought wood")
	for day in range(1, 113):
		for mid in TradeModel.market_ids():
			var o := TradeModel.order(mid, day)
			if not o.is_empty():
				check(TradeModel.tradeable(o["item"]), "%s day %d orders %s" % [mid, day, o["item"]])

## Cooked or butchered goods that can be exported never use a shop ingredient.
func test_no_recipe_turns_money_into_exports() -> void:
	for file in ["crafting", "butcher", "recipes"]:
		for r in DataDB.load_json(file).values():
			if TradeModel.tradeable(String(r["makes"])):
				for need in r["needs"]:
					check(not TradeModel.shop_goods().has(need), "%s needs bought %s" % [r["makes"], need])

func test_orders_are_deterministic_and_hold_for_their_period() -> void:
	for mid in ["halden", "gull_isle", "highlands"]:
		var every := int(TradeModel.market(mid)["order"]["every"])
		var seen := {}
		var lengths := {}
		for day in range(1, 113):
			var o := TradeModel.order(mid, day)
			check(not o.is_empty(), "%s always has an order" % mid)
			check_eq(o, TradeModel.order(mid, day), "deterministic")
			check(day >= int(o["start"]) and day <= int(o["until"]), "%s day %d inside its period" % [mid, day])
			check_eq(int(o["until"]) - int(o["start"]) + 1, every)
			check_eq(o, TradeModel.order(mid, maxi(int(o["start"]), 1)), "same order all period")
			check(int(o["n"]) >= TradeModel.MIN_N and int(o["n"]) <= TradeModel.MAX_N)
			seen[o["item"]] = true
			lengths[int(o["start"])] = true
		check(seen.size() >= 5, "%s varies (%d kinds)" % [mid, seen.size()])

func test_orders_follow_the_seasons() -> void:
	var crops: Dictionary = DataDB.load_json("crops")
	var fish: Dictionary = DataDB.load_json("fish")
	for day in range(1, 113):
		for mid in TradeModel.market_ids():
			var o := TradeModel.order(mid, day)
			if o.is_empty():
				continue
			var season := ((maxi(int(o["start"]), 1) - 1) / 28) % 4
			if crops.has(o["item"]):
				check(crops[o["item"]]["season"].any(func(s): return int(s) == season), "%s in season day %d" % [o["item"], day])
			if fish.has(o["item"]):
				check(fish[o["item"]]["seasons"].any(func(s): return int(s) == season), "%s in season day %d" % [o["item"], day])

func test_deliver_once() -> void:
	var t := TradeModel.new()
	var o := TradeModel.order("halden", 5)
	var bag := _bag()
	bag.add(o["item"], int(o["n"]) - 1)
	check(not t.can_deliver(bag, "halden", 5))
	var r := t.deliver(bag, "halden", 5)
	check(not r["ok"], "one short")
	check_eq(bag.count(o["item"]), int(o["n"]) - 1, "a short delivery takes nothing")
	bag.add(o["item"], int(o["n"]) + 1)
	r = t.deliver(bag, "halden", 5)
	check(r["ok"])
	check_eq(int(r["pay"]), int(o["pay"]))
	check_eq(bag.count(o["item"]), int(o["n"]), "takes exactly the order")
	for d in range(int(o["start"]), int(o["until"]) + 1):
		check(not t.deliver(bag, "halden", d)["ok"], "one claim per order")
	check(not t.is_claimed("halden", int(o["until"]) + 1), "the next order is open")
	check(not t.is_claimed("highlands", 5), "claims are per board")
	check(not t.deliver(bag, "homestead", 5)["ok"])

func test_spot_sales_pay_the_premium_up_to_the_room() -> void:
	var t := TradeModel.new()
	var market := MarketModel.new()
	var menu := _menu(market, 2)
	var bag := _bag()
	bag.add("carp", 12)
	bag.add("wood", 5)
	check_eq(TradeModel.wanted_goods(bag, "highlands").size(), 1)
	check(TradeModel.wanted_goods(bag, "halden").is_empty(), "a glut is not bought over the odds")
	var stall := menu._sell_now("carp")
	var r := t.sell_spot(bag, menu, "highlands", "carp")
	check_eq(int(r["money"]), TradeModel.spot_price(stall, 30))
	check(int(r["money"]) > stall)
	check_eq(int(market.sold["carp"]), 1, "shares the stall's sell pressure")
	for i in TradeModel.ROOM - 1:
		check(t.sell_spot(bag, menu, "highlands", "carp")["ok"])
	check(not t.sell_spot(bag, menu, "highlands", "carp")["ok"], "room is full")
	check_eq(bag.count("carp"), 12 - TradeModel.ROOM)
	check_eq(t.room_left("highlands", 3), TradeModel.ROOM, "room again tomorrow")
	check(not t.sell_spot(bag, menu, "halden", "carp")["ok"])

func test_save_roundtrip_and_old_saves() -> void:
	var t := TradeModel.new()
	var o := TradeModel.order("gull_isle", 6)
	var bag := _bag()
	bag.add(o["item"], int(o["n"]))
	t.deliver(bag, "gull_isle", 6)
	var menu := _menu(MarketModel.new(), 6)
	bag.add("carp", 1)
	t.sell_spot(bag, menu, "highlands", "carp")
	var u := TradeModel.new()
	u.from_dict(JSON.parse_string(JSON.stringify(t.to_dict())))
	check(u.is_claimed("gull_isle", 6))
	check_eq(u.room_left("highlands", 6), TradeModel.ROOM - 1)
	u.from_dict({})
	check(not u.is_claimed("gull_isle", 6))
	var g = load("res://scripts/game_state.gd").new()
	g.trade.from_dict(t.to_dict())
	var h = load("res://scripts/game_state.gd").new()
	check(h.from_dict(JSON.parse_string(JSON.stringify(g.to_dict()))))
	check(h.trade.is_claimed("gull_isle", 6), "GameState saves claimed orders")
	var old: Dictionary = g.to_dict().duplicate()
	old.erase("trade")
	check(h.from_dict(JSON.parse_string(JSON.stringify(old))), "old save loads")
	check(h.trade.claimed.is_empty())
	g.free()
	h.free()

func test_window_fits_the_screen() -> void:
	var screen := Rect2(0, 0, 640, 360)
	check(screen.encloses(TradeModel.BOX.grow(6)))
	check(TradeModel.BOX.encloses(TradeModel.order_rect()))
	for i in TradeModel.SELL_ROWS:
		check(TradeModel.BOX.encloses(TradeModel.sell_rect(i)))
		check(not TradeModel.sell_rect(i).intersects(TradeModel.order_rect()))
	check_eq(TradeModel.scroll_for(0, 9), 0)
	check_eq(TradeModel.scroll_for(8, 9), 5)

func test_frost_fleece_pays_most_on_the_ice_and_less_at_home() -> void:
	check(TradeModel.tradeable("frost_fleece"), "fleece may be exported")
	check_eq(TradeModel.pct("kryos_flats", "frost_fleece"), 35)
	check(TradeModel.pct("halden", "frost_fleece") > 0, "Port Halden pays a premium for it")
	check(TradeModel.pct("kryos_flats", "frost_fleece") > TradeModel.pct("halden", "frost_fleece"))
	check_eq(TradeModel.pct("homestead", "frost_fleece"), 0)
	var t := TradeModel.new()
	var bag := _bag()
	bag.add("frost_fleece", 4)
	check_eq(TradeModel.wanted_goods(bag, "kryos_flats").size(), 1, "the Kryos board takes it from the bag")
	var menu := _menu(MarketModel.new(), 2)
	var stall := menu._sell_now("frost_fleece")
	var r := t.sell_spot(bag, menu, "kryos_flats", "frost_fleece")
	check(r["ok"] and int(r["money"]) == TradeModel.spot_price(stall, 35) and int(r["money"]) > stall)
