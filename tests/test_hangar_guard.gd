extends BaseTest
## The foot guard going to look at what he glimpsed.

const DT := 1.0 / 30.0
const AWAY := Vector2(20, 250)   # blind spot: no camera or patrol cone ever reaches it

## A raid where the guard (top leg, facing right) has had a good look at the player, who is then at `then_at`.
func _glimpsed(offset := Vector2(62, 6), then_at := AWAY) -> HangarRun:
	var r := HangarRun.new()
	r.t = 1.0
	var spot: Vector2 = Vector2(HangarGuard.state(1.0)["pos"]) + offset
	for i in 90:
		r.step(DT, Vector2.ZERO, false, false, spot)
		if r.meter >= HangarGuard.NOTICE_AT + 0.05:
			break
	r.step(DT, Vector2.ZERO, false, false, then_at)
	return r

func test_brief_sighting_below_threshold_is_ignored() -> void:
	var r := HangarRun.new()
	r.t = 1.0
	r.step(0.1, Vector2.ZERO, false, false, Vector2(HangarGuard.state(1.1)["pos"]) + Vector2(60, 0))
	check(r.meter > 0.0 and r.meter < HangarGuard.NOTICE_AT)
	r.step(DT, Vector2.ZERO, false, false, AWAY)
	check_eq(r.guard.mode, HangarGuard.Mode.PATROL)

func test_waits_until_player_is_out_of_sight() -> void:
	var r := HangarRun.new()
	r.t = 1.0
	var seen_alerted := false
	for i in 18:
		r.step(DT, Vector2.ZERO, false, false, Vector2(r.guard_state()["pos"]) + Vector2(62, 0))
		check_eq(r.guard.mode, HangarGuard.Mode.PATROL)
		seen_alerted = seen_alerted or r.guard.alerted
	check(seen_alerted and not r.alarm)
	check(r.hint(false) != "")

func test_pause_walk_look_return_resume() -> void:
	var r := _glimpsed()
	var g := r.guard
	check_eq(g.mode, HangarGuard.Mode.REACT)
	check(g.investigating())
	check("checking" in r.hint(false), r.hint(false))
	var spot := g.target
	var left_at := g.left_at
	var clock := r.t - g.lag
	var prev: Vector2 = r.guard_state()["pos"]
	check(prev.distance_to(HangarGuard.state(clock)["pos"]) < 0.01)
	var reached := false
	var order: Array = [g.mode]
	var faces: Array = []
	var pause := 0.0
	for i in 1500:
		r.step(DT, Vector2.ZERO, false, false, AWAY)
		var p: Vector2 = r.guard_state()["pos"]
		check(p.distance_to(prev) <= HangarGuard.SPEED * DT + 0.01, "jump of %.2f at frame %d" % [p.distance_to(prev), i])
		for s in HangarHeist.solids(false):
			check(not s.grow(5.0).has_point(p), "guard in a solid at %s" % str(p))
		prev = p
		if g.mode == HangarGuard.Mode.REACT:
			pause += DT
			check(p == left_at, "stands still for the ?")
		if g.mode == HangarGuard.Mode.LOOK:
			reached = reached or p.distance_to(spot) < 1.0
			faces.append(angle_difference(g.look_base, g.facing))
		if g.mode != order[-1]:
			order.append(g.mode)
		if g.mode == HangarGuard.Mode.PATROL:
			break
		check(absf((r.t - g.lag) - clock) < 0.0001, "patrol clock stands still")
	check_eq(order, [HangarGuard.Mode.REACT, HangarGuard.Mode.SEEK, HangarGuard.Mode.LOOK, HangarGuard.Mode.RETURN, HangarGuard.Mode.PATROL])
	check(pause > 0.5 and pause < 1.2)
	check(reached, "reached the glimpsed spot")
	check(faces.min() < -0.8 and faces.max() > 0.8, "looks left and right")
	check(prev.distance_to(left_at) < 0.01, "back where he left")
	check(not r.alarm and r.meter == 0.0, "the hidden player escaped")
	# the patrol carries on from exactly there, with no jump
	for i in int(HangarGuard.cycle() / DT) + 30:
		r.step(DT, Vector2.ZERO, false, false, AWAY)
		var p: Vector2 = r.guard_state()["pos"]
		check(p.distance_to(prev) <= HangarGuard.SPEED * DT + 0.01, "jump after resuming")
		prev = p
		clock += DT
		check(p.distance_to(HangarGuard.state(clock)["pos"]) < 0.01, "on the patrol clock")

