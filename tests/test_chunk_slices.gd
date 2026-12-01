extends BaseTest
## ChunkView builds its props and shore collision in slices (one per frame) and the worker thread prepares the shore
## rectangles: the result must be identical to one unsliced pass / the main-thread maths. No wall-clock limits.

const CH := Vector2i(4, 4)

func _sig(v: ChunkView) -> Array:
	var out: Array = []
	for n in v.nodes:
		if n is StaticBody2D:
			var shapes: Array = []
			for c in n.get_children():
				if c is CollisionShape2D:
					shapes.append([c.position, (c.shape as RectangleShape2D).size])
			var tex := ""
			if n.get_child_count() > 0 and n.get_child(0) is Sprite2D:
				tex = (n.get_child(0) as Sprite2D).texture.resource_path
			out.append([n.position, tex, shapes])
		elif n is Sprite2D:
			out.append([n.position, "stump"])
	return out

func test_sliced_build_equals_one_pass() -> void:
	var sync := ChunkStream.new(1)
	var g := sync.gen_for(CH)
	check(g.shore_ready, "make_gen prepares the shore rectangles")
	var ref := ShoreMath.blocked_rects_grid(g.sdf, WorldGen.SIZE)
	check(g.shore_rects == ref, "worker shore rects equal the main-thread maths")
	check(g.trees.size() + g.rocks.size() + g.bushes.size() > ChunkView.PROPS_PER_STEP * 2, "chunk big enough to need several slices")
	var wa := World.new()
	wa.build(1)
	var a := ChunkView.new()
	var steps := a.build_steps(wa, g)
	check(steps.size() > 8, "props and shore are cut into several steps: %d" % steps.size())
	for s in steps:
		(s as Callable).call()
	# unsliced reference: the same gen, every prop and rect in one call
	var wb := World.new()
	wb.build(1)
	var b := ChunkView.new()
	b.gen = g
	b.chunk = g.chunk
	b.origin = ChunkGrid.origin_cell(g.chunk)
	b._shore(wb, g.shore_rects, 0)
	for i in range(ChunkView.RECTS_PER_STEP, g.shore_rects.size(), ChunkView.RECTS_PER_STEP):
		b._shore(wb, g.shore_rects, i)   # one body, the rest appended
	b._props(wb, 0, 1 << 30)
	var sa := _sig(a)
	var sb := _sig(b)
	# a also holds ground rect, decor, extras: compare only the shore body and prop bodies
	var only_a: Array = []
	for e in sa:
		if e in sb:
			only_a.append(e)
	check_eq(only_a.size(), sb.size(), "every unsliced prop and shore shape is in the sliced build")
	check_eq(a.cells, b.cells, "same registered prop cells in the same order")
	check_eq(wa.props.size() >= b.cells.size(), true, "props registered")
	var rect_count := 0
	for n in a.nodes:
		if n is StaticBody2D and n.get_child_count() == g.shore_rects.size() and n.get_child_count() > 0:
			rect_count += 1
	check_eq(rect_count, 1, "one shore body holding every rectangle")
	wa.free()
	wb.free()
