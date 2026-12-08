class_name FreighterVisitView
extends Node2D
## The Starstead Freight ship calling at the home pad (rules: FreighterVisit). Watches for the morning after the
## standing orders earned, finds open ground beside the pad, and plays the landing, the unloading and the leaving.

signal said(msg: String)
signal sound(name: String, gain: float, pitch: float)
signal dust(at: Vector2, dir: Vector2, n: int)

const CRATE_REGIONS: Array[Rect2] = [Rect2(0, 0, 22, 32), Rect2(60, 0, 20, 32)]

var player: Player
var world: World
var town: TownView
var busy: Callable          # () -> bool: indoors, a window or a scene is up
var t := -1.0               # seconds into the visit; < 0 = none
var foot := Vector2.ZERO
var earned := 0
var day := 0
var _crates: Array[Sprite2D] = []
var _ground: Node2D         # shadow and dust ring, flat on the ground
var _ship: Node2D
var _hull: Sprite2D
var _body: CollisionShape2D
var _wait := 0.5            # also lets the physics space fill before the first look for room

func setup(p: Player, w: World, tv: TownView, busy_cb: Callable) -> FreighterVisitView:
	player = p
	world = w
	town = tv
	busy = busy_cb
	y_sort_enabled = true
	return self

func running() -> bool:
	return t >= 0.0

func _process(delta: float) -> void:
	if running():
		if GameState.clock.day != day:
			clear()
		else:
			advance(delta)
		return
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.5
	var f: FreightModel = GameState.freight
	if not FreighterVisit.due(f.last_night, f.visit_day, GameState.clock.day, GameState.clock.minutes):
		return
	if not ShipModel.site_open(GameState.story.done) or not FreighterVisit.near(player.position, ShipModel.base_px()) or busy.call():
		return
	start(f.last_night)

## Begins a visit if there is room beside the pad.
func start(amount: int) -> bool:
	var pad := Rect2(Vector2(ShipModel.RECT.position) * 32.0, Vector2(ShipModel.RECT.size) * 32.0)
	var avoid: Array = [pad, Rect2(pad.position + Vector2(0, -96), Vector2(pad.size.x, 96))]   # pad, rocket, crane, booth
	for b in town.buildings:
		var cell: Vector2i = b["cell"]
		avoid.append(Rect2(Vector2(cell) * 32.0 + Vector2(0, -44), Vector2(int(b["w"]) * 32, 116)))   # roof to doorstep
	if not town.paddock_cells.is_empty():   # not in among the animals
		var pen := Rect2(Vector2(town.paddock_cells[0]) * 32.0, Vector2(32, 32))
		for c in town.paddock_cells:
			pen = pen.merge(Rect2(Vector2(c) * 32.0, Vector2(32, 32)))
		avoid.append(pen)
	var spot := FreighterVisit.pick_spot(FreighterVisit.candidates(pad), player.position, avoid, _free)
	if spot == Vector2.INF:
		return false
	clear()
	foot = spot.round()
	earned = amount
	day = GameState.clock.day
	GameState.freight.visit_day = day
	t = 0.0
	_build()
	sound.emit("freight_spool", 0.6, 0.8)
	advance(0.0)
	return true

## True when nothing stands where the ship and its crates would go.
func _free(at: Vector2) -> bool:
	var r := FreighterVisit.ground_rect(at)
	var first := Vector2i((r.position / 32.0).floor())
	var last := Vector2i((r.end / 32.0).floor())
	for y in range(first.y, last.y + 1):
		for x in range(first.x, last.x + 1):
			var c := Vector2i(x, y)
			if x < 0 or y < 0 or x >= WorldGen.SIZE or y >= WorldGen.SIZE:
				return false
			if world.gen.tile_at(x, y) >= WorldGen.WATER_SHALLOW or world.gen.sdf_at(x, y) < 0.5:
				return false
			if GameState.farm.soil.has(c) or GameState.build.placed.has(c):
				return false
	var near_view := Rect2(at + Vector2(-48, -30), Vector2(96, 104))   # trunks that would hide it or poke through
	for c in world.props:
		var prop: Node2D = world.props[c]
		if prop.visible and near_view.has_point(prop.position):
			return false
	return _clear_of_bodies(r)

func _clear_of_bodies(r: Rect2) -> bool:
	var shape := RectangleShape2D.new()
	shape.size = r.size
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.transform = Transform2D(0.0, r.get_center())
	q.exclude = [player.get_rid()]
	return get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()