func test_paths_go_round_solids() -> void:
	var starts: Array = HangarGuard.PATH + [Vector2(224, 144), Vector2(150, 232)]
	var goals := [Vector2(224, 205), Vector2(48, 150), Vector2(120, 50), Vector2(48, 60), Vector2(20, 190), Vector2(430, 200), Vector2(224, 176), HangarHeist.entrance()]
	for a in starts:
		for b in goals:
			var way := HangarHeist.guard_path(a, b)
			check(not way.is_empty(), "no way from %s to %s" % [str(a), str(b)])
			var at: Vector2 = a
			for q in way:
				check(HangarHeist.guard_walk_clear(at, q), "%s -> %s crosses a solid" % [str(at), str(q)])
				check(not HangarHeist.in_cage(q))
				at = q
			if HangarHeist.guard_can_stand(b) and not HangarHeist.behind_partition(b):
				check(at.distance_to(b) < 0.01, "stops short of %s at %s" % [str(b), str(at)])
			check(not HangarHeist.guard_path(at, a).is_empty(), "no way back")
	# round the middle crate, not through it
	check(HangarHeist.guard_path(Vector2(224, 144), Vector2(224, 205)).size() > 1)

func test_new_sighting_moves_the_target() -> void:
	var r := _glimpsed()
	for i in 45:
		r.step(DT, Vector2.ZERO, false, false, AWAY)
	check_eq(r.guard.mode, HangarGuard.Mode.SEEK)
	var again: Vector2 = Vector2(r.guard_state()["pos"]) + Vector2.from_angle(r.guard.facing) * 45.0
	r.step(DT, Vector2.ZERO, true, false, again)
	check_eq(r.guard.target, again)
	check_eq(r.guard.planned_for, again)
	# and on the way back it sends him out again, still from where he first left
	var left_at := r.guard.left_at
	r.step(DT, Vector2.ZERO, false, false, AWAY)
	for i in 900:
		r.step(DT, Vector2.ZERO, false, false, AWAY)
		if r.guard.mode == HangarGuard.Mode.RETURN:
			break
	check_eq(r.guard.mode, HangarGuard.Mode.RETURN)
	for i in 15:
		r.step(DT, Vector2.ZERO, false, false, AWAY)
	var third: Vector2 = Vector2(r.guard_state()["pos"]) + Vector2.from_angle(r.guard.facing) * 30.0
	r.step(DT, Vector2.ZERO, true, false, third)
	check_eq(r.guard.mode, HangarGuard.Mode.SEEK)
	check_eq(r.guard.target, third)
	check_eq(r.guard.left_at, left_at)

func test_sight_touch_and_lift_use_where_he_really_is() -> void:
	var r := _glimpsed()
	for i in 600:
		r.step(DT, Vector2.ZERO, false, false, AWAY)
		if r.guard.mode == HangarGuard.Mode.LOOK:
			break
	var s := r.guard_state()
	var gp: Vector2 = s["pos"]
	check(gp.distance_to(HangarGuard.state(r.t)["pos"]) > 20.0, "well away from the timetable position")
	var behind: Vector2 = gp - Vector2.from_angle(float(s["facing"])) * 22.0
	var a := _fork(r)
	a.step(0.001, Vector2.ZERO, true, true, behind)
	check(a.lift > 0.0, "card can be lifted where he stands")
	var b := _fork(r)
	b.step(0.001, Vector2.ZERO, true, false, gp + Vector2(8, 0))
	check(b.alarm, "touching him there trips the alarm")
	var ahead: Vector2 = gp + Vector2.from_angle(float(s["facing"])) * 40.0
	check(HangarGuard.sees_from(s, ahead, false))

func _fork(r: HangarRun) -> HangarRun:
	var c := HangarRun.new()
	for k in ["t", "pos", "meter", "has_card", "door_open", "lift"]:
		c.set(k, r.get(k))
	c.guard = r.guard.copy()
	return c

func test_he_stays_out_of_the_partition() -> void:
	var g := HangarGuard.new()
	var inside := Vector2(48, 70)
	g.notice(1.0, true, 0.5, inside)
	g.notice(1.0, false, 0.5, inside)
	var t := 1.0
	var looked_from := Vector2.ZERO
	for i in 1500:
		t += DT
		g.advance(DT)
		var p: Vector2 = g.now(t)["pos"]
		check(not HangarHeist.behind_partition(p), "went in at %s" % str(p))
		if g.mode == HangarGuard.Mode.LOOK:
			looked_from = p
		if g.mode == HangarGuard.Mode.PATROL:
			break
	check(looked_from.distance_to(HangarGuard.DOORSTEP) < 1.0, "looks in from the door, got %s" % str(looked_from))
	check_eq(g.mode, HangarGuard.Mode.PATROL)
