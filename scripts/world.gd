class_name World
extends Node2D
## Builds the chunk: painted ground shader (from WorldGen data), invisible tile collision,
## y-sorted props (pines, oaks, bushes, rocks), water decor (lily pads, reeds, fish), a dock.

const PROP_TEX := {
	"pine": "res://assets/sprites/tree_pine.png",
	"oak": "res://assets/sprites/tree_oak.png",
	"rock": "res://assets/sprites/rock.png",
	"bush": "res://assets/sprites/bush.png",
}

var gen: WorldGen
var ground_mat: ShaderMaterial
var layer: TileMapLayer
var flower_sprites: Array = []
var stumps: Dictionary = {}  # cell -> Sprite2D shown while a tree is chopped
var props: Dictionary = {}  # cell -> StaticBody2D (trees and rocks; ResourceNodes-driven)
var planted: Dictionary = {}  # cell -> true: trees the player grew from seed (ForestryView)
var fish: Array[Node2D] = []
var lily_pads: Array[LilyPad] = []
var lanterns: Array[Lantern] = []
var reed_sprites: Array[Sprite2D] = []
var tuft_sprites: Array[Sprite2D] = []
var decor_by_cell: Dictionary = {}   # cell -> Array of flower/tuft sprites whose art sits on it
var covered: Dictionary = {}         # cells under tilled soil or a built piece (GroundCover)
var tufts_by_cell: Dictionary = {}   # world cell -> Sprite2D (homestead + streamed chunks): the scythe cuts them for hay
var _reed_push: Dictionary = {}
var _wake: Dictionary = {}   # plant -> Vector2(push, speed) while the wind of a passing vehicle moves it
var interactables := Interactables.new()
var stream: ChunkStream
signal chunk_built(ch: Vector2i)
signal chunk_dropped(ch: Vector2i)
var chunk_views: Dictionary = {}   # chunk -> ChunkView
var chunk_mats: Array = []
var player_ref: Node2D = null
var gates: Dictionary = {}           # StoryGate data, set by main
var gate_done: Dictionary = {}       # story steps done (same Dictionary object as GameState.story.done)
var gate_props: Array = []           # {node, region} barricades currently in the world
var nodes_ref: ResourceNodes = null   # set by main (World must not touch autoloads: tests compile it)
var season := 0
var region_id := ""
var _pending: ChunkView = null     # the chunk being built over several frames
var _pending_steps: Array[Callable] = []
var stream_ms := 0.0                 # time the last stream_update spent (read by --stream-bench)
var stream_sync := 0                 # chunks that had to be finished at once (start, teleport)
var stream_parts: Array = []         # [label, ms] for each piece of work in the last stream_update (--stream-bench)
var threaded_gen := not ("--sync-gen" in OS.get_cmdline_user_args())   # terrain on a worker (--sync-gen: A/B in --stream-bench)
var force_threaded := false          # tests: use the worker even though this World is not in the tree
var _last_px := Vector2.INF
var _heading := Vector2.ZERO         # last walking/driving direction, to prefetch one chunk further that way
const VIEW_CELLS := Vector2i(18, 12) # half the area that must exist right now around the player
const NEAR_CELLS := Vector2i(30, 22) # nearly in view: late terrain is then generated here, one a call, not all at once
const TRASH_PER_CALL := 100          # dropped-chunk nodes (with their children) freed per stream_update
var _trash: Array = []               # [{chunk, nodes}] of dropped chunks, already forgotten, still to be freed

func build(seed_value: int = 1) -> void:
	gen = WorldGen.new(seed_value)
	for y in range(ShipModel.RECT.position.y, ShipModel.RECT.end.y):   # the Moon rocket pad (Act 3) stays open from the start
		for x in range(ShipModel.RECT.position.x, ShipModel.RECT.end.x):
			gen.clear_cell(Vector2i(x, y))
	stream = ChunkStream.new(seed_value, gen)
	gen.stream_ref = stream
	y_sort_enabled = true
	_build_ground()
	_build_collision()
	for p in gen.trees:
		var tex: String = PROP_TEX[gen.tree_kinds[p]]
		props[p] = _prop(tex, p, Vector2(12, 8), Vector2(0, -48 + 4))
		var st := Sprite2D.new()
		st.texture = load("res://assets/sprites/stump.png")
		st.offset = Vector2(0, -10)
		st.visible = false
		st.name = "Stump"
		add_child(st)
		st.position = (props[p] as Node2D).position
		stumps[p] = st
		Outline.set_sway(prop_sprite(p), 2.0 if gen.tree_kinds[p] == "oak" else 1.4, p.x * 0.7 + p.y * 0.3)
	for p in gen.rocks:
		props[p] = _prop(PROP_TEX.rock, p, Vector2(24, 14), Vector2(0, -12))
	for p in gen.bushes:
		var bush := _prop(PROP_TEX.bush, p, Vector2(20, 8), Vector2(0, -12))
		Outline.set_sway(bush.get_child(0), 1.0, p.x + p.y)
	_build_water_decor()
	var deck := BridgeView.new()
	deck.setup(gen)
	add_child(deck)
	_build_reflections()
	_build_flowers()
	_build_stall()
	_build_lanterns()
	_build_dock_props()
	_build_world_wall()

