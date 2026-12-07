extends BaseTest
## Verdance Basin (the jungle planet): site rules, striders and the riding physics.

func test_verdance_needs_six_trips_and_the_booster() -> void:
	var bag := Inventory.new()
	check(not MoonModel.sites_open(9, bag).has("verdance"), "no booster, no jungle planet")
	bag.add("deep_booster", 1)
	check(not MoonModel.sites_open(5, bag).has("verdance"), "five trips are not enough")
	check(MoonModel.sites_open(6, bag).has("verdance"))
	var m := MoonModel.new("verdance")
	check_eq(m.theme, "jungle")
	check(m.air_free and m.boot_grip > 1.5)
	check(TradeModel.market_ids("moon").has("verdance_basin"))

func test_jungle_air_never_runs_out() -> void:
	var m := MoonModel.new("verdance")
	for i in 600:
		check_eq(m.breathe(1.0, Vector2(500, 100), true), "")
	check_eq(m.air, m.air_cap())

func test_jungle_ore_is_new_and_has_items() -> void:
	var m := MoonModel.new("verdance")
	m.set_day(3)
	var kinds := {}
	for c in m.ores:
		kinds[m.ores[c]["kind"]] = true
	check(kinds.has("vine") and kinds.has("amber") and kinds.has("crystal"))
	check(not kinds.has("ice"))
	var f := FileAccess.open("res://data/items.json", FileAccess.READ)
	var items: Dictionary = JSON.parse_string(f.get_as_text())
	for k in MoonModel.ORES:
		check(items.has(MoonModel.ORES[k]["item"]), k)
	for s in MoonFauna.SPECIES:
		check(items.has(MoonFauna.SPECIES[s]["product"]), s)

func test_striders_spawn_eat_meat_and_can_be_ridden() -> void:
	var m := MoonModel.new("verdance")
	var f := m.fauna_here()
	check(f != null and f.species == "strider" and f.creatures.size() >= 4)
	var at: Vector2 = f.creatures[0]["pos"]
	check_eq(f.mount(at), -1, "a wild one cannot be saddled")
	check_eq(f.feed(at, "baked_potato", true), "bad_food")
	check_eq(f.feed(at, "jerky", false), "spooked")
	check_eq(f.feed(at, "jerky", true), "tamed")
	var i := f.mount(at)
	check(i >= 0)
	check_eq(f.mount(at), -1, "already in the saddle")
	f.step(0.1, at + Vector2(300, 0), func(_p): return true)
	check_eq(f.creatures[i]["pos"], at + Vector2(300, 0), "the mount goes where the rider goes")
	check(f.dismount(at + Vector2(280, 0)))
	check_eq(f.creatures[i]["pos"], at + Vector2(280, 0))
	check(not f.dismount(at))

func test_hoppers_cannot_be_ridden() -> void:
	var f := MoonModel.new("kryos").fauna_here()
	f.creatures[0]["tamed"] = true
	check_eq(f.mount(f.creatures[0]["pos"]), -1)

func test_tamed_strider_is_saved() -> void:
	var m := MoonModel.new("verdance")
	var f := m.fauna_here()
	f.creatures[1]["tamed"] = true
	var m2 := MoonModel.new("marius")
	m2.from_dict(m.to_dict())
	check(m2.fauna_here().creatures[1]["tamed"])
	check_eq(m2.fauna_here().ridden, -1)

func _gallop(r: StriderRide, v: Vector2, input: Vector2, secs: float) -> Vector2:
	var t := 0.0
	while t < secs:
		v = r.step(v, input, 1.0 / 60.0, PlayerMath.SPEED * 2.0)
		t += 1.0 / 60.0
	return v

func test_a_strider_builds_speed_and_coasts() -> void:
	var r := StriderRide.new()
	var v := _gallop(r, Vector2.ZERO, Vector2.RIGHT, 0.2)
	check(v.length() > 20.0 and v.length() < 80.0, "heavy: not at full speed at once")
	v = _gallop(r, v, Vector2.RIGHT, 2.0)
	check(absf(v.length() - StriderRide.TOP) < 1.0)
	v = _gallop(r, v, Vector2.ZERO, 0.4)
	check(v.length() > 100.0 and v.x > 0.0, "still running on")
	v = _gallop(r, v, Vector2.ZERO, 2.0)
	check_eq(v, Vector2.ZERO)

