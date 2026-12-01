extends BaseTest

const DT := 1.0 / 60.0

func _open(_p: Vector2) -> bool:
	return true

## Runs one whole attack; `move` is the player's px/s once the line has locked. Returns a log.
func _attack(start: Vector2, move: Vector2, free: Callable, dt: float = DT) -> Dictionary:
	var s := BoarCharge.new_state()
	var pos := start
	var target := Vector2.ZERO
	var out := {"hits": 0, "paws": 0, "bumps": 0, "windup": 0.0, "recover": 0.0, "lunge": 0.0, "pos": pos, "state": s}
	var started := false
	for i in int(4.0 / dt):
		var r := BoarCharge.step(s, dt, pos, target, not started, free)
		var ph := int(s["phase"])
		if ph == BoarCharge.WINDUP:
			started = true
			out["windup"] += dt
			check_eq(r["pos"], start, "planted while winding up")
			if float(s["t"]) > BoarCharge.WINDUP_TIME * BoarCharge.LOCK_AT + dt:
				target += move * dt
		elif ph == BoarCharge.CHARGE:
			target += move * dt
		elif ph == BoarCharge.RECOVER:
			out["recover"] += dt
		out["lunge"] += pos.distance_to(r["pos"])
		pos = r["pos"]
		out["hits"] += 1 if r["hit"] else 0
		out["paws"] += 1 if r["paw"] else 0
		out["bumps"] += 1 if r["bumped"] else 0
		if started and ph == BoarCharge.IDLE:
			break
	out["pos"] = pos
	return out

func test_standing_still_is_gored_once() -> void:
	var a := _attack(Vector2(60, 0), Vector2.ZERO, _open)
	check_eq(a["hits"], 1)
	check_eq(a["paws"], BoarCharge.PAW_TIMES.size())
	check(absf(a["windup"] - BoarCharge.WINDUP_TIME) < 0.05, "windup %f" % a["windup"])
	check(absf(a["recover"] - BoarCharge.RECOVER_TIME) < 0.05, "recover %f" % a["recover"])
	check(absf(a["lunge"] - BoarCharge.LUNGE_DIST) < 0.5, "lunge %f" % a["lunge"])
	check(a["pos"].x < -40.0, "carries on past the player")

func test_side_step_after_the_lock_dodges() -> void:
	for dist in [30.0, 50.0, BoarCharge.TRIGGER]:
		check_eq(_attack(Vector2(dist, 0), Vector2(0, 90), _open)["hits"], 0, "walking side-step at %f" % dist)

func test_backing_straight_away_does_not_dodge() -> void:
	check_eq(_attack(Vector2(60, 0), Vector2(-90, 0), _open)["hits"], 1)

func test_aim_follows_then_locks() -> void:
	var s := BoarCharge.new_state()
	BoarCharge.step(s, DT, Vector2.ZERO, Vector2(50, 0), true, _open)
	BoarCharge.step(s, 0.2, Vector2.ZERO, Vector2(0, 50), true, _open)
	check((s["dir"] as Vector2).is_equal_approx(Vector2.DOWN), "tracks early")
	BoarCharge.step(s, 0.35, Vector2.ZERO, Vector2(0, 50), true, _open)
	BoarCharge.step(s, 0.1, Vector2.ZERO, Vector2(-50, 0), true, _open)
	check((s["dir"] as Vector2).is_equal_approx(Vector2.DOWN), "locked late")

func test_only_angry_close_and_rested_boars_wind_up() -> void:
	var s := BoarCharge.new_state()
	BoarCharge.step(s, DT, Vector2.ZERO, Vector2(40, 0), false, _open)
	check(not BoarCharge.busy(s), "calm")
	BoarCharge.step(s, DT, Vector2.ZERO, Vector2(BoarCharge.TRIGGER + 5.0, 0), true, _open)
	check(not BoarCharge.busy(s), "too far")
	BoarCharge.cancel(s)
	BoarCharge.step(s, DT, Vector2.ZERO, Vector2(40, 0), true, _open)
	check(not BoarCharge.busy(s), "cooling down")
	BoarCharge.step(s, BoarCharge.COOLDOWN, Vector2.ZERO, Vector2(40, 0), true, _open)
	check(BoarCharge.busy(s))

func test_lunge_stops_at_a_wall_even_on_a_long_frame() -> void:
	var wall := func(p: Vector2) -> bool: return not (p.x < 32.0 and p.x > 22.0)   # a thin strip
	for dt in [DT, 0.2]:
		var a := _attack(Vector2(60, 0), Vector2.ZERO, wall, dt)
		check_eq(a["bumps"], 1, "dt %f" % dt)
		check_eq(a["hits"], 0, "wall shields the player")
		check(a["pos"].x >= 32.0, "never enters: %f" % a["pos"].x)

func test_pose_is_neutral_when_idle_and_whole_pixels_winding() -> void:
	var s := BoarCharge.new_state()
	check_eq(BoarCharge.pose(s)["shift"], Vector2.ZERO)
	check_eq(BoarCharge.progress(s), -1.0)
	s["phase"] = BoarCharge.WINDUP
	s["t"] = 0.4
	var shift: Vector2 = BoarCharge.pose(s)["shift"]
	check_eq(shift, shift.round())
	check(shift.x < 0.0, "rears back from a rightward line")
