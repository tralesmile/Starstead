class_name ChunkView
extends RefCounted
## Builds one streamed neighbour chunk into the World (ground shader rect, shore + deep-water collision,
## y-sorted trees/rocks/bushes that ResourceNodes can chop/mine, reeds, lily pads, tufts, flowers)
## and frees it again when the player is far away. Cells are world cells (homestead = 0..63).

var chunk: Vector2i
var gen: WorldGen
var origin := Vector2i.ZERO
var nodes: Array[Node] = []
var cells: Array[Vector2i] = []        # prop cells registered in World.props
var layer_cells: Array[Vector2i] = []
var reeds: Array = []
var lilies: Array = []
var flowers: Array = []
var sign_cells: Array[Vector2i] = []
var tuft_cells: Array[Vector2i] = []
var _shore_body: StaticBody2D = null
const PROPS_PER_STEP := 24            # tree/rock/bush instances built per frame
const RECTS_PER_STEP := 250           # shore collision rectangles added per frame
var step_count := 0                    # build_steps().size(), for step labels in --stream-bench

func build(world: World, g: WorldGen) -> void:
	for step in build_steps(world, g):
		(step as Callable).call()

func build_steps(world: World, g: WorldGen) -> Array[Callable]:
	## The build cut into frame-sized pieces (World.stream_update runs one per frame); build() runs them all.
	gen = g
	chunk = g.chunk
	origin = ChunkGrid.origin_cell(chunk)
	var steps: Array[Callable] = [_ground.bind(world), _deep_water.bind(world)]
	var rects: Array[Rect2] = gen.shore_rects
	if not gen.shore_ready:   # homestead or a hand-made gen: not prepared by a worker
		rects = ShoreMath.blocked_rects_grid(gen.sdf, WorldGen.SIZE)
	for i in range(0, maxi(rects.size(), 1), RECTS_PER_STEP):
		steps.append(_shore.bind(world, rects, i))
	var total := gen.trees.size() + gen.rocks.size() + gen.bushes.size()
	for i in range(0, maxi(total, 1), PROPS_PER_STEP):
		steps.append(_props.bind(world, i, i + PROPS_PER_STEP))
	steps.append(_decor.bind(world))
	steps.append(_flowers.bind(world))
	steps.append(_extras.bind(world))
	return steps

func _extras(world: World) -> void:
	_signs(world)
	_gates(world)
	_cave_mouth(world)
	_harbour(world)
	_isle(world)
	for b in TradeBoards.add_chunk(world, gen, chunk):
		nodes.append(b["node"])
		sign_cells.append(b["cell"])
	for it in HarbourProps.items():
		if ChunkGrid.chunk_of_cell(it["cell"]) == chunk:
			var prop := HarbourProps.sprite(it, load("res://assets/sprites/dock_props.png"))
			_add(world, prop)
			if int(it["frame"]) == 9:   # the quay's bollard lamp throws a warm pool after dark
				var lamp_light := PointLight2D.new()
				lamp_light.texture = Lantern.light_texture()
				lamp_light.texture_scale = 1.5
				lamp_light.color = Color(1.0, 0.78, 0.45)
				lamp_light.position = Vector2(0, -20)
				lamp_light.energy = 0.0
				lamp_light.visible = false
				lamp_light.set_meta("dim", 0.75)
				lamp_light.add_to_group("night_lights")
				prop.add_child(lamp_light)
	_circuit(world)
	_vance_yard(world)
	_fish(world)

var _water_mat: ShaderMaterial   # this chunk's ground, whose water map the reflections read

## A mirror image in the water for a prop standing on this chunk's bank (ShoreReflection).
func _mirror(world: World, p: Vector2i, body: Node2D) -> void:
	if _water_mat == null or ShoreReflection.water_row(gen, p) == 0:
		return
	body.add_child(ShoreReflection.make(body, body.get_child(0), _water_mat, (origin.x + p.x) * 1.7 + origin.y + p.y))

func _add(world: World, n: Node) -> void:
	world.add_child(n)
	nodes.append(n)