static func _city_alpha(t: int, wc: Vector2i) -> float:
	if t == WorldGen.ASPHALT:
		return [0.0, 0.08, 0.16][CityModel.zebra(wc)]   # asphalt alpha also flags the zebra bar direction
	if WorldGen.is_road(t) and (CityModel.in_rect(wc) or HarbourModel.is_quay(wc) or VanceYard.is_yard(wc)):
		if HarbourModel.is_quay(wc):
			return 0.66   # big quay slabs and coping
		for p in CityModel.PLAZAS:
			if p.has_point(wc):
				return 0.58   # plaza stonework
		return 0.5
	return 1.0

static func data_image(g: WorldGen, pad: int = 0) -> Image:
	## (64+2*pad)^2 RGBA8: R = sdf mapped to 0..1 (0.5 = shore), G = path mask, B = dirt mask.
	## pad > 0 copies the neighbouring chunks' edge cells (via g.grid or the chunk's own stream) so the
	## linear filtering at a chunk edge sees the real neighbour instead of a clamped copy (no visible seam).
	var n := WorldGen.SIZE + 2 * pad
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var origin := ChunkGrid.origin_cell(g.chunk)
	for y in n:
		for x in n:
			var cx := x - pad
			var cy := y - pad
			var t: int
			var sd: float
			if cx >= 0 and cy >= 0 and cx < WorldGen.SIZE and cy < WorldGen.SIZE:
				t = g.tile_at(cx, cy)
				sd = g.sdf_at(cx, cy)
			elif g.stream_ref != null:
				t = g.stream_ref.tile_at(origin + Vector2i(cx, cy))
				sd = g.stream_ref.sdf_at(origin + Vector2i(cx, cy))
			else:
				t = g.tile_at(clampi(cx, 0, WorldGen.SIZE - 1), clampi(cy, 0, WorldGen.SIZE - 1))
				sd = g.sdf_at(clampi(cx, 0, WorldGen.SIZE - 1), clampi(cy, 0, WorldGen.SIZE - 1))
			var r := clampf(sd / 16.0 + 0.5, 0.0, 1.0)
			var pth := 1.0 if WorldGen.is_road(t) else 0.0
			var drt := 1.0 if t >= WorldGen.DIRT and t < WorldGen.DIRT + 3 else 0.0
			if t == WorldGen.ASPHALT:
				drt = [0.0, 0.5, 1.0][CityModel.lane(origin + Vector2i(cx, cy))]  # asphalt reuses B for the lane line
			img.set_pixel(x, y, Color(r, pth, drt, _city_alpha(t, origin + Vector2i(cx, cy))))  # alpha: 1 dirt path, 0.5 city sidewalk, 0 asphalt
	return img

func _build_ground() -> void:
	var rect := ColorRect.new()
	rect.size = Vector2(WorldGen.SIZE * 32, WorldGen.SIZE * 32)
	rect.z_index = -10
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/ground.gdshader")
	m.set_shader_parameter("puddle_tex", PuddleMath.texture())
	m.set_shader_parameter("data", ImageTexture.create_from_image(data_image(gen, 1)))
	m.set_shader_parameter("data_size", float(WorldGen.SIZE + 2))
	m.set_shader_parameter("data_pad", 1.0)
	m.set_shader_parameter("chunk_px", float(WorldGen.SIZE * 32))
	rect.material = m
	ground_mat = m
	add_child(rect)

func _build_collision() -> void:
	var ts := TileSet.new()
	ts.tile_size = Vector2i(32, 32)
	ts.add_physics_layer()
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/tiles/atlas.png")
	src.texture_region_size = Vector2i(32, 32)
	src.create_tile(Vector2i(WorldGen.WATER_DEEP, 0))
	ts.add_source(src, 0)
	var td := src.get_tile_data(Vector2i(WorldGen.WATER_DEEP, 0), 0)
	td.add_collision_polygon(0)
	td.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)]))
	layer = TileMapLayer.new()
	layer.tile_set = ts
	layer.visible = "--show-collision" in OS.get_cmdline_user_args()
	layer.modulate = Color(1, 0.2, 0.2, 0.45)  # the shader paints the ground; this layer only collides
	add_child(layer)
	# deep water: whole-tile collision; the shore band follows the painted contour (ShoreMath)
	for y in WorldGen.SIZE:
		for x in WorldGen.SIZE:
			var c := Vector2i(x, y)
			if WorldGen.is_water(gen.tile_at(x, y)) and not (c in gen.dock) and not gen.has_bridge(c) and gen.sdf_at(x, y) <= -2.5:
				layer.set_cell(c, 0, Vector2i(WorldGen.WATER_DEEP, 0))
	var rects := ShoreMath.blocked_rects(func(t: Vector2i) -> float: return gen.sdf_at(clampi(t.x, 0, WorldGen.SIZE - 1), clampi(t.y, 0, WorldGen.SIZE - 1)), WorldGen.SIZE, func(t: Vector2i) -> bool: return t in gen.dock or gen.has_bridge(t))
	var shore := StaticBody2D.new()
	for r in rects:
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = r.size
		cs.shape = rs
		cs.position = r.position + r.size * 0.5
		shore.add_child(cs)
		if "--show-collision" in OS.get_cmdline_user_args():
			var dr := ColorRect.new()
			dr.position = r.position
			dr.size = r.size
			dr.color = Color(1, 0.1, 0.1, 0.35)
			dr.z_index = 50
			add_child(dr)
	add_child(shore)

