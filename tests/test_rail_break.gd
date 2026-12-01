extends BaseTest

const A := Vector2(100, 100)
const B := Vector2(130, 100)
const V := Vector2(0, 200)

func _run(p: Dictionary, seconds: float, dt: float = 1.0 / 60.0) -> void:
	for i in int(seconds / dt):
		RailBreak.step(p, dt)

func test_halves_start_where_the_rail_was() -> void:
	var h := RailBreak.halves(A, B, 13.0, V, 5)
	check_eq(h.size(), 2)
	check_eq(h[0]["pos"], A.lerp(B, 0.25))
	check_eq(h[1]["pos"], A.lerp(B, 0.75))
	for p in h:
		check_eq(p["h"], 13.0)
		check_eq(p["len"], 15.0)
		check(absf(p["angle"]) < 0.001, "lies along the rail")

func test_halves_follow_the_mount_split_and_spin() -> void:
	for s in 20:
		var h := RailBreak.halves(A, B, 13.0, V, s)
		for p in h:
			check((p["vel"] as Vector2).y > 60.0, "carried along")
			check(p["vz"] > 0.0, "thrown up")
		check(h[0]["vel"].x < h[1]["vel"].x, "halves part")
		check(h[0]["spin"] * h[1]["spin"] < 0.0, "opposite spin")
		var back := RailBreak.halves(A, B, 13.0, -V, s)
		check((back[0]["vel"] as Vector2).y < -60.0, "other way")

func test_carry_is_capped() -> void:
	check_eq(RailBreak.carry(Vector2(90, 0)), Vector2(90, 0))
	check(absf(RailBreak.carry(Vector2(3000, 0)).length() - RailBreak.MAX_CARRY) < 0.01)

func test_gravity_pulls_a_piece_down() -> void:
	var p := RailBreak.piece(Vector2.ZERO, 50.0, Vector2.ZERO, 0.0, 0.0, 0.0, 10.0)
	RailBreak.step(p, 0.1)
	check(p["h"] < 50.0)
	check(absf(p["vz"] + RailBreak.GRAVITY * 0.1) < 0.01)

func test_bounces_are_damped_and_stay_above_ground() -> void:
	var p := RailBreak.piece(Vector2.ZERO, 40.0, Vector2(100, 0), 0.0, 0.0, 10.0, 10.0)
	var peaks: Array[float] = []
	var prev_vz := 0.0
	for i in 240:
		RailBreak.step(p, 1.0 / 60.0)
		check(p["h"] >= 0.0, "never under the grass")
		if prev_vz > 0.0 and p["vz"] <= 0.0:
			peaks.append(p["h"])
		prev_vz = p["vz"]
	check(p["bounces"] >= 2, "bounces")
	var last := 40.0
	for h in peaks:
		check(h < last * 0.5, "each hop is much lower")
		last = h

func test_everything_comes_to_rest_and_stays() -> void:
	for s in 10:
		var all := RailBreak.halves(A, B, 13.0, V, s) + RailBreak.splinters(A, 13.0, V, s)
		for p in all:
			_run(p, 2.5)
			check(p["rest"], "at rest")
			check_eq(p["h"], 0.0)
			var where: Vector2 = p["pos"]
			var angle: float = p["angle"]
			_run(p, 0.5)
			check_eq(p["pos"], where)
			check_eq(p["angle"], angle)
			check(where.distance_to(A) < 220.0, "stays near the fence: %s" % str(where))
			check(where.y > A.y - 60.0, "mostly onward")

func test_long_frames_match_short_ones_and_are_bounded() -> void:
	var a: Dictionary = RailBreak.halves(A, B, 13.0, V, 3)[0]
	var b := a.duplicate()
	for i in 20:
		RailBreak.step(a, 1.0 / 10.0)
	_run(b, 2.0)
	check((a["pos"] as Vector2).distance_to(b["pos"]) < 4.0, "frame rate barely matters")
	var c: Dictionary = RailBreak.halves(A, B, 13.0, V, 3)[0]
	RailBreak.step(c, 30.0)
	check((c["pos"] as Vector2).distance_to(A) < 80.0, "a hitch is clamped")

func test_splinters_burst_and_repeat_with_the_seed() -> void:
	var s := RailBreak.splinters(A, 13.0, V, 9)
	check_eq(s.size(), RailBreak.SPLINTERS)
	check_eq(s, RailBreak.splinters(A, 13.0, V, 9))
	check(s != RailBreak.splinters(A, 13.0, V, 10))
	for p in s:
		check(p["len"] >= 2.0 and p["len"] <= 5.0, "small")
		check(p["h"] >= 0.0 and p["vz"] > 0.0)

func test_ends_are_lifted_by_height() -> void:
	var p := RailBreak.piece(Vector2(5, 5), 8.0, Vector2.ZERO, 0.0, 0.0, 0.0, 10.0)
	var e := RailBreak.ends(p)
	check(e[0].distance_to(Vector2(-5, -8)) < 0.001)
	check(e[1].distance_to(Vector2(5, -8)) < 0.001)

func test_hit_segment_picks_where_the_mount_crossed() -> void:
	var a := Vector2.ZERO
	var b := Vector2(100, 0)
	for i in 5:
		var x := 10.0 + 20.0 * i
		check_eq(RailBreak.hit_segment(a, b, Vector2(x, -5), Vector2(x, 5), 5), i)
	check_eq(RailBreak.hit_segment(a, b, Vector2(300, -5), Vector2(300, 5), 5), 2, "miss gives the middle")
	check_eq(RailBreak.hit_segment(a, b, Vector2(100, -5), Vector2(100, 5), 5), 4, "end stays in range")