func test_trot_without_sprint() -> void:
	var r := StriderRide.new()
	var v := Vector2.ZERO
	for i in 200:
		v = r.step(v, Vector2.RIGHT, 1.0 / 60.0, PlayerMath.SPEED)
	check(absf(v.length() - StriderRide.TOP * StriderRide.TROT) < 1.0)

func test_turns_are_wider_at_speed() -> void:
	check(StriderRide.turn_rate(0.0) > StriderRide.turn_rate(StriderRide.TOP) * 3.0)
	var r := StriderRide.new()
	var v := _gallop(r, Vector2.ZERO, Vector2.RIGHT, 2.0)
	v = _gallop(r, v, Vector2.UP, 0.2)
	check(v.x > 100.0 and v.y < -60.0, "an arc, not a corner")
	v = _gallop(r, v, Vector2.UP, 1.0)
	check(absf(v.x) < 1.0 and v.y < -180.0)

func test_yanking_back_skids_then_turns() -> void:
	var r := StriderRide.new()
	var v := _gallop(r, Vector2.ZERO, Vector2.RIGHT, 2.0)
	v = r.step(v, Vector2.LEFT, 1.0 / 60.0, PlayerMath.SPEED * 2.0)
	check(r.skidding and v.x > 0.0, "digs in before it can turn")
	v = _gallop(r, v, Vector2.LEFT, 1.5)
	check(v.x < -150.0)

func test_spring_clears_more_than_boots() -> void:
	var walk := MoonWalk.new()
	var ride := StriderRide.new()
	var a := walk.leap(Vector2.RIGHT * 20.0, Vector2.RIGHT)
	var b := ride.leap(Vector2.RIGHT * 20.0, Vector2.RIGHT)
	check(b.length() > a.length() and ride.vz > walk.vz)
	check(ride.leap(Vector2.ZERO, Vector2.ZERO) == Vector2.ZERO, "no second leap in the air")
	var still := StriderRide.new().leap(Vector2.ZERO, Vector2.ZERO)
	check(still.x > 100.0, "springs the way it faces from a standstill")

func test_footfalls_count_with_ground_covered() -> void:
	var r := StriderRide.new()
	var v := _gallop(r, Vector2.ZERO, Vector2.RIGHT, 2.0)
	var n := 0
	var dist := 0.0
	for i in 120:
		v = r.step(v, Vector2.RIGHT, 1.0 / 60.0, PlayerMath.SPEED * 2.0)
		dist += v.length() / 60.0
		if r.footfall:
			n += 1
	check(absi(n - int(dist / StriderRide.STRIDE_LEN)) <= 1, "%d falls over %d px" % [n, int(dist)])

func test_spores_drift_gently_and_stay_near_home() -> void:
	var a := MoonWalk.spore(5, 0.0, 60, 40)
	var b := MoonWalk.spore(5, 0.1, 60, 40)
	check(a["pos"].distance_to(b["pos"]) < 4.0)
	check(a["pos"].distance_to(MoonWalk.spore(5, 100.0, 60, 40)["pos"]) < 70.0)
	for i in 50:
		var al: float = MoonWalk.spore(i, i * 0.37, 60, 40)["alpha"]
		check(al >= 0.24 and al <= 1.0)

func test_every_spot_on_the_jungle_site_can_be_reached() -> void:
	## Walking from the pad, leaping the one-cell river where needed.
	var m := MoonModel.new("verdance")
	for day in [1, 2, 9]:
		m.set_day(day)
		var seen := {m.arrive: true}
		var todo: Array = [m.arrive]
		while not todo.is_empty():
			var c: Vector2i = todo.pop_back()
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = c + d
				if not seen.has(n) and m.bounds(n) and not m.solid(n):
					seen[n] = true
					todo.append(n)
		for goal in [m.mast_cell, m.board_cell, m.fence_cell, m.counter_cell, m.locker_cell]:
			var open := false
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				open = open or seen.has(goal + d)
			check(open, "day %d: reach %s" % [day, goal])