func _build_world_wall() -> void:
	## Sea wall around the whole 8x8 chunk world (the homestead is an interior chunk now).
	var wr := ChunkGrid.world_rect_px()
	var body := StaticBody2D.new()
	for r in [Rect2(wr.position.x - 64, wr.position.y - 64, wr.size.x + 128, 64), Rect2(wr.position.x - 64, wr.end.y, wr.size.x + 128, 64), Rect2(wr.position.x - 64, wr.position.y, 64, wr.size.y), Rect2(wr.end.x, wr.position.y, 64, wr.size.y)]:
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = r.size
		cs.shape = rs
		cs.position = r.position + r.size * 0.5
		body.add_child(cs)
	add_child(body)

func refresh_ground() -> void:
	## Re-upload the homestead ground data after tiles changed (village footpaths).
	if ground_mat != null:
		ground_mat.set_shader_parameter("data", ImageTexture.create_from_image(data_image(gen, 1)))

func cut_tuft(c: Vector2i) -> bool:
	## Scythe on a wild grass tuft: it disappears (grows back when its chunk is rebuilt / next session).
	if not tufts_by_cell.has(c):
		return false
	var s: Sprite2D = tufts_by_cell[c]
	if is_instance_valid(s) and not s.visible:
		return false   # hidden under soil or a floor
	tufts_by_cell.erase(c)
	if is_instance_valid(s):
		forget_decor(s)
		reed_sprites.erase(s)
		s.queue_free()
	return true

func make_prop(tex: String, cell: Vector2i, body: Vector2, off: Vector2) -> StaticBody2D:
	return _prop(tex, cell, body, off)

func register_prop(cell: Vector2i, body: StaticBody2D, _tree: bool) -> void:
	props[cell] = body

func prop_stump(cell: Vector2i, body: Node2D) -> Sprite2D:
	var st := Sprite2D.new()
	st.texture = load("res://assets/sprites/stump.png")
	st.offset = Vector2(0, -10)
	st.visible = false
	st.name = "Stump"
	add_child(st)
	st.position = body.position
	stumps[cell] = st
	return st

func _prop(tex: String, cell: Vector2i, body: Vector2, off: Vector2) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.position = Vector2(cell) * 32.0 + Vector2(16, 28)
	var s := Sprite2D.new()
	s.texture = load(tex)
	s.offset = off
	b.add_child(s)
	b.add_child(make_shadow(s.texture.get_width() * 0.7))
	var c := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = body
	c.shape = rs
	b.add_child(c)
	add_child(b)
	return b

func is_tree(cell: Vector2i) -> bool:
	return gen.trees.has(cell) or planted.has(cell)

func prop_sprite(cell: Vector2i) -> Sprite2D:
	return props[cell].get_child(0) if props.has(cell) else null

func _build_water_decor() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = gen.seed_value + 5
	var lily := load("res://assets/sprites/lily_pads.png")
	for c in gen.lilies:
		for k in r.randi_range(1, 3):
			var s := LilyPad.new()
			s.texture = lily
			s.region_enabled = true
			s.region_rect = Rect2(16 * r.randi_range(0, 3), 0, 16, 16)
			s.base = Vector2(c) * 32.0 + Vector2(r.randf_range(6, 26), r.randf_range(6, 26)).round()
			s.position = s.base
			s.phase = r.randf_range(0.0, TAU)
			lily_pads.append(s)
			s.z_index = -5
			add_child(s)
	var reed := load("res://assets/sprites/reeds.png")
	for c in gen.reeds:
		var s := Sprite2D.new()
		s.texture = reed
		s.flip_h = r.randf() < 0.5
		s.position = Vector2(c) * 32.0 + Vector2(16 + r.randi_range(-6, 6), 12)
		Outline.set_sway(s, 2.0, c.x * 1.3 + c.y)
		add_child(s)
		reed_sprites.append(s)
	var tuft := load("res://assets/sprites/grass_tuft.png")
	for c in gen.tufts:
		var s := Sprite2D.new()
		s.texture = tuft
		s.flip_h = r.randf() < 0.5
		s.position = Vector2(c) * 32.0 + Vector2(r.randi_range(6, 26), r.randi_range(14, 28))
		Outline.set_sway(s, 1.5, c.x * 0.9 + c.y)
		s.z_index = -3
		add_child(s)
		tuft_sprites.append(s)
		add_decor(s, GroundCover.TUFT_ART)
		tufts_by_cell[c] = s
		reed_sprites.append(s)  # tufts part around the walker too (ReedMath)
	if gen.dock.size() > 0:
		var a: Vector2i = gen.dock[0]
		var b: Vector2i = gen.dock[gen.dock.size() - 1]
		var left := mini(a.x, b.x)
		var d := Sprite2D.new()
		d.texture = load("res://assets/sprites/dock.png")
		d.centered = false
		var into_land := 10 if b.x < a.x else -10  # overlap the bank so the dock reads as attached
		d.position = Vector2(left * 32 + into_land, a.y * 32 - 24)
		d.z_index = -4
		add_child(d)
		# soft shadow of the planks cast on the water below (dark silhouette, offset south)
		var ds := Sprite2D.new()
		ds.texture = d.texture
		ds.centered = false
		ds.position = d.position + Vector2(4, 14)
		ds.modulate = Color(0.0, 0.12, 0.18, 0.38)
		ds.z_index = -5
		ds.add_to_group("sun_shadows_off")
		add_child(ds)
	# fish shadows swimming in deeper water
	var fish_tex := load("res://assets/sprites/fish.png")
	var spots: Array[Vector2i] = []
	for y in WorldGen.SIZE:
		for x in WorldGen.SIZE:
			if gen.sdf_at(x, y) < -1.2:
				spots.append(Vector2i(x, y))
	for i in mini(14, spots.size()):
		var f := FishShadow.new()
		f.setup(fish_tex, gen, spots[r.randi() % spots.size()], r.randi())
		add_child(f)
		fish.append(f)

