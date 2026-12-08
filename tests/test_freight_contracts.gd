extends BaseTest

const ALL := {"marius": true, "tycho": true, "shackleton": true, "kryos": true, "verdance": true, "sirocco": true}

func _offer(n: int = 10, key: String = "1:halden") -> Dictionary:
	return {"key": key, "client": "halden", "good": "turnip", "n": n, "days": 5, "pay": 500}

func test_offers_are_daily_seeded_and_on_different_worlds() -> void:
	var a := FreightContracts.offers(3, ALL, [], 0)
	check(a.size() == 3, "three offers")
	check(a == FreightContracts.offers(3, ALL, [], 0), "same board all day")
	check(a != FreightContracts.offers(4, ALL, [], 0), "a new board tomorrow")
	var worlds := {}
	for o in a:
		worlds[FreightContracts.client(o["client"])["world"]] = true
	check(worlds.size() == 3, "three worlds")

func test_only_obtainable_goods_and_never_shop_goods() -> void:
	for day in range(1, 120):
		var bare := FreightContracts.sources({}, [], day)
		for o in FreightContracts.offers(day, {}, [], 8):
			check(bare.has(o["good"]), "obtainable at home: " + o["good"])
		for o in FreightContracts.offers(day, ALL, [{"id": "cow"}], 8):
			check(TradeModel.tradeable(o["good"]), "not shop stock: " + o["good"])
	var src := FreightContracts.sources({}, [], 1)
	for id in ["moon_regolith", "milk", "cheese", "wool", "wood"]:
		check(not src.has(id), "no source for " + id)
	check(FreightContracts.sources({"marius": true}, [], 1).has("moon_regolith"), "outpost yields count")
	var herd := FreightContracts.sources({}, [{"id": "cow"}], 1)
	check(herd.has("milk") and herd.has("cheese"), "a cow gives milk and cheese")

func test_nobody_orders_their_own_worlds_goods() -> void:
	for day in range(1, 60):
		for o in FreightContracts.offers(day, ALL, [], 0):
			var site := String(FreightContracts.client(o["client"])["site"])
			if site != "":
				check(not FreightModel.outpost(site)["yields"].has(o["good"]), "%s does not buy its own %s" % [site, o["good"]])

func test_pay_is_a_premium_but_bounded_and_deadline_is_feasible() -> void:
	for points in [0, 3, 8]:
		var premium := int(FreightContracts.data()["tiers"][FreightContracts.tier_for(points)]["premium"])
		for day in range(1, 80):
			var src := FreightContracts.sources(ALL, [{"id": "cow"}, {"id": "sheep"}], day)
			for o in FreightContracts.offers(day, ALL, [{"id": "cow"}, {"id": "sheep"}], points):
				var plain := FreightContracts.freight_value(o["good"]) * int(o["n"])
				check(int(o["pay"]) >= plain * 1.25, "clear premium")
				check(absf(float(o["pay"]) - plain * (100 + premium) / 100.0) <= 1.0, "tier premium")
				check(int(o["pay"]) <= FreightModel.price_of(o["good"]) * int(o["n"]) * 2, "never more than double list")
				var s: Dictionary = src[o["good"]]
				check(float(s["rate"]) * (int(o["days"]) - int(s["lead"])) >= int(o["n"]) - 0.01, "can be made in time: " + str(o))

func test_standing_unlocks_bigger_orders() -> void:
	var small := 0
	var big := 0
	for day in range(1, 30):
		for o in FreightContracts.offers(day, ALL, [], 0):
			small += int(o["pay"])
		for o in FreightContracts.offers(day, ALL, [], 8):
			big += int(o["pay"])
	check(big > small * 3, "trusted haulers earn far bigger orders")
	check(FreightContracts.tier_for(2) == 0 and FreightContracts.tier_for(3) == 1 and FreightContracts.tier_for(20) == 2, "tiers")

func test_two_at_a_time_and_each_signed_once() -> void:
	var b := FreightContracts.new()
	check(b.accept(_offer(), 1), "first")
	check(b.why_not_accept(_offer()) == "taken", "once")
	check(b.accept(_offer(5, "1:marius"), 1), "second")
	check(b.why_not_accept(_offer(5, "1:kryos")) == "full", "two at most")

func test_partial_delivery_from_crates_chest_and_bag() -> void:
	var b := FreightContracts.new()
	var bag := Inventory.new(5)
	var chest := Inventory.new(5)
	var crates := {"marius": {"turnip": 3}}
	chest.add("turnip", 2)
	b.accept(_offer(10), 1)
	var r := b.deliver(0, bag, chest, crates)
	check(r["moved"] == 5 and r["pay"] == 0 and b.active[0]["done"] == 5, "part sent")
	check(chest.count("turnip") == 0 and not crates["marius"].has("turnip"), "taken from both")
	bag.add("turnip_gold", 9)
	r = b.deliver(0, bag, chest, crates)
	check(r["finished"] and r["pay"] == 500 and bag.count("turnip_gold") == 4, "gold turnips count, only what is owed")
	check(b.active.is_empty() and b.points == 1 and b.completed == 1, "standing rises")

func test_expiry_pays_little_and_costs_standing() -> void:
	var b := FreightContracts.new()
	var f := FreightModel.new()
	var bag := Inventory.new(5)
	b.points = 4
	bag.add("turnip", 5)
	b.accept(_offer(10), 2)
	b.deliver(0, bag, Inventory.new(1), {})
	check(b.night(6, f) == "" and b.active.size() == 1, "day 6 is the last day")
	check(b.night(7, f) != "" and b.active.is_empty(), "gone on day 7")
	check(f.account > 0 and f.account < FreightContracts.freight_value("turnip") * 5, "salvage is below freight value")
	check(b.points == 3, "a small penalty")

func test_save_roundtrip_is_stable() -> void:
	var b := FreightContracts.new()
	b.accept(FreightContracts.offers(5, ALL, [], 3)[0], 5)
	b.points = 3
	b.completed = 4
	var first := JSON.stringify(b.to_dict())
	var c := FreightContracts.new()
	c.from_dict(JSON.parse_string(first))
	check(JSON.stringify(c.to_dict()) == first, "identical after a save and load")
	c.from_dict({})
	check(c.active.is_empty() and c.points == 0, "old saves start clean")

func test_windows_fit_the_screen() -> void:
	var screen := Rect2(0, 0, 640, 360)
	check(screen.encloses(FreightContracts.PANEL.grow(6)), "panel")
	for i in 3:
		check(FreightContracts.PANEL.encloses(FreightContracts.offer_rect(i)), "offer row")
	for i in 2:
		check(FreightContracts.PANEL.encloses(FreightContracts.active_rect(i)), "contract row")
	check(FreightContracts.offer_rect(2).end.y < FreightContracts.active_rect(0).position.y, "no overlap")