func _build() -> void:
	_ground = Node2D.new()
	_ground.position = foot
	_ground.z_index = -3
	_ground.draw.connect(_draw_ground)
	add_child(_ground)
	_ship = Node2D.new()   # y-sorted at its feet
	_ship.position = foot
	add_child(_ship)
	_hull = Sprite2D.new()
	_hull.texture = load("res://assets/sprites/freighter.png")
	_hull.hframes = _hull.texture.get_width() / 64
	_hull.centered = false
	_ship.add_child(_hull)
	var body := StaticBody2D.new()
	_body = CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(44, 12)
	_body.shape = rs
	_body.disabled = true
	body.position = Vector2(0, -8)
	body.add_child(_body)
	_ship.add_child(body)
	for i in FreighterVisit.crate_count(earned):
		var s := Sprite2D.new()
		s.texture = load("res://assets/sprites/moonship_crates.png")
		s.region_enabled = true
		s.region_rect = CRATE_REGIONS[i % 2]
		s.position = foot + FreighterVisit.crate_spot(i)
		s.offset = Vector2(0, -14)
		s.visible = false
		add_child(s)
		_crates.append(s)

func advance(delta: float) -> void:
	var before := t
	t += delta
	if FreighterVisit.over(t):
		clear()
		return
	if is_instance_valid(_ship):
		var h := FreighterVisit.height(t)
		_ship.position = foot + Vector2(FreighterVisit.shake(t), 0)
		_hull.frame = FreighterVisit.frame(t)
		_hull.position = Vector2(-32, -62 - roundf(h) + FreighterVisit.squat(t))
		_hull.modulate.a = FreighterVisit.ship_alpha(t)
		_ship.z_index = 20 if h > 10.0 else 0   # above the trees while it is in the air
		_ship.visible = t < FreighterVisit.GONE_AT
		# solid only while it stands there and nobody is in the way
		var parked := t >= FreighterVisit.TOUCH and t < FreighterVisit.LEAVE_AT
		if not parked:
			_body.disabled = true
		elif _body.disabled and player.position.distance_to(foot + Vector2(0, -8)) > 34.0:
			_body.disabled = false
		var downwash := (t < FreighterVisit.TOUCH or t > FreighterVisit.LEAVE_AT) and h < 60.0
		if downwash and int(t * 8.0) != int(before * 8.0):
			var side := 1.0 if int(t * 8.0) % 2 == 0 else -1.0
			dust.emit(foot + Vector2(10.0 * side, -2), Vector2(side, -0.15), 2)
	if before < FreighterVisit.TOUCH and t >= FreighterVisit.TOUCH:
		for p: Vector2 in LandingMath.ring_points(10, 30.0):
			dust.emit(foot + p * 0.7, p.normalized(), 3)
		sound.emit("tree_fall", 0.55, 0.8)
		said.emit(FreighterVisit.message(earned))
	if before < FreighterVisit.LEAVE_AT and t >= FreighterVisit.LEAVE_AT:
		sound.emit("freight_spool", 0.7, 1.0)
	var out := FreighterVisit.crates_out(t, _crates.size())
	for i in _crates.size():
		var s := _crates[i]
		if i < out and not s.visible:
			s.visible = true
			sound.emit("pickup", 0.5, 0.6 + 0.05 * i)
		s.offset.y = -14.0 - roundf(FreighterVisit.crate_drop(t - FreighterVisit.crate_time(i)))
		s.modulate.a = FreighterVisit.crate_alpha(t)
	_ground.queue_redraw()

func clear() -> void:
	t = -1.0
	_crates.clear()
	for n in get_children():
		n.queue_free()

func _draw_ground() -> void:
	if t < 0.0:
		return
	if t < FreighterVisit.GONE_AT:
		var sh := FreighterVisit.shadow(FreighterVisit.height(t))
		var k: float = sh["scale"]
		var a: float = sh["alpha"] * FreighterVisit.ship_alpha(t)
		_ground.draw_set_transform(Vector2(0, -3), 0.0, Vector2(k, k * 0.32))
		_ground.draw_circle(Vector2.ZERO, 31.0, Color(0.05, 0.07, 0.12, a))
		_ground.draw_set_transform(Vector2.ZERO)
	var since := t - FreighterVisit.TOUCH
	if since > 0.0 and since < 1.4:
		var ring := LandingMath.dust_ring(since, false)
		var pts := PackedVector2Array(LandingMath.ring_points(24, 18.0 + float(ring["radius"]) * 0.34))
		pts.append(pts[0])
		_ground.draw_polyline(pts, Color(0.88, 0.8, 0.62, 0.75 * float(ring["alpha"])), 3.0)