var _hole_hidden: Array = []   # reeds/tufts/flowers hidden because an open ice hole lies under them

func hide_over_holes(centres: Array) -> void:
	## Keeps props off open ice holes (IceMath.hidden_by_hole); shows them again once the holes refreeze.
	for s in _hole_hidden:
		if is_instance_valid(s):
			s.visible = true
	_hole_hidden.clear()
	for s in reed_sprites:
		if is_instance_valid(s) and s.visible and IceMath.hidden_by_hole(s.position, centres):
			s.visible = false
			_hole_hidden.append(s)

var flecks: WakeFlecks
var _petal_colours: Array = []

## Petal colour of a flower frame (the brightest saturated pixel), or a grass blade for tufts and reeds.
func _fleck_colour(s: Sprite2D) -> Color:
	if not s.get_meta("flower", false):
		return SeasonMath.ground_mul(season) * Color(0.56, 0.74, 0.26)
	if _petal_colours.is_empty():
		var img: Image = s.texture.get_image()
		var w := img.get_width() / s.hframes
		for fr in s.hframes:
			var best := Color.WHITE
			var seen := {}
			var most := 0
			for y in img.get_height():
				for x in w:   # the colour that covers most of the bloom (not the outline, stem or leaves)
					var c := img.get_pixel(fr * w + x, y)
					if c.a < 0.9 or c.v < 0.6 or (c.h > 0.19 and c.h < 0.45 and c.s > 0.25):
						continue
					seen[c] = int(seen.get(c, 0)) + 1
					if int(seen[c]) > most:
						most = int(seen[c])
						best = c
			_petal_colours.append(best)
	return _petal_colours[s.frame]

func part_reeds(walker: Vector2, dt: float, mover_vel := Vector2.ZERO) -> void:
	## Reeds, tufts and flowers near the walker bend away and spring back (ReedMath); a fast car or mount
	## (mover_vel) also blows them aside and leaves them swinging. Only those in range or still moving are touched.
	var fast := mover_vel.length() > ReedMath.WAKE_MIN_SPEED
	for s in reed_sprites:
		var cur: float = _reed_push.get(s, 0.0)
		var d := s.position - walker
		var tgt := 0.0
		if absf(d.x) < 24.0 and absf(d.y) < 24.0:
			tgt = ReedMath.bend(s.position, walker)
		var wake := 0.0
		if fast and absf(d.x) < 100.0 and absf(d.y) < 100.0:
			wake = ReedMath.wake_target(s.position, walker, mover_vel)
		var swing: Vector2 = _wake.get(s, Vector2.ZERO)
		if tgt == 0.0 and cur == 0.0 and wake == 0.0 and swing == Vector2.ZERO:
			continue
		cur = ReedMath.ease_to(cur, tgt, dt)
		if wake != 0.0 and swing == Vector2.ZERO and s.visible:
			if flecks == null:
				flecks = WakeFlecks.new()
				add_child(flecks)
			flecks.burst(s.position + Vector2(0, -2), wake, mover_vel, _fleck_colour(s), 4 if s.get_meta("flower", false) else 2)
		if wake != 0.0 or swing != Vector2.ZERO:
			swing = ReedMath.wake_step(swing.x, swing.y, wake, dt)
			if swing == Vector2.ZERO:
				_wake.erase(s)
			else:
				_wake[s] = swing
		_reed_push[s] = cur
		(s.material as ShaderMaterial).set_shader_parameter("push", cur + swing.x)

func sync_props(nodes: ResourceNodes, only: Array = []) -> void:
	## Shows/hides prop sprites and collision to match ResourceNodes state (all props, or just the cells in `only`).
	for cell in (props if only.is_empty() else only):
		if not props.has(cell):
			continue
		var b: StaticBody2D = props[cell]
		var solid := nodes.is_solid(cell)
		b.visible = solid
		b.get_child(2).set_deferred("disabled", not solid)
		if stumps.has(cell):
			(stumps[cell] as Sprite2D).visible = not solid and nodes.nodes.has(cell)

var wet := 0.0

var _wind := Vector2.ZERO

func set_wind(w: Vector2) -> void:
	## Storm wind bends every swaying prop downwind (prop shader global).
	if w.distance_to(_wind) < 0.02:
		return
	_wind = w
	RenderingServer.global_shader_parameter_set("prop_wind", w)

func set_wet(w: float) -> void:
	## Rain on the city asphalt (ground shader "wet"): only pushes to the materials when it changes noticeably.
	if absf(w - wet) < 0.02:
		return
	wet = w
	var mats: Array = chunk_mats.duplicate()
	if ground_mat != null:
		mats.append(ground_mat)
	for gm in mats:
		gm.set_shader_parameter("wet", wet)

func set_season(season: int) -> void:
	## Seasonal grass colours (shader), leaf colours on trees/bushes, flowers hidden in winter.
	self.season = season
	var mats: Array = chunk_mats.duplicate()
	if ground_mat != null:
		mats.append(ground_mat)
	var m := SeasonMath.ground_mul(season)
	for gm in mats:
		gm.set_shader_parameter("season_mul", Vector3(m.r, m.g, m.b))
		gm.set_shader_parameter("season_frost", SeasonMath.ground_frost(season))
	for ch in get_children():
		if ch is StaticBody2D and ch.get_child_count() > 0 and ch.get_child(0) is Sprite2D:
			var spr := ch.get_child(0) as Sprite2D
			if spr.texture != null:
				var k := SeasonMath.kind_of(spr.texture.resource_path)
				if k != "":
					_wear_season(spr, season)
					var c := SeasonMath.tree_tint(season, k)
					spr.modulate = Color(c.r, c.g, c.b, spr.modulate.a)
	for f in flower_sprites:
		_show_decor(f)

