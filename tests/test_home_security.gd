extends BaseTest
## Home protection (HomeSecurity), the dog's chain physics (LeashMath), drag building (BuildFeel) and build shadows.

func _bm() -> BuildModel:
	return BuildModel.new(DataDB.load_json("build"))

func _rich() -> Inventory:
	var bag := Inventory.new()
	for id in ["wood", "iron_bar", "raw_meat"]:
		bag.add(id, 60)
	return bag

func _census(kennels := 0, bolts := 0, boxes := 0, lamps := 0) -> Dictionary:
	return {"pieces": 20, "kennels": kennels, "bolts": bolts, "boxes": boxes, "lamps": lamps}

func test_bolt_goes_on_a_door_and_comes_off_first() -> void:
	var bm := _bm()
	var bag := _rich()
	check_eq(bm.place(Vector2i.ZERO, "door_bolt", 3.0, false, bag), "Fit it on a wood door")
	check_eq(bm.place(Vector2i.ZERO, "door", 3.0, false, bag), "")
	check_eq(bm.place(Vector2i.ZERO, "door_bolt", 3.0, false, bag), "")
	check_eq(bm.place(Vector2i.ZERO, "door_bolt", 3.0, false, bag), "Already fitted")
	check_eq(String(bm.placed[Vector2i.ZERO]), "door", "the door is still there")
	var copy := _bm()
	copy.from_dict(bm.to_dict())
	check(copy.bolts.has(Vector2i.ZERO), "bolt survives a save")
	check_eq(copy.to_dict(), bm.to_dict())
	check(bm.remove_piece(Vector2i.ZERO, bag))
	check(not bm.bolts.has(Vector2i.ZERO) and bm.placed.has(Vector2i.ZERO), "bolt off, door left")
	check(bm.remove_piece(Vector2i.ZERO, bag))
	check(not bm.placed.has(Vector2i.ZERO))

func test_thief_only_comes_to_a_built_up_home_now_and_then() -> void:
	var r := HomeSecurity.rules()
	check(not HomeSecurity.visits(r, 3, 0, 40, 0.0), "grace days")
	check(not HomeSecurity.visits(r, 20, 0, 3, 0.0), "nothing worth robbing")
	check(not HomeSecurity.visits(r, 20, 17, 40, 0.0), "gap between visits")
	check(HomeSecurity.visits(r, 24, 17, 40, 0.0))
	check(not HomeSecurity.visits(r, 24, 17, 40, 0.9))

func test_protection_adds_up() -> void:
	var r := HomeSecurity.rules()
	check_eq(HomeSecurity.stop_chance(r, _census()), 0.0)
	var one := HomeSecurity.stop_chance(r, _census(0, 1))
	var dog := HomeSecurity.stop_chance(r, _census(1))
	var all := HomeSecurity.stop_chance(r, _census(1, 2, 0, 3))
	check(one > 0.3 and dog > one and all > dog and all < 1.0)
	check_eq(HomeSecurity.stop_chance(r, _census(0, 9)), HomeSecurity.stop_chance(r, _census(0, 2)), "bolts stop counting after two")

func test_loss_is_capped_and_a_strongbox_guards_cash() -> void:
	var r := HomeSecurity.rules()
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var open := HomeSecurity.visit(r, _census(), 100000, {}, rng)
	check_eq(open["cash"], int(r["max_loss"]))
	var safe := HomeSecurity.visit(r, _census(0, 0, 1), 100000, {"egg": 9}, rng)
	check_eq(safe["cash"], 0)
	check_eq(safe["item"], "egg")
	check_eq(safe["n"], int(r["goods"]))
	var nothing := HomeSecurity.visit(r, _census(0, 0, 1), 500, {}, rng)
	check(HomeSecurity.report(nothing, _census(0, 0, 1), "")[2], "an empty-handed thief is good news")

func test_dog_catches_most_and_pays() -> void:
	var r := HomeSecurity.rules()
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var caught := 0
	for i in 200:
		var v := HomeSecurity.visit(r, _census(1), 1000, {}, rng)
		if v["by"] == "dog":
			caught += 1
			check(v["cash"] == 0 and v["reward"] >= int(r["reward"][0]) and v["reward"] <= int(r["reward"][1]))
	check(caught > 120 and caught < 180, "about three in four, got %d" % caught)

func test_prints_alternate_along_the_path() -> void:
	var p := HomeSecurity.prints(PackedVector2Array([Vector2.ZERO, Vector2(100, 0)]), 20.0)
	check_eq(p.size(), 5)
	check(p[0][0].y * p[1][0].y < 0.0, "left then right")

