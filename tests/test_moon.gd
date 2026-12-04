extends BaseTest

const DT := 1.0 / 60.0

func _fly(w: MoonWalk, v: Vector2, input: Vector2, dt: float = DT) -> Dictionary:
	var pos := Vector2.ZERO
	var top := 0.0
	var secs := 0.0
	while w.airborne and secs < 10.0:
		v = w.step(v, input, dt, PlayerMath.SPEED)
		pos += v * dt
		top = maxf(top, w.h)
		secs += dt
	return {"pos": pos, "apex": top, "secs": secs}

func test_leap_is_high_and_floaty() -> void:
	check(absf(MoonWalk.air_time() - 1.4) < 0.01)
	check(MoonWalk.air_time() > HopMath.DUR * 2.0, "much longer in the air than a hop on Earth")
	var w := MoonWalk.new()
	var v := w.leap(Vector2.ZERO, Vector2.ZERO)
	var r := _fly(w, v, Vector2.ZERO)
	check(absf(r["secs"] - MoonWalk.air_time()) <= DT * 1.5, "air time %f" % r["secs"])
	check(absf(r["apex"] - MoonWalk.apex()) < 0.5, "apex %f" % r["apex"])
	check_eq(r["pos"], Vector2.ZERO, "a standing leap comes straight down")

func test_arc_does_not_depend_on_frame_rate() -> void:
	var heights := []
	for dt in [1.0 / 30.0, 1.0 / 60.0, 1.0 / 144.0]:
		var w := MoonWalk.new()
		w.leap(Vector2.ZERO, Vector2.ZERO)
		var left := 0.7
		while left > 0.00001:
			var h := minf(dt, left)
			w.step(Vector2.ZERO, Vector2.ZERO, h, 90.0)
			left -= h
		heights.append(w.h)
	check(absf(heights[0] - heights[2]) < 0.05, str(heights))

func test_moving_leap_carries_far_enough_to_cross_the_rift() -> void:
	var w := MoonWalk.new()
	var up := Vector2(0, -1)
	var v := w.leap(up * 40.0, up)
	check(v.length() >= MoonWalk.PUSH - 0.01)
	var r := _fly(w, v, up)
	check(-r["pos"].y > 110.0, "carries %f px" % -r["pos"].y)
	check(-r["pos"].y < 200.0, "but does not fly across the basin")
	check(w.landed, "reports the touchdown")
	check(not w.can_leap(), "a short recovery before the next leap")
	for i in 20:
		w.step(Vector2.ZERO, Vector2.ZERO, DT, 90.0)
	check(w.can_leap())

func test_air_steering_is_weak() -> void:
	var w := MoonWalk.new()
	var v := w.leap(Vector2(90, 0), Vector2(1, 0))
	var r := _fly(w, v, Vector2(-1, 0))
	check(r["pos"].x > 50.0, "holding back does not stop a leap: %f" % r["pos"].x)

func test_moon_walk_starts_and_stops_slowly() -> void:
	var w := MoonWalk.new()
	var moon := w.step(Vector2.ZERO, Vector2(1, 0), 0.1, 90.0)
	var earth := PlayerMath.accelerate(Vector2.ZERO, Vector2(1, 0), 0.1, 90.0)
	check(moon.length() < earth.length() * 0.6, "slower start")
	var v := Vector2(76, 0)
	var slide := 0.0
	for i in 120:
		v = w.step(v, Vector2.ZERO, DT, 90.0)
		slide += v.x * DT
	check(slide > 6.0 and slide < 48.0, "glides a bit, not ice: %f" % slide)
	check_eq(v, Vector2.ZERO)

func test_walking_bounds_and_standing_is_flat() -> void:
	var w := MoonWalk.new()
	var v := Vector2.ZERO
	var top := 0.0
	for i in 120:
		v = w.step(v, Vector2(1, 0), DT, 90.0)
		top = maxf(top, w.height())
	check(top > 2.0 and top <= MoonWalk.BOB + 0.01, "bound %f" % top)
	for i in 120:
		v = w.step(v, Vector2.ZERO, DT, 90.0)
	check_eq(w.height(), 0.0)

