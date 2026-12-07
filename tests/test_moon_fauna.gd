extends BaseTest

func _fauna() -> MoonFauna:
	var f := MoonFauna.new()
	f.setup(5, 99, 40, 30, func(c: Vector2i): return c.x < 4)
	return f

func test_spawn_is_deterministic_and_spread() -> void:
	var a := _fauna()
	var b := _fauna()
	check_eq(a.creatures.size(), 5)
	for i in 5:
		check_eq(a.creatures[i]["pos"], b.creatures[i]["pos"])
		check(a.creatures[i]["pos"].x >= 4 * 32.0, "never on blocked cells")
		for j in i:
			check(a.creatures[i]["pos"].distance_to(a.creatures[j]["pos"]) >= 96.0)

func test_wild_hoppers_flee_tamed_do_not() -> void:
	var away := MoonFauna.flee_vec(Vector2(100, 0), Vector2.ZERO, false)
	check(away.x > 0.0 and absf(away.y) < 0.001)
	check(MoonFauna.flee_vec(Vector2(100, 0), Vector2.ZERO, false).length() < MoonFauna.flee_vec(Vector2(30, 0), Vector2.ZERO, false).length())
	check_eq(MoonFauna.flee_vec(Vector2(500, 0), Vector2.ZERO, false), Vector2.ZERO)
	check_eq(MoonFauna.flee_vec(Vector2(30, 0), Vector2.ZERO, true), Vector2.ZERO)
	check_eq(MoonFauna.flee_vec(Vector2(80, 0), Vector2.ZERO, false, MoonFauna.flee_radius(true)), Vector2.ZERO, "creeping shrinks the scare radius")

func test_follow_stops_close_and_hurries_when_far() -> void:
	check_eq(MoonFauna.follow_vel(Vector2(20, 0), Vector2.ZERO), Vector2.ZERO)
	var near := MoonFauna.follow_vel(Vector2(100, 0), Vector2.ZERO)
	var far := MoonFauna.follow_vel(Vector2(600, 0), Vector2.ZERO)
	check(near.x < 0.0 and far.x < 0.0)
	check(far.length() > near.length())
	check(far.length() <= MoonFauna.FOLLOW_SPEED * 2.0 + 0.01)

func test_hop_arc_peaks_midway() -> void:
	check_eq(MoonFauna.hop_arc(0.0), 0.0)
	check(absf(MoonFauna.hop_arc(MoonFauna.HOP_PERIOD * 0.5) - 1.0) < 0.001)
	check(MoonFauna.hop_arc(1.234) >= 0.0 and MoonFauna.hop_arc(1.234) <= 1.0)

func test_taming_needs_food_and_a_creep() -> void:
	var f := _fauna()
	var at: Vector2 = f.creatures[0]["pos"] + Vector2(20, 0)
	check_eq(f.feed(at, "turnip", true), "bad_food")
	check_eq(f.feed(at, "jerky", false), "spooked")
	check_eq(f.tamed_count(), 0)
	check_eq(f.feed(at + Vector2(900, 900), "jerky", true), "none")
	check_eq(f.feed(at, "jerky", true), "tamed")
	check_eq(f.tamed_count(), 1)

func test_fleece_once_per_day_and_save_round_trip() -> void:
	var f := _fauna()
	var at: Vector2 = f.creatures[2]["pos"]
	f.feed(at, "jerky", true)
	check_eq(f.collect(at, 3), 1)
	check_eq(f.collect(at, 3), 0, "one tuft a day")
	check_eq(f.collect(at, 4), 1)
	var g := _fauna()
	g.from_dict(f.to_dict())
	check_eq(g.tamed_count(), 1)
	check(g.creatures[2]["tamed"])
	check_eq(g.collect(at, 4), 0, "saved fleece day")

func test_step_moves_but_respects_walls() -> void:
	var f := _fauna()
	var start: Vector2 = f.creatures[0]["pos"]
	var player := start + Vector2(-20, 0)
	for k in 30:
		f.step(0.1, player, func(p: Vector2): return p.x > 150.0)
	check(f.creatures[0]["pos"].x > start.x, "runs away from the player")
	check(f.creatures[0]["pos"].x > 150.0, "never enters a wall")

func test_kryos_has_hoppers_and_marius_none() -> void:
	var m := MoonModel.new()
	check(m.fauna_here() == null)
	m._apply_site("kryos")
	m._layout()
	var f := m.fauna_here()
	check(f != null and f.creatures.size() >= 5, "kryos hoppers spawn")
	f.creatures[0]["tamed"] = true
	var m2 := MoonModel.new()
	m2.from_dict(m.to_dict())
	m2._apply_site("kryos")
	m2._layout()
	check(m2.fauna_here().creatures[0]["tamed"], "tamed hopper survives a save")

func test_landing_puff_fires_once_per_bound() -> void:
	var P := MoonFauna.HOP_PERIOD
	check(not MoonFauna.landed(0.1, 0.2))
	check(MoonFauna.landed(P - 0.01, P + 0.01))
	check(not MoonFauna.landed(P + 0.01, P + 0.05))
	var f := _fauna()
	var n := 0
	for k in 100:
		n += f.step(0.05, f.creatures[0]["pos"] + Vector2(-20, 0), func(p: Vector2): return true).size()
	check(n >= 3, "a fleeing hopper kicks up puffs on landing")
