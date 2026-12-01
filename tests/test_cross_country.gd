extends BaseTest
## Meadow cross-country: the hop arc, the fences, the course on real terrain and a scripted race.

func test_hop_is_a_parabola_with_a_cooldown() -> void:
	check(HopMath.height(-1.0) == 0.0 and HopMath.height(HopMath.DUR) == 0.0, "on the ground")
	check(absf(HopMath.height(HopMath.DUR * 0.5) - HopMath.PEAK) < 0.001, "peak at half time")
	check(absf(HopMath.height(0.1) - HopMath.height(HopMath.DUR - 0.1)) < 0.001, "symmetric")
	check(HopMath.ready(-1.0) and not HopMath.ready(0.2) and not HopMath.ready(HopMath.DUR + 0.05), "no double hop")
	var t := 0.0
	for i in 60:
		t = HopMath.step(t, 1.0 / 60.0)
	check(t == -1.0, "rested again after a second")
	check(not HopMath.clears(0.02) and HopMath.clears(HopMath.DUR * 0.5), "only high hooves clear a rail")
	check(HopMath.clean(HopMath.DUR * 0.5) and not HopMath.clean(HopMath.DUR * 0.15), "clean means near the top")

func test_momentum_holds_the_heading_in_the_air() -> void:
	var v := HopMath.air_input(Vector2.RIGHT, Vector2.LEFT)
	check(v.x > 0.0, "the stick cannot reverse a jump")
	check(HopMath.air_input(Vector2.RIGHT, Vector2.DOWN).angle() < 0.5, "only a little steering")
	check(HopMath.air_input(Vector2.ZERO, Vector2.UP) == Vector2.UP, "no lock, no change")

func test_fences_are_crossed_and_teleports_are_not() -> void:
	for k in CrossCountry.FENCE_AT.size():
		var p := CrossCountry.point(CrossCountry.FENCE_AT[k])
		var t := CrossCountry.tangent(CrossCountry.FENCE_AT[k])
		check(CrossCountry.crossed_fence(p - t * 4.0, p + t * 4.0) == k, "fence %d on the line" % k)
		var round_end := p + t.orthogonal() * (CrossCountry.FENCE_HALF + 12.0)
		check(CrossCountry.crossed_fence(round_end - t * 4.0, round_end + t * 4.0) == -1, "fence %d can be ridden round" % k)
	check(CrossCountry.crossed_fence(Vector2.ZERO, CrossCountry.centre() * 2.0) == -1, "teleport")
	for g in CrossCountry.GATES:
		for k in CrossCountry.FENCE_AT.size():
			var e := CrossCountry.fence(k)
			check(Geometry2D.get_closest_point_to_segment(CrossCountry.gate_pos(g), e[0], e[1]).distance_to(CrossCountry.gate_pos(g)) > 90.0, "gates stand clear of fences")

func test_gates_in_order_and_standing() -> void:
	check(CrossCountry.passes_gate(CrossCountry.gate_pos(0), 0), "first gate")
	check(not CrossCountry.passes_gate(CrossCountry.gate_pos(3), 0), "no skipping")
	check(not CrossCountry.passes_gate(CrossCountry.gate_pos(0), CrossCountry.total_gates()), "finished")
	var ll := CrossCountry.lap_length()
	check(CrossCountry.my_dist(CrossCountry.gate_pos(1), 2, ll) < CrossCountry.my_dist(CrossCountry.gate_pos(2), 3, ll), "distance grows")
	check(not CrossCountry.abandoned(CrossCountry.gate_pos(2)) and CrossCountry.abandoned(Vector2.ZERO), "riding off gives up")
	check(CrossCountry.purse_open(-1, 3) and not CrossCountry.purse_open(3, 3), "one purse a day")

func test_course_is_dry_and_clear_on_the_real_map() -> void:
	var s := ChunkStream.new(1)
	var wet := 0
	var blocked := 0
	for i in 200:
		for lane in [-70.0, 0.0, 70.0]:
			var p := CrossCountry.point(i / 200.0, lane)
			var c := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
			if lane == 0.0 and s.sdf_at(c) < 1.0:
				wet += 1
			var g := s.gen_for(ChunkGrid.chunk_of_cell(c))
			var l := ChunkGrid.local_cell(c)
			if l in g.trees or l in g.rocks or l in g.bushes:
				blocked += 1
	check(wet == 0, "water on the line: %d" % wet)
	check(blocked == 0, "props on the course: %d" % blocked)

