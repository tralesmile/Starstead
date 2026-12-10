extends BaseTest
## Run 108: open-road overtaking (RoadTraffic pass math) and the car lamps (CarLamps spots, blink).

func _plan(s0: float, s1: float = INF) -> Dictionary:
	return {"s0": s0, "s1": s1, "off": RoadTraffic.PASS_OFF}

func test_lane_shift_eases_out_holds_and_back() -> void:
	var off := RoadTraffic.PASS_OFF
	check_eq(RoadTraffic.lane_shift({}, 50.0), 0.0)
	check_eq(RoadTraffic.lane_shift({"s0": INF, "s1": INF, "off": off}, 50.0), 0.0, "no shift while signalling")
	var p := _plan(100.0)
	check_eq(RoadTraffic.lane_shift(p, 90.0), 0.0)
	check(absf(RoadTraffic.lane_shift(p, 100.0 + RoadTraffic.PASS_RAMP * 0.5) - off * 0.5) < 0.01, "half way at half the ramp")
	check_eq(RoadTraffic.lane_shift(p, 400.0), off, "holds in the oncoming lane until s1")
	var q := _plan(100.0, 400.0)
	check(absf(RoadTraffic.lane_shift(q, 400.0 + RoadTraffic.PASS_RAMP * 0.5) - off * 0.5) < 0.01)
	check_eq(RoadTraffic.lane_shift(q, 400.0 + RoadTraffic.PASS_RAMP + 1.0), 0.0, "back in lane")
	check(RoadTraffic.LANE + off < 0.0, "the shifted lane is left of the centre line")

func test_lane_shift_is_smooth_and_monotonic() -> void:
	var p := _plan(0.0, 300.0)
	var prev := 0.0
	var biggest := 0.0
	for i in range(0, 91):
		var v := RoadTraffic.lane_shift(p, float(i))
		check(v <= prev + 0.0001, "only moves left while pulling out")
		biggest = maxf(biggest, absf(v - prev))
		prev = v
	check(biggest < 0.6, "no sideways jump bigger than 0.6 px per px of road (was %.2f)" % biggest)

func test_yaw_turns_left_out_and_right_back() -> void:
	var p := _plan(0.0, 300.0)
	check(RoadTraffic.lane_yaw(p, 45.0) < -0.1, "noses left while pulling out")
	check_eq(RoadTraffic.lane_yaw(p, 150.0), 0.0)
	check(RoadTraffic.lane_yaw(p, 345.0) > 0.1, "noses right while cutting back")
	check(absf(RoadTraffic.lane_yaw(p, 45.0)) < 0.6, "a gentle swing, not a spin")

func test_can_overtake_rules() -> void:
	var cruise := 110.0
	check(RoadTraffic.can_overtake(cruise, 40.0, 120.0, INF, 0.0), "slow lead, empty straight road")
	check(not RoadTraffic.can_overtake(cruise, 100.0, 120.0, INF, 0.0), "the lead is nearly as quick: stay behind")
	check(not RoadTraffic.can_overtake(cruise, 40.0, 120.0, INF, 0.8), "never on a bend")
	check(not RoadTraffic.can_overtake(cruise, 40.0, 120.0, 300.0, 0.0), "an oncoming car 300 px off is too close")
	check(not RoadTraffic.can_overtake(cruise, 40.0, 400.0, INF, 0.0), "too far behind to bother")
	var need := RoadTraffic.pass_room(120.0, cruise * RoadTraffic.PASS_BOOST, 40.0, 58.0)
	check(RoadTraffic.can_overtake(cruise, 40.0, 120.0, need + 1.0, 0.0))
	check(not RoadTraffic.can_overtake(cruise, 40.0, 120.0, need - 1.0, 0.0))
	check(RoadTraffic.pass_room(120.0, 130.0, 0.0, 58.0) < RoadTraffic.pass_room(120.0, 130.0, 60.0, 58.0), "a stalled car takes less room to pass than a crawling one")
	check(is_inf(RoadTraffic.pass_time(100.0, 50.0, 60.0, 58.0)))

func test_pass_completes_with_kinematics() -> void:
	## Integrate a pass at several frame rates: the passer is clear of the lead when it starts cutting back,
	## and the result barely depends on the step size.
	var results: Array = []
	for fps: float in [30.0, 60.0, 144.0]:
		var dt := 1.0 / fps
		var lead := 200.0       # px along the road
		var me := 80.0
		var lead_v := 40.0
		var my_v := 110.0 * RoadTraffic.PASS_BOOST
		var trip := 0.0
		var plan := _plan(0.0)
		var t := 0.0
		var cut_at := -1.0
		while t < 20.0:
			me += my_v * dt
			trip += my_v * dt
			lead += lead_v * dt
			if not is_finite(float(plan["s1"])) and me - lead > 58.0 * 0.5 + RoadTraffic.PASS_CLEAR:
				plan["s1"] = trip
				cut_at = t
			if is_finite(float(plan["s1"])) and RoadTraffic.lane_shift(plan, trip) == 0.0:
				break
			t += dt
		check(cut_at > 0.0, "the pass finished")
		var budget := RoadTraffic.pass_time(120.0, my_v, lead_v, 58.0)
		check(cut_at < budget, "inside the time the room was judged for (%.2f < %.2f)" % [cut_at, budget])
		results.append(cut_at)
	check(absf(float(results[0]) - float(results[2])) < 0.06, "frame-rate independent")