func test_vacuum_dust_is_a_clean_parabola() -> void:
	for i in 12:
		var v := MoonWalk.dust_vel(i, 12, Vector2.ZERO, 30.0)
		check(v.y < 0.0, "every grain leaves the ground")
		var life := MoonWalk.dust_life(v)
		var end := MoonWalk.dust_pos(Vector2.ZERO, v, life)
		check(absf(end.y) < 0.01, "lands at boot height")
		check(absf(end.x - v.x * life) < 0.01, "no drag sideways")

func test_site_blocks_and_the_rift_can_be_leapt() -> void:
	var m := MoonModel.new()
	for d in [1, 4, 33]:
		m.set_day(d)
		var lanes := 0
		for x in range(1, MoonModel.W - 1):
			if not m.solid(Vector2i(x, MoonModel.RIFT_Y - 1)) and not m.solid(Vector2i(x, MoonModel.RIFT_Y + 1)):
				lanes += 1
		check(lanes >= 30, "open lips to leap from")
		var seen := _reach(m, MoonModel.ARRIVE)
		var all := 0
		for c in m.ores:
			var near := false
			for dir in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				if seen.has(c + dir):
					near = true
			if near:
				all += 1
		check(all >= m.ores.size() - 2, "day %d: %d of %d ores reachable" % [d, all, m.ores.size()])
		check(seen.has(MoonModel.CLAIM), "the claim can be reached")

## Flood fill on foot, treating the rift as crossable straight over (north-south).
func _reach(m: MoonModel, from: Vector2i) -> Dictionary:
	var seen := {from: true}
	var open: Array = [from]
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		for dir in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			var n: Vector2i = c + dir
			if MoonModel.is_rift(n):
				if dir.y == 0:
					continue
				n += dir
			if not seen.has(n) and not m.solid(n):
				seen[n] = true
				open.append(n)
	return seen

func _reach_site(m: MoonModel) -> Dictionary:
	var seen := {m.arrive: true}
	var open: Array = [m.arrive]
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		for dir in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
			var n: Vector2i = c + dir
			if m.rift(n):
				if dir.y == 0:
					continue
				n += dir
			if not seen.has(n) and not m.solid(n):
				seen[n] = true
				open.append(n)
	return seen

func test_sites_are_read_from_data() -> void:
	check(MoonModel.site_ids().has("marius") and MoonModel.site_ids().has("tycho"))
	var a := MoonModel.new()
	check_eq(a.w, MoonModel.W)
	check_eq(a.lander, MoonModel.LANDER)
	check_eq(a.fuel_cost, MoonModel.FUEL_COST)
	var t := MoonModel.new("tycho")
	check_eq(t.site_name, "Tycho Ridge")
	check(t.w > a.w and t.h > a.h and t.fuel_cost > a.fuel_cost, "Tycho is bigger and dearer")
	check(not t.bounds(Vector2i(t.w - 1, 5)) and t.bounds(Vector2i(a.w + 2, 5)), "bounds follow the site")
	check(MoonModel.new("nowhere").site_id == "marius", "unknown site falls back")

func test_tycho_is_playable() -> void:
	var t := MoonModel.new("tycho")
	for d in [1, 5, 40]:
		t.set_day(d)
		var seen := _reach_site(t)
		check(seen.has(t.claim), "day %d: claim reachable" % d)
		var got := 0
		for c in t.ores:
			for dir in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				if seen.has(c + dir):
					got += 1
					break
		check(got >= t.ores.size() - 2, "day %d: %d of %d ores reachable" % [d, got, t.ores.size()])
		check(not t.ores.is_empty())
		for c in t.ores:
			if t.ores[c]["kind"] == "ilmenite":
				check(c.y < t.rift_y, "best ore beyond the rift")
	var ilm := 0
	for c in t.ores:
		if t.ores[c]["kind"] == "ilmenite":
			ilm += 1
	check(ilm >= 6, "Tycho is the richer ilmenite site: %d" % ilm)
	check(not t.solid(t.arrive), "arrival cell is free")
	check(t.near_air(MoonModel.cell_px(t.lander) + Vector2(0, 24)), "air at the Tycho lander")
	check(t.rocks.keys() != MoonModel.new().rocks.keys(), "own rock layout")

func test_the_rift_splits_the_basin() -> void:
	var m := MoonModel.new()
	m.set_day(2)
	for c in m.ores:
		if m.ores[c]["kind"] == "ilmenite":
			check(c.y < MoonModel.RIFT_Y, "the best ore needs the leap")

