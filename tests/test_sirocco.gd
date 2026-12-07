extends BaseTest
## Sirocco Reach (the desert planet): water and heat, gust physics, sand maws, the strider whistle.

func _open(_p) -> bool:
	return true

func test_needs_seven_trips_and_the_booster() -> void:
	var bag := Inventory.new()
	check(not MoonModel.sites_open(9, bag).has("sirocco"), "no booster")
	bag.add("deep_booster", 1)
	check(not MoonModel.sites_open(6, bag).has("sirocco"))
	check(MoonModel.sites_open(7, bag).has("sirocco"))
	var m := MoonModel.new("sirocco")
	check_eq(m.theme, "desert")
	check(m.thirsty() and m.wells.size() == 3 and m.maw_n == 4)
	check(TradeModel.market_ids("moon").has("sirocco_reach"))

func test_ores_have_items_and_wells_are_clear() -> void:
	var m := MoonModel.new("sirocco")
	m.set_day(4)
	var kinds := {}
	for c in m.ores:
		kinds[m.ores[c]["kind"]] = true
	check(kinds.has("salt") and kinds.has("glass") and kinds.has("stariron"))
	for wl in m.wells:
		check(not m.solid(wl) and not m.rift(wl), "a well stands on open ground")
		check(m.near_air(MoonModel.cell_px(wl)), "you can drink there")
	var f := FileAccess.open("res://data/items.json", FileAccess.READ)
	var items: Dictionary = JSON.parse_string(f.get_as_text())
	check(items.has(SandMaw.FANG))

func test_noon_drains_more_than_dawn() -> void:
	check_near(DesertMath.heat(6.0), 0.55, 0.001)
	check_near(DesertMath.heat(12.0), 1.6, 0.001)
	check_near(DesertMath.heat(23.0), 0.55, 0.001)
	var a := MoonModel.new("sirocco")
	var b := MoonModel.new("sirocco")
	var open := Vector2(1000, 640)
	for c in a.rocks.keys():
		if Vector2(c).distance_to(open / 32.0) < 3.0:
			a.rocks.erase(c)
			b.rocks.erase(c)
	a.breathe(10.0, open, false, 0.55)
	b.breathe(10.0, open, false, 1.6)
	check(a.air > b.air)

func test_shade_saves_water() -> void:
	var m := MoonModel.new("sirocco")
	var at := MoonModel.cell_px(m.cliffs[0] + Vector2i(0, -1))
	check(m.shaded(at))
	var before := m.air
	m.breathe(10.0, at, false, 1.0)
	check_near(before - m.air, 10.0 * DesertMath.SHADE, 0.01)

func test_gust_warns_then_blows_then_calms() -> void:
	check_eq(DesertMath.gust(1.0)["phase"], "calm")
	check_eq(DesertMath.gust(5.5)["phase"], "warn")
	var g := DesertMath.gust(7.6)
	check_eq(g["phase"], "blow")
	check(float(g["k"]) > 0.9)
	check_eq(DesertMath.gust(9.1)["phase"], "calm")
	var dirs := {}
	for i in 8:
		dirs[DesertMath.gust(i * 9.0 + 7.6)["dir"]] = true
	check_eq(dirs.size(), 2, "it blows both ways over time")

func test_push_by_posture_and_shelter() -> void:
	var g := {"phase": "blow", "k": 1.0, "dir": Vector2.RIGHT}
	var stand := DesertMath.push(g, false, false, false)
	check_near(stand.x, DesertMath.GUST_PUSH, 0.01)
	check(DesertMath.push(g, false, true, false).x < stand.x * 0.5, "crouching holds")
	check(DesertMath.push(g, false, false, true).x > stand.x, "a leap catches the wind")
	check_eq(DesertMath.push(g, true, false, false), Vector2.ZERO)
	check(stand.x < PlayerMath.SPEED * MoonWalk.WALK_MULT, "you can still walk into it")
	var rock := func(c: Vector2i): return c == Vector2i(3, 5)
	check(DesertMath.sheltered(Vector2(5.5, 5.5) * 32.0, Vector2.RIGHT, rock), "rock upwind")
	check(not DesertMath.sheltered(Vector2(5.5, 5.5) * 32.0, Vector2.LEFT, rock), "rock downwind is no help")

func test_maws_hear_footfalls_only() -> void:
	check_eq(SandMaw.hearing(100.0, false, true, false), 0.0)
	check_eq(SandMaw.hearing(100.0, false, false, true), 0.0)
	check_eq(SandMaw.hearing(0.0, false, false, false), 0.0)
	check(SandMaw.hearing(180.0, true, false, false) > SandMaw.hearing(100.0, false, false, false))
	check(SandMaw.HUNT_SPEED < PlayerMath.SPEED * MoonWalk.WALK_MULT * PlayerMath.sprint_mult(true, true, 100.0), "a run escapes")

