extends BaseTest

func test_lights_count_up_then_out() -> void:
	check_eq(RaceStart.lights(-1.0), 0)
	check_eq(RaceStart.lights(0.1), 1)
	check_eq(RaceStart.lights(0.8), 2)
	check_eq(RaceStart.lights(1.6), 3)
	check_eq(RaceStart.lights(2.7), 3)
	check_eq(RaceStart.lights(RaceStart.GO_T), 0)
	check(RaceStart.is_go(RaceStart.GO_T) and not RaceStart.is_go(2.7))

func test_launch_classes() -> void:
	check_eq(RaceStart.launch(RaceStart.reaction(1.0))["label"], "FALSE START")
	check_eq(RaceStart.launch(0.1)["label"], "PERFECT LAUNCH")
	check_eq(RaceStart.launch(0.45)["label"], "GOOD START")
	check_eq(RaceStart.launch(1.2)["mult"], 1.0)
	check(float(RaceStart.launch(-0.5)["mult"]) < 1.0)

func test_launch_fades_to_one() -> void:
	var l := RaceStart.launch(0.1)
	check(absf(RaceStart.mult_at(l, 0.0) - 1.1) < 0.001)
	var mid := RaceStart.mult_at(l, 1.25)
	check(mid > 1.0 and mid < 1.1)
	check(absf(RaceStart.mult_at(l, 2.5) - 1.0) < 0.001)
	check(absf(RaceStart.mult_at(RaceStart.launch(1.2), 0.3) - 1.0) < 0.001)

func test_rival_delays_differ() -> void:
	check(RaceStart.rival_delay(0) < RaceStart.rival_delay(1))
	check(RaceStart.rival_delay(2) < 0.4)

func test_finish_banner_and_confetti() -> void:
	check_eq(RaceStart.finish_banner(1), "WINNER!")
	check_eq(RaceStart.finish_banner(3), "3RD PLACE")
	check_eq(RaceStart.finish_banner(0), "OUT OF TIME")
	check(RaceStart.confetti_count(1) > 0 and RaceStart.confetti_count(2) == 0)
