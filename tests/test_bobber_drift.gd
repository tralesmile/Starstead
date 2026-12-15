extends BaseTest
## Bobber drift (BobberMath.drift): leans downwind, more in a gust, whole pixels, none when a fish is on.

func test_calm_and_hooked_do_not_move_it() -> void:
	check(BobberMath.drift(Vector2.ZERO, 1.0, false) == Vector2.ZERO, "no wind")
	check(BobberMath.drift(Vector2(60, 0), 1.0, true) == Vector2.ZERO, "hooked")

func test_leans_downwind_and_gust_adds() -> void:
	var w := Vector2(70, 0)
	var calm := BobberMath.drift(w, 0.0, false)
	var gust := BobberMath.drift(w, 1.0, false)
	check(calm.x >= 0.0 and gust.x > calm.x, "calm %s gust %s" % [calm, gust])
	check(gust.x <= BobberMath.DRIFT_MAX, "capped")
	check(BobberMath.drift(Vector2(-70, 0), 1.0, false).x < 0.0, "west wind pushes west")

func test_whole_pixels() -> void:
	var d := BobberMath.drift(Vector2(55, 30), 0.6, false)
	check(d.x == roundf(d.x) and d.y == roundf(d.y), "whole px %s" % d)