func _ground(world: World) -> void:
	var rect := ColorRect.new()
	rect.size = Vector2(WorldGen.SIZE * 32, WorldGen.SIZE * 32)
	rect.position = Vector2(origin) * 32.0
	rect.z_index = -10
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/ground.gdshader")
	m.set_shader_parameter("puddle_tex", PuddleMath.texture())
	gen.stream_ref = world.stream
	m.set_shader_parameter("data", ImageTexture.create_from_image(World.data_image(gen, 1)))
	m.set_shader_parameter("data_size", float(WorldGen.SIZE + 2))
	m.set_shader_parameter("data_pad", 1.0)
	m.set_shader_parameter("chunk_px", float(WorldGen.SIZE * 32))
	m.set_shader_parameter("origin_tiles", Vector2(origin))
	m.set_shader_parameter("wet", world.wet)
	rect.material = m
	_water_mat = m
	world.chunk_mats.append(m)
	_add(world, rect)

func _deep_water(world: World) -> void:
	for y in WorldGen.SIZE:
		for x in WorldGen.SIZE:
			if gen.sdf_at(x, y) <= -2.5 and WorldGen.is_water(gen.tile_at(x, y)):
				var c := origin + Vector2i(x, y)
				world.layer.set_cell(c, 0, Vector2i(WorldGen.WATER_DEEP, 0))
				layer_cells.append(c)
func _shore(world: World, rects: Array[Rect2], from: int) -> void:
	if _shore_body == null:
		_shore_body = StaticBody2D.new()
		_shore_body.position = Vector2(origin) * 32.0
		_add(world, _shore_body)
	for i in range(from, mini(from + RECTS_PER_STEP, rects.size())):
		var r := rects[i]
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = r.size
		cs.shape = rs
		cs.position = r.position + r.size * 0.5
		_shore_body.add_child(cs)

func _props(world: World, from: int, to: int) -> void:
	## Instances [from, to) of the order trees, rocks, bushes (a slice of the whole list, so slices add up to one pass).
	var nt := gen.trees.size()
	var nr := gen.rocks.size()
	to = mini(to, nt + nr + gen.bushes.size())
	for i in range(from, to):
		if i < nt:
			_tree(world, gen.trees[i])
		elif i < nt + nr:
			_rock(world, gen.rocks[i - nt])
		else:
			_bush(world, gen.bushes[i - nt - nr])

func _tree(world: World, p: Vector2i) -> void:
	var wc := origin + p
	var b := world.make_prop(World.PROP_TEX[gen.tree_kinds[p]], wc, Vector2(12, 8), Vector2(0, -44))
	world.register_prop(wc, b, true)
	var st := world.prop_stump(wc, b)
	nodes.append(st)
	nodes.append(b)
	cells.append(wc)
	Outline.set_sway(b.get_child(0), 2.0 if gen.tree_kinds[p] == "oak" else 1.4, wc.x * 0.7 + wc.y * 0.3)
	_mirror(world, p, b)
	if world.nodes_ref != null:
		world.nodes_ref.add_once("tree", wc)

func _rock(world: World, p: Vector2i) -> void:
	var wc := origin + p
	var b := world.make_prop(World.PROP_TEX.rock, wc, Vector2(24, 14), Vector2(0, -12))
	world.register_prop(wc, b, false)
	nodes.append(b)
	cells.append(wc)
	_mirror(world, p, b)
	if world.nodes_ref != null:
		world.nodes_ref.add_once("rock", wc)

func _bush(world: World, p: Vector2i) -> void:
	var wc := origin + p
	var b := world.make_prop(World.PROP_TEX.bush, wc, Vector2(20, 8), Vector2(0, -12))
	nodes.append(b)
	Outline.set_sway(b.get_child(0), 1.0, wc.x + wc.y)
	_mirror(world, p, b)

func _decor(world: World) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = gen.seed_value + 5 + chunk.x * 31 + chunk.y * 977
	var lily := load("res://assets/sprites/lily_pads.png")
	for c in gen.lilies:
		if HarbourModel.is_quay(origin + c + Vector2i(0, -1)):
			continue   # that water cell shows the quay's wall face (ground shader)
		for k in r.randi_range(1, 3):
			var s := LilyPad.new()
			s.texture = lily
			s.region_enabled = true
			s.region_rect = Rect2(16 * r.randi_range(0, 3), 0, 16, 16)
			s.base = Vector2(origin + c) * 32.0 + Vector2(r.randf_range(6, 26), r.randf_range(6, 26)).round()
			s.position = s.base
			s.phase = r.randf_range(0.0, TAU)
			s.player = world.player_ref
			s.z_index = -5
			_add(world, s)
	var reed := load("res://assets/sprites/reeds.png")
	for c in gen.reeds:
		if HarbourModel.is_quay(origin + c + Vector2i(0, -1)):
			continue
		var s := Sprite2D.new()
		s.texture = reed
		s.flip_h = r.randf() < 0.5
		s.position = Vector2(origin + c) * 32.0 + Vector2(16 + r.randi_range(-6, 6), 12)
		Outline.set_sway(s, 2.0, c.x * 1.3 + c.y)
		_add(world, s)
	var tuft := load("res://assets/sprites/grass_tuft.png")
	for c in gen.tufts:
		var s := Sprite2D.new()
		s.texture = tuft
		s.flip_h = r.randf() < 0.5
		s.position = Vector2(origin + c) * 32.0 + Vector2(r.randi_range(6, 26), r.randi_range(14, 28))
		Outline.set_sway(s, 1.5, c.x * 0.9 + c.y)
		s.z_index = -3
		_add(world, s)
		world.add_decor(s, GroundCover.TUFT_ART)
		world.tufts_by_cell[origin + c] = s
		tuft_cells.append(origin + c)

