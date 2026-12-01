extends BaseTest
## Chunk streaming spreads its heavy work (docs/EARTH_MAP.md gate: no loading hitch): a dropped chunk's nodes are
## freed in batches, and a finished chunk is season-tinted and prop-synced without touching the whole world, with
## the same result as the whole-world pass. Counts and state only: no wall-clock limits (use --stream-bench).

const EAST := Vector2(96.0, 32.0) * 32.0     # chunk (4,4)
const FAR_WEST := Vector2(-160.0, 32.0) * 32.0   # chunk (0,4): everything around EAST is dropped

func _settle(w: World, at: Vector2) -> void:
	for i in 250:
		w.stream_update(at)

func _queued(list: Array) -> int:
	var n := 0
	for x in list:
		if x.is_queued_for_deletion():
			n += 1
	return n

func test_dropped_chunk_is_forgotten_at_once_and_freed_in_batches() -> void:
	var w := World.new()
	w.build(1)
	_settle(w, EAST)
	var ch := Vector2i(5, 4)
	var v: ChunkView = w.chunk_views[ch]
	var old_nodes: Array = []
	old_nodes.append_array(v.nodes)
	var old_cells: Array = v.cells.duplicate()
	var old_flowers: Array = v.flowers.duplicate()
	var old_mats := v.materials()
	check(old_nodes.size() > World.TRASH_PER_CALL, "chunk too small to prove batching: %d" % old_nodes.size())
	check(not old_cells.is_empty() and old_mats.size() == 1, "chunk has props and one ground material")
	var all: Array = []
	all.append_array(w.get_children())
	var calls := 0
	while w.chunk_views.has(ch) and calls < 50:
		var before := _queued(all)
		w.stream_update(FAR_WEST)
		calls += 1
		if w.stream_sync == 0:
			check(_queued(all) - before <= World.TRASH_PER_CALL, "freed more than one batch in a call")
	check(not w.chunk_views.has(ch), "chunk never dropped")
	for c in old_cells:
		check(not w.props.has(c) and not w.stumps.has(c), "prop still registered at %s" % c)
	for s in old_flowers:
		check(not w.flower_sprites.has(s), "flower still registered")
	for m in old_mats:
		check(not w.chunk_mats.has(m), "ground material still registered")
	for i in 400:
		var before := _queued(all)
		w.stream_update(FAR_WEST)
		check(_queued(all) - before <= World.TRASH_PER_CALL, "freed more than one batch in a background call")
	check_eq(w.trash_count(), 0, "trash never drained")
	check_eq(_queued(old_nodes), old_nodes.size(), "every node of the dropped chunk is freed")
	w.free()

func test_rebuilt_chunk_does_not_overlap_its_old_nodes() -> void:
	var w := World.new()
	w.build(1)
	_settle(w, EAST)
	var ch := Vector2i(5, 4)
	var old_nodes: Array = []
	old_nodes.append_array((w.chunk_views[ch] as ChunkView).nodes)
	var calls := 0
	while w.chunk_views.has(ch) and calls < 50:
		w.stream_update(FAR_WEST)
		calls += 1
	check(_queued(old_nodes) < old_nodes.size(), "still waiting to be freed")
	w.stream_update(Vector2(160.0, 32.0) * 32.0)   # teleport back into (5,4)
	check(w.chunk_views.has(ch), "rebuilt at once")
	check_eq(_queued(old_nodes), old_nodes.size(), "old copy is freed before the new one is built")
	w.free()

func _snapshot(w: World) -> Array:
	var out: Array = []
	for n in w.get_children():
		if n is StaticBody2D and n.get_child_count() > 0 and n.get_child(0) is Sprite2D:
			out.append([n.position, (n.get_child(0) as Sprite2D).modulate, n.visible])
	for m in w.chunk_mats:
		out.append([m.get_shader_parameter("season_mul"), m.get_shader_parameter("season_frost")])
	for s in w.flower_sprites:
		out.append(s.visible)
	for c in w.stumps:
		out.append([c, (w.stumps[c] as Sprite2D).visible])
	return out

func test_handover_matches_the_whole_world_pass() -> void:
	var w := World.new()
	w.build(1)
	var res := ResourceNodes.new()
	for c in w.gen.trees:
		res.add("tree", c)
	for c in w.gen.rocks:
		res.add("rock", c)
	# a chopped tree and a mined rock in a chunk that has not streamed in yet (as after loading a save)
	var g := w.stream.gen_for(Vector2i(4, 4))
	var tree: Vector2i = ChunkGrid.origin_cell(g.chunk) + g.trees[0]
	var rock: Vector2i = ChunkGrid.origin_cell(g.chunk) + g.rocks[0]
	res.from_array([[tree.x, tree.y, 1, 3], [rock.x, rock.y, -1, 0]])
	w.nodes_ref = res
	w.set_season(2)
	w.sync_props(res)
	# a tree grown mid-season (ForestryView adds it without tinting it)
	var cell := Vector2i(20, 20)
	var grown := w.make_prop(World.PROP_TEX.oak, cell, Vector2(12, 8), Vector2(0, -44))
	w.register_prop(cell, grown, true)
	w.planted[cell] = true
	res.add("tree", cell)
	_settle(w, EAST)
	check(not (w.props[tree] as Node2D).visible, "chopped tree stays chopped")
	check(not (w.props[rock] as Node2D).visible, "mined rock stays mined")
	check_eq((grown.get_child(0) as Sprite2D).modulate, SeasonMath.tree_tint(2, "oak"), "grown tree tinted")
	var streamed := _snapshot(w)
	w.set_season(2)
	w.sync_props(res)
	check(_snapshot(w) == streamed, "per-chunk dressing differs from the whole-world pass")
	w.free()
