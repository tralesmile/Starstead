extends BaseTest

## from_x, to_x, ground_len, carry_len, set_len
const JOBS := [
	[100.0, 340.0, 150.0, 70.0, 120.0],
	[340.0, 100.0, 150.0, 70.0, 120.0],
	[0.0, 480.0, 180.0, 60.0, 100.0],
	[200.0, 230.0, 130.0, 80.0, 90.0],
]

func _new(job: Array) -> Dictionary:
	return CraneMath.new_state(job[0], job[1], job[2], job[3], job[4])

## Runs one lift to the end (or 40 s) and records what happened on the way.
func _run(job: Array, wind: float, steady: bool, fps: float) -> Dictionary:
	var s := _new(job)
	var r := {"peak": 0.0, "touches": 0, "time": 40.0, "phases": ["hoist"], "state": s}
	for i in int(40.0 * fps):
		CraneMath.step(s, wind, steady, 1.0 / fps)
		r["peak"] = maxf(r["peak"], absf(s["angle"]))
		if s["touched"]:
			r["touches"] += 1
			r["time"] = s["t"]
		if r["phases"].back() != s["phase"]:
			r["phases"].append(s["phase"])
	return r

func test_new_state() -> void:
	var s := _new(JOBS[0])
	for k in ["x", "vel", "angle", "omega", "len", "phase", "t", "touched"]:
		check(s.has(k), "has " + k)
	check_eq(s["phase"], "hoist")
	check_eq(CraneMath.load_pos(s), Vector2(100.0, 150.0))
	check(CraneMath.is_calm(s))
	s["angle"] = 0.3
	check(not CraneMath.is_calm(s))
	check(CraneMath.load_pos(s).x > 100.0, "+ angle is toward +x")
	s["angle"] = 0.0
	s["omega"] = 0.5
	check(not CraneMath.is_calm(s), "moving through the middle is not calm")

func test_finishes_lands_once_and_on_the_mark() -> void:
	for job in JOBS:
		for wind in [-1.0, 0.0, 1.0]:
			for steady in [false, true]:
				var r := _run(job, wind, steady, 60.0)
				var s: Dictionary = r["state"]
				var tag := "%s wind %s steady %s" % [str(job), str(wind), str(steady)]
				check_eq(s["phase"], "done", tag)
				check(r["time"] <= 20.0, "within 20 s: %s %s" % [r["time"], tag])
				check_eq(r["touches"], 1, "touched once " + tag)
				check_eq(r["phases"], ["hoist", "travel", "settle", "lower", "done"], tag)
				check(absf(CraneMath.load_pos(s).x - job[1]) <= 2.0, "on the mark " + tag)
				check(absf(s["len"] - job[4]) < 0.001, "set length " + tag)
				check(absf(CraneMath.load_pos(s).y - job[4]) < 0.01, "set height " + tag)
				check(r["peak"] < 0.5, "gentle swing %s %s" % [r["peak"], tag])

func test_steady_hands_are_faster() -> void:
	for job in JOBS:
		for wind in [-1.0, 0.0, 1.0]:
			var loose: float = _run(job, wind, false, 60.0)["time"]
			var held: float = _run(job, wind, true, 60.0)["time"]
			# A short hop may never swing enough to wait, so it can only tie.
			check(held <= loose, "never slower %s %s %s" % [held, loose, str(job)])
			if absf(job[1] - job[0]) > 100.0:
				check(held < loose - 0.5, "clearly faster %s %s %s" % [held, loose, str(job)])

func test_steady_damps_harder() -> void:
	var a := _new(JOBS[0])
	var b := _new(JOBS[0])
	for s in [a, b]:
		s["angle"] = 0.3
	var peak_a := 0.0
	var peak_b := 0.0
	for i in 240:
		# The swing alone, with the trolley still, so only the damping differs.
		for n in 4:
			CraneMath._swing(a, 0.0, 0.0, false, CraneMath.SUBSTEP)
			CraneMath._swing(b, 0.0, 0.0, true, CraneMath.SUBSTEP)
		if i >= 180:
			peak_a = maxf(peak_a, absf(a["angle"]))
			peak_b = maxf(peak_b, absf(b["angle"]))
	check(peak_b < peak_a * 0.5, "tag lines settle it: %s %s" % [peak_b, peak_a])

