extends BaseTest

func test_cooldown() -> void:
	check(HangarHeist.ready(-1, 3))
	check(not HangarHeist.ready(10, 12))
	check_eq(HangarHeist.days_left(10, 12), 5)
	check(HangarHeist.ready(10, 17))

func test_cases_inside_room_and_not_in_crates() -> void:
	for c in HangarHeist.CASES:
		var cell: Vector2i = c["cell"]
		check(cell.x >= 0 and cell.x < HangarHeist.W and cell.y >= 0 and cell.y < HangarHeist.H)
		for r in HangarHeist.CRATES:
			check(not r.has_point(cell))

func test_cone_sees_straight_below_and_not_behind() -> void:
	var t := 0.0
	var cam: Dictionary = HangarHeist.CAMS[2]
	var a := HangarHeist.cam_angle(2, t)
	var p: Vector2 = Vector2(cam["pos"]) + Vector2.from_angle(a) * 120.0
	check(HangarHeist.seen_by(2, t, p) or HangarHeist.hidden(Vector2(cam["pos"]), p))
	var far: Vector2 = Vector2(cam["pos"]) + Vector2.from_angle(a) * 400.0
	check(not HangarHeist.seen_by(2, t, far), "out of range")
	var behind: Vector2 = Vector2(cam["pos"]) - Vector2.from_angle(a) * 60.0
	check(not HangarHeist.seen_by(2, t, behind))

func test_crate_hides_player() -> void:
	var r: Rect2 = HangarHeist.crate_rects()[2]   # (6,5) crate
	var from := Vector2(7.0 * 32.0, 0.2 * 32.0)
	var behind := Vector2(r.position.x + r.size.x * 0.5, r.end.y + 12.0)
	check(HangarHeist.hidden(from, behind))
	check(not HangarHeist.hidden(from, Vector2(7.0 * 32.0, 2.0 * 32.0)))

func test_meter() -> void:
	var m := 0.0
	for i in 20:
		m = HangarHeist.step_meter(m, true, false, 0.1)
	check(m >= 1.0 - 0.001)
	var s := HangarHeist.step_meter(0.0, true, true, 1.0)
	check(s < HangarHeist.step_meter(0.0, true, false, 1.0))
	check_eq(HangarHeist.step_meter(0.3, false, false, 10.0), 0.0)

func test_route_exists() -> void:
	## the first case at (1,1) can be reached and left without ever standing in a cone at some time t
	var safe := false
	for k in 100:
		if not HangarHeist.seen(k * 0.2, Vector2(1.5 * 32.0, 2.0 * 32.0)):
			safe = true
	check(safe, "windows of safety exist at the left case")
	for k in 100:
		if not HangarHeist.seen(k * 0.2, HangarHeist.entrance()):
			return
	check(false, "entrance never safe")

func test_door_and_total() -> void:
	check(HangarHeist.at_door(Vector2(6.5 * 32.0, 9 * 32.0)))
	check(not HangarHeist.at_door(Vector2(2 * 32.0, 9 * 32.0)))
	check_eq(HangarHeist.total_cash([0, 1]), 520)

# ---------------------------------------------------------------- foot guard and keycard door

func test_guard_patrol_is_continuous_and_clear_of_crates() -> void:
	var prev: Vector2 = HangarGuard.state(0.0)["pos"]
	var t := 0.0
	while t < HangarGuard.cycle() * 2.0:
		t += 0.05
		var p: Vector2 = HangarGuard.state(t)["pos"]
		check(p.distance_to(prev) <= HangarGuard.SPEED * 0.05 + 0.01, "no jumps at %.2f" % t)
		for r in HangarHeist.solids(false):
			check(not r.grow(5.0).has_point(p), "guard in a solid at %.2f" % t)
		prev = p

func test_guard_stops_and_looks_round_at_corners() -> void:
	var walk := 192.0 / HangarGuard.SPEED
	var a := HangarGuard.state(walk + HangarGuard.PAUSE * 0.1)
	var b := HangarGuard.state(walk + HangarGuard.PAUSE * 0.5)
	var c := HangarGuard.state(walk + HangarGuard.PAUSE * 0.9)
	for s in [a, b, c]:
		check(not s["walking"])
		check_eq(s["pos"], HangarGuard.PATH[1])
	check(absf(angle_difference(a["facing"], 0.0)) < 0.01, "ahead")
	check(absf(angle_difference(b["facing"], -PI * 0.5)) < 0.01, "outwards")
	check(absf(angle_difference(c["facing"], PI * 0.5)) < 0.01, "next leg")

func test_guard_cone_short_and_blocked_by_crates() -> void:
	var s := HangarGuard.state(1.0)   # top leg, facing right
	var gp: Vector2 = s["pos"]
	check(HangarGuard.sees(1.0, gp + Vector2(60, 0), false))
	check(not HangarGuard.sees(1.0, gp + Vector2(HangarGuard.RANGE + 5.0, 0), false), "short range")
	check(not HangarGuard.sees(1.0, gp - Vector2(40, 0), false), "not behind")
	# crate (6,5) spans x 192..256, y 160..192
	check(HangarHeist.guard_blocked(Vector2(224, 144), Vector2(224, 205), false))
	check(not HangarHeist.guard_blocked(Vector2(150, 144), Vector2(150, 205), false))