func _wear_season(spr: Sprite2D, p_season: int) -> void:
	var want := SeasonMath.tree_texture(p_season, spr.texture.resource_path)
	if want != spr.texture.resource_path:
		spr.texture = load(want)

# --- ground decor under soil and floors ---
func add_decor(s: Sprite2D, art: Rect2, flower: bool = false) -> void:
	var cells := GroundCover.cells_under(s.position, art)
	s.set_meta("decor_cells", cells)
	s.set_meta("flower", flower)
	for c in cells:
		if not decor_by_cell.has(c):
			decor_by_cell[c] = []
		decor_by_cell[c].append(s)
	_show_decor(s)

func forget_decor(s: Sprite2D) -> void:
	for c in s.get_meta("decor_cells", []):
		if decor_by_cell.has(c):
			decor_by_cell[c].erase(s)
			if decor_by_cell[c].is_empty():
				decor_by_cell.erase(c)

func cover_decor(soil: Dictionary, placed: Dictionary) -> void:
	## Called every frame: only sprites on cells whose cover changed are touched.
	var now := GroundCover.covered_cells(soil, placed)
	var diff := GroundCover.changed(covered, now)
	covered = now
	for c in diff:
		for s in decor_by_cell.get(c, []):
			_show_decor(s)

func _show_decor(s: Sprite2D) -> void:
	var in_season := not bool(s.get_meta("flower", false)) or SeasonMath.flowers_visible(season)
	s.visible = in_season and not GroundCover.is_hidden(s.get_meta("decor_cells", []), covered)

static func make_shadow(width: float) -> Sprite2D:
	## Soft oval drop shadow under a prop/character (drawn above ground, below sprites).
	var sh := Sprite2D.new()
	sh.texture = load("res://assets/sprites/shadow.png")
	sh.scale = Vector2(width / 32.0, maxf(1.0, width / 48.0)).round() if width > 40 else Vector2(1, 1)
	sh.position = Vector2(0, 2)
	sh.z_index = -3
	sh.add_to_group("sun_shadows")
	sh.set_meta("base_scale", sh.scale)
	sh.set_meta("base_pos", sh.position)
	return sh

static func apply_sun(tree: SceneTree, minutes: float) -> void:
	## Leans and stretches every drop shadow to the sun (ShadowMath), fading them at night.
	var dx := ShadowMath.offset_x(minutes)
	var st := ShadowMath.stretch(minutes)
	var a := ShadowMath.strength(minutes)
	for n in tree.get_nodes_in_group("building_shadows"):
		n.set_sun(minutes)   # BuildingShadow or BuildShadows
	for n in tree.get_nodes_in_group("sun_shadows"):
		var sh := n as Sprite2D
		if sh == null or not sh.has_meta("base_scale"):
			continue
		var bs: Vector2 = sh.get_meta("base_scale")
		var bp: Vector2 = sh.get_meta("base_pos")
		var w := bs.x * 32.0
		sh.scale = Vector2(bs.x * st, bs.y)
		sh.position = Vector2(bp.x + roundf(dx * clampf(w / 40.0, 0.35, 1.6)), bp.y)
		sh.modulate.a = a

func stall_cell() -> Vector2i:
	return _stall_cell()

func _stall_cell() -> Vector2i:
	## Nearest dry, empty 2-wide spot 4-9 tiles from the spawn dock.
	var from := Vector2i(32, 32)
	if gen.dock.size() > 1:
		var d0: Vector2i = gen.dock[0]
		var d1: Vector2i = gen.dock[1]
		from = d0 - (d1 - d0)
	for r in range(4, 10):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := from + Vector2i(dx, dy)
				var ok := true
				for k in 2:
					var q := c + Vector2i(k, 0)
					if q.x < 1 or q.y < 2 or q.x >= WorldGen.SIZE - 1 or q.y >= WorldGen.SIZE - 1:
						ok = false
					elif gen.sdf_at(q.x, q.y) < 2.5 or gen.tile_at(q.x, q.y) >= WorldGen.PATH or q in gen.trees or q in gen.rocks or q in gen.bushes:
						ok = false
				if ok:
					return c
	return Vector2i(-1, -1)

func _build_stall() -> void:
	var c := _stall_cell()
	if c.x < 0:
		return
	var b := _prop("res://assets/sprites/stall.png", c, Vector2(56, 10), Vector2(0, -28))
	b.position = Vector2(c.x * 32 + 32, c.y * 32 + 30)
	props.erase(c)  # not a ResourceNodes prop
	interactables.add(c, "shop", "{interact}: Shop")
	interactables.add(c + Vector2i(1, 0), "shop", "{interact}: Shop")
	TradeBoards.add_home(self, c)

var clutter: Array[Vector2] = []   # dock props and lantern feet: crows do not stand on them

## Clear dry ground for a bird: no water, dock or clutter.
func open_ground(p: Vector2) -> bool:
	var cell := Vector2i((p / 32.0).floor())
	if gen.tile_at(cell.x, cell.y) >= WorldGen.WATER_SHALLOW or cell in gen.dock or gen.sdf_at(cell.x, cell.y) < 0.8:
		return false
	return clutter.all(func(q: Vector2) -> bool: return absf(p.x - q.x) > 16.0 or p.y < q.y - 30.0 or p.y > q.y + 8.0)

