extends BaseTest

func test_bed_grows_only_when_watered() -> void:
	var p := MoonPost.new()
	check(p.plant(0, "turnip", 4))
	check(not p.plant(0, "potato", 5), "bed is taken")
	check_eq(p.frame(0), 1)
	p.new_day(1)
	check_eq(p.beds[0]["days"], 0, "a dry bed does not grow")
	check(p.water(0))
	check_eq(p.frame(0), 3)
	check(not p.water(0), "once a day")
	p.new_day(2)
	check_eq(p.beds[0]["days"], 1)
	check_eq(p.frame(0), 2, "dry again")

func test_ripe_harvest_pays_a_bonus() -> void:
	var p := MoonPost.new()
	p.plant(1, "radish", 3)
	var d := 0
	while not p.ripe(1) and d < 10:
		p.water(1)
		d += 1
		p.new_day(d)
	check_eq(d, MoonPost.need_days(3))
	check_eq(p.frame(1), 4)
	check(not p.water(1), "ripe needs no water")
	var h := p.harvest(1, 1)
	check_eq(h["n"], 1 + MoonPost.YIELD_BONUS)
	check_eq(p.beds[1]["crop"], "")
	check(p.harvest(1, 1).is_empty())

func test_need_days() -> void:
	check_eq(MoonPost.need_days(8), 6)
	check_eq(MoonPost.need_days(3), 3)
	check_eq(MoonPost.need_days(1), 2)

func test_prices_and_glut() -> void:
	check_eq(MoonPost.unit_price(24, "turnip", 0), 36)
	check_eq(MoonPost.unit_price(70, "lunar_ice", 0), 70, "moon rock pays base")
	check(MoonPost.unit_price(24, "turnip", 20) < MoonPost.unit_price(24, "turnip", 0))
	check_eq(MoonPost.pressure(100), 0.5)
	check_eq(MoonPost.pressure(MoonPost.FREE_UNITS), 1.0)

func test_sell_all_takes_only_goods() -> void:
	var bag := Inventory.new(30, {})
	bag.add("turnip", 3)
	bag.add("lunar_ice", 2)
	bag.add("pickaxe_iron", 1)
	var crops := {"turnip": {}}
	var prices := {"turnip": 24, "lunar_ice": 70, "pickaxe_iron": 500}
	var p := MoonPost.new()
	var r := p.sell_all(bag, prices, crops)
	check_eq(r["units"], 5)
	check_eq(r["money"], 3 * 36 + 2 * 70)
	check_eq(bag.count("pickaxe_iron"), 1, "tools stay")
	check_eq(bag.count("turnip"), 0)
	check_eq(p.sold["turnip"], 3)
	p.new_day(4)
	check(p.sold.is_empty(), "the counter forgets overnight")

func test_tanks_and_save() -> void:
	check(MoonPost.tank_why_not(0, 100) != "")
	check_eq(MoonPost.tank_why_not(0, 300), "")
	check(MoonPost.tank_why_not(2, 999) != "")
	var m := MoonModel.new()
	check_eq(m.air_cap(), MoonModel.AIR_MAX)
	m.tanks = 2
	check_eq(m.air_cap(), MoonModel.AIR_MAX + 100.0)
	m.post.plant(2, "kale", 5)
	m.post.water(2)
	var n := MoonModel.new()
	n.from_dict(m.to_dict())
	check_eq(n.tanks, 2)
	check_eq(n.post.beds[2]["crop"], "kale")
	check(n.post.beds[2]["wet"])
	check_eq(n.air, n.air_cap())

func test_nothing_blocks_the_post() -> void:
	var m := MoonModel.new()
	m.set_day(3)
	for c in MoonPost.BEDS:
		check(not m.rocks.has(c) and not m.ores.has(c), "bed cell clear")
	check(not m.rocks.has(MoonPost.COUNTER) and not m.rocks.has(MoonPost.LOCKER))
	check(m.solid(MoonPost.BEDS[0]) and m.solid(MoonPost.COUNTER + Vector2i(1, 0)))
	for d in range(1, 30):
		m.set_day(d)
		for c in m.ores:
			check(not MoonPost.solid_cell(c))
