extends BaseTest
## Act 5: the carried house (HomeModule) and the jungle's fern stalkers.

func check_near(a: float, b: float, eps: float) -> void:
	check(absf(a - b) <= eps, "%f is not near %f" % [a, b])

func _open(_p) -> bool:
	return true

func _bag() -> Inventory:
	var bag := Inventory.new()
	for id in HomeModule.COST:
		bag.add(id, int(HomeModule.COST[id]))
	return bag

func test_fit_needs_story_materials_and_money() -> void:
	var h := HomeModule.new()
	var done := {}
	check_eq(h.why_not(done, _bag(), 9999), "story")
	done[HomeModule.OPEN_STEP] = true
	check_eq(h.why_not(done, Inventory.new(), 9999), "materials")
	check_eq(h.why_not(done, _bag(), 10), "money")
	var bag := _bag()
	var r := h.fit(done, bag, 9999)
	check(r["ok"] and r["cost"] == HomeModule.MONEY and h.fitted)
	check_eq(bag.count("wood"), 0)
	check_eq(h.why_not(done, _bag(), 9999), "fitted")

func test_rest_once_a_day_and_saves() -> void:
	var h := HomeModule.new()
	check_near(h.rest(3), 0.0, 0.001)
	h.fitted = true
	check_near(h.rest(3), HomeModule.REST_ENERGY, 0.001)
	check_near(h.rest(3), 0.0, 0.001)
	check(h.can_rest(4))
	var o := HomeModule.new()
	o.from_dict(h.to_dict())
	check_eq(o.to_dict(), h.to_dict())

func test_module_has_a_spot_on_every_other_world() -> void:
	for id in MoonModel.site_ids():
		var m := MoonModel.new(id)
		m.carried = true
		m.set_day(5)
		check(m.module_rect.has_area(), "no spot at " + id)
		var r := m.module_rect
		check(not r.intersects(m.dome) and not r.has_point(m.lander) and not r.has_point(m.arrive), "overlap at " + id)
		var door := Vector2i((m.module_door_px() / 32.0).floor())
		check(not m.solid(door), "blocked doorstep at " + id)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				check(m.solid(Vector2i(x, y)) and not m.ores.has(Vector2i(x, y)) and not m.rocks.has(Vector2i(x, y)))
		check(Vector2(r.get_center()).distance_to(Vector2(m.lander)) < 22.0, "too far to walk at " + id)
		check(m.near_camp(m.module_door_px()))

func test_stalker_creeps_only_unwatched() -> void:
	var s := FernStalker.new()
	s.list = [{"id": 0, "home": Vector2(500, 500), "pos": Vector2(650, 500), "vel": Vector2.ZERO, "state": "stalk", "t": 0.0, "face": -1, "hit": false}]
	var me := Vector2(500, 500)
	check(FernStalker.watched(Vector2(650, 500), me, Vector2.RIGHT))
	check(not FernStalker.watched(Vector2(650, 500), me, Vector2.LEFT))
	s.step(0.5, me, Vector2.RIGHT, false, false, false, _open)
	check_near(s.list[0]["pos"].x, 650.0, 0.001)
	s.step(0.5, me, Vector2.LEFT, false, false, false, _open)
	check_near(s.list[0]["pos"].x, 650.0 - FernStalker.CREEP * 0.5, 0.1)

func test_pounce_can_be_sidestepped_then_struck() -> void:
	var s := FernStalker.new()
	s.list = [{"id": 0, "home": Vector2(500, 500), "pos": Vector2(570, 500), "vel": Vector2.ZERO, "state": "coil", "t": 0.0, "face": -1, "hit": false}]
	var me := Vector2(500, 500)
	check_eq(s.strike(Vector2(900, 900)), -1)
	s.step(FernStalker.COIL + 0.01, me, Vector2.LEFT, false, false, false, _open)
	check_eq(s.list[0]["state"], "pounce")
	var mauls := 0
	var aside := me + Vector2(0, 60)
	for i in 40:
		for e in s.step(0.02, aside, Vector2.UP, false, false, false, _open):
			if e["kind"] == "maul":
				mauls += 1
	check_eq(mauls, 0, "it cannot turn in the air")
	check_eq(s.list[0]["state"], "winded")
	check(s.list[0]["pos"].x < 480.0, "skids past where you stood")
	check_eq(s.strike(s.list[0]["pos"]), 0)
	check_eq(s.list[0]["state"], "gone")

func test_pounce_hits_if_you_stand_still_and_not_a_rider() -> void:
	var s := FernStalker.new()
	s.list = [{"id": 0, "home": Vector2(500, 500), "pos": Vector2(570, 500), "vel": Vector2.ZERO, "state": "coil", "t": 0.0, "face": -1, "hit": false}]
	var me := Vector2(500, 500)
	var mauls := 0
	for i in 60:
		for e in s.step(0.02, me, Vector2.LEFT, false, false, false, _open):
			if e["kind"] == "maul":
				mauls += 1
	check_eq(mauls, 1, "one maul per leap")
	s.list[0]["state"] = "stalk"
	s.list[0]["pos"] = Vector2(570, 500)
	var ev := s.step(0.1, me, Vector2.LEFT, false, true, false, _open)
	check(s.list[0]["state"] == "lurk" and ev.size() == 1 and ev[0]["kind"] == "spooked")

func test_pounce_arc_and_skid_math() -> void:
	check_near(FernStalker.pounce_height(0.0), 0.0, 0.001)
	check_near(FernStalker.pounce_height(FernStalker.POUNCE_TIME * 0.5), FernStalker.POUNCE_HEIGHT, 0.001)
	check_near(FernStalker.pounce_height(FernStalker.POUNCE_TIME), 0.0, 0.001)
	var one := FernStalker.skid(Vector2(200, 0), 0.2)
	var two := FernStalker.skid(FernStalker.skid(Vector2(200, 0), 0.1), 0.1)
	check_near(one.x, two.x, 0.001)
	check(one.x < 200.0 and FernStalker.skid(Vector2(5, 0), 1.0) == Vector2.ZERO)

func test_jungle_has_stalkers_away_from_the_landing_and_banished_for_the_day() -> void:
	var m := MoonModel.new("verdance")
	m.set_day(6)
	var st := m.stalkers_here()
	check(st != null and st.list.size() == 3)
	for s in st.list:
		check((s["home"] as Vector2).distance_to(MoonModel.cell_px(m.arrive)) > FernStalker.NOTICE, "no ambush on arrival")
	st.list[1]["state"] = "winded"
	check(m.strike_stalker(st.list[1]["pos"]))
	var o := MoonModel.new("marius")
	o.from_dict(m.to_dict())
	o.set_day(6)
	check_eq(o.stalkers_here().list[1]["state"], "gone")
	check(MoonModel.new("sirocco").stalkers_here() == null)