func _build_dock_props() -> void:
	## Working-quay clutter on the land beside the spawn dock: crates, barrel, rope, drying rack, basket, net, bollard.
	if gen.dock.size() < 2:
		return
	var d0: Vector2i = gen.dock[0]
	var d1: Vector2i = gen.dock[1]
	var dir := d1 - d0
	var land := d0 - dir
	var back := Vector2(-dir.x, 0.0)   # away from the water along the dock axis
	var sheet: Texture2D = load("res://assets/sprites/dock_props.png")
	# frame, offset in cells from the landing cell (along back / across)
	var spec := [[1, 0.9, -1.0], [0, 0.5, -0.3], [3, 1.6, 1.3], [4, 0.7, 1.4], [5, 2.2, -1.2], [2, 0.0, 0.9], [6, -0.2, -0.95]]
	for sp in spec:
		var pos := (Vector2(land) + Vector2(0.5, 0.5) + back * float(sp[1]) + Vector2(0.0, float(sp[2]))) * 32.0
		var cell := Vector2i(floori(pos.x / 32.0), floori(pos.y / 32.0))
		if gen.sdf_at(cell.x, cell.y) < 1.2 or cell in gen.trees or cell in gen.rocks or cell in gen.bushes:
			continue
		var sp2 := Sprite2D.new()
		sp2.texture = sheet
		sp2.region_enabled = true
		sp2.region_rect = Rect2(32.0 * int(sp[0]), 0, 32, 32)
		sp2.offset = Vector2(0, -14)
		sp2.position = Vector2(pos.x, pos.y + 8.0)
		add_child(sp2)
		clutter.append(sp2.position)

func _build_lanterns() -> void:
	## Lantern posts: one each side of the dock landing and one by the stall.
	var spots: Array[Vector2] = []
	if gen.dock.size() > 1:
		var d0: Vector2i = gen.dock[0]
		var d1: Vector2i = gen.dock[1]
		var land := d0 - (d1 - d0)
		spots.append((Vector2(land) + Vector2(0.5, 1.9)) * 32.0)
		spots.append((Vector2(land) + Vector2(0.5, -0.9)) * 32.0)
	var sc := _stall_cell()
	if sc.x >= 0:
		spots.append(Vector2(sc.x * 32 + 70, sc.y * 32 + 30))
	for i in spots.size():
		var l := Lantern.new()
		l.position = spots[i]
		l.phase = float(i) * 2.1
		add_child(l)
		clutter.append(l.position)
		lanterns.append(l)

func set_lamps(k: float) -> void:
	for l in lanterns:
		l.strength = k

# --- water reflections + dock foam (graphics pass) ---
var reflections: Array = []  # ShoreReflection nodes of the homestead
var foam: Node2D

func _build_reflections() -> void:
	## Wavering mirror images of trees, rocks and bushes that stand within two cells of water to the south.
	var all := {}
	for list in [gen.trees, gen.rocks, gen.bushes]:
		for p in list:
			all[p] = true
	for p in all:
		if not props.has(p) or ShoreReflection.water_row(gen, p) == 0:
			continue
		var src: Sprite2D = prop_sprite(p)
		if src == null:
			continue
		var r := ShoreReflection.make(props[p], src, ground_mat, float(p.x) * 1.7 + float(p.y))
		(props[p] as Node).add_child(r)
		reflections.append(r)
	if gen.dock.size() > 0:
		foam = DockFoam.new()
		var a: Vector2i = gen.dock[0]
		var b: Vector2i = gen.dock[gen.dock.size() - 1]
		var left := mini(a.x, b.x)
		var into_land := 10 if b.x < a.x else -10
		foam.position = Vector2(left * 32 + into_land, a.y * 32 - 24)
		foam.z_index = -3
		add_child(foam)

var _forage_cells: Array = []

## Open meadow cells on the home chunk where wild finds may lie (WildForage): dry grass, off paths, clear of props.
func forage_cells() -> Array:
	if _forage_cells.is_empty() and gen != null:
		var dry := {}
		for y in WorldGen.SIZE:
			for x in WorldGen.SIZE:
				var c := Vector2i(x, y)
				if not WorldGen.is_water(gen.tile_at(x, y)) or gen.bridge.has(c) or c in gen.dock:
					dry[c] = true
		var reach := RegionForage.walkable(dry, WorldGen.SIZE, RegionForage.ISLET_MAX)
		for y in range(2, WorldGen.SIZE - 2):
			for x in range(2, WorldGen.SIZE - 2):
				var c := Vector2i(x, y)
				if gen.sdf_at(x, y) < 2.2 or gen.tile_at(x, y) >= WorldGen.PATH or c in gen.trees or c in gen.rocks or c in gen.bushes or c in gen.dock:
					continue
				if WildForage.near_home(c) and reach.has(c):
					_forage_cells.append(c)
	return _forage_cells