func test_guard_fills_meter_and_touch_is_alarm() -> void:
	# a spot no camera covers at t = 1.02 but the guard does
	var r := HangarRun.new()
	r.t = 1.0
	var p: Vector2 = Vector2(HangarGuard.state(1.02)["pos"]) + Vector2(50, 0)
	r.step(0.02, Vector2.ZERO, false, false, p)
	check(r.meter > 0.0, "guard fills the meter")
	var r2 := HangarRun.new()
	r2.t = 1.0
	var behind: Vector2 = Vector2(HangarGuard.state(1.02)["pos"]) - Vector2(8, 0)
	r2.step(0.02, Vector2.ZERO, true, false, behind)
	check(r2.alarm, "touching him trips the alarm")

func test_lift_needs_sneaking_behind_and_holding() -> void:
	var behind: Vector2 = Vector2(HangarGuard.state(1.0)["pos"]) - Vector2(22, 0)
	check(HangarGuard.can_lift(1.0, behind, true))
	check(not HangarGuard.can_lift(1.0, behind, false), "must sneak")
	check(not HangarGuard.can_lift(1.0, behind + Vector2(44, 0), true), "not from the front")
	check(not HangarGuard.can_lift(1.0, behind - Vector2(30, 0), true), "too far")

func _reachable_from_entrance(door_open: bool) -> Dictionary:
	var start := HangarHeist.entrance()
	var seen := {Vector2i(start): true}
	var todo: Array = [start]
	while not todo.is_empty():
		var p: Vector2 = todo.pop_back()
		for dir in [Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)]:
			var q := HangarHeist.move(p, dir, 1.0, 1.0, door_open)
			if not seen.has(Vector2i(q)):
				seen[Vector2i(q)] = true
				todo.append(q)
	return seen

func test_door_blocks_until_keycard() -> void:
	for k in _reachable_from_entrance(false):
		check(HangarHeist.case_near(Vector2(k)) != HangarHeist.LOCKED_CASE, "locked case reachable at %s" % str(k))
		check(not HangarHeist.in_cage(Vector2(k)))
	var got := false
	for k in _reachable_from_entrance(true):
		got = got or HangarHeist.case_near(Vector2(k)) == HangarHeist.LOCKED_CASE
	check(got, "open door gives access")
	var p := Vector2(48, 116)
	for i in 120:
		p = HangarHeist.move(p, Vector2.UP, HangarHeist.WALK_SPEED, 1.0 / 60.0, false)
	check(p.y >= HangarHeist.CAGE_DOOR.end.y, "shut door stops the walk")
	# walking up to it without a card leaves it shut; with the story keycard it just opens
	var locked := HangarRun.new()
	locked.step(0.001, Vector2.ZERO, true, true, Vector2(48, 108))
	check(not locked.door_open)
	var story := HangarRun.new(true)
	story.step(0.001, Vector2.ZERO, true, false, Vector2(48, 108))
	check(story.door_open and story.has_card)

func test_richest_case_is_the_locked_one() -> void:
	for c in HangarHeist.CASES:
		check(int(c["cash"]) <= int(HangarHeist.CASES[HangarHeist.LOCKED_CASE]["cash"]))

# ---- play-through: a careful scripted thief. It only presses what a player can (direction, sneak, interact).
# Before each move it rehearses it on a copy of the raid; if the meter would pass SAFE it waits a little longer.
const DT := 1.0 / 30.0
const SAFE := 0.75

func _copy(r: HangarRun) -> HangarRun:
	var c := HangarRun.new(r.story_card)
	for k in ["t", "pos", "meter", "crack", "crack_idx", "has_card", "door_open", "lift", "alarm", "left"]:
		c.set(k, r.get(k))
	c.opened = r.opened.duplicate()
	c.guard = r.guard.copy()
	return c

func _tick(r: HangarRun, v: Vector2, sneak: bool, hold: bool) -> bool:
	r.step(DT, v, sneak, hold)
	return not r.alarm and r.meter <= SAFE

func _walk(r: HangarRun, route: Array, sneak: bool) -> bool:
	for target in route:
		var n := 0
		while r.pos.distance_to(target) > 2.5 and not r.left:
			var d: Vector2 = Vector2(target) - r.pos
			var speed := HangarHeist.SNEAK_SPEED if sneak else HangarHeist.WALK_SPEED
			if not _tick(r, d.normalized() * minf(1.0, d.length() / (speed * DT)), sneak, false):
				return false
			n += 1
			if n > 900:
				return false
	return true

func _crack(r: HangarRun, i: int) -> bool:
	for n in 90:
		if i in r.opened:
			return true
		if not _tick(r, Vector2.ZERO, true, true):
			return false
	return i in r.opened

