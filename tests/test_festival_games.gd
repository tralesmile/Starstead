extends BaseTest

# Plays a tug: heaves whenever the call is within `window` of the beat.
func _tug(seed: int, fps: float, window: float) -> TugGame:
	var g := TugGame.new(seed)
	var armed := true
	for i in int(45 * fps):
		g.step(1.0 / fps)
		var p := g.beat()
		var near := minf(p, 1.0 - p) < window
		if near and armed:
			g.heave()
		armed = not near
		if g.over:
			break
	return g

func test_timed_heaves_win_the_tug() -> void:
	for seed in 12:
		var g := _tug(seed, 60.0, 0.04)
		check(g.won, "won seed %d" % seed)
		check_eq(g.place(), 1, "first place seed %d t %.1f" % [seed, g.time])

func test_mashing_and_idling_lose_the_tug() -> void:
	for seed in 12:
		var m := TugGame.new(seed)
		var idle := TugGame.new(seed)
		for i in 41 * 60:
			m.heave()
			m.step(1.0 / 60.0)
			idle.step(1.0 / 60.0)
		check(m.over and not m.won, "mash loses seed %d" % seed)
		check(idle.over and not idle.won, "idle loses seed %d" % seed)
		check_eq(idle.place(), 4, "idle last seed %d pos %.2f" % [seed, idle.pos])
		check_eq(m.place(), 4, "mash last seed %d" % seed)

func test_tug_is_deterministic_and_frame_rate_independent() -> void:
	var a := TugGame.new(5)
	var b := TugGame.new(5)
	for i in 300:
		a.step(1.0 / 30.0)
	for i in 1440:
		b.step(1.0 / 144.0)
	check(absf(a.pos - b.pos) < 0.005, "same rope")
	check(absf(a.beat() - b.beat()) < 0.02, "same call")
	check_eq(_tug(5, 60.0, 0.04).pos, _tug(5, 60.0, 0.04).pos, "repeatable")
	var slow := _tug(5, 30.0, 0.05)
	var fast := _tug(5, 144.0, 0.05)
	check(slow.won and fast.won and absf(slow.time - fast.time) < 2.5, "played alike %.1f %.1f" % [slow.time, fast.time])

func _throw(g: SnowToss, angle: float, ticks: int, fps: float = 120.0) -> void:
	g.aim(angle - g.angle)
	g.start_charge()
	for i in ticks:
		g.step(1.0 / 120.0)
	g.release()
	for i in int(6 * fps):
		g.step(1.0 / fps)
		if g.ball.is_empty():
			return

# Finds a throw that fells target `index` after the earlier throws are replayed.
func _solve(seed: int, done: Array, index: int) -> Array:
	for a in range(4, 25):
		for c in range(8, 134, 3):
			var g := SnowToss.new(seed)
			for t in done:
				_throw(g, t[0], t[1])
			_throw(g, a * 0.05, c)
			if g.targets[index]["down"]:
				return [a * 0.05, c]
	return []

func test_snow_ball_arcs_and_all_targets_can_be_hit() -> void:
	var g := SnowToss.new(3)
	g.aim(5.0)
	check_eq(g.angle, 1.35, "clamped")
	g.aim(-0.5)
	g.start_charge()
	g.step(0.5)
	check_eq(g.preview(5).size(), 5, "dots")
	g.release()
	check_eq(g.balls_left, 6, "one thrown")
	var top := 999.0
	for i in 600:
		g.step(1.0 / 120.0)
		if not g.ball.is_empty():
			top = minf(top, g.ball["pos"].y)
	check(top < 140.0 and g.ball.is_empty(), "rises then lands")
	check(g.puffs.is_empty(), "puff fades")
	var done: Array = []
	for index in 4:
		var found := _solve(3, done, index)
		var hit := SnowToss.new(3)
		for t in done:
			_throw(hit, t[0], t[1])
		if hit.targets[index]["down"]:
			continue
		check(not found.is_empty(), "solvable %d" % index)
		if not found.is_empty():
			done.append(found)
	var end := SnowToss.new(3)
	for t in done:
		_throw(end, t[0], t[1])
	check(end.over, "all down ends it")
	check_eq(end.place(), 1, "winner")