func _fish(world: World) -> void:
	## Fish shadows drift in the deep water of neighbour chunks too (same sprite as the homestead lake).
	var deep: Array[Vector2i] = []
	for y in WorldGen.SIZE:
		for x in WorldGen.SIZE:
			if gen.sdf_at(x, y) < -1.2:
				deep.append(Vector2i(x, y))
	var n := RegionWildlife.fish_count(deep.size())
	if n == 0:
		return
	var r := RandomNumberGenerator.new()
	r.seed = gen.seed_value + 91 + chunk.x * 53 + chunk.y * 389
	var tex := load("res://assets/sprites/fish.png")
	for i in n:
		var f := FishShadow.new()
		f.origin = origin
		f.setup(tex, gen, origin + deep[r.randi() % deep.size()], r.randi())
		_add(world, f)

func _flowers(world: World) -> void:
	var noise := FastNoiseLite.new()
	noise.seed = gen.seed_value * 31 + 7
	noise.frequency = 0.09
	var hue := FastNoiseLite.new()
	hue.seed = gen.seed_value * 17 + 3
	hue.frequency = 0.05
	var r := RandomNumberGenerator.new()
	r.seed = gen.seed_value + 99 + chunk.x * 13 + chunk.y * 331
	var tex := load("res://assets/sprites/flowers.png")
	var count := 0
	var skip := {}
	for p in gen.trees: skip[p] = true
	for p in gen.rocks: skip[p] = true
	for p in gen.bushes: skip[p] = true
	for y in range(1, WorldGen.SIZE - 1):
		for x in range(1, WorldGen.SIZE - 1):
			var c := Vector2i(x, y)
			if gen.sdf_at(x, y) < 2.2 or gen.tile_at(x, y) >= WorldGen.PATH or skip.has(c):
				continue
			var w := origin + c
			if noise.get_noise_2d(w.x, w.y) < 0.18 or r.randf() > 0.38:
				continue
			var s := Sprite2D.new()
			s.texture = tex
			s.hframes = 6
			var base := int(clampf((hue.get_noise_2d(w.x, w.y) + 1.0) * 3.0, 0.0, 5.0))
			s.frame = base if r.randf() < 0.75 else r.randi_range(0, 5)
			s.flip_h = r.randf() < 0.5
			s.offset = Vector2(0, -7)
			s.position = Vector2(w) * 32.0 + Vector2(r.randi_range(6, 26), r.randi_range(12, 28))
			Outline.set_sway(s, 1.2, float(w.x) * 0.9 + float(w.y))
			s.z_index = -3
			_add(world, s)
			world.flower_sprites.append(s)
			world.add_decor(s, GroundCover.FLOWER_ART, true)
			flowers.append(s)
			count += 1
			if count >= 400:
				return

func _gates(world: World) -> void:
	## Story gate barricades on the roads that lead into a still-locked region (removed when the story opens it).
	if world.stream == null or world.gates.is_empty():
		return
	for sp in world.stream.gate_spots(world.gates):
		var c: Vector2i = sp["cell"]
		if ChunkGrid.chunk_of_cell(c) != chunk or StoryGate.lock_message(world.gates, str(sp["region"]), world.gate_done) == "":
			continue
		var b := world.make_prop("res://assets/sprites/road_barrier.png", c, Vector2(30, 8), Vector2(0, -10))
		nodes.append(b)
		world.gate_props.append({"node": b, "region": str(sp["region"])})

func _signs(world: World) -> void:
	if world.stream == null:
		return
	for sg in world.stream.roads.signs_in(chunk):
		var c: Vector2i = sg["cell"]
		var b := world.make_prop("res://assets/sprites/signpost.png", c, Vector2(10, 6), Vector2(0, -16))
		nodes.append(b)
		world.interactables.add(c, "sign", "{interact}: Read sign", {"text": String(sg["text"])})
		sign_cells.append(c)

