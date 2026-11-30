extends BaseTest
## Body styles: the traffic mix, per-style driving and springs, and follow gaps with long vehicles.

const DT := 1.0 / 30.0

func test_mix_is_deterministic_and_mostly_sedans() -> void:
	var count := {}
	for id in VehicleStyles.ORDER:
		count[id] = 0
	for s in 2000:
		var a := VehicleStyles.style_for(s)
		check_eq(VehicleStyles.style_for(s), a, "same seed, same style")
		count[a] += 1
	check(count["sedan"] > 1000 and count["sedan"] < 1400, "sedans %s" % count)
	check(count["pickup"] > 220 and count["van"] > 200, "some pickups and vans %s" % count)
	check(count["taxi"] > 60 and count["taxi"] < 220, "an occasional taxi %s" % count)
	check(count["police"] > 10 and count["police"] < count["taxi"], "police are rare %s" % count)
	var early := {}
	for s in range(1, 25):   # the first cars of a session already show some variety
		early[VehicleStyles.style_for(s)] = true
	check(early.size() >= 3, "early variety %s" % str(early.keys()))

func test_parked_cars_are_private_and_deterministic() -> void:
	var seen := {}
	for d in 8:
		var a := CarTheft.slots(d)
		check_eq(str(a), str(CarTheft.slots(d)))
		for s in a:
			seen[s["style"]] = true
	check(seen.has("sedan") and seen.has("pickup") and seen.has("van"), str(seen.keys()))
	check(not seen.has("taxi") and not seen.has("police"), "no parked taxis or police")

func test_van_accelerates_and_brakes_more_gently() -> void:
	var sedan := RoadTraffic.ease_speed(0.0, 100.0, 0.5)
	var van := RoadTraffic.ease_speed(0.0, 100.0, 0.5, "van")
	var pickup := RoadTraffic.ease_speed(0.0, 100.0, 0.5, "pickup")
	check(van < pickup and pickup < sedan, "pull away: %s %s %s" % [van, pickup, sedan])
	check(RoadTraffic.ease_speed(100.0, 0.0, 0.2, "van") > RoadTraffic.ease_speed(100.0, 0.0, 0.2), "van sheds speed slower")
	check_eq(sedan, 35.0, "sedan rate unchanged")
	check_eq(RoadTraffic.ease_speed(100.0, 0.0, 0.1), 74.0, "sedan brake unchanged")

func _peak_pitch(style: String, acc_x: float) -> float:
	var st := VehicleStyles.stats(style)
	var s := CarBody.rest()
	var peak := 0.0
	for i in 60:
		s = CarBody.step(s, Vector2(acc_x, 0.0), DT, float(st["soft"]), float(st["lean"]))
		peak = maxf(peak, absf(float(s["pitch"])))
	return peak

func test_spring_lean_ordering() -> void:
	var p := _peak_pitch("police", -150.0)
	var s := _peak_pitch("sedan", -150.0)
	var k := _peak_pitch("pickup", -150.0)
	var v := _peak_pitch("van", -150.0)
	check(p < s and s < k and k < v, "dive %s %s %s %s" % [p, s, k, v])
	# braking as hard as each can, the van still dives at least as far as the sedan
	check(_peak_pitch("van", -float(VehicleStyles.stats("van")["brake"])) >= _peak_pitch("sedan", -float(VehicleStyles.stats("sedan")["brake"])))
	for id in VehicleStyles.ORDER:
		check(_peak_pitch(id, -CarBody.ACC_LIMIT) <= CarBody.MAX_LEAN * maxf(float(VehicleStyles.stats(id)["lean"]), 1.0) + 0.001, "bounded " + id)

func test_default_spring_is_the_old_one() -> void:
	## The player's own car must feel the same: the new arguments default to the sedan.
	var a := CarBody.rest()
	var b := CarBody.rest()
	for i in 40:
		a = CarBody.step(a, Vector2(-200, 120), DT)
		b = CarBody.step(b, Vector2(-200, 120), DT, 1.0, 1.0)
	check_eq(str(a), str(b))
	var sed := VehicleStyles.stats("sedan")
	check(float(sed["soft"]) == 1.0 and float(sed["lean"]) == 1.0)

func test_long_bodies_open_the_gap() -> void:
	var obs := [Vector2(150, 0)]
	check_eq(RoadTraffic.gap_ahead(Vector2.ZERO, 0.0, obs), 150.0)
	check_eq(RoadTraffic.gap_ahead(Vector2.ZERO, 0.0, obs, [4.0]), 146.0)
	check_eq(VehicleStyles.extra_len("sedan"), 0.0)
	check(VehicleStyles.extra_len("van") > 0.0)
	# the nearest bumper wins, not the nearest centre
	check_eq(RoadTraffic.gap_ahead(Vector2.ZERO, 0.0, [Vector2(100, 0), Vector2(101, 0)], [0.0, 4.0]), 97.0)

