extends BaseTest
## Animals keep off the rocket pad (AnimalModel keep-out rules).

const DT := 1.0 / 30.0

func test_step_never_enters_and_never_freezes_head_on() -> void:
	var z := AnimalModel.pad_zone()
	for start in [Vector2(z.get_center().x, z.position.y - 1), Vector2(z.position.x - 1, z.get_center().y),
			Vector2(z.get_center().x + 20, z.end.y + 0.5)]:
		var pos: Vector2 = start
		var into: Vector2 = (z.get_center() - pos).normalized()
		for i in 60:
			var m := AnimalModel.keep_out_step(pos, into * 2.0, z)
			check(m.length() > 1.9, "froze at %s" % pos)
			pos += m
			check(not z.has_point(pos), "entered at %s" % pos)
	check_eq(AnimalModel.keep_out_step(Vector2.ZERO, Vector2(3, 4), Rect2()), Vector2(3, 4))

func test_exit_respects_blocked_sides() -> void:
	var z := AnimalModel.pad_zone()
	var pos := Vector2(z.get_center().x, z.end.y - 3)
	check(AnimalModel.exit_point(pos, z).y > z.end.y)
	var e := AnimalModel.exit_point(pos, z, func(p: Vector2) -> bool: return p.y < z.end.y - 4)
	check(not z.has_point(e) and e.y < z.end.y)

## Seeded herd, half starting on the pad, wandering for two minutes: all get off, none go back, none freeze.
func test_seeded_herd_stays_out_and_keeps_moving() -> void:
	var z := AnimalModel.pad_zone()
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var herd: Array = []
	for i in 40:
		var area := z if i % 2 == 0 else z.grow(80.0)
		var p := area.position + Vector2(rng.randf() * area.size.x, rng.randf() * area.size.y)
		herd.append({"pos": p, "target": p, "t": 0.0, "mark": p, "far": 0.0, "stay": i % 5 == 0, "home": p})
	var bad := 0
	var frozen := 0
	for frame in 3600:
		for a in herd:
			var pos: Vector2 = a["pos"]
			if AnimalModel.in_zone(pos, z):
				a["pos"] = pos.move_toward(AnimalModel.exit_point(pos, z), 30.0 * DT)
				a["t"] = 0.0
			else:
				if AnimalModel.in_zone(a["home"], z):
					a["home"] = AnimalModel.exit_point(a["home"], z)
				a["t"] -= DT
				if a["t"] <= 0.0:
					a["t"] = rng.randf_range(1.5, 4.0)
					var ang := rng.randf() * TAU
					var want: Vector2 = AnimalModel.pen_target(a["home"], pos, ang, rng.randf_range(10.0, 40.0)) if a["stay"] else pos + Vector2.from_angle(ang) * rng.randf_range(10.0, 50.0)
					a["target"] = AnimalModel.keep_out_target(pos, want, z)
					check(not z.has_point(a["target"]), "target on the pad")
				var d: Vector2 = a["target"] - pos
				if d.length() > 2.0:
					a["pos"] = pos + AnimalModel.keep_out_step(pos, d.normalized() * 12.0 * DT, z)
			if frame > 600 and z.has_point(a["pos"]):
				bad += 1
			a["far"] = maxf(a["far"], (a["pos"] as Vector2).distance_to(a["mark"]))
			if frame % 600 == 599:   # every 20 s it has been somewhere
				if a["far"] < 8.0:
					frozen += 1
				a["far"] = 0.0
				a["mark"] = a["pos"]
	check_eq(bad, 0, "on the pad")
	check_eq(frozen, 0, "frozen")

func test_follower_walks_round_and_waits_at_the_edge() -> void:
	var z := AnimalModel.pad_zone()
	var c := z.get_center()
	var sides := [Vector2(c.x + 5, z.position.y - 90), Vector2(c.x - 5, z.end.y + 90), Vector2(z.position.x - 90, c.y + 3), Vector2(z.end.x + 90, c.y - 3), c, Vector2(z.position.x + 10, c.y)]
	for from in sides.slice(0, 4):
		for owner in sides:
			var pos: Vector2 = from
			for i in 900:
				pos += AnimalModel.follow_round(pos, owner, 60.0, DT, 44.0, z)
				check(not z.has_point(pos), "follower on the pad %s -> %s" % [from, owner])
			var goal: Vector2 = AnimalModel.exit_point(owner, z) if z.has_point(owner) else owner
			check(pos.distance_to(goal) <= 45.0 or pos.distance_to(owner) <= 45.0, "follower stuck at %s, %s -> %s" % [pos, from, owner])
			check_eq(AnimalModel.follow_round(pos, owner, 60.0, DT, 45.0, z), Vector2.ZERO, "settles without jitter")
