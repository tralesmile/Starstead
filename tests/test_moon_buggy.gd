extends BaseTest

func _drive(b: MoonBuggy, v: Vector2, input: Vector2, secs: float, top: float) -> Vector2:
	for i in int(secs * 60.0):
		v = b.step(v, input, 1.0 / 60.0, top)
	return v

func test_buggy_is_faster_but_slower_to_start_than_boots() -> void:
	var top := PlayerMath.SPEED
	var b := MoonBuggy.new()
	var w := MoonWalk.new()
	var vb := _drive(b, Vector2.ZERO, Vector2.RIGHT, 0.5, top)
	var vw := _drive2(w, Vector2.ZERO, Vector2.RIGHT, 0.5, top)
	check(vb.length() < vw.length() * 1.5, "rover pulls away gently: %s vs %s" % [vb.length(), vw.length()])
	var vfull := _drive(b, Vector2.ZERO, Vector2.RIGHT, 6.0, top)
	check(vfull.length() > vw.length() * 2.0, "top speed is more than twice the walk")
	check(absf(vfull.length() - top * MoonBuggy.TOP_MULT) < 1.0, "reaches TOP_MULT")

func _drive2(w: MoonWalk, v: Vector2, input: Vector2, secs: float, top: float) -> Vector2:
	for i in int(secs * 60.0):
		v = w.step(v, input, 1.0 / 60.0, top)
	return v

func test_coasting_slides_far_and_brakes_bite() -> void:
	var far := MoonBuggy.coast_distance(180.0)
	check(far > 120.0, "coast %s" % far)
	var b := MoonBuggy.new()
	var v := Vector2(180, 0)
	var coast := _drive(b, v, Vector2.ZERO, 0.5, 90.0)
	var brake := _drive(MoonBuggy.new(), v, Vector2.LEFT, 0.5, 90.0)
	check(brake.x < coast.x - 5.0, "reversing the stick brakes harder than letting go")

func test_hop_arc_and_momentum() -> void:
	var b := MoonBuggy.new()
	var v := b.leap(Vector2(150, 0), Vector2.RIGHT)
	check(b.airborne)
	check(v.length() >= 150.0, "keeps speed")
	var t := 0.0
	var peak := 0.0
	while b.airborne and t < 3.0:
		v = b.step(v, Vector2.ZERO, 1.0 / 60.0, 90.0)
		peak = maxf(peak, b.h)
		t += 1.0 / 60.0
	check(b.landed)
	check(absf(t - MoonWalk.air_time(MoonBuggy.HOP_V)) < 0.05, "airtime %s" % t)
	check(absf(peak - MoonWalk.apex(MoonBuggy.HOP_V)) < 1.0, "apex %s" % peak)
	check(v.length() < 150.0 * 1.01 and v.length() > 100.0, "land brake keeps most speed %s" % v.length())

func test_wheel_frames_and_dust() -> void:
	check_eq(MoonBuggy.frame(Vector2(0, 1), 0), 0)
	check_eq(MoonBuggy.frame(Vector2(-1, 0.2), 0), 1)
	check_eq(MoonBuggy.frame(Vector2(1, 0), 1), 6)
	check_eq(MoonBuggy.frame(Vector2(0, -1), 1), 7)
	check_eq(MoonBuggy.wheel_phase(1.3, 0.0, 200.0), 0, "parked")
	check_eq(MoonBuggy.dust_rate(10.0, 200.0), 0.0)
	check(MoonBuggy.dust_rate(200.0, 200.0) > 20.0)

func test_gates_are_open_ground_and_reachable() -> void:
	var m := MoonModel.new()
	for d in [1, 2, 3, 9, 40]:
		m.set_day(d)
		for g in MoonTrial.GATES:
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					check(not m.solid(g + Vector2i(dx, dy)), "gate %s blocked day %d" % [g, d])
		check(not m.solid(MoonTrial.BUGGY_PAD), "pad")
	# a walk (BFS, no rift crossing) links every gate and the pad
	var seen := {MoonTrial.BUGGY_PAD: true}
	var q: Array = [MoonTrial.BUGGY_PAD]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + dir
			if not seen.has(n) and not m.solid(n) and not MoonModel.is_rift(n):
				seen[n] = true
				q.append(n)
	for g in MoonTrial.GATES:
		check(seen.has(g), "gate %s unreachable" % g)