func test_snow_swept_hit_does_not_tunnel() -> void:
	var g := SnowToss.new(1)
	var c: Vector2 = g.targets[0]["pos"] + Vector2(0, -18)
	check(g.sweep(c + Vector2(-90, 0), c + Vector2(90, 0)), "crossed")
	check(g.targets[0]["down"], "knocked")

func test_snow_idle_and_empty_hands() -> void:
	var g := SnowToss.new(2)
	g.release()
	check_eq(g.balls_left, 7, "no charge no throw")
	check_eq(g.place(), 4, "idle")
	for i in 7:
		_throw(g, 1.35, 1)
	check(g.over, "out of balls")

func test_snow_frame_rate_independent() -> void:
	var a := SnowToss.new(9)
	var b := SnowToss.new(9)
	for g in [a, b]:
		g.start_charge()
		g.step(0.6)
		g.release()
	for i in 15:
		a.step(1.0 / 30.0)
	for i in 72:
		b.step(1.0 / 144.0)
	check(not a.ball.is_empty() and not b.ball.is_empty(), "flying")
	if not a.ball.is_empty() and not b.ball.is_empty():
		check(a.ball["pos"].distance_to(b.ball["pos"]) < 5.0, "same arc")

func _float(g: LanternFloat, aim: float, ticks: int, fps: float = 120.0) -> void:
	g.turn(aim - g.aim)
	g.start_charge()
	for i in ticks:
		g.step(1.0 / 120.0)
	g.release()
	for i in int(8 * fps):
		g.step(1.0 / fps)

func test_lantern_slows_rests_and_can_reach_the_moon() -> void:
	var best := 999.0
	var base := LanternFloat.new(4)
	var angle := atan2(base.target.x - 200.0, 168.0 - base.target.y)
	var best_shot: Array = []
	for da in range(-4, 5):
		for ticks in range(15, 150, 6):
			var g := LanternFloat.new(4)
			_float(g, angle + da * 0.08, ticks)
			var d: float = g.target.distance_to(g.lanterns[0]["pos"])
			if d < best:
				best = d
				best_shot = [angle + da * 0.08, ticks]
	check(best < 10.0, "near target %.1f" % best)
	var g := LanternFloat.new(4)
	g.turn(best_shot[0])
	g.start_charge()
	g.step(float(best_shot[1]) / 120.0)
	g.release()
	g.step(0.2)
	var early: float = g.lanterns[0]["vel"].length()
	g.step(1.5)
	check(g.lanterns[0]["vel"].length() < early, "water drags it")
	g.start_charge()
	check(not g.charging, "one at a time")
	g.step(7.0)
	check(g.lanterns[0]["resting"], "rests")
	var still: Vector2 = g.lanterns[0]["pos"]
	_float(g, best_shot[0], best_shot[1])
	check_eq(g.lanterns[0]["pos"], still, "frozen")
	check(g.lanterns[1]["pos"].distance_to(still) >= 19.9, "no overlap")
	_float(g, best_shot[0], best_shot[1])
	check(g.over, "three rested")
	check(g.place() <= 2, "good score %d" % g.score())
	check_eq(LanternFloat.new(4).place(), 4, "idle")

func test_lantern_deterministic_and_frame_rate_independent() -> void:
	var a := LanternFloat.new(8)
	var b := LanternFloat.new(8)
	_float(a, 0.4, 70, 30.0)
	_float(b, 0.4, 70, 144.0)
	check_eq(a.target, b.target, "seeded")
	check(a.lanterns[0]["pos"].distance_to(b.lanterns[0]["pos"]) < 0.5, "same rest")

func _spots() -> Array:
	var out: Array = []
	for i in 24:
		out.append(Vector2(100 * (i % 6), 100 * (i / 6)))
	return out