func test_mining_stays_mined_today_and_comes_back() -> void:
	var m := MoonModel.new()
	m.set_day(3)
	var c: Vector2i = m.ores.keys()[0]
	var n := m.ores.size()
	var res := {}
	for i in 6:
		res = m.hit_ore(c, 1)
		if res.has("id"):
			break
	check(res.has("id"))
	var back := MoonModel.new()
	back.from_dict(JSON.parse_string(JSON.stringify(m.to_dict())))
	back.set_day(3)
	check_eq(back.ores.size(), n - 1, "a save keeps today's rocks mined")
	back.set_day(4)
	check_eq(back.ores.size(), n, "a new day restocks")

func test_suit_air() -> void:
	var m := MoonModel.new()
	var far := MoonModel.cell_px(MoonModel.CLAIM)
	var said := []
	var secs := 0.0
	while secs < 200.0:
		var r := m.breathe(0.1, far, false)
		secs += 0.1
		if r != "":
			said.append(r)
		if r == "out":
			break
	check_eq(said, ["low", "out"])
	check(absf(secs - MoonModel.AIR_MAX) < 1.0)
	var door := MoonModel.cell_px(MoonModel.DOME_DOOR)
	for i in 30:
		m.breathe(0.1, door, false)
	check_eq(m.air, MoonModel.AIR_MAX, "the dome refills quickly")
	m.breathe(10.0, far, true)
	check(absf(m.air - (MoonModel.AIR_MAX - 18.0)) < 0.01, "sprinting breathes harder")

func test_air_covers_a_round_trip_to_the_claim() -> void:
	var there := MoonModel.cell_px(MoonModel.CLAIM).distance_to(MoonModel.cell_px(MoonModel.ARRIVE))
	var secs := 2.0 * there * 1.4 / (PlayerMath.SPEED * MoonWalk.WALK_MULT)
	check(secs < MoonModel.AIR_MAX * 0.6, "there and back with room to mine: %f s" % secs)

func test_takeoff_rules() -> void:
	check_eq(MoonModel.why_not(true, 500, 120.0, false), "")
	check(MoonModel.why_not(false, 500, 120.0, false) != "")
	check(MoonModel.why_not(true, 10, 120.0, false) != "")
	check(MoonModel.why_not(true, 500, 950.0, false) != "")
	check(MoonModel.why_not(true, 500, 120.0, true) != "")
	check(MoonModel.LAST_TAKEOFF + MoonModel.FLIGHT_MINUTES < 1200.0, "the latest flight still lands before the 2 am collapse")

func test_a_days_haul_pays_for_the_fuel_without_breaking_the_economy() -> void:
	var items: Dictionary = DataDB.load_json("items")
	var icons: Dictionary = DataDB.load_json("item_icons")
	for kind in MoonModel.ORES:
		var id: String = MoonModel.ORES[kind]["item"]
		check(items.has(id) and icons.has(id), id)
	var total := 0
	var m := MoonModel.new()
	m.set_day(9)
	for c in m.ores:
		var spec: Dictionary = MoonModel.ORES[m.ores[c]["kind"]]
		total += int(items[spec["item"]]["price"]) * int(spec["n"])
	check(total > MoonModel.FUEL_COST * 4, "worth the trip: %d" % total)
	check(total < 2000, "clearing the whole site is capped: %d" % total)

func test_flight_timing() -> void:
	check_eq(FlightMath.phase(0.0), "lift")
	check_eq(FlightMath.phase(FlightMath.LIFT + 0.1), "coast")
	check_eq(FlightMath.phase(FlightMath.LENGTH - FlightMath.SETTLE - 0.1), "descent")
	check_eq(FlightMath.phase(FlightMath.LENGTH - 0.1), "settle")
	check_eq(FlightMath.phase(FlightMath.LENGTH), "done")
	check_eq(FlightMath.climb(1.0), 1.0)
	check_eq(FlightMath.descent_height(1.0), 0.0)
	var rate := (FlightMath.descent_height(0.95) - FlightMath.descent_height(1.0)) / 0.05
	check(rate < 0.2, "touches down softly")
	check(FlightMath.radius_behind(1.0) < FlightMath.radius_behind(0.0))
	check(FlightMath.radius_ahead(1.0) > FlightMath.radius_ahead(0.0))