func _cave_mouth(world: World) -> void:
	if world.stream == null:
		return
	var mc: Vector2i = world.stream.roads.cave_mouth
	if mc.x == RoadNet.NO_CELL or ChunkGrid.chunk_of_cell(mc) != chunk:
		return
	var b := world.make_prop("res://assets/sprites/cave_mouth.png", mc, Vector2(80, 18), Vector2(0, -40))
	nodes.append(b)
	for dx in range(-1, 2):
		var c := mc + Vector2i(dx, 0)
		world.interactables.add(c, "cave", "{interact}: Enter the Highlands mine")
		sign_cells.append(c)

const HARBOUR_SPRITES := {
	"board": ["contest_board", Vector2(24, 8), Vector2(0, -16)],
	"lighthouse": ["lighthouse", Vector2(28, 10), Vector2(0, -48)],
	"boat": ["moored_boat", Vector2(72, 14), Vector2(0, -20)],
	"barrel": ["barrel", Vector2(18, 8), Vector2(0, -10)],
	"fish_crate": ["fish_crate", Vector2(26, 8), Vector2(0, -8)],
	"net_pile": ["net_pile", Vector2(26, 8), Vector2(0, -6)],
	"bollard": ["bollard", Vector2(10, 6), Vector2(0, -8)],
}

func _harbour(world: World) -> void:
	## Halden Harbour props (HarbourModel), the contest board, the night crate and the fence barrel in Port Halden.
	var items: Array = HarbourModel.props()
	items.append({"kind": "crate", "cell": HarbourModel.CRATE_CELL})
	items.append({"kind": "fence", "cell": HarbourModel.FENCE_CELL})
	items.append({"kind": "dealer", "cell": HarbourModel.DEALER_CELL})
	items.append({"kind": "auction", "cell": AuctionModel.CELL})
	for p in items:
		var c: Vector2i = p["cell"]
		if ChunkGrid.chunk_of_cell(c) != chunk:
			continue
		var kind := String(p["kind"])
		var b: StaticBody2D
		if kind == "crate":
			b = world.make_prop("res://assets/sprites/smuggle_crate.png", c, Vector2(20, 8), Vector2(0, -12))
			b.add_to_group("harbour_crate")
			b.visible = false
			world.interactables.add(c, "crate", "{interact}: Open the sealed crate")
		elif kind == "dealer":
			b = world.make_prop("res://assets/sprites/dealer.png", c, Vector2(20, 8), Vector2(0, -20))
			world.interactables.add(c, "dealer", "{interact}: Talk to the dealer")
			var dl := PointLight2D.new()   # dim green alley glow after dark (night_lights group, dimmer than street lamps)
			dl.texture = Lantern.light_texture()
			dl.texture_scale = 1.6
			dl.color = Color(0.55, 1.0, 0.65)
			dl.position = Vector2(0, -30)
			dl.energy = 0.0
			dl.visible = false
			dl.set_meta("dim", 0.6)
			dl.add_to_group("night_lights")
			b.add_child(dl)
		elif kind == "auction":
			b = world.make_prop("res://assets/sprites/auction_stand.png", c, Vector2(44, 10), Vector2(0, -28))
			world.interactables.add(c, "auction", "{interact}: Fish auction (evenings)")
		elif kind == "fence":
			b = world.make_prop("res://assets/sprites/barrel.png", c, Vector2(18, 8), Vector2(0, -10))
			world.interactables.add(c, "fence", "{interact}: Talk to the buyer")
		else:
			var d: Array = HARBOUR_SPRITES[kind]
			b = world.make_prop("res://assets/sprites/%s.png" % d[0], c, d[1], d[2])
			if kind == "board":
				world.interactables.add(c, "board", "{interact}: Fishing contest board")
		nodes.append(b)
		sign_cells.append(c)