func _shadow_and_lift(r: HangarRun) -> bool:
	for n in 240:
		if r.has_card:
			return true
		var ahead := r.guard.copy()
		ahead.advance(DT)
		var g := ahead.now(r.t + DT)
		var goal: Vector2 = Vector2(g["pos"]) - Vector2.from_angle(float(g["facing"])) * 22.0
		var d := goal - r.pos
		if not _tick(r, d.normalized() * minf(1.0, d.length() / (HangarHeist.SNEAK_SPEED * DT)), true, true):
			return false
	return false

func _way_to_cage(p: Vector2) -> Array:
	## Back along the aisles (between the crates) from wherever on the guard's loop the card changed hands.
	var out: Array = []
	if p.y > 160.0:
		if p.x > 224.0:
			out.append_array([Vector2(320, p.y) if p.x > 290.0 else Vector2(p.x, 232), Vector2(320, 144) if p.x > 290.0 else Vector2(128, 232)])
		else:
			out.append(Vector2(128, p.y))
		if p.x <= 290.0:
			out.append(Vector2(128, 144))
	out.append_array([Vector2(112, 144), Vector2(80, 142)])
	return out

func _try_leg(r: HangarRun, leg: Callable) -> HangarRun:
	## Waits (standing still) up to 60 s for a moment when the leg succeeds, then does it. null = never.
	var waiting := _copy(r)
	for w in 600:
		var attempt := _copy(waiting)
		if leg.call(attempt):
			return attempt
		for i in 3:
			if not _tick(waiting, Vector2.ZERO, true, false):
				return null
	return null

func test_waiting_spots_are_blind() -> void:
	for p in [Vector2(20, 250), Vector2(14, 146), Vector2(22, 80)]:
		for k in 1200:
			var t := k * 0.1
			check(not HangarHeist.seen(t, p) and not HangarGuard.sees(t, p, true), "%s seen at %.1f" % [str(p), t])
	for k in 20:
		check(not HangarGuard.sees(k * 0.1, HangarHeist.entrance(), false), "the guard does not catch you as you step in")

func _play(seed_value: int, glimpse := false) -> HangarRun:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var r := HangarRun.new()
	r.t = rng.randf() * 60.0   # camera and guard phases differ per seed
	# two blind spots no camera or guard cone ever reaches: lower left, and the aisle beside the partition door
	var low_left := Vector2(20, 250)
	var by_cage := Vector2(14, 146)
	var legs: Array = [
		# slip to the lower left; shadow the guard, take his card and get clear to the partition door
		func(a): return _walk(a, [Vector2(180, 264), Vector2(80, 258), low_left], false),
		func(a): return _walk(a, [Vector2(80, 250), Vector2(84, 160), Vector2(96, 144)], true) and _shadow_and_lift(a) and _walk(a, _way_to_cage(a.pos) + [by_cage], false),
		# through the partition door, crack the richest case, come back out
		func(a): return _walk(a, [Vector2(48, 118), Vector2(48, 88), Vector2(22, 80)], true) and _crack(a, HangarHeist.LOCKED_CASE),
		func(a): return _walk(a, [Vector2(48, 90), Vector2(48, 118), by_cage], false),
		func(a): return _walk(a, [Vector2(80, 146), Vector2(84, 250), low_left, Vector2(80, 258), Vector2(180, 264), HangarHeist.entrance(), Vector2(208, 296)], false),
	]
	var first := 0
	if glimpse:   # the guard gets a good look first; the thief hides lower left while he comes to check
		r = HangarRun.new()
		r.t = 1.0
		var spot: Vector2 = Vector2(HangarGuard.state(1.0)["pos"]) + Vector2(62, 6)
		while r.meter < HangarGuard.NOTICE_AT + 0.05 and not r.alarm:
			r.step(DT, Vector2.ZERO, false, false, spot)
		r.step(DT, Vector2.ZERO, false, false, low_left)
		check(r.guard.investigating() and not r.alarm, "he is investigating")
		first = 1
	for i in range(first, legs.size()):
		if r.left:
			break
		var next := _try_leg(r, legs[i])
		if next == null:
			check(false, "seed %d stuck on leg %d at %s (card %s)" % [seed_value, i, str(r.pos), str(r.has_card)])
			return r
		r = next
	return r

func test_careful_playthrough_wins() -> void:
	for s in [1, 7, 42]:
		var r := _play(s)
		print("hangar play-through seed %d: card %s, opened %s, out %s" % [s, str(r.has_card), str(r.opened), str(r.left)])
		check(r.has_card, "seed %d lifted the card" % s)
		check(r.door_open, "seed %d opened the door" % s)
		check(HangarHeist.LOCKED_CASE in r.opened, "seed %d cracked the richest case" % s)
		check(r.left and not r.alarm, "seed %d got out" % s)

func test_playthrough_still_wins_after_being_glimpsed() -> void:
	var r := _play(1, true)
	check(r.has_card, "lifted the card")
	check(HangarHeist.LOCKED_CASE in r.opened, "cracked the richest case")
	check(r.left and not r.alarm, "got out")