func test_dog_never_passes_the_end_of_its_chain() -> void:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var yanks := 0
	var far := 0.0
	for i in 180:
		var s := LeashMath.step(pos, vel, Vector2.ZERO, Vector2(500, 0), 1.0 / 60.0)
		pos = s["pos"]
		vel = s["vel"]
		yanks += 1 if s["yank"] else 0
		far = maxf(far, pos.length())
	check(far <= LeashMath.LENGTH + 0.01, "far %f" % far)
	check(yanks >= 1, "it hits the end hard")
	check(pos.x > LeashMath.LENGTH - 12.0, "and strains at it")

func test_leash_bounces_back_and_ignores_frame_rate() -> void:
	var s := LeashMath.step(Vector2(LeashMath.LENGTH - 0.1, 0), Vector2(90, 0), Vector2.ZERO, Vector2(500, 0), 1.0 / 120.0)
	check(s["yank"] and s["vel"].x < 0.0, "yanked back")
	var a := {"pos": Vector2.ZERO, "vel": Vector2.ZERO}
	var b := {"pos": Vector2.ZERO, "vel": Vector2.ZERO}
	for i in 60:
		a = LeashMath.step(a["pos"], a["vel"], Vector2.ZERO, Vector2(40, 20), 1.0 / 60.0)
	for i in 15:
		b = LeashMath.step(b["pos"], b["vel"], Vector2.ZERO, Vector2(40, 20), 1.0 / 15.0)
	check(a["pos"].distance_to(b["pos"]) < 0.5, "same place at 15 and 60 fps")

func test_chain_sags_only_when_slack() -> void:
	var taut := LeashMath.chain(Vector2.ZERO, Vector2(LeashMath.LENGTH, 0))
	var slack := LeashMath.chain(Vector2.ZERO, Vector2(20, 0))
	check(absf(taut[6].y) < 0.01 and slack[6].y > 5.0)

func test_drag_line_is_joined_side_to_side() -> void:
	var cells := BuildFeel.line(Vector2i.ZERO, Vector2i(3, 1))
	check_eq(cells.size(), 4)
	check_eq(cells[-1], Vector2i(3, 1))
	var prev := Vector2i.ZERO
	for c in cells:
		check_eq(absi(c.x - prev.x) + absi(c.y - prev.y), 1)
		prev = c
	check(BuildFeel.line(Vector2i.ONE, Vector2i.ONE).is_empty())

func test_new_piece_falls_faster_then_squashes_and_settles() -> void:
	var a: float = BuildFeel.drop(0.0)["lift"]
	var b: float = BuildFeel.drop(BuildFeel.FALL * 0.5)["lift"]
	var c: float = BuildFeel.drop(BuildFeel.FALL * 0.999)["lift"]
	check(a - b < b - c, "speeds up as it falls")
	var hit: Vector2 = BuildFeel.drop(BuildFeel.FALL + BuildFeel.SETTLE * 0.4)["scale"]
	check(hit.y < 0.95 and hit.x > 1.02, "squash")
	var end := BuildFeel.drop(1.0)
	check(end["done"] and end["scale"] == Vector2.ONE and end["lift"] == 0.0)

func test_wall_shadows_join_without_overlap_and_follow_the_sun() -> void:
	var placed := {Vector2i(0, 0): "wall", Vector2i(1, 0): "wall", Vector2i(2, 0): "wall"}
	var morning := 60.0
	var evening := 660.0
	check_eq(BuildShadows.shapes(placed, Vector2i(1, 0), evening).size(), 1, "a middle wall casts only its foot")
	check_eq(BuildShadows.shapes(placed, Vector2i(2, 0), evening).size(), 2, "the east end casts east in the evening")
	check_eq(BuildShadows.shapes(placed, Vector2i(0, 0), morning).size(), 2, "the west end casts west in the morning")
	check(BuildShadows.shapes(placed, Vector2i(5, 5), morning).is_empty())

func test_recent_picks() -> void:
	var r := []
	for id in ["wall", "floor", "wall", "door", "fence"]:
		r = BuildPalette.push_recent(r, id, false)
	check_eq(r.map(func(e): return e["id"]), ["fence", "door", "wall"])
	for i in BuildPalette.RECENT:
		var rect := BuildPalette.recent_rect(i)
		check(BuildPalette.WINDOW.encloses(rect) and rect.end.y <= BuildPalette.FOOTER_Y)
		for j in BuildPalette.count():
			check(not rect.intersects(BuildPalette.cell_rect(j)), "recent %d over cell %d" % [i, j])
		check_eq(BuildPalette.recent_at(rect.get_center(), 3), i)