func _build_flowers() -> void:
	## Clustered meadow flowers: low-frequency noise picks patches, each patch leans to one or two colours.
	var noise := FastNoiseLite.new()
	noise.seed = gen.seed_value * 31 + 7
	noise.frequency = 0.09
	var hue := FastNoiseLite.new()
	hue.seed = gen.seed_value * 17 + 3
	hue.frequency = 0.05
	var r := RandomNumberGenerator.new()
	r.seed = gen.seed_value + 99
	var tex := load("res://assets/sprites/flowers.png")
	var count := 0
	for y in range(2, WorldGen.SIZE - 2):
		for x in range(2, WorldGen.SIZE - 2):
			var c := Vector2i(x, y)
			if gen.sdf_at(x, y) < 2.2 or gen.tile_at(x, y) >= WorldGen.PATH or c in gen.trees or c in gen.rocks or c in gen.bushes or c in gen.dock:
				continue
			if noise.get_noise_2d(x, y) < 0.18 or r.randf() > 0.38:
				continue
			var s := Sprite2D.new()
			s.texture = tex
			s.hframes = 6
			var base := int(clampf((hue.get_noise_2d(x, y) + 1.0) * 3.0, 0.0, 5.0))
			s.frame = base if r.randf() < 0.75 else r.randi_range(0, 5)
			s.flip_h = r.randf() < 0.5
			s.offset = Vector2(0, -7)
			s.position = Vector2(c) * 32.0 + Vector2(r.randi_range(6, 26), r.randi_range(12, 28))
			Outline.set_sway(s, 1.2, float(x) * 0.9 + float(y))
			s.z_index = -3
			add_child(s)
			flower_sprites.append(s)
			add_decor(s, GroundCover.FLOWER_ART, true)
			reed_sprites.append(s)  # flowers bend away from the walker like tufts
			count += 1
			if count >= 520:
				return

func stream_update(player_px: Vector2) -> void:
	## Keeps the 3x3 chunks around the player built and drops chunks beyond 2. While walking or driving the work
	## is spread out: one small step per call (ONE build step; terrain comes from a worker, see uses_worker), at most one
	## chunk dropped. A chunk that is already near the screen (game start, teleport) is finished at once.
	var t0 := Time.get_ticks_usec()
	stream_parts.clear()
	stream.main_events.clear()
	var threaded := uses_worker()
	if threaded:
		stream.collect()
	if not _trash.is_empty():
		var d0 := Time.get_ticks_usec()
		_free_trash(TRASH_PER_CALL)
		_part("trash", d0)
	var center := ChunkGrid.chunk_of_pos(player_px)
	var loaded: Array = chunk_views.keys()
	loaded.append(ChunkGrid.HOME)
	if _pending != null:
		loaded.append(_pending.chunk)
	for ch in ChunkGrid.to_unload(loaded, center):
		if chunk_views.has(ch):
			var u0 := Time.get_ticks_usec()
			_trash.append({"chunk": ch, "nodes": (chunk_views[ch] as ChunkView).release(self)})
			chunk_views.erase(ch)
			chunk_dropped.emit(ch)
			_part("unload", u0)
			break
		if _pending != null and _pending.chunk == ch:
			_trash.append({"chunk": ch, "nodes": _pending.release(self)})
			_pending = null
			break
	var urgent := urgent_chunks(player_px)
	var did_sync := false
	for ch in urgent:
		if ch == ChunkGrid.HOME or chunk_views.has(ch):
			continue
		if _pending == null or _pending.chunk != ch:
			_finish_pending()
			_start_chunk(ch)
		_finish_pending()
		stream_sync += 1
		did_sync = true
	if not did_sync:
		if _pending != null:
			_run_step()
		else:
			var want := ChunkGrid.to_load(loaded, center)
			if threaded:
				_nearest_first(want, player_px)
			if not want.is_empty():
				var g0 := Time.get_ticks_usec()
				if threaded and not _has_terrain(want[0]) and not (want[0] in urgent_chunks(player_px, NEAR_CELLS)):
					pass   # the worker has time to deliver it
				elif _prewarm_one(want[0]):
					_part("gen", g0)
				else:
					_start_chunk(want[0])
					_part("start", g0)
	if threaded:
		var p0 := Time.get_ticks_usec()
		if _prefetch_next(player_px, center, loaded):
			_part("prefetch", p0)
	stream_parts.append_array(stream.main_events)
	stream_ms = (Time.get_ticks_usec() - t0) / 1000.0

func uses_worker() -> bool:
	## Only a live World prefetches: tests and tools that drive stream_update in a tight loop stay synchronous.
	return threaded_gen and (force_threaded or is_inside_tree())

func _has_terrain(ch: Vector2i) -> bool:
	for n in ChunkGrid.window(ch):
		if not stream.gens.has(n):
			return false
	return true

static func _nearest_first(list: Array[Vector2i], px: Vector2) -> void:
	## Orders by distance from the player to the chunk's edge: the one that will be on screen soonest leads.
	var side := float(ChunkGrid.CELLS * ChunkGrid.TILE)
	var dist := func(ch: Vector2i) -> float:
		var o := Vector2(ChunkGrid.origin_cell(ch)) * ChunkGrid.TILE
		return px.distance_squared_to(px.clamp(o, o + Vector2(side, side)))
	list.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da: float = dist.call(a)
		var db: float = dist.call(b)
		return da < db if da != db else (a.y * ChunkGrid.GRID + a.x) < (b.y * ChunkGrid.GRID + b.x))

