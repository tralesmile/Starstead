extends BaseTest
## Body kits: buying, taking off and on, and the physics each kit changes.

func test_buy_needs_money_and_materials_then_toggles_free() -> void:
	var bag := Inventory.new()
	var state := {}
	check(CarKits.choose(state, "bull_bar", 500, bag)["error"].begins_with("Needs"))
	bag.add("iron_bar", 3)
	check(CarKits.choose(state, "bull_bar", 10, bag)["error"].begins_with("Not enough"))
	check_eq(bag.count("iron_bar"), 3, "a refused sale takes nothing")
	var r := CarKits.choose(state, "bull_bar", 500, bag)
	check_eq(r["error"], "")
	check_eq(r["cost"], 80)
	check_eq(bag.count("iron_bar"), 1)
	check(CarKits.fitted(state, "bull_bar"))
	check_eq(CarKits.choose(state, "bull_bar", 0, bag)["cost"], 0)
	check(not CarKits.fitted(state, "bull_bar") and CarKits.owned(state, "bull_bar"), "off, still yours")
	CarKits.choose(state, "bull_bar", 0, bag)
	check_eq(CarKits.fitted_list(state), ["bull_bar"])

func test_wing_downforce_grows_with_speed_and_is_capped() -> void:
	var on := ["spoiler"]
	check_eq(CarKits.grip_mult(on, 40.0), 1.0)
	var mid := CarKits.grip_mult(on, 160.0)
	check(mid > 1.02 and mid < 1.1, "mid %f" % mid)
	check(absf(CarKits.grip_mult(on, 220.0) - 1.15) < 0.001)
	check(absf(CarKits.grip_mult(on, 900.0) - 1.15) < 0.001, "capped")
	check_eq(CarKits.grip_mult([], 300.0), 1.0)

func test_rack_and_bar() -> void:
	check(absf(CarKits.fuel_after(10.0, 9.0, ["roof_rack"]) - 9.2) < 0.001)
	check(absf(CarKits.fuel_after(10.0, 9.0, []) - 9.0) < 0.001)
	check_eq(CarKits.crash_mult(["bull_bar"]), 0.8)
	check_eq(CarKits.crash_mult(["stripes"]), 1.0)

func test_clean_drops_junk() -> void:
	check_eq(CarKits.clean({"spoiler": 1.0, "rocket": true}), {"spoiler": true})
	check_eq(CarKits.clean(null), {})

func test_every_kit_has_art_and_known_materials() -> void:
	var items: Dictionary = DataDB.load_json("items")
	for id in CarKits.ORDER:
		check(ResourceLoader.exists("res://assets/sprites/car_kit_%s.png" % id), "art " + id)
		for item in CarKits.KITS[id]["needs"]:
			check(items.has(item), "item " + str(item))