func test_trial_flow_medals_and_purse() -> void:
	var tr := MoonTrial.new()
	check_eq(tr.update(Vector2(900, 100), 0.1), "", "far from the start")
	check_eq(tr.update(MoonTrial.gate_px(0), 0.1), "start")
	for i in range(1, MoonTrial.GATES.size()):
		check_eq(tr.update(MoonTrial.gate_px(i), 1.0), "gate")
	tr.time = MoonTrial.medal_time("gold") - 1.0
	check_eq(tr.update(MoonTrial.gate_px(0), 0.0), "finish")
	var res := tr.settle(5)
	check_eq(res["medal"], "gold")
	check_eq(res["purse"], int(MoonTrial.PURSE["gold"]))
	check(res["record"])
	check(tr.best > 0.0)
	# not armed again until you drive away, one purse a day
	check_eq(tr.update(MoonTrial.gate_px(0), 0.1), "")
	check_eq(tr.update(MoonTrial.gate_px(0) + Vector2(200, 0), 0.1), "")
	check_eq(tr.update(MoonTrial.gate_px(0), 0.1), "start")
	tr.running = false
	tr.time = MoonTrial.medal_time("silver") - 0.5
	var r2 := tr.settle(5)
	check_eq(r2["purse"], 0, "already paid today")
	check(not r2["record"], "slower than best")
	check_eq(MoonTrial.medal_for(MoonTrial.medal_time("bronze") + 5.0), "")

func test_trial_times_out_and_saves() -> void:
	var tr := MoonTrial.new()
	tr.update(MoonTrial.gate_px(0), 0.1)
	var ev := ""
	for i in 130:
		ev = tr.update(Vector2(5, 5), 1.0)
		if ev == "timeout":
			break
	check_eq(ev, "timeout")
	check(not tr.running)
	tr.best = 33.3
	tr.paid_day = 4
	var t2 := MoonTrial.new()
	t2.from_dict(tr.to_dict())
	check_eq(t2.best, 33.3)
	check_eq(t2.paid_day, 4)

func test_gold_is_reachable_at_buggy_top_speed() -> void:
	# a straight run along the lap at 85% of top speed beats gold; walking pace never reaches bronze
	var top := PlayerMath.SPEED * MoonBuggy.TOP_MULT
	check(top * 0.85 > MoonTrial.GOLD_SPEED, "gold needs %s, top %s" % [MoonTrial.GOLD_SPEED, top])
	check(PlayerMath.SPEED * MoonWalk.WALK_MULT < MoonTrial.BRONZE_SPEED)

func test_rover_upgrades_and_hold() -> void:
	var r := MoonRover.new()
	check(r.room() == 0, "no rack, no hold")
	check(MoonRover.why_not(r.next_upgrade(), 100) != "", "rack costs money")
	check(MoonRover.why_not(r.next_upgrade(), 300) == "", "rack affordable")
	r.buy()
	check(r.has("rack") and r.room() == MoonRover.HOLD_MAX, "rack gives the hold")
	check(r.scoop("lunar_ice", 20) == MoonRover.HOLD_MAX, "hold caps")
	check(r.scoop("ilmenite", 1) == 0, "full")
	check(r.next_upgrade()["id"] == "tyres", "tyres next")
	r.buy()
	r.buy()
	check(r.next_upgrade().is_empty() and MoonRover.why_not({}, 9999) != "", "all fitted")
	var d := MoonRover.new()
	d.from_dict(r.to_dict())
	check(d.has("motor") and d.hold_count() == MoonRover.HOLD_MAX, "round trip")
	check(d.unload()["lunar_ice"] == MoonRover.HOLD_MAX and d.hold_count() == 0, "unload empties")