func _prefetch_next(player_px: Vector2, center: Vector2i, loaded: Array) -> bool:
	## Feeds the idle worker, most urgent first: terrain for the next chunk to build, then the two-ring around the
	## player (what the 3x3 views read), then the same around the chunk ahead.
	var moved := player_px - _last_px if _last_px != Vector2.INF else Vector2.ZERO
	_last_px = player_px
	if moved.length() > 0.5 and moved.length() < 256.0:   # a teleport is not a heading
		_heading = moved.normalized()
	if stream.pending_jobs() >= ChunkStream.MAX_JOBS:
		return false
	var wants: Array = []
	var next := ChunkGrid.to_load(loaded, center)
	_nearest_first(next, player_px)
	if not next.is_empty():
		wants.append_array(ChunkGrid.window(next[0]))
	wants.append_array(ChunkGrid.window(center, 2))
	wants.append_array(ChunkGrid.window(ChunkGrid.chunk_of_pos(player_px + _heading * float(ChunkGrid.CELLS * ChunkGrid.TILE)), 2))
	for ch in wants:
		if stream.prefetch(ch):
			return true
	return false

func _exit_tree() -> void:
	if stream != null:
		stream.shutdown()   # no task may outlive the scene (quit, reload)

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and stream != null:
		stream.shutdown()

static func urgent_chunks(player_px: Vector2, half: Vector2i = VIEW_CELLS) -> Array[Vector2i]:
	## Chunks that touch the area on or just beyond the screen.
	var out: Array[Vector2i] = []
	var c := Vector2i(floori(player_px.x / 32.0), floori(player_px.y / 32.0))
	for dy in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var ch := ChunkGrid.chunk_of_cell(c + Vector2i(dx, dy) * half)
			if ChunkGrid.in_world(ch) and not (ch in out):
				out.append(ch)
	return out

func _prewarm_one(ch: Vector2i) -> bool:
	## Generates at most one missing terrain of `ch` and its neighbours (the ground image reads their edges).
	for n in ChunkGrid.window(ch):
		if not stream.gens.has(n):
			stream.gen_for(n)
			return true
	return false

func trash_count() -> int:
	var n := 0
	for t in _trash:
		n += (t["nodes"] as Array).size()
	return n

func _free_trash(budget: int) -> void:
	while budget > 0 and not _trash.is_empty():
		var list: Array = _trash[0]["nodes"]
		if list.is_empty():
			_trash.pop_front()
			continue
		var n = list.pop_back()
		if is_instance_valid(n):
			(n as Node).queue_free()
		budget -= 1
	if not _trash.is_empty() and (_trash[0]["nodes"] as Array).is_empty():
		_trash.pop_front()

func _flush_trash(ch: Vector2i) -> void:
	## A chunk about to be rebuilt (teleport back) must not overlap its own old nodes.
	for i in range(_trash.size() - 1, -1, -1):
		if _trash[i]["chunk"] == ch:
			for n in _trash[i]["nodes"]:
				if is_instance_valid(n):
					(n as Node).queue_free()
			_trash.remove_at(i)

func _start_chunk(ch: Vector2i) -> void:
	_flush_trash(ch)
	_pending = ChunkView.new()
	_pending_steps = _pending.build_steps(self, stream.gen_for(ch))
	_pending.step_count = _pending_steps.size()

func _finish_pending() -> void:
	while _pending != null:
		_run_step()

func _part(label: String, from_usec: int) -> void:
	stream_parts.append([label, (Time.get_ticks_usec() - from_usec) / 1000.0])

func _run_step() -> void:
	var s0 := Time.get_ticks_usec()
	if not _pending_steps.is_empty():
		var label := "step%d" % (_pending.step_count - _pending_steps.size())
		(_pending_steps.pop_front() as Callable).call()
		_part(label, s0)
		return
	var v := _pending   # last step: hand the finished chunk over
	_pending = null
	chunk_views[v.chunk] = v
	_dress_chunk(v)
	chunk_built.emit(v.chunk)
	_part("handover", s0)

func _dress_chunk(v: ChunkView) -> void:
	## Season colours and chopped/mined state for a finished chunk only (a whole-world set_season + sync_props
	## here cost up to 38 ms). Grown trees are included: one planted since the last season change gets its tint here.
	var m := SeasonMath.ground_mul(season)
	for gm in v.materials():
		gm.set_shader_parameter("season_mul", Vector3(m.r, m.g, m.b))
		gm.set_shader_parameter("season_frost", SeasonMath.ground_frost(season))
	var bodies: Array = v.nodes.duplicate()
	for c in planted:
		if props.has(c):
			bodies.append(props[c])
	for n in bodies:
		if is_instance_valid(n) and n is StaticBody2D and n.get_child_count() > 0 and n.get_child(0) is Sprite2D:
			var spr := n.get_child(0) as Sprite2D
			if spr.texture != null:
				var k := SeasonMath.kind_of(spr.texture.resource_path)
				if k != "":
					_wear_season(spr, season)
					var tint := SeasonMath.tree_tint(season, k)
					spr.modulate = Color(tint.r, tint.g, tint.b, spr.modulate.a)
	if nodes_ref != null:
		var cells: Array = v.cells.duplicate()
		cells.append_array(planted.keys())
		if not cells.is_empty():
			sync_props(nodes_ref, cells)

func refresh_gate_props() -> void:
	## Remove barricades whose region the story has opened.
	for i in range(gate_props.size() - 1, -1, -1):
		var gp: Dictionary = gate_props[i]
		var n: Node = gp["node"]
		if not is_instance_valid(n):
			gate_props.remove_at(i)
		elif StoryGate.lock_message(gates, str(gp["region"]), gate_done) == "":
			n.queue_free()
			gate_props.remove_at(i)

func region_now(player_px: Vector2) -> Dictionary:
	return stream.region_at(ChunkGrid.chunk_of_pos(player_px))
