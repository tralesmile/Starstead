extends BaseTest
## Per-building stock: the General store in Port Halden adds goods the village stall does not carry.

func _ids(city: bool) -> Array:
	var menu := ShopMenu.new(DataDB.load_json("items"))
	menu.city = city
	menu.tab = ShopMenu.Tab.BUY
	return menu.entries(Inventory.new()).map(func(e): return e.id)

func test_city_store_adds_to_the_village_stock() -> void:
	var village := _ids(false)
	var town := _ids(true)
	for id in village:
		check(id in town, "city also sells " + id)
	for id in ["hay", "fertiliser", "arrow"]:
		check(id in town and not id in village, "city only: " + id)

func test_cooked_meals_stay_exportable() -> void:
	for id in ["baked_potato", "grilled_fish", "turnip_stew", "fried_egg"]:
		check(TradeModel.tradeable(id), id + " may still be exported")

func test_city_goods_cannot_be_flipped() -> void:
	var items: Dictionary = DataDB.load_json("items")
	for id in items:
		if items[id].get("city_stock", false):
			check(float(items[id].buy_price) >= float(items[id].price) * 2.0, "wide margin on " + id)
