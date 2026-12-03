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

func test_tycho_greenhouse_is_its_own_post() -> void:
	var m := MoonModel.new()
	m.switch_site("tycho")
	check(m.has_post and m.post_beds.size() == 6, "Tycho has six beds")
	check(m.counter_cell != MoonPost.COUNTER and m.locker_cell != MoonPost.LOCKER, "own cells")
	for d in range(1, 25):
		m.set_day(d)
		for c in m.post_beds:
			check(not m.rocks.has(c) and not m.ores.has(c) and m.solid(c), "bed cell solid and clear")
		check(m.solid(m.counter_cell) and m.solid(m.counter_cell + Vector2i(1, 0)) and m.solid(m.locker_cell))
		check(not m.rocks.has(m.counter_cell) and not m.ores.has(m.locker_cell))
		for c in m.ores:
			check(not m.post_solid(c) and not m.post_area.has_point(c), "no ore inside the post")
	check(m.post.plant(1, "kale", 5))
	m.switch_site("marius")
	check_eq(m.post.beds[1]["crop"], "", "Marius bed untouched")
	check(not m.post_solid(Vector2i(8, 31)) or m.post_beds.size() == 6)
	m.switch_site("tycho")
	check_eq(m.post.beds[1]["crop"], "kale", "Tycho bed kept while away")

func test_tycho_counter_pays_more_and_saves() -> void:
	var m := MoonModel.new()
	m.switch_site("tycho")
	check(m.farm_mult > MoonPost.FARM_MULT)
	check(m.post.farm_mult == m.farm_mult)
	var bag := Inventory.new()
	bag.add("egg", 1)
	var crops := {}
	var r := m.post.sell_all(bag, {"egg": 20}, crops)
	check_eq(r["money"], int(round(20 * m.farm_mult)))
	m.post.plant(0, "turnip", 4)
	m.post.water(0)
	m.set_day(5)
	check_eq(m.post.beds[0]["days"], 1, "watered bed grew")
	var n := MoonModel.new()
	n.from_dict(m.to_dict())
	check_eq(n.site_id, "tycho")
	check_eq(n.post.beds[0]["crop"], "turnip")
	check_eq(n.post.sold_day, 5)
	n.switch_site("marius")
	check_eq(n.post.beds[0]["crop"], "", "Marius greenhouse separate after load")

func test_old_save_without_posts_loads() -> void:
	var m := MoonModel.new()
	m.post.plant(2, "kale", 5)
	var d := m.to_dict()
	d.erase("posts")
	var n := MoonModel.new()
	n.from_dict(d)
	check_eq(n.post.beds[2]["crop"], "kale")
	n.switch_site("tycho")
	check_eq(n.post.beds[2]["crop"], "")

func test_bed_glow_by_stage() -> void:
	check_eq(MoonPost.bed_glow(0), 0.0)
	check_eq(MoonPost.bed_glow(1), 0.0)
	check_eq(MoonPost.bed_glow(2), 0.0)
	check(MoonPost.bed_glow(3) > 0.0 and MoonPost.bed_glow(4) > MoonPost.bed_glow(3))
	var p := MoonPost.new()
	p.plant(0, "radish", 3)
	p.water(0)
	check(MoonPost.bed_glow(p.frame(0)) > 0.0, "watered bed glows")

func test_save_roundtrip_is_stable() -> void:
	var m := MoonModel.new()
	var a := m.to_dict()
	var n := MoonModel.new()
	n.from_dict(a)
	check_eq(JSON.stringify(n.to_dict()), JSON.stringify(a), "load then save changes nothing")
	m.switch_site("tycho")
	m.post.plant(0, "kale", 5)
	var b := m.to_dict()
	var k := MoonModel.new()
	k.from_dict(b)
	check_eq(JSON.stringify(k.to_dict()), JSON.stringify(b))