func test_frame_rate_independent() -> void:
	for wind in [-1.0, 0.0, 1.0]:
		var a := _new(JOBS[0])
		var b := _new(JOBS[0])
		for sec in 20:
			for i in 30:
				CraneMath.step(a, wind, false, 1.0 / 30.0)
			for i in 120:
				CraneMath.step(b, wind, false, 1.0 / 120.0)
			check(absf(a["x"] - b["x"]) < 1.0, "trolley at %d s" % sec)
			check(absf(a["len"] - b["len"]) < 1.0, "cable at %d s" % sec)
			check(absf(a["angle"] - b["angle"]) < 0.01, "swing at %d s" % sec)
		var ra := _run(JOBS[0], wind, false, 30.0)
		var rb := _run(JOBS[0], wind, false, 120.0)
		check(absf(ra["time"] - rb["time"]) < 0.05, "same finish %s %s" % [ra["time"], rb["time"]])

func test_swing_kicks_back_then_forward() -> void:
	for job in [JOBS[0], JOBS[1]]:
		var dir := signf(job[1] - job[0])
		var s := _new(job)
		var guard := 0
		while s["phase"] == "hoist" and guard < 2000:
			CraneMath.step(s, 0.0, false, 1.0 / 60.0)
			guard += 1
		# The last frame of the hoist may already include a substep or two of travel.
		check(absf(s["angle"]) < 0.001, "hangs straight before the trolley moves")
		for i in 24:
			CraneMath.step(s, 0.0, false, 1.0 / 60.0)
		check(s["vel"] * dir > 0.0, "trolley heads for the mark")
		check(s["angle"] * dir < -0.02, "load lags behind at the start: %s" % s["angle"])
		var forward := 0.0
		while s["phase"] == "travel" and guard < 4000:
			CraneMath.step(s, 0.0, false, 1.0 / 60.0)
			guard += 1
		for i in 60:
			forward = maxf(forward, s["angle"] * dir)
			CraneMath.step(s, 0.0, false, 1.0 / 60.0)
		check(forward > 0.02, "load swings on past at the stop: %s" % forward)

func test_trolley_limits() -> void:
	var s := _new(JOBS[2])
	var prev := 0.0
	for i in 1200:
		CraneMath.step(s, 0.0, false, 1.0 / 60.0)
		check(absf(s["vel"]) <= CraneMath.TRAVEL_SPEED + 0.001, "speed limit")
		check(absf(s["vel"] - prev) <= CraneMath.TRAVEL_ACCEL / 60.0 + 0.5, "accel limit")
		check(s["x"] >= -0.5 and s["x"] <= 480.5, "no overshoot")
		prev = s["vel"]

func test_lowering_pauses_when_swing_grows() -> void:
	var s := _new(JOBS[0])
	var guard := 0
	while s["phase"] != "lower" and guard < 2000:
		CraneMath.step(s, 0.0, false, 1.0 / 60.0)
		guard += 1
	for i in 20:
		CraneMath.step(s, 0.0, false, 1.0 / 60.0)
	s["omega"] = 1.0
	# The winch needs under half a second to brake.
	for i in 40:
		CraneMath.step(s, 0.0, false, 1.0 / 60.0)
	var held: float = s["len"]
	for i in 30:
		CraneMath.step(s, 0.0, false, 1.0 / 60.0)
	check(absf(s["len"] - held) < 0.001, "cable holds while it swings")
	for i in 900:
		CraneMath.step(s, 0.0, false, 1.0 / 60.0)
	check_eq(s["phase"], "done")

func test_timeouts_always_finish() -> void:
	var s := _new(JOBS[0])
	var touches := 0
	for i in 1800:
		if s["phase"] in ["settle", "lower"] and i % 20 == 0:
			s["omega"] = 0.8
		CraneMath.step(s, 1.0, false, 1.0 / 60.0)
		touches += 1 if s["touched"] else 0
	check_eq(s["phase"], "done")
	check_eq(touches, 1)

func test_lands_without_a_jump() -> void:
	for job in JOBS:
		for wind in [-1.0, 0.0, 1.0]:
			var s := _new(job)
			var prev := CraneMath.load_pos(s)
			var jump := 0.0
			for i in 2400:
				CraneMath.step(s, wind, false, 1.0 / 120.0)
				jump = maxf(jump, prev.distance_to(CraneMath.load_pos(s)))
				prev = CraneMath.load_pos(s)
			check(jump < 2.0, "smooth all the way: %s %s" % [jump, str(job)])

func test_touched_clears_and_done_rests() -> void:
	var s: Dictionary = _run(JOBS[0], 1.0, false, 60.0)["state"]
	var at := CraneMath.load_pos(s)
	CraneMath.step(s, 1.0, false, 0.1)
	check(not s["touched"])
	check_eq(CraneMath.load_pos(s), at)