func test_load_is_heavy_and_upgrades_help() -> void:
	var plain := MoonRover.new()
	var full := MoonRover.new()
	full.owned = ["rack"]
	full.scoop("moon_regolith", 16)
	check(full.top_mult() < plain.top_mult(), "full hold is slower")
	check(full.grip() < plain.grip(), "full hold slides further")
	var fast := MoonRover.new()
	fast.owned = ["rack", "tyres", "motor"]
	check(fast.top_mult() > plain.top_mult() and fast.grip() > plain.grip(), "upgrades help")
	var a := MoonBuggy.new()
	var b := MoonBuggy.new()
	b.grip = full.grip()
	var v := Vector2(180, 0)
	var da := _drive(a, v, Vector2.ZERO, 1.0, 90.0)
	var db := _drive(b, v, Vector2.ZERO, 1.0, 90.0)
	check(db.length() > da.length(), "heavy rover keeps its speed: %s vs %s" % [db.length(), da.length()])

func test_scoop_rules_and_model() -> void:
	check(MoonRover.scoops(10.0, 80.0), "rolling over scoops")
	check(not MoonRover.scoops(10.0, 20.0), "crawling does not")
	check(not MoonRover.scoops(40.0, 80.0), "too far")
	var m := MoonModel.new()
	m.set_day(3)
	var c: Vector2i = m.ores.keys()[0]
	check(m.scoop_ore(c).is_empty(), "no rack, no scoop")
	m.rover.owned = ["rack"]
	var got := m.scoop_ore(c)
	check(not got.is_empty() and not m.ores.has(c) and m.mined.has(c), "scooped and mined today")
	check(m.rover.hold_count() == int(got["n"]), "in the hold")
	var m2 := MoonModel.new()
	m2.from_dict(m.to_dict())
	check(m2.rover.has("rack") and m2.rover.hold_count() > 0, "saved")

func test_landing_settle_squats_then_dies_out() -> void:
	check_eq(MoonBuggy.settle(0.0, 50.0), -3.0)  # full hop: squat 3 px at touch-down
	var rebound := false
	for i in 40:
		if MoonBuggy.settle(i / 40.0, 50.0) > 0.0:
			rebound = true
	check(rebound, "springs rebound once")
	check_eq(MoonBuggy.settle(1.2, 50.0), 0.0)
	check_eq(MoonBuggy.settle(0.1, 8.0), 0.0)  # feather touch: nothing
	check(absf(MoonBuggy.settle(0.0, 30.0)) < absf(MoonBuggy.settle(0.0, 50.0)), "softer landing squats less")

func test_hop_landing_sets_settle_clock() -> void:
	var b := MoonBuggy.new()
	var v := b.leap(Vector2(100, 0), Vector2.RIGHT)
	for i in 200:
		v = b.step(v, Vector2.RIGHT, 1.0 / 60.0, PlayerMath.SPEED)
		if b.landed:
			break
	check(b.landed, "hop lands")
	check(b.land_v > 30.0, "impact speed recorded %s" % b.land_v)
	check(b.height() < 0.0, "body squats right after landing")

func test_crater_plume_grows_toward_the_middle() -> void:
	var edge := MoonBuggy.crater_plume(1.0)
	var mid := MoonBuggy.crater_plume(MoonWalk.DUST_MIN)
	check_eq(edge["n"], 1.0)
	check_eq(edge["strength"], 1.0)
	check(absf(float(mid["n"]) - 2.5) < 0.001 and absf(float(mid["strength"]) - 1.6) < 0.001, "full plume at the centre")
	var half := MoonBuggy.crater_plume((1.0 + MoonWalk.DUST_MIN) * 0.5)
	check(float(half["n"]) > 1.0 and float(half["n"]) < 2.5, "in between at half depth")

