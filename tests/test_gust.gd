extends BaseTest
## Gust streaks (GustMath): they follow the same gust the leaves feel and do not depend on frame rate.

const WIND := Vector2(40, 8)

func test_peak_matches_the_leaf_gust() -> void:
	var worst := 0.0
	for i in 60:
		var t := i * 0.37
		var p := Vector2(i * 13.0, i * -7.0)
		var g := LeafMath.gust(t, p, WIND)
		var u := t - p.dot(WIND.normalized()) / 130.0
		worst = maxf(worst, absf(g - (0.75 + 0.2 * sin(u * 2.1 + 1.0) + 1.35 * GustMath.peak(t, p, WIND))))
	check(worst < 0.0001, "worst %f" % worst)

func test_streaks_only_inside_a_gust_and_follow_the_wind() -> void:
	var seen := 0
	var quiet := 0
	for i in 200:
		var s := GustMath.streaks(i * 0.25, Vector2(500, 300), WIND)
		if s.is_empty():
			quiet += 1
		seen += s.size()
		for l: Dictionary in s:
			var d: Vector2 = (l["to"] as Vector2) - (l["from"] as Vector2)
			check(d.normalized().dot(WIND.normalized()) > 0.999, "streak runs downwind")
			check(float(l["alpha"]) >= 0.0 and float(l["alpha"]) <= GustMath.MAX_ALPHA + 0.0001)
	check(seen > 0, "gusts show streaks")
	check(quiet > 0, "and the air is clear between gusts")

func test_storm_shows_more_than_a_calm_day() -> void:
	var calm := 0.0
	var storm := 0.0
	for i in 300:
		for l: Dictionary in GustMath.streaks(i * 0.2, Vector2.ZERO, Vector2(20, 0)):
			calm += float(l["alpha"])
		for l: Dictionary in GustMath.streaks(i * 0.2, Vector2.ZERO, Vector2(90, 0)):
			storm += float(l["alpha"])
	check(storm > calm * 1.5, "calm %f storm %f" % [calm, storm])

func test_streaks_do_not_depend_on_frame_rate() -> void:
	# pure function of the clock: sampling the same instant gives the same lines however it was reached
	var clock := 0.0
	for i in 120:
		clock += 1.0 / 30.0
	var other := 0.0
	for i in 480:
		other += 1.0 / 120.0
	var a := GustMath.streaks(clock, Vector2(10, 10), WIND)
	var b := GustMath.streaks(other, Vector2(10, 10), WIND)
	check_eq(a.size(), b.size())
