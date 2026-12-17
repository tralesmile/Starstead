extends BaseTest

func test_front_builds_through_the_evening_only_before_a_storm() -> void:
	check(StormFront.level(false, 900.0) == 0.0)
	check(StormFront.level(true, 600.0) == 0.0)
	var a := StormFront.level(true, 750.0)
	var b := StormFront.level(true, 900.0)
	check(a > 0.0 and b > a and b < 1.0)
	check(StormFront.level(true, 1100.0) == 1.0)

func test_wind_pulses_stay_in_bounds_and_never_weaken_real_rain() -> void:
	var lo := 9.0
	var hi := 0.0
	for i in 400:
		var s := WeatherMath.tree_wind(StormFront.wind_rain(0.0, 1.0, i * 0.05), 0.0).y
		lo = minf(lo, s)
		hi = maxf(hi, s)
	check(absf(lo - StormFront.PEAK * StormFront.PULSE_FLOOR) < 0.01, "lo=%f" % lo)
	check(absf(hi - StormFront.PEAK) < 0.01, "hi=%f" % hi)
	check(StormFront.wind_rain(1.0, 1.0, 0.0) == 1.0)
	check(StormFront.wind_rain(0.3, 0.0, 0.0) == 0.3)

func test_warning_once_in_the_evening() -> void:
	check(StormFront.warning(true, 4, 700.0, 0) == "")
	check(StormFront.warning(true, 4, 760.0, 0) != "")
	check(StormFront.warning(true, 4, 760.0, 4) == "")
	check(StormFront.warning(false, 4, 760.0, 0) == "")

func test_storm_days_are_uncommon() -> void:
	var n := 0
	for d in range(1, 1001):
		if StormFront.storm_on(1, d):
			n += 1
	check(n > 30 and n < 150, "storms=%d" % n)