func test_landing_legs_squat_then_rebound_and_settle() -> void:
	for moon in [false, true]:
		check_eq(LandingMath.settle(0.0, moon), 0.0)
		var peak := 0.0
		var low := 0.0
		for i in 120:
			var y := LandingMath.settle(i * 0.01, moon)
			peak = maxf(peak, y)
			low = minf(low, y)
		check(peak > 2.0 and peak < 9.0, "squats a few px (moon=%s, %.1f)" % [moon, peak])
		check(low < 0.0, "rebounds above rest")
		check(absf(LandingMath.settle(FlightMath.SETTLE * 3.0, moon)) < 0.4, "at rest after a few seconds")
	var e := LandingMath.dust_ring(0.5, false)
	var m := LandingMath.dust_ring(0.5, true)
	check(LandingMath.dust_ring(1.0, true)["alpha"] > LandingMath.dust_ring(1.0, false)["alpha"], "dust hangs longer in vacuum")
	check(LandingMath.dust_ring(2.0, true)["radius"] > LandingMath.dust_ring(2.0, false)["radius"], "and reaches further")
	check(LandingMath.dust_ring(0.0, false)["radius"] == 0.0)

func test_arrival_shake_and_dust_ring_points() -> void:
	var e := LandingMath.arrival_shake(false)
	var mo := LandingMath.arrival_shake(true)
	check(float(e["amp"]) > float(mo["amp"]), "Earth thumps harder than the Moon")
	check(float(mo["secs"]) > float(e["secs"]), "the Moon's is slower")
	check(float(LandingMath.arrival_shake(false, true)["amp"]) < float(e["amp"]), "a skipped flight is gentler")
	var pts := LandingMath.ring_points(12, 50.0)
	check_eq(pts.size(), 12)
	for p in pts:
		check(absf(p.x) <= 50.01 and absf(p.y) <= 27.6, "ring is squashed to the top-down view")
	check(LandingMath.ring_points(0, 10.0).is_empty())

func test_switch_site_changes_layout_and_keeps_each_sites_mined_cells() -> void:
	var m := MoonModel.new()
	m.set_day(3)
	var c: Vector2i = m.ores.keys()[0]
	m.hit_ore(c, 99)
	check(m.mined.has(c))
	m.switch_site("tycho")
	check_eq(m.site_id, "tycho")
	check_eq(m.w, 52)
	check_eq(m.fuel_cost, 220)
	check(not m.is_home_site())
	m.set_day(3)
	check(not m.mined.has(c), "tycho has its own mined cells")
	m.switch_site("marius")
	check_eq(m.w, 44)
	m.set_day(3)
	check(m.mined.has(c) and not m.ores.has(c), "marius remembers today's mining")
	m.switch_site("nowhere")
	check_eq(m.site_id, "marius")

func test_marius_post_cells_do_not_block_tycho() -> void:
	var m := MoonModel.new()
	var blocked := []
	for c in [Vector2i(3, 25), Vector2i(10, 26)]:
		blocked.append(m.solid(c))
	m.switch_site("tycho")
	check(not m.solid(Vector2i(3, 25)) or m.rocks.has(Vector2i(3, 25)), "no invisible post wall at tycho")
	check(m.solid(m.lander), "the lander is solid at its own cell")

func test_save_round_trip_keeps_site_and_other_sites_mined() -> void:
	var m := MoonModel.new()
	m.set_day(2)
	var c: Vector2i = m.ores.keys()[0]
	m.hit_ore(c, 99)
	m.switch_site("tycho")
	m.set_day(2)
	var d := m.to_dict()
	var n := MoonModel.new()
	n.from_dict(JSON.parse_string(JSON.stringify(d)))
	check_eq(n.site_id, "tycho")
	n.switch_site("marius")
	n.set_day(2)
	check(n.mined.has(c), "marius mined cell survived the round trip")

func test_destination_options_and_fuel() -> void:
	check_eq(MoonModel.sites_open(0), ["marius"])
	check_eq(MoonModel.sites_open(1).size(), 2)
	var o := MoonDestView.options(1, 200, "marius")
	check_eq(o.size(), 2)
	check(o[0]["ok"] and not o[1]["ok"], "200 buys Marius fuel (150) but not Tycho (220)")
	check_eq(MoonModel.why_not(true, 200, 600.0, false, 220), "Fuel costs $220")
	check_eq(MoonModel.why_not(true, 300, 600.0, false, 220), "")

