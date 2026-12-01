class_name ChunkStream
extends RefCounted
## Holds the generated chunks (cached WorldGen per chunk) and answers terrain queries in world cells,
## so the player, footprints and the home chunk can look past their own 64x64 chunk.
## Terrain can be prefetched on a WorkerThreadPool thread (prefetch); gen_for stays the synchronous answer: it
## takes a prefetched chunk (waiting if its task is still running) or generates it on the spot.

var seed_value := 1
var regions: Array = []
var gens: Dictionary = {}   # chunk -> WorldGen
var roads: RoadNet
var _gate_spots: Array = []
var _gate_built := false
var _jobs: Dictionary = {}   # chunk -> GenJob in flight; this Dictionary is only touched by the main thread
var main_events: Array = []  # [label, ms] each time the main thread generated ("gen_sync") or waited ("gen_wait")
var threaded_count := 0      # chunks delivered by a worker

const MAX_JOBS := 1          # one at a time leaves the main thread its core on small machines

class GenJob extends RefCounted:
	## One worker task. It reads only its own private copy of the inputs; `result` is written by the worker and
	## read by the main thread only after wait_for_task_completion.
	var spec: Dictionary
	var result: WorldGen = null
	var cancelled := false   # only ever goes false -> true; a task that has not started yet then does nothing
	var task_id := -1

	func run() -> void:
		if not cancelled:
			result = ChunkStream.make_gen(spec)

func _init(s: int = 1, home: WorldGen = null) -> void:
	seed_value = s
	roads = RoadNet.new(s)
	var f := FileAccess.open("res://data/regions.json", FileAccess.READ)
	if f != null:
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Array:
			regions = parsed
	if home != null:
		gens[ChunkGrid.HOME] = home
		home.grid = self

func gate_spots(gates: Dictionary) -> Array:
	if not _gate_built:
		_gate_spots = StoryGate.spots(roads, regions, gates)
		_gate_built = true
	return _gate_spots

func region_at(ch: Vector2i) -> Dictionary:
	return ChunkGrid.region_of(ch, regions)

static func make_gen(spec: Dictionary) -> WorldGen:
	## The whole pure part of a chunk (safe on any thread): terrain, sdf, props, then the cells kept clear.
	var ch: Vector2i = spec["chunk"]
	var g := WorldGen.new(spec["seed"], ch, spec["biome"], spec["roads"])
	for c in spec["clear"]:
		g.clear_cell(c)
	for y in WorldGen.SIZE:   # the meadow cross-country loop is mown clear (CrossCountry)
		for x in WorldGen.SIZE:
			if CrossCountry.near_course(ChunkGrid.origin_cell(ch) + Vector2i(x, y)):
				g.clear_cell(Vector2i(x, y))
	g.shore_rects = ShoreMath.blocked_rects_grid(g.sdf, WorldGen.SIZE)   # pure data: costs the main thread nothing when threaded
	g.shore_ready = true
	return g

func spec_for(ch: Vector2i) -> Dictionary:
	## Main thread: gathers make_gen's inputs as private copies (signposts and the cave mouth stay clear).
	var clear: Array[Vector2i] = []
	for sg in roads.signs_in(ch):
		clear.append(ChunkGrid.local_cell(sg["cell"]))
	if roads.cave_mouth.x != RoadNet.NO_CELL and ChunkGrid.chunk_of_cell(roads.cave_mouth) == ch:
		for dx in range(-2, 3):
			for dy in range(-3, 2):
				clear.append(ChunkGrid.local_cell(roads.cave_mouth + Vector2i(dx, dy)))
	var biome: Dictionary = region_at(ch).get("biome", {})
	return {"seed": seed_value, "chunk": ch, "biome": biome.duplicate(true), "roads": roads.road_cells(ch).duplicate(), "clear": clear}

func gen_for(ch: Vector2i) -> WorldGen:
	if not ChunkGrid.in_world(ch):
		return null
	if not gens.has(ch):
		var t0 := Time.get_ticks_usec()
		var label := "gen_sync"
		var g: WorldGen = null
		if _jobs.has(ch):   # on its way: waiting is never slower than starting over
			label = "gen_wait"
			g = _finish_job(ch)
		if g == null:
			g = make_gen(spec_for(ch))
		else:
			threaded_count += 1
		_install(ch, g)
		main_events.append([label, (Time.get_ticks_usec() - t0) / 1000.0])
	return gens[ch]

func _install(ch: Vector2i, g: WorldGen) -> void:
	g.grid = self
	gens[ch] = g

func prefetch(ch: Vector2i) -> bool:
	## Starts generating `ch` on a worker. False if there is nothing to do or no free slot.
	if not ChunkGrid.in_world(ch) or gens.has(ch) or _jobs.has(ch) or _jobs.size() >= MAX_JOBS:
		return false
	var job := GenJob.new()
	job.spec = spec_for(ch)
	# the lambda holds the job, so it stays alive while the task runs
	job.task_id = WorkerThreadPool.add_task(func() -> void: job.run(), false, "chunk terrain")
	_jobs[ch] = job
	return true

func collect() -> void:
	## Takes in the chunks whose tasks have finished, without ever blocking.
	for ch in _jobs.keys():
		if WorkerThreadPool.is_task_completed(_jobs[ch].task_id):
			var g := _finish_job(ch)
			if g != null and not gens.has(ch):
				threaded_count += 1
				_install(ch, g)

func _finish_job(ch: Vector2i) -> WorldGen:
	## Joins the task (every task must be waited for exactly once) and returns its result, null if cancelled early.
	var job: GenJob = _jobs[ch]
	WorkerThreadPool.wait_for_task_completion(job.task_id)
	_jobs.erase(ch)
	return job.result

func pending_jobs() -> int:
	return _jobs.size()

func cancel(ch: Vector2i) -> void:
	## Drops a prefetch: a task already running is waited for and its result thrown away.
	if _jobs.has(ch):
		_jobs[ch].cancelled = true
		_finish_job(ch)

func shutdown() -> void:
	## Cancels and joins every task (World calls this when it leaves the tree or is freed).
	for ch in _jobs.keys():
		cancel(ch)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:   # backstop; no calls on self here, it is already going away
		for job in _jobs.values():
			job.cancelled = true
			WorkerThreadPool.wait_for_task_completion(job.task_id)
		_jobs.clear()

func tile_at(cell: Vector2i) -> int:
	var g := gen_for(ChunkGrid.chunk_of_cell(cell))
	if g == null:
		return WorldGen.WATER_DEEP
	var l := ChunkGrid.local_cell(cell)
	return g.tile_at(l.x, l.y)

func sdf_at(cell: Vector2i) -> float:
	var g := gen_for(ChunkGrid.chunk_of_cell(cell))
	if g == null:
		return -8.0
	var l := ChunkGrid.local_cell(cell)
	return g.sdf_at(l.x, l.y)