func _isle(world: World) -> void:
	## Ferry posts at the pier head and on Gull Isle, plus the isle decor (IsleModel.decor).
	var sheet: Texture2D = load("res://assets/sprites/isle_props.png")
	var items: Array = IsleModel.decor()
	items.append({"kind": "ferry_post_home", "frame": 4, "cell": FerryModel.HARBOUR_POST})
	for p in items:
		var c: Vector2i = p["cell"]
		if ChunkGrid.chunk_of_cell(c) != chunk:
			continue
		var s := Sprite2D.new()
		s.texture = sheet
		s.region_enabled = true
		s.region_rect = Rect2(32.0 * int(p["frame"]), 0, 32, 32)
		s.offset = Vector2(0, -14)
		s.position = Vector2(c.x * 32 + 16, c.y * 32 + 28)
		_add(world, s)
		match String(p["kind"]):
			"ferry_post_home":
				world.interactables.add(c, "ferry", "{interact}: Ferry to Gull Isle ($%d return)" % FerryModel.FARE, {"outbound": true})
				sign_cells.append(c)
			"ferry_post":
				world.interactables.add(c, "ferry", "{interact}: Ferry back to Halden Harbour (paid)", {"outbound": false})
				sign_cells.append(c)
			"cairn":
				world.interactables.add(c, "cairn", "{interact}: Look at the old cairn")
				sign_cells.append(c)

const CIRCUIT_SPRITES := {
	"grandstand": ["grandstand", Vector2(150, 10), 72],
	"gantry": ["start_gantry", Vector2(6, 6), 56],
	"tyres": ["tyre_stack", Vector2(18, 10), 24],
	"flag": ["pit_flag", Vector2(6, 6), 40],
	"goal": ["goal_post", Vector2(30, 8), 40],
	"league": ["league_board", Vector2(28, 8), 44],
	"bikerack": ["bike_rack", Vector2(42, 8), 34],
	"streethoop": ["bball_hoop", Vector2(16, 8), 72],
}

func _circuit(world: World) -> void:
	## Halden circuit: kerbs, start line, props, the football pitch and its penalty spot (CircuitModel).
	if not CircuitModel.RECT.intersects(Rect2i(origin, Vector2i(WorldGen.SIZE, WorldGen.SIZE))):
		return
	var deco := CircuitDecals.new()
	deco.z_index = -9
	_add(world, deco)
	if ChunkGrid.chunk_of_cell(CircuitModel.PITCH_CELL) == chunk:
		var pit := Sprite2D.new()
		pit.texture = load("res://assets/sprites/football_pitch.png")
		pit.centered = false
		pit.position = Vector2(CircuitModel.PITCH_CELL) * 32.0
		pit.z_index = -9
		_add(world, pit)
	var dc: Vector2i = CircuitModel.PITCH_CELL + Vector2i(7, 2)
	if ChunkGrid.chunk_of_cell(dc) == chunk:
		nodes.append(world.make_prop("res://assets/sprites/pit_flag.png", dc, Vector2(6, 6), Vector2(0, -20)))   # make_prop already adds it
		world.interactables.add(dc + Vector2i(0, 1), "derby", "{interact}: Animal derby")
	for p in CircuitModel.props():
		var c: Vector2i = p["cell"]
		if ChunkGrid.chunk_of_cell(c) != chunk:
			continue
		var d: Array = CIRCUIT_SPRITES[String(p["kind"])]
		var tex: String = "res://assets/sprites/%s.png" % d[0]
		var b := world.make_prop(tex, c, d[1], Vector2(0, -float(d[2]) / 2.0))
		if String(p["kind"]) == "league":
			world.interactables.add(c, "league", "{interact}: Sunday League match day (round, table)")
		if String(p["kind"]) == "streethoop":
			world.interactables.add(c, "streethoop", "{interact}: Street hoops 3-on-3 (one money game a day)")
		if String(p["kind"]) == "bikerack":
			world.interactables.add(c, "bike", "{interact}: Bicycle criterium (3 laps, one paid race a day)")
		if String(p["kind"]) == "goal" and c == CircuitModel.GOAL_CELL:
			world.interactables.add(c, "pitch", "{interact}: Penalty shootout (5 kicks)")
		if String(p["kind"]) == "flag":
			world.interactables.add(c + Vector2i(0, 1), "driftboard", "{interact}: Drift leaderboard")
		nodes.append(b)
		sign_cells.append(c)

const YARD_SPRITES := {   # kind -> [sprite, body size, sprite height]
	"rocket": ["rocket", Vector2(30, 14), 176],
	"hangar": ["hangar", Vector2(168, 40), 128],
	"tank": ["fuel_tank", Vector2(34, 12), 64],
	"flood": ["floodlight", Vector2(8, 6), 88],
	"crates": ["yard_crates", Vector2(40, 10), 40],
}