func test_egg_pickup_and_wobble() -> void:
	var g := EggHunt.new(1, _spots())
	check_eq(g.eggs.size(), 12, "twelve")
	var at: Vector2 = g.eggs[0]["pos"]
	g.step_at(0.1, at + Vector2(40, 0))
	check(g.eggs[0]["wobble"] > 0.0, "wobbles")
	check_eq(g.score(), 0, "out of reach")
	g.step_at(0.1, at + Vector2(10, 0))
	check_eq(g.picked, [0], "picked")
	g.step_at(0.1, at)
	check_eq(g.picked, [], "cleared")
	check_eq(g.score(), 1, "one egg")
	for e in g.eggs.duplicate():
		g.step_at(0.1, e["pos"])
	check(g.over, "all found")
	check_eq(g.place(), 1, "winner")

func test_egg_rivals_deterministic_across_frame_rates() -> void:
	for seed in 10:
		var a := EggHunt.new(seed, _spots())
		var b := EggHunt.new(seed, _spots())
		for i in 46 * 30:
			a.step(1.0 / 30.0)
		for i in 46 * 144:
			b.step(1.0 / 144.0)
		check(a.over and b.over, "time up")
		check_eq(a.eggs, b.eggs, "same hunt %d" % seed)
		var total := 0
		for n in a.rival_counts().values():
			total += int(n)
		check(total >= 6 and total <= 7, "rivals took %d" % total)
		check_eq(a.place(), 4, "idle last")

func test_neighbours_run_to_their_egg_before_taking_it() -> void:
	var g := EggHunt.new(3, _spots())
	var saw := false
	for i in 60 * 120:
		g.step(1.0 / 60.0)
		for r in g.runners:
			saw = true
			var e: Dictionary = g.eggs[r["egg"]]
			if not r["done"]:
				check_eq(e["taken"], "", "egg stays on the ground while the neighbour runs")
				check(g.runner_pos(r).distance_to(e["pos"]) <= (r["from"] as Vector2).distance_to(e["pos"]) + 0.01, "runner closes in")
		if g.over:
			break
	check(saw, "a neighbour ran")
	check(g.rival_counts().values().any(func(n): return n > 0), "and took an egg")

func test_player_can_beat_a_runner_to_the_egg() -> void:
	var g := EggHunt.new(3, _spots())
	var guard := 0
	while g.runners.is_empty() and guard < 60 * 20:
		g.step(1.0 / 60.0)
		guard += 1
	var r: Dictionary = g.runners[0]
	var at: Vector2 = g.eggs[r["egg"]]["pos"]
	g.step_at(1.0 / 60.0, at)   # you stand on it first
	check_eq(g.eggs[r["egg"]]["taken"], "you", "yours")
	for i in 60 * 3:
		g.step_at(1.0 / 60.0, at)
	check(g.eggs[r["egg"]]["taken"] == "you", "still yours")
	check(not g.runners.any(func(x): return x["egg"] == r["egg"] and not x["beaten"] and x["done"] and g.eggs[x["egg"]]["taken"] != "you"), "runner did not steal it")

func test_facing_of_matches_the_sheet_rows() -> void:
	check_eq(EggHunt.facing_of(Vector2(5, 1)), 3, "right")
	check_eq(EggHunt.facing_of(Vector2(-5, 1)), 1, "left")
	check_eq(EggHunt.facing_of(Vector2(0, -3)), 2, "up")
	check_eq(EggHunt.facing_of(Vector2(0, 3)), 0, "down")

func test_dash_profile_starts_and_stops_from_rest() -> void:
	check(absf(EggHunt.dash(0.0)) < 1e-6, "starts at 0")
	check(absf(EggHunt.dash(1.0) - 1.0) < 1e-6, "ends at 1")
	var last := 0.0
	var top := 0.0
	for i in 101:
		var k := i / 100.0
		var d := EggHunt.dash(k)
		check(d >= last - 1e-9, "never backs up at %.2f" % k)
		check(d <= 1.0 + 1e-9, "never overshoots at %.2f" % k)
		top = maxf(top, d - last)
		last = d
	var v0 := EggHunt.dash(0.01) - EggHunt.dash(0.0)
	var v1 := EggHunt.dash(1.0) - EggHunt.dash(0.99)
	var vmid := EggHunt.dash(0.55) - EggHunt.dash(0.54)
	check(v0 < vmid * 0.2 and v1 < vmid * 0.25, "slow at both ends, fast between")
	check(absf(EggHunt.dash(0.2501) - EggHunt.dash(0.2499)) < 0.002 and absf(EggHunt.dash(0.8001) - EggHunt.dash(0.7999)) < 0.002, "continuous at the joins")