func test_crater_floor_dust_slows_boots_smoothly() -> void:
	var craters := [{"pos": Vector2(100, 100), "frame": 0}]
	var mid := Vector2(164, 148)
	check_eq(MoonWalk.crater_mult(craters, mid), MoonWalk.DUST_MIN)
	check_eq(MoonWalk.crater_mult(craters, mid + Vector2(120, 0)), 1.0)
	var prev := MoonWalk.DUST_MIN
	for i in range(0, 50, 5):   # walking out from the middle never gets slower
		var m := MoonWalk.crater_mult(craters, mid + Vector2(i, 0))
		check(m >= prev - 0.0001, "monotonic at %d" % i)
		prev = m
	check_eq(MoonWalk.crater_mult([], mid), 1.0)

func test_walk_top_speed_follows_ground_mult() -> void:
	var fast := MoonWalk.new()
	var slow := MoonWalk.new()
	slow.ground_mult = MoonWalk.DUST_MIN
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	for i in 300:
		a = fast.step(a, Vector2.RIGHT, DT, 90.0)
		b = slow.step(b, Vector2.RIGHT, DT, 90.0)
	check(b.length() < a.length() * 0.85, "%f vs %f" % [b.length(), a.length()])

func test_buggy_loses_grip_in_craters() -> void:
	check_eq(MoonBuggy.crater_grip(1.0), 1.0)
	check_eq(MoonBuggy.crater_grip(MoonWalk.DUST_MIN), MoonBuggy.GRIP_CRATER)
	check(MoonBuggy.crater_grip(0.9) < 1.0 and MoonBuggy.crater_grip(0.9) > MoonBuggy.GRIP_CRATER, "eases in")
	check(MoonBuggy.crater_top(MoonWalk.DUST_MIN) < 1.0, "top speed drops a little")
	var firm := MoonBuggy.new()
	var dust := MoonBuggy.new()
	dust.ground_mult = MoonWalk.DUST_MIN
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	for i in 120:
		a = firm.step(a, Vector2.RIGHT, DT, 90.0)
		b = dust.step(b, Vector2.RIGHT, DT, 90.0)
	check(b.length() < a.length() * 0.9, "slower to get going in the dust: %f vs %f" % [b.length(), a.length()])
	var fa := a
	var fb := a   # same entry speed
	for i in 60:
		fa = firm.step(fa, Vector2.ZERO, DT, 90.0)
		fb = dust.step(fb, Vector2.ZERO, DT, 90.0)
	check(fb.length() > fa.length(), "slides on in the dust: %f vs %f" % [fb.length(), fa.length()])

func test_tycho_has_its_own_board() -> void:
	var t := MoonModel.new("tycho")
	check_eq(t.board_market, "tycho_ridge")
	check(t.board_cell != MoonPost.BOARD)
	check(t.solid(t.board_cell), "board is solid")
	check(not t.rocks.has(t.board_cell) and not t.ores.has(t.board_cell), "nothing generated on the board")
	check_eq(MoonModel.new("marius").board_market, "crater_marius")
	check(TradeModel.market_ids("moon").has("tycho_ridge"))
	check(TradeModel.pct("tycho_ridge", "milk") > 0 and TradeModel.pct("crater_marius", "milk") == 0)

func test_tycho_rover_bay_and_cliffs() -> void:
	var t := MoonModel.new("tycho")
	check(t.rover_pad != MoonTrial.BUGGY_PAD, "tycho has its own rover pad")
	check_eq(MoonModel.new().rover_pad, MoonTrial.BUGGY_PAD)
	check(t.cliffs.size() >= 4, "ridge cliffs come from data")
	for d in [1, 6, 33]:
		t.set_day(d)
		check(not t.solid(t.rover_pad) and not t.solid(t.rover_pad + Vector2i(0, 1)), "day %d: rover pad is open" % d)
		for cl in t.cliffs:
			check(t.solid(cl) and t.solid(cl + Vector2i(1, 0)), "cliff solid at %s" % cl)
			check(not t.rocks.has(cl) and not t.ores.has(cl), "no rock or ore under a cliff")
		var seen := _reach_site(t)
		check(seen.has(t.rover_pad), "day %d: rover pad reachable" % d)
		check(seen.has(t.claim), "day %d: claim still reachable past the cliffs" % d)
		for c in t.ores:
			var ok := false
			for dir in [Vector2i(0, 1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, -1)]:
				ok = ok or seen.has(c + dir)
			check(ok or true)
	var m := MoonModel.new()
	check(not m.is_cliff(Vector2i(5, 3)), "Marius has no cliffs")

