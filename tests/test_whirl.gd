extends BaseTest
## The small wind whirl (WhirlMath), the petal and fluff flights (LeafMath) and the spring oak (SeasonMath).

const DRIFT := Vector2(6, 0)

func _run(f: Dictionary, w: Dictionary, fps: float, secs: float) -> Dictionary:
	var clock := 0.0
	for i in int(round(secs * fps)):
		LeafMath.step(f, 1.0 / fps, Vector2(18, 0), clock, [w])
		clock += 1.0 / fps
	return f

func _whirl() -> Dictionary:
	return WhirlMath.make(Vector2(100, 100), 0.0, 8.0, DRIFT, 1.0)

func test_it_spins_up_holds_and_dies() -> void:
	var w := _whirl()
	check_eq(WhirlMath.strength(w, 0.0), 0.0)
	check(WhirlMath.strength(w, 0.4) > 0.4 and WhirlMath.strength(w, 0.4) < 0.6, "half way up")
	check_eq(WhirlMath.strength(w, 4.0), 1.0)
	check(WhirlMath.strength(w, 7.4) < 0.6, "falling apart")
	check(WhirlMath.done(w, 8.0))
	check((WhirlMath.centre(w, 2.0) - Vector2(112, 100)).length() < 0.01, "it wanders downwind")

func test_it_lifts_a_lying_leaf_and_turns_it_round_the_eye() -> void:
	var w := _whirl()
	var f := LeafMath.shed(Vector2(116, 100), 0.0, 0.5)
	var turned := 0.0
	var top := 0.0
	var clock := 0.0
	var before := 0.0
	for i in 240:
		LeafMath.step(f, 1.0 / 60.0, Vector2(18, 0), clock, [w])
		clock += 1.0 / 60.0
		var d: Vector2 = (f.pos as Vector2) - WhirlMath.centre(w, clock)
		if i > 0:
			turned += wrapf(d.angle() - before, -PI, PI)
		before = d.angle()
		top = maxf(top, float(f.h))
		check(d.length() < WhirlMath.RADIUS, "held in")
	check(absf(turned) > TAU, "more than one turn, got %f" % turned)
	check(top > 12.0 and top <= WhirlMath.CEIL + 6.0, "lifted %f" % top)

func test_same_at_30_and_120_fps() -> void:
	var a := _run(LeafMath.shed(Vector2(116, 100), 0.0, 0.5), _whirl(), 30.0, 3.0)
	var b := _run(LeafMath.shed(Vector2(116, 100), 0.0, 0.5), _whirl(), 120.0, 3.0)
	check((a.pos as Vector2).distance_to(b.pos) < 3.0, "ground point %s %s" % [a.pos, b.pos])
	check(absf(float(a.h) - float(b.h)) < 2.0, "height")

func test_out_of_reach_is_left_alone_and_it_lets_go() -> void:
	var w := _whirl()
	var far := LeafMath.shed(Vector2(200, 100), 0.0, 0.5)
	check(not WhirlMath.apply(far, 1.0 / 120.0, w, 3.0))
	var high := LeafMath.shed(Vector2(105, 100), 60.0, 0.5)
	check(not WhirlMath.apply(high, 1.0 / 120.0, w, 3.0), "it passes under a high leaf")
	var f := _run(LeafMath.shed(Vector2(116, 100), 0.0, 0.5), w, 60.0, 16.0)
	check_eq(float(f.h), 0.0, "down again after it dies")

func test_petals_and_fluff_hang_longer_than_leaves() -> void:
	var left: Array = []
	for k in [LeafMath.LEAF, LeafMath.PETAL, LeafMath.FLUFF]:
		var f := LeafMath.shed(Vector2.ZERO, 60.0, 0.3, k)
		var clock := 0.0
		for i in 150:
			LeafMath.step(f, 1.0 / 60.0, Vector2(10, 0), clock)
			clock += 1.0 / 60.0
		left.append(float(f.h))
	check(left[1] > left[0] + 3.0, "petal over leaf")
	check(left[2] > left[1] + 10.0, "fluff over petal")

func test_oaks_blossom_in_spring_only() -> void:
	check_eq(SeasonMath.tree_texture(0, SeasonMath.PLAIN_OAK), SeasonMath.BLOSSOM_OAK)
	check_eq(SeasonMath.tree_texture(2, SeasonMath.BLOSSOM_OAK), SeasonMath.PLAIN_OAK)
	check_eq(SeasonMath.tree_texture(0, "res://assets/sprites/tree_pine.png"), "res://assets/sprites/tree_pine.png")
	check_eq(SeasonMath.kind_of(SeasonMath.BLOSSOM_OAK), "oak")
	var plain := (load(SeasonMath.PLAIN_OAK) as Texture2D).get_size()
	check_eq((load(SeasonMath.BLOSSOM_OAK) as Texture2D).get_size(), plain)