func _vance_yard(world: World) -> void:
	## Vance Aerospace rocket yard (VanceYard): launch pad decal, razor-wire fence, the shut gate, rocket and props.
	if not VanceYard.RECT.intersects(Rect2i(origin, Vector2i(WorldGen.SIZE, WorldGen.SIZE))):
		return
	if ChunkGrid.chunk_of_cell(VanceYard.PAD.position) == chunk:
		var pad := Sprite2D.new()
		pad.texture = load("res://assets/sprites/launch_pad.png")
		pad.centered = false
		pad.position = Vector2(VanceYard.PAD.position) * 32.0
		pad.z_index = -9
		_add(world, pad)
	var r := VanceYard.RECT
	for c in VanceYard.fence_cells():
		if ChunkGrid.chunk_of_cell(c) != chunk:
			continue
		var side := (c.x == r.position.x or c.x == r.end.x - 1) and c.y != r.position.y and c.y != r.end.y - 1
		var b := world.make_prop("res://assets/sprites/%s.png" % ("yard_fence_v" if side else "yard_fence"), c,
			Vector2(8, 32) if side else Vector2(32, 8), Vector2(0, -20))
		nodes.append(b)
	if not VanceYard.gate_open(world.gate_done) and ChunkGrid.chunk_of_cell(VanceYard.GATE[1]) == chunk:
		var gb := world.make_prop("res://assets/sprites/yard_gate.png", VanceYard.GATE[1], Vector2(96, 8), Vector2(0, -16))
		gb.add_to_group("vance_gate")
		nodes.append(gb)
	for p in VanceYard.props():
		var c: Vector2i = p["cell"]
		if ChunkGrid.chunk_of_cell(c) != chunk:
			continue
		var d: Array = YARD_SPRITES[String(p["kind"])]
		var b2 := world.make_prop("res://assets/sprites/%s.png" % d[0], c, d[1], Vector2(0, -float(d[2]) / 2.0 + 4.0))
		if String(p["kind"]) == "flood":   # cold white floodlight pool, driven by main via the night_lights group
			var l := PointLight2D.new()
			l.texture = Lantern.light_texture()
			l.texture_scale = 3.2
			l.color = Color(0.85, 0.92, 1.0)
			l.position = Vector2(0, -70)
			l.energy = 0.0
			l.visible = false
			l.add_to_group("night_lights")
			b2.add_child(l)
		if String(p["kind"]) == "rocket":
			world.interactables.add(c + Vector2i(0, 1), "rocket", "{interact}: Look at the Vance rocket")
			sign_cells.append(c + Vector2i(0, 1))
		if String(p["kind"]) == "hangar":
			world.interactables.add(c + Vector2i(0, 1), "hangar", "{interact}: Break into the Vance hangar")
			sign_cells.append(c + Vector2i(0, 1))
		if String(p["kind"]) == "crates":
			var ci := YardHeist.crate_cells().find(c + Vector2i(0, 1))
			if ci >= 0:
				world.interactables.add(c + Vector2i(0, 1), "yardcrate", "{interact}: Search the Vance crate")
		nodes.append(b2)

func unload(world: World) -> void:
	for n in release(world):
		if is_instance_valid(n):
			n.queue_free()

func release(world: World) -> Array:
	## Forgets the chunk (props, prompts, decor, materials) at once and hands back its nodes, still alive, for the
	## caller to free: deleting thousands in one frame hitches, so World.stream_update frees them in batches.
	for c in layer_cells:
		world.layer.erase_cell(c)
	for n in nodes:
		if is_instance_valid(n) and n.has_meta("decor_cells"):
			world.forget_decor(n)
	for c in cells:
		world.props.erase(c)
		world.stumps.erase(c)
	if not flowers.is_empty():   # one pass: erase() per flower rescanned every flower in the world
		var mine := {}
		for s in flowers:
			mine[s] = true
		var kept := 0
		for s in world.flower_sprites:
			if not mine.has(s):
				world.flower_sprites[kept] = s
				kept += 1
		world.flower_sprites.resize(kept)
	for c in sign_cells:
		world.interactables.cells.erase(c)
	for c in tuft_cells:
		world.tufts_by_cell.erase(c)
	var mats := materials()
	world.chunk_mats = world.chunk_mats.filter(func(m): return m != null and not (m in mats))
	var out: Array = []
	out.append_array(nodes)   # untyped: a node may be freed elsewhere (gates) while it waits
	nodes.clear()
	return out

func materials() -> Array:
	## The ground shader material(s) of this chunk.
	var out: Array = []
	for n in nodes:
		if is_instance_valid(n) and n is ColorRect and n.material != null:
			out.append(n.material)
	return out