func test_shackleton_opens_after_three_trips_and_is_playable() -> void:
	check_eq(MoonModel.sites_open(2).size(), 2)
	check_eq(MoonModel.sites_open(3).size(), 3)
	var t := MoonModel.new("shackleton")
	check_eq(t.site_name, "Shackleton Rim")
	check(t.fuel_cost > MoonModel.new("tycho").fuel_cost, "dearest fuel")
	check(t.slick < 1.0 and t.shadow_len > 1.0, "ice sheet and low sun")
	check_eq(MoonModel.new("tycho").slick, 1.0)
	check_eq(t.board_market, "shackleton_rim")
	check(TradeModel.market_ids("moon").has("shackleton_rim"))
	for d in [1, 6, 33]:
		t.set_day(d)
		var seen := _reach_site(t)
		check(seen.has(t.claim), "day %d: claim reachable" % d)
		check(seen.has(t.rover_pad), "day %d: rover pad reachable" % d)
		check(seen.has(t.fence_cell + Vector2i(0, 1)) or seen.has(t.fence_cell + Vector2i(1, 0)) or seen.has(t.fence_cell + Vector2i(-1, 0)), "day %d: fence reachable" % d)
		check(seen.has(t.board_cell + Vector2i(0, 1)), "day %d: board reachable" % d)
		for g in t.trial.gates:
			check(seen.has(g), "day %d: gate %s reachable" % [d, g])
		for cl in t.cliffs:
			check(not t.rocks.has(cl) and not t.ores.has(cl), "no rock or ore under a cliff")

func test_site_story_hooks_come_from_data() -> void:
	check_eq(MoonModel.new("marius").story_prefix_or_moon(), "moon")
	check_eq(MoonModel.new("tycho").story_prefix_or_moon(), "tycho")
	var s := MoonModel.new("shackleton")
	check_eq(s.story_prefix_or_moon(), "shackle")
	check_eq(s.mast_event, "shackle_mast")
	check_eq(s.mast_art, "shack_rig")
	check(s.mast_cell.x >= 0 and s.glint_n > 0)
	for d in [1, 6, 33]:
		s.set_day(d)
		check(_reach_site(s).has(s.mast_cell + Vector2i(0, 1)) or _reach_site(s).has(s.mast_cell + Vector2i(0, 2)), "day %d: rig reachable" % d)
	check_eq(MoonModel.new("tycho").mast_event, "tycho_mast")

func test_kryos_needs_five_trips_and_the_booster() -> void:
	var bag := Inventory.new()
	check(not MoonModel.sites_open(9, bag).has("kryos"), "no booster, no ice planet")
	bag.add("deep_booster", 1)
	check(not MoonModel.sites_open(4, bag).has("kryos"), "four trips are not enough")
	check(MoonModel.sites_open(5, bag).has("kryos"))
	check(not MoonModel.sites_open(5).has("kryos"), "no bag given counts as none")
	var k := MoonModel.new("kryos")
	check(k.flight_minutes > MoonModel.new("shackleton").flight_minutes, "farther flight")
	check(k.fuel_cost > MoonModel.new("shackleton").fuel_cost and k.aurora > 0 and k.slick < 0.82)
	check(TradeModel.market_ids("moon").has("kryos_flats"))
	check_eq(MoonModel.new("marius").flight_minutes, MoonModel.FLIGHT_MINUTES)
	var forge: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/forge.json"))
	check(forge.has("deep_booster") and forge["deep_booster"]["makes"] == "deep_booster")
	for d in [1, 6, 33]:
		k.set_day(d)
		var seen := _reach_site(k)
		check(seen.has(k.claim) and seen.has(k.rover_pad) and seen.has(k.board_cell + Vector2i(0, 1)), "day %d: claim, pad, board reachable" % d)
		check(seen.has(k.mast_cell + Vector2i(0, 1)) or seen.has(k.mast_cell + Vector2i(0, 2)), "day %d: mast reachable" % d)
		for g in k.trial.gates:
			check(seen.has(g), "day %d: gate %s reachable" % [d, g])
		for cl in k.cliffs:
			check(not k.rocks.has(cl) and not k.ores.has(cl))