## Rides the course with the autopilot at the game's own acceleration; returns [place, seconds, rails hit].
func _ride(jump: bool, pace_share: float, seed_v: int) -> Array:
	var top := PlayerMath.SPEED * 2.0
	var dt := 1.0 / 60.0
	var ll := CrossCountry.lap_length()
	var riders := [CrossCountry.rider(0), CrossCountry.rider(1), CrossCountry.rider(2)]
	var pos := CrossCountry.start_pos()
	var vel := Vector2.ZERO
	var hop := -1.0
	var lock := Vector2.ZERO
	var stam := 1.0
	var winded := false
	var stumble := 0.0
	var next := 0
	var t := 0.0
	var hits := 0
	while t < 120.0:
		t += dt
		var aim := CrossCountry.autopilot_aim(pos, next)
		if jump and HopMath.ready(hop) and CrossCountry.autopilot_hops(pos, vel):
			hop = 0.0
			lock = aim
		hop = HopMath.step(hop, dt)
		if HopMath.airborne(hop):
			aim = HopMath.air_input(lock, aim)
		stam = MountMath.step(stam, vel.length(), dt)
		winded = MountMath.winded(stam, winded)
		var spd := top * pace_share * MountMath.speed_scale(winded, 2.0) / 2.0
		if stumble > 0.0:
			stumble -= dt
			spd *= CrossCountry.STUMBLE_MULT
		vel = PlayerMath.accelerate(vel, aim, dt, spd, PlayerMath.ride_grip(2.0))
		var old := pos
		pos += vel * dt
		if CrossCountry.crossed_fence(old, pos) >= 0:
			if not HopMath.clears(hop):
				hits += 1
				stumble = CrossCountry.STUMBLE_TIME
				stam = maxf(stam - CrossCountry.STUMBLE_STAMINA, 0.0)
			elif HopMath.clean(hop):
				stam = minf(stam + CrossCountry.CLEAN_STAMINA, 1.0)
		if CrossCountry.passes_gate(pos, next):
			next += 1
		for r in riders:
			CrossCountry.step_rider(r, top, t, dt, seed_v, ll)
		if next >= CrossCountry.total_gates():
			return [CrossCountry.place(riders), t, hits]
	return [9, t, hits]

func test_scripted_race_rewards_jumping_and_spurring() -> void:
	var clean_places := 0
	var crash_places := 0
	var spur_wins := 0
	for seed_v in [1, 2, 3, 4, 5, 6]:
		var clean := _ride(true, 1.0, seed_v)
		var crash := _ride(false, 1.0, seed_v)
		var spur := _ride(true, PlayerMath.SPRINT_MULT, seed_v)
		print("XC seed %d: jump place %d %.1fs hits %d | no jump place %d %.1fs hits %d | spur place %d %.1fs" % [seed_v, clean[0] + 1, clean[1], clean[2], crash[0] + 1, crash[1], crash[2], spur[0] + 1, spur[1]])
		check(clean[0] < 9 and crash[0] < 9, "both finish")
		check(clean[2] == 0, "the autopilot clears every rail")
		check(crash[2] >= 6, "without jumping you hit them")
		check(crash[1] > clean[1] + 2.0, "rails cost real time")
		clean_places += clean[0]
		crash_places += crash[0]
		if spur[0] == 0:
			spur_wins += 1
	check(crash_places > clean_places, "jumping places better")
	check(spur_wins >= 4, "jumping while spurring usually wins: %d/6" % spur_wins)

func test_rig_gallop_frames_and_seat() -> void:
	check(MountRig.gallop_col(0.0, false, false) == 0, "standing")
	check(MountRig.gallop_col(2.2, true, false) == 2 and MountRig.gallop_col(2.2, true, true) == 1, "gathers on the ground, stretches in the air")
	check(MountRig.stride_rate(0.0) == 0.0 and MountRig.stride_rate(250.0) > MountRig.stride_rate(100.0), "faster legs at speed")
	check(MountRig.seat_offset(PlayerMath.Facing.LEFT) == -MountRig.seat_offset(PlayerMath.Facing.RIGHT), "mirrored seat")
	for path in ["horse_ride_back", "horse_ride_front", "horse_ride_armour_front", "horse_ride_coat_back", "horse_ride_saddle_back"]:
		var tex: Texture2D = load("res://assets/sprites/%s.png" % path)
		check(tex != null and tex.get_width() == 144 and tex.get_height() == 192, "sheet %s" % path)

func test_rig_species_sheets_and_standing_art() -> void:
	check(MountRig.has_art("horse") and MountRig.has_art("cow") and not MountRig.has_art("goat"), "who has a seated rider")
	check(MountRig.rider_y("cow") != 0.0 and MountRig.rider_y("goat") == MountRig.rider_y("horse"), "unknown species fall back")
	for kind in MountRig.SPECIES:
		for part in ["back", "front", "saddle_back", "saddle_front", "coat_back", "coat_front", "armour_back", "armour_front"]:
			var tex: Texture2D = load("res://assets/sprites/%s_ride_%s.png" % [kind, part])
			check(tex != null and tex.get_width() == 144 and tex.get_height() == 192, "ride sheet %s %s" % [kind, part])
		for path in [kind, "gear_%s_saddle" % kind, "gear_%s_coat" % kind, "gear_%s_armour" % kind]:
			var t: Texture2D = load("res://assets/sprites/%s.png" % path)
			check(t != null and t.get_width() == 96 and t.get_height() == 48, "standing sheet %s: two 48 px frames" % path)