## A column of cars: the leader is parked, the rest drive up to it with the real follow rules.
func _drive(styles: Array, pos: Array, speed: Array, secs: float, leader_goes_at: float = INF) -> float:
	var closest := INF   # smallest bumper-to-bumper space seen
	var t := 0.0
	while t < secs:
		t += DT
		if t >= leader_goes_at:
			speed[0] = RoadTraffic.ease_speed(speed[0], 100.0, DT, styles[0])
			pos[0] += speed[0] * DT
		for i in range(1, styles.size()):
			var obs: Array = []
			var ext: Array = []
			for j in styles.size():
				if j != i:
					obs.append(Vector2(pos[j], 0))
					ext.append(VehicleStyles.extra_len(styles[i]) + VehicleStyles.extra_len(styles[j]))
			var gap := RoadTraffic.gap_ahead(Vector2(pos[i], 0), 0.0, obs, ext)
			var cruise := 134.0 * float(VehicleStyles.stats(styles[i])["cruise"])
			speed[i] = RoadTraffic.ease_speed(speed[i], RoadTraffic.follow_speed(cruise, gap), DT, styles[i])
			pos[i] += speed[i] * DT
			var space: float = pos[i - 1] - pos[i] - float(VehicleStyles.stats(styles[i])["half_len"]) - float(VehicleStyles.stats(styles[i - 1])["half_len"])
			closest = minf(closest, space)
	return closest

func test_no_overlap_for_any_pair() -> void:
	for a in VehicleStyles.ORDER:
		for b in VehicleStyles.ORDER:
			var space := _drive([a, b], [600.0, 0.0], [0.0, 134.0], 20.0)
			check(space >= 8.0, "%s behind %s keeps clear: %s" % [b, a, space])

func test_queue_of_long_vehicles_moves_off_again() -> void:
	var styles := ["van", "van", "pickup", "van", "sedan", "van"]
	var pos: Array = [1500.0, 1200.0, 960.0, 720.0, 480.0, 240.0]
	var speed: Array = [0.0, 100.0, 100.0, 100.0, 100.0, 100.0]
	var closest := _drive(styles, pos, speed, 30.0)
	check(closest >= 8.0, "queue without overlap: %s" % closest)
	var held: float = pos[5]
	closest = _drive(styles, pos, speed, 20.0, 0.0)
	check(closest >= 8.0, "pulling away without overlap: %s" % closest)
	check(pos[5] > held + 500.0, "the last van gets going: %s -> %s" % [held, pos[5]])

func test_colliders_cover_the_art_and_hit_test() -> void:
	for id in VehicleStyles.ORDER:
		var st := VehicleStyles.stats(id)
		var box: Vector2 = st["box"]
		check(box.x >= float(st["half_len"]) * 2.0 - 6.0 and box.x <= float(st["half_len"]) * 2.0, "box length " + id)
		check(box.y * 0.5 < RoadTraffic.LANE, "stays in its lane " + id)
		check(RoadTraffic.STOP_GAP > float(st["half_len"]) * 2.0 + 8.0, "queue spacing " + id)
	var d := CarBody.HALF_LEN * 2.0 - 1.0   # corners sit 1 px inside each end: 56 px sedan to sedan
	check(not CarBody.touching(Vector2.ZERO, 0.0, Vector2(d, 0), 0.0, 0.0))
	check(CarBody.touching(Vector2.ZERO, 0.0, Vector2(d, 0), 0.0, 0.0, VehicleStyles.extra_len("van")), "a van's longer nose touches")

func test_sheets_match_the_frame_table() -> void:
	for id in VehicleStyles.ORDER:
		var prefix := "car" if id == "sedan" else "car_" + id
		for layer in ["wheels", "paint", "trim"]:
			var t: Texture2D = load("res://assets/sprites/%s_%s.png" % [prefix, layer])
			check(t != null, "%s %s sheet" % [id, layer])
			if t != null:
				check_eq(t.get_size(), Vector2(640, int(VehicleStyles.stats(id)["frame_h"]) * 4), id + " " + layer)
	check_eq(VehicleStyles.offset("sedan"), Vector2(0, -6), "sedan draws where it always did")

func test_livery() -> void:
	check_eq(VehicleStyles.body_color("taxi", Color.RED), VehicleStyles.TAXI_YELLOW)
	check_eq(VehicleStyles.body_color("police", Color.RED), VehicleStyles.POLICE_NAVY)
	check_eq(VehicleStyles.body_color("sedan", Color.RED), Color.RED)
	check_eq(VehicleStyles.body_color("pickup", Color.RED, 5), Color.RED)
