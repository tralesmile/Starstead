extends BaseTest

func test_tiers_and_cash() -> void:
	var h := HomeUpgrades.new()
	check_eq(h.bag_slots(), 30)
	check_eq(h.can_buy("bag", 100), "cash")
	var r := h.buy("bag", 700)
	check(r.ok)
	check_eq(r.cash, 100)
	check_eq(h.bag_slots(), 40)
	check(h.buy("bag", 9999).ok)
	check_eq(h.bag_slots(), 50)
	check_eq(h.can_buy("bag", 9999), "maxed")
	check_eq(h.can_buy("nope", 5), "unknown")

func test_effects_grow_and_stay_modest() -> void:
	var h := HomeUpgrades.new()
	check_eq(h.eat_mult(), 1.0)
	check_eq(h.sell_mult(), 1.0)
	h.buy("kitchen", 9999)
	h.buy("cellar", 9999)
	check(h.eat_mult() > 1.2)
	check(h.sell_mult() > 1.0 and h.sell_mult() < 1.1)
	h.buy("cellar", 9999)
	check(h.sell_mult() <= 1.1, "cellar must not break the economy audit")

func test_total_sink_and_save() -> void:
	var h := HomeUpgrades.new()
	for id in h.ids():
		while h.can_buy(id, 99999) == "":
			h.buy(id, 99999)
	check(h.total_spent() >= 6000, "a real late-game sink")
	var g := HomeUpgrades.new()
	g.from_dict(h.to_dict())
	check_eq(g.total_spent(), h.total_spent())
	g.from_dict({"bag": 99, "ghost": 3})
	check_eq(g.level("bag"), 2)

func test_labels() -> void:
	var h := HomeUpgrades.new()
	check(h.label("bag").contains("30 slots"))
	check(h.label("cellar").contains("x1.00"))

func test_hooks() -> void:
	var inv := Inventory.new(30, {})
	inv.ensure_size(40)
	check_eq(inv.slots.size(), 40)
	inv.ensure_size(20)
	check_eq(inv.slots.size(), 40, "never shrinks")
	var e := Energy.new()
	e.value = 10.0
	var items := {"stew": {"energy": 20}}
	inv.add("stew", 2)
	check_eq(CookModel.eat(inv, items, e, "stew", 1.5), 30)
	check_eq(CookModel.eat(inv, items, e, "stew"), 20)

func test_second_tier_takes_bars_from_the_bag() -> void:
	var h := HomeUpgrades.new()
	var bag := Inventory.new(10, {})
	check(h.buy("kitchen", 9999, bag).ok, "first tier is cash only")
	check_eq(h.can_buy("kitchen", 9999, bag), "bars")
	bag.add("iron_bar", 3)
	check(not h.buy("kitchen", 9999, bag).ok)
	check_eq(bag.count("iron_bar"), 3, "a refused sale takes nothing")
	check(h.bars_text("kitchen", bag).contains("4 iron bar (you have 3)"))
	check_eq(h.can_buy("kitchen", 10, bag), "cash")
	bag.add("iron_bar", 3)
	check(h.buy("kitchen", 9999, bag).ok)
	check_eq(bag.count("iron_bar"), 2)
	check(h.next_bars("kitchen").is_empty())

func test_bar_items_exist() -> void:
	var h := HomeUpgrades.new()
	var items: Dictionary = DataDB.load_json("items")
	for id in h.ids():
		while h.can_buy(id, 99999) == "":
			for item in h.next_bars(id):
				check(items.has(item), "unknown bar " + str(item))
			h.buy(id, 99999)

func test_built_tiers_show_in_the_farmhouse() -> void:
	var h := HomeUpgrades.new()
	check(h.decor().is_empty())
	h.levels = {"kitchen": 1, "cellar": 2}
	var d := h.decor()
	check_eq(d.size(), 2)
	check_eq(d[0]["frame"], 1)
	check_eq(d[1]["frame"], 5)
	var room := InteriorModel.layout("farmhouse")
	for f in room["furniture"]:   # floor decor keeps clear of furniture
		var r := Rect2(Vector2(f["cell"]) * 32.0, Vector2(f["size"]) * 32.0)
		if f["solid"]:
			check(not r.intersects(Rect2(Vector2(224, 128), Vector2(32, 32))), "hatch under " + str(f["id"]))
