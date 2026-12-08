extends BaseTest
## Tumbleweeds on Sirocco Reach: wind, rolling, hops, rocks, lee, wrapping and frame-rate independence.

const SIZE := Vector2(1984, 1280)

func _open(_c) -> bool:
	return false

func _wall_20(c) -> bool:
	return c.x == 20

func _run(w: Tumbleweed, from: float, secs: float, fps: float, blocked: Callable) -> void:
	var dt := 1.0 / fps
	for i in roundi(secs * fps):
		w.advance(dt, from + dt * (i + 1), SIZE, blocked)

## Gust 0 blows to the right (DesertMath): warn from 5.0, blow 6.4 to 9.0.
func test_creeps_in_calm_and_races_in_a_gust() -> void:
	var w := Tumbleweed.new(Vector2(400, 400), 3)
	_run(w, 0.0, 4.0, 60.0, _open)
	check(absf(w.pos.x - 400.0) < 20.0, "only a creep in the calm")
	var x := w.pos.x
	_run(w, 4.0, 5.0, 60.0, _open)
	check(w.pos.x - x > 100.0, "the gust carries it downwind")

func test_rolls_without_slipping() -> void:
	var w := Tumbleweed.new(Vector2(400, 400), 3)
	var turned := 0.0
	var last := w.angle
	for i in 180:
		w.advance(1.0 / 60.0, 6.0 + (i + 1) / 60.0, SIZE, _open)
		turned += wrapf(w.angle - last, -PI, PI)
		last = w.angle
	check_near(turned * Tumbleweed.RADIUS, w.pos.x - 400.0, 0.5)

func test_hops_and_bounce_dies_out() -> void:
	var w := Tumbleweed.new(Vector2(400, 400), 3)
	w.vz = 80.0
	var peaks: Array = []
	var prev := 0.0
	var rising := true
	for i in 240:
		w.advance(1.0 / 120.0, (i + 1) / 120.0, SIZE, _open)
		if rising and w.z < prev:
			peaks.append(prev)
		rising = w.z > prev
		prev = w.z
	check(peaks.size() >= 2 and peaks[1] < peaks[0] * 0.5, "each bounce is lower")
	check_eq(w.z, 0.0)

func test_gust_makes_it_hop() -> void:
	var w := Tumbleweed.new(Vector2(200, 400), 5)
	var top := 0.0
	for i in 180:
		w.advance(1.0 / 60.0, 6.0 + (i + 1) / 60.0, SIZE, _open)
		top = maxf(top, w.z)
	check(top > 3.0)

func test_never_enters_a_rock() -> void:
	var w := Tumbleweed.new(Vector2(20 * 32 - 90.0, 400), 7)
	for i in 300:
		w.advance(1.0 / 60.0, 5.0 + (i + 1) / 60.0, SIZE, _wall_20)
		check(w.pos.x < 640.0, "stays on the near side")

func test_lee_of_a_rock_shelters_it() -> void:
	var lee := Tumbleweed.new(Vector2(21 * 32 + 16.0, 400), 9)
	var open := Tumbleweed.new(Vector2(21 * 32 + 16.0, 400), 9)
	_run(lee, 6.4, 2.0, 60.0, _wall_20)
	_run(open, 6.4, 2.0, 60.0, _open)
	check(lee.pos.x - 688.0 < (open.pos.x - 688.0) * 0.25)

func test_wraps_round_the_site() -> void:
	var w := Tumbleweed.new(Vector2(SIZE.x - Tumbleweed.EDGE - 4.0, 400), 11)
	w.vel = Vector2(80, 0)
	_run(w, 7.0, 0.2, 60.0, _open)
	check(w.pos.x < 100.0, "came back on the upwind side")
	check(w.fade < 1.0)

func test_frame_rate_independent() -> void:
	var a := Tumbleweed.new(Vector2(300, 400), 13)
	var b := Tumbleweed.new(Vector2(300, 400), 13)
	_run(a, 4.0, 6.0, 30.0, _wall_20)
	_run(b, 4.0, 6.0, 144.0, _wall_20)
	check(a.pos.distance_to(b.pos) < 1.5, "%s vs %s" % [a.pos, b.pos])
	check_near(a.z, b.z, 1.5)

func test_bump_sends_it_off_but_only_when_walking_into_it() -> void:
	var w := Tumbleweed.new(Vector2(300, 400), 15)
	check(not w.bump(Vector2(292, 400), Vector2.ZERO))
	check(not w.bump(Vector2(200, 400), Vector2(90, 0)))
	check(w.bump(Vector2(292, 400), Vector2(90, 0)))
	check(w.vel.x > 40.0 and w.vz > 0.0)

func test_scatter_is_seeded_and_on_open_sand() -> void:
	var m := MoonModel.new("sirocco")
	var blocked := func(c): return m.rift(c) or (m.bounds(c) and m.solid(c))
	var a := Tumbleweed.scatter(91, [m.arrive, Vector2i(25, 27)], 3, 2, Vector2i(m.w, m.h), blocked)
	var b := Tumbleweed.scatter(91, [m.arrive, Vector2i(25, 27)], 3, 2, Vector2i(m.w, m.h), blocked)
	check(a.size() >= 6 and a.size() <= 10)
	for i in a.size():
		check_eq(a[i].pos, b[i].pos)
		check(not blocked.call(Vector2i(a[i].pos / 32.0)))

func test_frames_cycle() -> void:
	check_eq(Tumbleweed.frame_of(0.0), 0)
	check_eq(Tumbleweed.frame_of(TAU), 0)
	check_eq(Tumbleweed.frame_of(PI), 4)

func check_near(a: float, b: float, eps: float) -> void:
	check(absf(a - b) <= eps, "%f is not near %f" % [a, b])
