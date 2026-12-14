extends BaseTest

const TICK := FootballMatch.TICK

# ---- helpers ----

## An AI match updated at `fps` and recorded once per displayed frame, up to its first goal.
func _to_first_goal(fps: float) -> Dictionary:
	var m := FootballMatch.new(2, 2, 7)
	m.auto = true
	var r := GoalReplay.new()
	while not m.finished:
		m.update(1.0 / fps)
		r.record(m)
		var scored := m.events.has("goal0") or m.events.has("goal1")
		m.events.clear()
		if scored:
			break
	return {"m": m, "r": r}

func _frame(t: float, x: float) -> Dictionary:
	var f := GoalReplay.capture(FootballMatch.new())
	f["t"] = t
	f["ball"]["pos"] = Vector2(x, 10)
	return f

func _state(m: FootballMatch) -> Array:
	return [m.clock, m.half, m.pause, m.ticks, m.score.duplicate(), m.owner, m.ball.pos, m.ball.vel, m.players.duplicate(true)]

# ---- tests ----

func test_interpolates_between_frames_and_clamps_at_the_ends() -> void:
	var r := GoalReplay.new()
	r.push(_frame(1.0, 100.0))
	r.push(_frame(2.0, 200.0))
	check(is_equal_approx(r.sample(1.25)["ball"]["pos"].x, 125.0))
	check_eq(r.sample(0.0)["ball"]["pos"].x, 100.0)
	check_eq(r.sample(9.0)["ball"]["pos"].x, 200.0)
	r.push(_frame(2.0, 210.0))
	check_eq(r.frames.size(), 2, "a frame without a new tick replaces the last")

func test_keeps_only_the_last_seconds() -> void:
	var r := GoalReplay.new()
	var f := _frame(0.0, 0.0)
	for i in 600:
		var g := f.duplicate()
		g["t"] = i * TICK
		r.push(g)
	check(is_equal_approx(r.newest() - r.start_time(), GoalReplay.SPAN), str(r.newest() - r.start_time()))
	check(r.frames.size() <= int(GoalReplay.SPAN / TICK) + 2, str(r.frames.size()))

func test_goal_moment_is_recorded_not_the_kickoff() -> void:
	var out := _to_first_goal(60.0)
	var m: FootballMatch = out["m"]
	var r: GoalReplay = out["r"]
	check(int(m.score[0]) + int(m.score[1]) == 1, "no goal")
	var x: float = r.sample(r.newest())["ball"]["pos"].x
	check(x < 0.0 or x > FootballBall.FIELD.x, "ball ends over the line, got %f" % x)
	check_eq(m.ball.pos, FootballBall.FIELD * 0.5, "the match itself is lined up for kick-off")
	check(m.goal_frame.is_empty())

func test_recording_is_frame_rate_independent() -> void:
	var slow: GoalReplay = _to_first_goal(30.0)["r"]
	var fast: GoalReplay = _to_first_goal(120.0)["r"]
	check(absf(slow.newest() - fast.newest()) < 0.001, "same goal tick")
	var worst := 0.0
	for i in 101:
		var t := slow.newest() - GoalReplay.SPAN * i / 100.0
		var a := slow.sample(t)
		var b := fast.sample(t)
		worst = maxf(worst, (a["ball"]["pos"] as Vector2).distance_to(b["ball"]["pos"]))
		for n in 8:
			worst = maxf(worst, (a["players"][n]["pos"] as Vector2).distance_to(b["players"][n]["pos"]))
	print("replay 30 vs 120 fps, worst difference: %.2f px" % worst)
	check(worst < 4.0, "worst difference %f px" % worst)

func test_playback_is_half_speed_at_any_frame_rate() -> void:
	var total := GoalReplay.LEAD + GoalReplay.SPAN / GoalReplay.SPEED + GoalReplay.TAIL
	for fps: float in [30.0, 120.0]:
		var r: GoalReplay = _to_first_goal(60.0)["r"]
		check(r.start())
		var from := r.head
		var secs := 0.0
		while r.playing and secs < 20.0:
			r.advance(1.0 / fps)
			secs += 1.0 / fps
			if absf(secs - (GoalReplay.LEAD + 2.0)) < 0.5 / fps:
				check(absf(r.head - from - 1.0) < 0.001, "half speed, got %f" % (r.head - from))
		check(absf(secs - total) <= 1.5 / fps, "%f s at %f fps" % [secs, fps])
		check(r.frames.is_empty(), "forgotten afterwards")

func test_replay_leaves_the_match_alone_and_can_be_skipped() -> void:
	var out := _to_first_goal(60.0)
	var m: FootballMatch = out["m"]
	var r: GoalReplay = out["r"]
	var before := _state(m)
	check(r.start())
	for i in 90:
		r.advance(1.0 / 30.0)
		r.current()["players"][0]["pos"] = Vector2.ZERO
	r.stop()
	check(not r.playing)
	check_eq(_state(m), before)

func test_too_little_recorded_means_no_replay() -> void:
	var r := GoalReplay.new()
	check(not r.start())
	r.push(_frame(1.0, 0.0))
	r.push(_frame(1.1, 0.0))
	check(not r.start())