func _maw_at(p: Vector2) -> SandMaw:
	var s := SandMaw.new()
	s.list = [{"id": 0, "home": p, "pos": p, "state": "roam", "t": 0.0, "bit": false}]
	return s

func test_maw_hunts_boils_bites_and_can_be_struck() -> void:
	var s := _maw_at(Vector2(500, 500))
	var me := Vector2(600, 500)
	var kinds: Array = []
	for i in 200:
		for ev in s.step(0.02, me, SandMaw.HEAR_WALK, false, false, _open):
			kinds.append(ev["kind"])
		if s.list[0]["state"] == "up":
			break
	check_eq(kinds, ["boil", "burst", "bite"])
	check_eq(s.strike(me), 0, "out of the sand it can be hit")
	check_eq(s.strike(me), -1)

func test_creeping_and_safe_ground_are_left_alone() -> void:
	for case in [[0.0, false], [SandMaw.HEAR_RUN, true]]:
		var s := _maw_at(Vector2(500, 500))
		for i in 300:
			check(s.step(0.02, Vector2(600, 500), case[0], false, case[1], _open).is_empty())

func test_a_leap_dodges_the_bite() -> void:
	var s := _maw_at(Vector2(500, 500))
	s.list[0]["state"] = "boil"
	var ev := s.step(SandMaw.BOIL + 0.01, Vector2(500, 500), 0.0, true, false, _open)
	check_eq(ev.size(), 1)
	check_eq(s.strike(Vector2(900, 900)), -1, "too far to reach")

func test_beaten_maws_stay_down_for_the_day_and_save() -> void:
	var m := MoonModel.new("sirocco")
	m.set_day(5)
	var s := m.maws_here()
	check_eq(s.list.size(), 4)
	s.list[1]["state"] = "up"
	check(m.strike_maw(s.list[1]["pos"]))
	var d := m.to_dict()
	var n := MoonModel.new("sirocco")
	n.from_dict(JSON.parse_string(JSON.stringify(d)))
	n.set_day(5)
	check_eq(n.maws_here().list[1]["state"], "gone")
	check_eq(JSON.stringify(n.to_dict()["maws"]), JSON.stringify(d["maws"]))
	n.set_day(6)
	check_eq(n.maws_here().list[1]["state"], "roam", "back tomorrow")

func test_whistle_brings_a_strider_over_the_gorge() -> void:
	var m := MoonModel.new("verdance")
	var f := m.fauna_here()
	check(m.pen_rect.has_area(), "Verdance has a paddock")
	var c: Dictionary = f.creatures[0]
	check_eq(f.whistle(Vector2(900, 900)), -1, "wild ones ignore you")
	c["tamed"] = true
	c["pos"] = Vector2(900, 200)
	var me := Vector2(900, 900)
	check_eq(f.whistle(me), 0)
	var solid := func(_p): return false
	for i in 300:
		f.step(0.02, me, solid)
	check((c["pos"] as Vector2).distance_to(me) <= MoonFauna.FOLLOW_MIN + 8.0)
	check(not c["called"])

func test_ride_view_by_heading() -> void:
	check_eq(StriderRide.ride_view(Vector2.RIGHT), 0)
	check_eq(StriderRide.ride_view(Vector2(-1, 0.3).normalized()), 0)
	check_eq(StriderRide.ride_view(Vector2.DOWN), 1)
	check_eq(StriderRide.ride_view(Vector2(0.2, -1).normalized()), 2)

func check_near(a: float, b: float, eps: float) -> void:
	check(absf(a - b) <= eps, "%f is not near %f" % [a, b])

## Flood fill on foot from a cell (the rift is only crossed by leaping, so each bank is its own walk).
func _reach(m: MoonModel, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var open: Array = [from]
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if not seen.has(n) and not m.solid(n) and not m.rift(n):
				seen[n] = true
				open.append(n)
	return seen

func test_camp_wells_and_gates_can_be_walked_to() -> void:
	var m := MoonModel.new("sirocco")
	m.set_day(1)
	var south := _reach(m, m.arrive)
	var north := _reach(m, Vector2i(m.arrive.x, m.rift_y - 1))
	check(south.has(Vector2i(m.arrive.x, m.rift_y + 1)), "the near lip is reachable")
	check(north.has(m.mast_cell + Vector2i(0, 1)), "the last camp is reachable past the chasm")
	for wl in m.wells:
		check(south.has(wl) or north.has(wl), "well %s" % wl)
	for i in 7:
		var g := Vector2i((m.trial.gpx(i) / 32.0).floor())
		check(south.has(g), "gate %d at %s" % [i, g])