func test_tycho_trial_course_reachable_and_scaled() -> void:
	var m := MoonModel.new("tycho")
	check(m.trial.gates.size() == 7 and m.trial.gates != MoonTrial.GATES, "tycho has its own gates from data")
	check(m.trial.speed_scale < 1.0 and m.trial.purse_scale > 1.0)
	for d in [1, 2, 7, 40]:
		m.set_day(d)
		for g in m.trial.gates:
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					check(not m.solid(g + Vector2i(dx, dy)), "tycho gate %s blocked day %d" % [g, d])
		check(not m.rocks.has(m.rover_pad) and not m.solid(m.rover_pad), "pad")
	var seen := {m.rover_pad: true}
	var q: Array = [m.rover_pad]
	while not q.is_empty():
		var c: Vector2i = q.pop_front()
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + dir
			if not seen.has(n) and not m.solid(n) and not m.rift(n):
				seen[n] = true
				q.append(n)
	for g in m.trial.gates:
		check(seen.has(g), "tycho gate %s unreachable" % g)
	# the gold lap is possible inside the time limit at the rover's top speed, bronze takes real driving
	check(m.trial.medal_t("gold") < MoonTrial.LIMIT - 10.0, "gold time %s" % m.trial.medal_t("gold"))
	check(m.trial.medal_t("bronze") < MoonTrial.LIMIT, "bronze fits the limit")
	check(m.trial.length() > MoonTrial.lap_length() * 0.8, "a real lap")

func test_tycho_trial_flow_purse_and_save_per_site() -> void:
	var m := MoonModel.new()
	m.switch_site("tycho")
	var tr := m.trial
	check_eq(tr.update(tr.gpx(0), 0.1), "start")
	for i in range(1, tr.gates.size()):
		check_eq(tr.update(tr.gpx(i), 1.0), "gate")
	tr.time = tr.medal_t("gold") - 1.0
	check_eq(tr.update(tr.gpx(0), 0.0), "finish")
	var res := tr.settle(5)
	check_eq(res["medal"], "gold")
	check_eq(res["purse"], int(round(float(MoonTrial.PURSE["gold"]) * 1.5)))
	check(tr.best > 0.0)
	var best_t := tr.best
	# Marius keeps its own best lap and purse day
	m.switch_site("marius")
	check_eq(m.trial.best, 0.0)
	check_eq(m.trial.paid_day, -1)
	m.switch_site("tycho")
	check_eq(m.trial.best, best_t)
	var d := m.to_dict()
	var m2 := MoonModel.new()
	m2.from_dict(d)
	check_eq(m2.site_id, "tycho")
	check_eq(m2.trial.best, best_t)
	check_eq(m2.trial.paid_day, 5)
	m2.switch_site("marius")
	check_eq(m2.trial.best, 0.0)
	check_eq(m2.trial.gates.size(), MoonTrial.GATES.size())

func test_launch_wheel_spin() -> void:
	var top := PlayerMath.SPEED * MoonBuggy.TOP_MULT
	check_eq(MoonBuggy.spin_rate(0.0, top, 0.0, MoonBuggy.GRIP_BUGGY), 0.0)   # no throttle, no spin
	check_eq(MoonBuggy.spin_rate(top, top, 1.0, MoonBuggy.GRIP_BUGGY), 0.0)   # at speed the tyres bite
	var from_rest := MoonBuggy.spin_rate(0.0, top, 1.0, MoonBuggy.GRIP_BUGGY)
	check(from_rest > 20.0, "standing start spins: %s" % from_rest)
	check(MoonBuggy.spin_rate(top * 0.2, top, 1.0, MoonBuggy.GRIP_BUGGY) < from_rest, "fades as it gains speed")
	check(MoonBuggy.spin_rate(0.0, top, 1.0, MoonBuggy.GRIP_BUGGY * 1.45) < from_rest, "wide tyres spin less")
	check(MoonBuggy.spin_rate(0.0, top, 1.0, MoonBuggy.GRIP_BUGGY, 0.78) > from_rest, "loose crater dust spins more")

