extends BaseTest

func _m() -> ShipModel:
	return ShipModel.new(DataDB.load_json("moonship"))

func _fill(m: ShipModel, bag: Inventory) -> void:
	for id in m.current()["items"]:
		bag.add(id, int(m.current()["items"][id]))
	m.deliver(bag)

func test_data_uses_real_items_with_icons() -> void:
	var m := _m()
	var items: Dictionary = DataDB.load_json("items")
	var icons: Dictionary = DataDB.load_json("item_icons")
	check_eq(m.parts.size(), 5)
	var used := {}
	for p in m.parts:
		check(int(p["money"]) > 0 and int(p["nights"]) >= 1)
		for id in p["items"]:
			used[id] = true
			check(items.has(id) and icons.has(id), "unknown item %s" % id)
			check(int(p["items"][id]) <= int(items[id].get("stack", 99)), "one stack holds %s" % id)
	for id in ["silver_bar", "gold_bar", "warden_core"]:
		check(used.has(id), "the rocket gives %s a use" % id)

func test_partial_delivery_takes_only_what_is_needed() -> void:
	var m := _m()
	var bag := Inventory.new(10)
	bag.add("iron_bar", 2)
	check_eq(m.deliver(bag), 2)
	check_eq(m.missing()["iron_bar"], 4)
	check(not m.stocked())
	bag.add("iron_bar", 9)
	check_eq(m.deliver(bag), 4)
	check_eq(bag.count("iron_bar"), 5, "the surplus stays in the bag")
	check_eq(m.deliver(bag), 0)

func test_pay_wait_lift() -> void:
	var m := _m()
	var bag := Inventory.new(10)
	check_eq(m.start(9999, 3)["why"], "materials")
	_fill(m, bag)
	check_eq(m.start(599, 3)["why"], "money")
	check_eq(m.state(3), "gather")
	var r := m.start(600, 3)
	check(r["ok"])
	check_eq(r["cost"], 600)
	check_eq(m.state(3), "building")
	check(m.install(3).is_empty(), "no lifting before the assembly is done")
	check_eq(m.start(9999, 3)["why"], "busy", "never pay twice")
	check_eq(m.nights_left(3), 1)
	check_eq(m.state(4), "crane")
	check_eq(m.install(4)["id"], "frame")
	check_eq(m.installed, 1)
	check_eq(m.state(4), "gather")
	check(m.stock.is_empty())

func test_whole_rocket_and_save() -> void:
	var m := _m()
	var bag := Inventory.new(10)
	var day := 1
	while not m.complete():
		_fill(m, bag)
		check(m.start(99999, day)["ok"])
		var copy := _m()
		copy.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
		check_eq(copy.ready_day, m.ready_day)
		check_eq(copy.stock.size(), m.stock.size())
		day = m.ready_day
		m.install(day)
	check_eq(m.state(day), "done")
	check(not m.can_deliver(bag))

func test_site_opens_with_act_3_and_the_ground_is_clear() -> void:
	check(not ShipModel.site_open({}))
	check(ShipModel.site_open({"night_launch": true}))
	var w := World.new()
	w.build(1)
	var g := w.gen
	for y in range(ShipModel.RECT.position.y, ShipModel.RECT.end.y):
		for x in range(ShipModel.RECT.position.x, ShipModel.RECT.end.x):
			var c := Vector2i(x, y)
			check(g.sdf_at(x, y) >= 1.0, "pad cell %s is wet" % c)
			check(not (c in g.trees or c in g.rocks or c in g.bushes), "pad cell %s is blocked" % c)
	w.free()
	check(ShipModel.near_site(ShipModel.base_px() + Vector2(0, 52)))

func test_goal_arrow_points_at_story_places() -> void:
	check_eq(GoalArrow.story_kind(FinaleSpots.LIGHT_STEP), "light")
	check_eq(GoalArrow.story_kind(FinaleSpots.MINE_STEP), "cave")
	check_eq(GoalArrow.story_kind("ship_first"), "ship")
	check_eq(GoalArrow.story_kind("ship_done"), "", "later parts take many days: no arrow")
	check_eq(GoalArrow.story_spot("light", Vector2i.ZERO), FinaleSpots.cell_centre(FinaleSpots.LIGHT_CELL))
	check_eq(GoalArrow.story_spot("cave", Vector2i(RoadNet.NO_CELL, 0)), Vector2.INF)
	check_eq(GoalArrow.story_spot("ship", Vector2i.ZERO), ShipModel.base_px())

## Every part has a seat the crane can reach and a load frame to hang.
func test_every_part_has_a_crane_seat() -> void:
	for i in _m().parts.size():
		var s := CraneMath.new_state(-52.0, 0.0, 122.0, 24.0, [112.0, 94.0, 74.0, 24.0, 106.0][i])
		for k in 1200:
			CraneMath.step(s, 0.6, false, 1.0 / 60.0)
		check_eq(s["phase"], "done", "part %d never seats" % i)

func test_pile_grows_with_deliveries() -> void:
	var want := {"iron_bar": 8, "hardwood": 10, "cloth": 2}
	check_eq(ShipModel.pile_stage(want, {}, true), 0)
	check_eq(ShipModel.pile_stage(want, {"hardwood": 5}, true), 0, "timber is not a bar")
	var seen: Array = []
	for n in range(1, 9):
		seen.append(ShipModel.pile_stage(want, {"iron_bar": n}, true))
	check_eq(seen, [1, 1, 2, 2, 3, 3, 4, 4])
	check_eq(ShipModel.pile_stage(want, {"hardwood": 1}, false), 1)
	check_eq(ShipModel.pile_stage(want, {"hardwood": 10}, false), 4)
	check_eq(ShipModel.pile_stage(want, {"hardwood": 10, "cloth": 2}, false), 4)
	check_eq(ShipModel.pile_stage(want, {"iron_bar": 99}, true), 4)
	check_eq(ShipModel.pile_stage({}, {}, false), 0)