func test_signals() -> void:
	check_eq(RoadTraffic.pass_signal({}, 0.0), 0)
	check_eq(RoadTraffic.pass_signal({"s0": INF, "s1": INF, "off": -34.0}, 0.0), -1, "left blinker before pulling out")
	check_eq(RoadTraffic.pass_signal(_plan(0.0), 200.0), 0, "quiet while out in the other lane")
	check_eq(RoadTraffic.pass_signal(_plan(0.0, 300.0), 310.0), 1, "right blinker cutting back")
	check(RoadTraffic.blink(-1, 0.1) and not RoadTraffic.blink(-1, 0.5) and RoadTraffic.blink(-1, 0.8))
	check(not RoadTraffic.blink(0, 0.1))
	var plan := {"s0": 0.0, "s1": 200.0, "off": -40.0}
	check_eq(CityTraffic.pass_signal(plan, 10.0), -1)
	check_eq(CityTraffic.pass_signal(plan, 100.0), 0)
	check_eq(CityTraffic.pass_signal(plan, 205.0), 1)

func test_lamp_spots() -> void:
	var rear_l := CarLamps.spot("sedan", 0.0, false, true)
	var rear_r := CarLamps.spot("sedan", 0.0, false, false)
	var front_l := CarLamps.spot("sedan", 0.0, true, true)
	check(rear_l.x < 0.0 and front_l.x > 0.0, "heading east: tail lamps at the back (left of screen)")
	check(rear_l.y < rear_r.y, "left side is up the screen when heading east")
	var ground_r := Vector2(-29.0 * 0.95, 26.0 * 0.36).rotated(0.0)
	check(absf(rear_r.y - (ground_r.y * CarLamps.SQUASH - CarLamps.LIFT)) < 0.01, "lifted LIFT px above its ground corner")
	check(rear_l.y < 0.0, "the far-side corner sits up the screen")
	check(CarLamps.facing_camera(0.0, true) and CarLamps.facing_camera(0.0, false), "side-on: both ends show")
	check(not CarLamps.facing_camera(-PI * 0.5, true), "driving up the screen: head lamps face away")
	check(CarLamps.facing_camera(-PI * 0.5, false), "...and the tail lamps face you")

func test_far_side_lamps_hide() -> void:
	check(CarLamps.visible(0.0, true, false), "heading east: the near (right, south) head lamp shows")
	check(not CarLamps.visible(0.0, true, true), "...the far one would sit on the bonnet: hidden")
	check(CarLamps.visible(PI * 0.5, true, true) and CarLamps.visible(PI * 0.5, true, false), "coming down the screen: both head lamps")
	check(not CarLamps.visible(PI * 0.5, false, true) and not CarLamps.visible(PI * 0.5, false, false), "...and no tail lamps")
	check(CarLamps.visible(-PI * 0.5, false, true) and CarLamps.visible(-PI * 0.5, false, false), "driving away: both tail lamps")

func test_player_car_signals() -> void:
	check_eq(CarLamps.player_signal(0.0, 0.0, 10.0, false), 2, "a wreck runs its hazards, even parked")
	check_eq(CarLamps.player_signal(-1.0, 30.0, 100.0, true), -1, "slow held left turn blinks left")
	check_eq(CarLamps.player_signal(1.0, 30.0, 100.0, true), 1)
	check_eq(CarLamps.player_signal(1.0, 200.0, 100.0, true), 0, "no blinking through a bend at speed")
	check_eq(CarLamps.player_signal(1.0, 30.0, 100.0, false), 0, "nobody at the wheel")
	check_eq(CarLamps.player_signal(0.2, 30.0, 100.0, true), 0, "a nudge of the wheel is not a turn")

func test_relay_clicks_twice_a_beat() -> void:
	var on := 0
	var off := 0
	var t := 0.0
	for i in 140:   # 140 frames of 1/60 s = 2.33 s = 3.33 beats of 0.7 s
		var e := CarLamps.blink_edge(1, t, t + 1.0 / 60.0)
		on += 1 if e == 1 else 0
		off += 1 if e == -1 else 0
		t += 1.0 / 60.0
	check(on >= 3 and on <= 4 and off >= 3 and off <= 4, "on %d off %d" % [on, off])
	check_eq(CarLamps.blink_edge(0, 0.3, 0.4), 0, "no signal, no click")

func test_tick_fades_with_distance() -> void:
	check(CarLamps.tick_gain(30.0, false) > CarLamps.tick_gain(200.0, false))
	check_eq(CarLamps.tick_gain(400.0, false), 0.0)
	check(CarLamps.tick_gain(500.0, true) > 0.3, "your own dash is always heard")
	check(SfxSynth.samples("indicator_tick").size() > 100)