func test_wall_impact_severity() -> void:
	var top := 200.0
	check_eq(MoonBuggy.wall_impact(180.0, 170.0, top), 0.0, "a scrape is nothing")
	check_eq(MoonBuggy.wall_impact(40.0, 0.0, top), 0.0, "a nudge at crawl speed is nothing")
	var mid := MoonBuggy.wall_impact(150.0, 80.0, top)
	var hard := MoonBuggy.wall_impact(200.0, 0.0, top)
	check(mid > 0.0 and hard > mid and hard <= 1.0, "harder hit, bigger severity")
	check_eq(MoonBuggy.wall_impact(100.0, 0.0, 0.0), 0.0)

func test_impact_effects_scale() -> void:
	var none := MoonBuggy.impact_effects(0.0)
	check_eq(none["grains"], 0)
	check_eq(none["keep"], 1.0)
	var lo := MoonBuggy.impact_effects(0.3)
	var hi := MoonBuggy.impact_effects(1.0)
	check(hi["shake"] > lo["shake"] and hi["grains"] > lo["grains"] and hi["strength"] > lo["strength"])
	check(hi["keep"] < lo["keep"] and hi["keep"] > 0.0, "a hard hit keeps less speed but never stops dead")

func test_slick_ice_cuts_rover_grip_and_slides_further() -> void:
	check_eq(MoonBuggy.slick_grip(0.11, 1.0), 0.11)
	check(MoonBuggy.slick_grip(0.11, 0.82) < 0.11)
	check_eq(MoonBuggy.slick_grip(0.11, 0.1), MoonBuggy.slick_grip(0.11, 0.5), "clamped")
	var firm := MoonBuggy.new()
	var ice := MoonBuggy.new()
	ice.slick = 0.7
	var v := Vector2(120, 0)
	for i in 30:
		v = firm.step(v, Vector2.ZERO, 1.0 / 60.0, 100.0)
	var w := Vector2(120, 0)
	for i in 30:
		w = ice.step(w, Vector2.ZERO, 1.0 / 60.0, 100.0)
	check(w.length() > v.length(), "ice keeps more speed when coasting")

func test_ice_skid_needs_ice_speed_and_a_turn() -> void:
	var v := Vector2(150, 0)
	check_eq(MoonBuggy.ice_skid(v, Vector2(0, 1), 1.0, 160.0), 0.0, "firm ground never skids")
	check_eq(MoonBuggy.ice_skid(v, Vector2(1, 0), 0.82, 160.0), 0.0, "straight on is clean")
	check_eq(MoonBuggy.ice_skid(Vector2(30, 0), Vector2(0, 1), 0.82, 160.0), 0.0, "too slow")
	check_eq(MoonBuggy.ice_skid(v, Vector2.ZERO, 0.82, 160.0), 0.0, "no steering")
	var quarter := MoonBuggy.ice_skid(v, Vector2(0, 1), 0.82, 160.0)
	var rev := MoonBuggy.ice_skid(v, Vector2(-1, 0), 0.82, 160.0)
	check(quarter > 0.2 and rev >= quarter and rev <= 1.0, "harder turns slide more")
	check(MoonBuggy.ice_skid(v, Vector2(0, 1), 0.7, 160.0) > quarter, "slicker ice slides more")

func test_skid_gain_is_silent_then_grows() -> void:
	check_eq(MoonBuggy.skid_gain(0.1), 0.0)
	check(MoonBuggy.skid_gain(0.2) > 0.3 and MoonBuggy.skid_gain(1.0) <= 0.8, "grows, capped")
	check(MoonBuggy.skid_gain(0.9) > MoonBuggy.skid_gain(0.3))

func test_skid_pitch_rises_with_speed_and_falls_with_slide() -> void:
	check(MoonBuggy.skid_pitch(0.3, 100.0, 100.0) > MoonBuggy.skid_pitch(0.3, 40.0, 100.0), "faster = higher")
	check(MoonBuggy.skid_pitch(1.0, 80.0, 100.0) < MoonBuggy.skid_pitch(0.2, 80.0, 100.0), "harder slide = lower")
	check(MoonBuggy.skid_pitch(1.0, 0.0, 100.0) >= 0.6 and MoonBuggy.skid_pitch(0.0, 999.0, 100.0) <= 1.3, "clamped")