func test_shop_caller_is_in_range_and_varies() -> void:
	var seen := {}
	for day in 20:
		for n in 3:
			var c := ShopVisit.caller(day, n, 6)
			check(c >= 0 and c < 6, "in range")
			seen[c] = true
	check(seen.size() >= 5, "different neighbours call")
	check_eq(ShopVisit.caller(5, 1, 0), 0, "no neighbours is safe")

func test_tug_team_helps_but_never_wins_alone() -> void:
	var solo := TugGame.new(3, 0)
	var duo := TugGame.new(3, 2)
	check_eq(duo.mates.size(), 2, "two neighbours")
	check(duo.team_force(1.0) > solo.team_force(1.0), "team softens a surge")
	check(duo.team_force(0.0) < 0.0 and duo.team_force(1.0) < 0.0, "rival is still stronger")
	for seed in 12:
		var g := _tug_team(seed, 2)
		check(g.won, "team + timed heaves wins seed %d" % seed)
		var idle := TugGame.new(seed, 2)
		for i in 41 * 60:
			idle.step(1.0 / 60.0)
		check(not idle.won, "idle team does not win seed %d" % seed)

func test_tug_team_size_counts_liked_neighbours() -> void:
	var f := func(who: String) -> int: return 1 if who == "Mr. Okafor" else 0
	check_eq(TugGame.team_size(f), 1, "one friend")
	check_eq(TugGame.team_size(func(_w: String) -> int: return 0), 0, "none")

func _tug_team(seed: int, team: int) -> TugGame:
	var g := TugGame.new(seed, team)
	var armed := true
	for i in 45 * 60:
		g.step(1.0 / 60.0)
		var p := g.beat()
		var near := minf(p, 1.0 - p) < 0.04
		if near and armed:
			g.heave()
		armed = not near
		if g.over:
			break
	return g

func test_children_chase_eggs_but_are_not_rivals() -> void:
	var spots: Array = []
	for i in 14:
		spots.append(Vector2(100 + i * 40, 200))
	var g := EggHunt.new(5, spots)
	var saw_kid := false
	for i in 120 * 40:
		g.step_at(1.0 / 120.0, Vector2(-5000, -5000))
		for r in g.runners:
			if r.get("kid", false):
				saw_kid = true
				check(float(r["dur"]) >= EggHunt.KID_TIME.x, "toddles slower than a neighbour's dash")
				check((r["from"] as Vector2).distance_to(g.eggs[r["egg"]]["pos"]) <= EggHunt.KID_FROM.y + 0.01, "starts close")
		if g.over:
			break
	check(saw_kid, "a child ran for an egg")
	check(not g.rival_counts().has("Pip"), "not a rival")
	check_eq(g.place(), 4, "kids never push you down the table")

func test_children_leave_eggs_near_you_alone() -> void:
	var g := EggHunt.new(5, [Vector2(0, 0), Vector2(30, 0), Vector2(60, 0), Vector2(90, 0)])
	var player := Vector2(40, 0)
	for i in 120 * 30:
		g.step_at(1.0 / 120.0, player)
		check(g.kid_counts().values().all(func(n): return n == 0), "polite")
		if g.over:
			break

# Plays a scripted lantern round with or without the children.
func _pond_round(seed: int, kids: bool) -> LanternFloat:
	var g := LanternFloat.new(seed)
	g.kids_on = kids
	for i in 3:
		_float(g, -0.5 + 0.45 * i, 40 + 25 * i)
	return g

func test_lantern_children_float_their_own() -> void:
	check_eq(LanternFloat.KIDS, EggHunt.KIDS, "the same two children")
	var g := LanternFloat.new(3)
	g.step(6.0)
	check_eq(g.kid_lanterns.size(), 2, "each lets one go")
	for i in g.kid_lanterns.size():
		var l: Dictionary = g.kid_lanterns[i]
		check(LanternFloat.KIDS.has(l["who"]), "a child's")
		check((l["pos"] as Vector2).distance_to(LanternFloat.KID_SPOTS[i] + Vector2(0, LanternFloat.KID_LAUNCH)) > 15.0, "drifted out %s" % l["pos"])
		check(g.kid_since(i) > 0.0, "let go")
	check(g.lanterns.is_empty() and g.score() == 0 and not g.over, "not yours, not scored")
	g.step(10.0)
	check(g.kid_lanterns.all(func(l): return l["resting"]), "they settle like yours")

