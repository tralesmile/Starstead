extends BaseTest
## Slow-motion replay of a streetball bucket (HoopReplay, a GoalReplay on the HoopMatch poses).

## An AI match updated at `fps`, recorded per displayed frame, up to its first bucket.
func _to_first_bucket(fps: float) -> Dictionary:
	var m := HoopMatch.new(2, 2, 11)
	m.auto = true
	var r := HoopReplay.new()
	var guard := 0
	while not m.finished and guard < int(fps * 400.0):
		guard += 1
		m.update(1.0 / fps)
		r.record_hoop(m)
		var scored := m.events.has("score0") or m.events.has("score1")
		m.events.clear()
		if scored:
			break
	return {"m": m, "r": r}

func test_bucket_is_recorded_with_ball_at_the_rim() -> void:
	var out := _to_first_bucket(60.0)
	var m: HoopMatch = out["m"]
	var r: HoopReplay = out["r"]
	check(int(m.score[0]) + int(m.score[1]) > 0, "nobody scored")
	check(m.score_frame.is_empty(), "frame handed over")
	var s := r.sample(r.newest())
	check(((s["ball"]["pos"] as Vector2) - HoopBall.RIM).length() < HoopBall.RIM_R + 4.0, "ball ends at the rim %s" % str(s["ball"]["pos"]))
	check(float(s["ball"]["z"]) <= HoopBall.RIM_Z + 6.0, "ball is at rim height")
	check_eq((s["players"] as Array).size(), m.players.size())
	check(r.start(), "enough was recorded to replay")

func test_recording_is_frame_rate_independent() -> void:
	var slow: HoopReplay = _to_first_bucket(30.0)["r"]
	var fast: HoopReplay = _to_first_bucket(120.0)["r"]
	check(absf(slow.newest() - fast.newest()) < 0.001, "same bucket tick")
	var worst := 0.0
	for i in 101:
		var t := slow.newest() - HoopReplay.SPAN * i / 100.0
		var a := slow.sample(t)
		var b := fast.sample(t)
		worst = maxf(worst, (a["ball"]["pos"] as Vector2).distance_to(b["ball"]["pos"]))
		for n in 6:
			worst = maxf(worst, (a["players"][n]["pos"] as Vector2).distance_to(b["players"][n]["pos"]))
	print("hoop replay 30 vs 120 fps, worst difference: %.2f px" % worst)
	check(worst < 4.0, "worst difference %f px" % worst)

func test_playback_runs_half_speed_then_ends() -> void:
	var r: HoopReplay = _to_first_bucket(60.0)["r"]
	var span := r.newest() - r.start_time()
	check(r.start())
	var total := HoopReplay.LEAD + span / HoopReplay.SPEED + HoopReplay.TAIL
	var secs := 0.0
	while r.playing and secs < 30.0:
		r.advance(1.0 / 45.0)
		secs += 1.0 / 45.0
	check(absf(secs - total) < 0.05, "ran %f s, expected %f" % [secs, total])
	check(r.frames.is_empty(), "recording forgotten after")
