extends BaseTest
## Terrain prefetch on a worker thread (ChunkStream.prefetch): the result must be identical to the synchronous
## path, gen_for must fall back safely, and cancel / shutdown / freeing must join every task. No wall-clock limits.

const EAST := Vector2(96.0, 32.0) * 32.0   # chunk (4,4)

func _same(a: WorldGen, b: WorldGen, what: String) -> void:
	check(a.chunk == b.chunk, what + " chunk")
	check(a.tiles == b.tiles, what + " tiles")
	check(a.sdf == b.sdf, what + " sdf")
	check(a.trees == b.trees, what + " trees")
	check(a.tree_kinds == b.tree_kinds, what + " tree kinds")
	check(a.rocks == b.rocks, what + " rocks")
	check(a.bushes == b.bushes, what + " bushes")
	check(a.lilies == b.lilies, what + " lilies")
	check(a.reeds == b.reeds, what + " reeds")
	check(a.tufts == b.tufts, what + " tufts")
	check(a.dock == b.dock, what + " dock")
	check(a.bridge == b.bridge, what + " bridge")
	check(a.road_cells == b.road_cells, what + " road cells")

func _drain(s: ChunkStream) -> void:
	var waited := 0
	while s.pending_jobs() > 0 and waited < 20000:
		OS.delay_msec(2)
		waited += 2
		s.collect()
	check_eq(s.pending_jobs(), 0, "task never finished")

func test_threaded_terrain_equals_synchronous_for_the_whole_world() -> void:
	var sync := ChunkStream.new(1)
	var thr := ChunkStream.new(1)
	for y in ChunkGrid.GRID:
		for x in ChunkGrid.GRID:
			var ch := Vector2i(x, y)
			check(thr.prefetch(ch), "prefetch %s did not start" % ch)
			_drain(thr)
			check(thr.gens.has(ch), "not collected %s" % ch)
			_same(thr.gens[ch], sync.gen_for(ch), str(ch))
			check(thr.gens[ch].stream_ref == thr, "stream back-pointer")
	check_eq(thr.threaded_count, 64)
	check_eq(thr.main_events.size(), 0, "nothing generated or waited for on the main thread")

func test_gen_for_takes_a_running_task_and_slots_are_limited() -> void:
	var sync := ChunkStream.new(7)
	var thr := ChunkStream.new(7)
	var a := Vector2i(4, 4)
	var b := Vector2i(1, 3)
	check(thr.prefetch(a))
	check(not thr.prefetch(a), "same chunk twice")
	check(not thr.prefetch(b), "more than MAX_JOBS in flight")
	check(not thr.prefetch(Vector2i(9, 9)), "outside the world")
	_same(thr.gen_for(b), sync.gen_for(b), "synchronous while the worker is busy")
	_same(thr.gen_for(a), sync.gen_for(a), "needed at once")   # waits for the task
	check_eq(thr.pending_jobs(), 0)
	check(not thr.prefetch(a), "already generated")

func test_cancel_and_shutdown_join_every_task() -> void:
	var s := ChunkStream.new(1)
	var ch := Vector2i(4, 4)
	check(s.prefetch(ch))
	s.cancel(ch)
	check_eq(s.pending_jobs(), 0)
	check(not s.gens.has(ch), "cancelled result is not installed")
	s.cancel(ch)   # nothing in flight: harmless
	check(s.prefetch(ch), "usable after cancel")
	s.shutdown()
	s.shutdown()
	check_eq(s.pending_jobs(), 0)
	_same(s.gen_for(ch), ChunkStream.new(1).gen_for(ch), "after shutdown")
	for i in 10:   # dropped with a task in flight: the predelete backstop joins it
		var t := ChunkStream.new(1)
		check(t.prefetch(Vector2i(i % 8, 2)))
		t = null

func test_threaded_world_builds_the_same_chunks_and_frees_safely() -> void:
	var w := World.new()
	w.build(1)
	check(not w.uses_worker(), "a World outside the tree stays synchronous")
	w.force_threaded = true
	w.stream_update(EAST)   # first load: everything urgent is built in this very call
	for ch in World.urgent_chunks(EAST):
		check(ch == ChunkGrid.HOME or w.chunk_views.has(ch), "urgent chunk missing %s" % ch)
	var want := ChunkGrid.window(ChunkGrid.chunk_of_pos(EAST))
	var calls := 0
	while calls < 5000 and not want.all(func(c: Vector2i) -> bool: return c == ChunkGrid.HOME or w.chunk_views.has(c)):
		w.stream_update(EAST)
		OS.delay_msec(2)
		calls += 1
	for ch in want:
		check(ch == ChunkGrid.HOME or w.chunk_views.has(ch), "never built %s" % ch)
	check(w.stream.threaded_count > 0, "the worker delivered nothing")
	var sync := ChunkStream.new(1)
	for ch in w.stream.gens:
		if ch != ChunkGrid.HOME:
			_same(w.stream.gens[ch], sync.gen_for(ch), str(ch))
	w.stream_update(Vector2(-160.0, 32.0) * 32.0)   # teleport with work possibly in flight
	check(w.chunk_views.has(Vector2i(0, 4)), "teleport target built at once")
	w.free()   # must join whatever is still running