func test_lantern_children_never_change_the_round() -> void:
	for seed in 6:
		var a := _pond_round(seed, true)
		var b := _pond_round(seed, false)
		check(not a.kid_lanterns.is_empty() and b.kid_lanterns.is_empty(), "kids only in one")
		check_eq(a.score(), b.score(), "same score seed %d" % seed)
		check_eq(a.over, b.over, "same end seed %d" % seed)
		for i in a.lanterns.size():
			check_eq(a.lanterns[i]["pos"], b.lanterns[i]["pos"], "same rest seed %d lantern %d" % [seed, i])
	# The moon and current come from the old stream, untouched by the children's own.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	check_eq(LanternFloat.new(11).target, Vector2(rng.randf_range(110.0, 290.0), rng.randf_range(60.0, 100.0)), "moon unchanged")

# Plays a scripted snowball round with or without the children; returns [game, winds seen].
func _snow_round(seed: int, kids: bool) -> Array:
	var g := SnowToss.new(seed)
	g.kids_on = kids
	var winds: Array = [g.wind]
	for i in 7:
		_throw(g, 0.45 + 0.08 * i, 40 + 11 * i)
		g.step(1.3)
		winds.append(g.wind)
	g.step(3.0)
	return [g, winds]

func test_snow_children_lob_but_never_score() -> void:
	check_eq(SnowToss.KIDS, EggHunt.KIDS, "the same two children")
	var thrown := 0
	var bonks := 0
	for seed in 8:
		var a: Array = _snow_round(seed, true)
		var b: Array = _snow_round(seed, false)
		var ga: SnowToss = a[0]
		var gb: SnowToss = b[0]
		check(ga.kid_thrown > 0 and gb.kid_thrown == 0, "kids only in one seed %d" % seed)
		thrown += ga.kid_thrown
		bonks += ga.kid_bonks
		check_eq(ga.score(), gb.score(), "same score seed %d" % seed)
		check_eq(ga.place(), gb.place(), "same place seed %d" % seed)
		check_eq(a[1], b[1], "same winds seed %d" % seed)
		for i in ga.targets.size():
			check_eq(ga.targets[i]["down"], gb.targets[i]["down"], "same target %d seed %d" % [i, seed])
			check_eq(ga.targets[i]["pos"], gb.targets[i]["pos"], "same slide %d seed %d" % [i, seed])
	check(bonks > 0 and bonks < thrown / 2, "lobs mostly miss: %d of %d" % [bonks, thrown])

func test_snow_children_never_knock_a_target_down() -> void:
	var g := SnowToss.new(4)
	var wind := g.wind
	g.step(40.0)
	check(g.kid_thrown >= 8, "they keep throwing %d" % g.kid_thrown)
	check(g.kid_bonks > 0, "and sometimes hit %d" % g.kid_bonks)
	check(g.targets.all(func(t): return not t["down"]), "nothing falls")
	check_eq(g.score(), 0, "no points")
	check_eq(g.balls_left, 7, "your balls untouched")
	check_eq(g.wind, wind, "wind untouched")
	check(g.puffs.is_empty(), "their puffs are their own")
	# The lob guess lands on its mark with no drag or wind.
	var from := Vector2(100, 160)
	var to := Vector2(260, 140)
	var v := SnowToss.lob(from, to, 1.0)
	var land := from + v * 1.0 + Vector2(0, 0.5 * SnowToss.GRAVITY)
	check(land.distance_to(to) < 0.01, "lob maths %s" % land)

func test_tug_mates_stay_spaced_at_the_edge() -> void:
	for mx in [40.0, 100.0, 200.0, 300.0]:
		for i in 2:
			check(TugGame.mate_x(mx, i) - TugGame.mate_x(mx, i + 1) >= 29.9, "gap mx %.0f i %d" % [mx, i])
