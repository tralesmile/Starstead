class_name LeafView
extends Node2D
## Autumn on the wind (LeafMath): leaves shaken from the crowns near you, some feathery seeds, and a few drifting in
## from upwind. This node draws the litter and the shadows under people and props; a child draws what is in the air.

const MAX := 80
const AUTUMN := 2
const COLOURS := [Color(0.98, 0.80, 0.24), Color(1.0, 0.50, 0.08), Color(0.84, 0.21, 0.07), Color(0.60, 0.32, 0.12)]
const REACH := Vector2(220, 160)      # crowns this close to you shed
const KEEP := Vector2(320, 220)       # further off a leaf is forgotten
## Each shape is rows of [x, y, width, shade]: 0 body, 1 lit edge, 2 dark vein / stalk.
const SHAPES := [
	[[-1, -2, 3, 1], [-3, -1, 6, 0], [-2, 0, 5, 0], [-1, 1, 2, 0], [-3, -1, 1, 1], [-1, 0, 3, 2], [2, 1, 1, 2]],   # flat
	[[0, -3, 3, 1], [-1, -2, 4, 0], [-2, -1, 4, 0], [-2, 0, 3, 0], [1, -2, 1, 2], [0, -1, 1, 2], [-1, 0, 1, 2], [-3, 1, 1, 2]],   # tilted /
	[[-2, -1, 5, 1], [-1, 0, 4, 0], [3, -1, 1, 2], [-3, 0, 1, 2]],                                                  # edge on
	[[-3, -3, 3, 1], [-3, -2, 4, 0], [-2, -1, 4, 0], [-1, 0, 3, 0], [-2, -2, 1, 2], [-1, -1, 1, 2], [0, 0, 1, 2], [2, 1, 1, 2]],     # tilted \
]

var world: World
var leaves: Array = []
var season := 0
var day := 1
var rain := 0.0
var focus := Vector2.ZERO
var mover_vel := Vector2.ZERO
var driving := false
var breeze := 1.0          # demo: a windier day
var enabled := true
var clock := 0.0
var _air := Node2D.new()
var _crowns: Array = []    # [{at: trunk foot, pine: bool}] near the focus
var _scan_t := 0.0
var _spawn_t := 0.0
var _drawn := false
var _rng := RandomNumberGenerator.new()

func setup(w: World) -> LeafView:
	world = w
	_rng.seed = 2207
	z_index = -1
	_air.z_index = 3       # relative: two above the people and props
	_air.draw.connect(func(): _draw_air())
	add_child(_air)
	return self

func sync(p_season: int, p_day: int, p_rain: float, hidden: bool, at: Vector2, vel: Vector2, in_car: bool) -> void:
	season = p_season
	day = p_day
	rain = p_rain
	focus = at
	mover_vel = vel
	driving = in_car
	visible = not hidden

func wind() -> Vector2:
	return LeafMath.base_wind(rain, PlayerMath.wind_angle(day)) * breeze

func prewarm(seconds: float) -> void:
	_scan_t = 0.0
	var still := mover_vel
	mover_vel = Vector2.ZERO
	for i in int(seconds * 30.0):
		advance(1.0 / 30.0)
	mover_vel = still
	_redraw()

func _process(dt: float) -> void:
	if season % 4 != AUTUMN or not enabled:
		leaves.clear()
		if _drawn:
			_redraw()
		return
	if not visible:
		return   # indoors, underground, off-world: the litter waits
	advance(dt)
	if not leaves.is_empty() or _drawn:
		_redraw()

func advance(dt: float) -> void:
	var w := wind()
	_scan_t -= dt
	if _scan_t <= 0.0:
		_scan_t = 1.0
		_scan()
	_spawn_t -= dt
	if _spawn_t <= 0.0 and not _crowns.is_empty():
		# more crowns and a gust both shake more loose
		var rate := (1.6 + 0.7 * minf(_crowns.size(), 10.0)) * LeafMath.gust(clock, focus, w)
		_spawn_t = _rng.randf_range(0.6, 1.4) / rate
		if _rng.randf() < 0.25:
			_drift_in(w)
		else:
			_shed()
	var radius := clampf(12.0 + mover_vel.length() * 0.08, 14.0, 34.0)
	if driving:
		radius = maxf(radius, 30.0)
	var kept: Array = []
	for f in leaves:
		LeafMath.stir(f, focus, mover_vel, radius)
		LeafMath.step(f, dt, w, clock)
		var d: Vector2 = (f.pos as Vector2) - focus
		if LeafMath.done(f) or absf(d.x) > KEEP.x or absf(d.y) > KEEP.y:
			continue
		if float(f.h) <= 0.0 and _on_water(f.pos):
			f.rest = float(f.rest) + dt * 4.0   # soaked: it sinks soon
		kept.append(f)
	leaves = kept
	clock += dt

func _on_water(at: Vector2) -> bool:
	return world.gen.sdf_at(floori(at.x / 32.0), floori(at.y / 32.0)) < 0.0

func _scan() -> void:
	_crowns.clear()
	for cell in world.props:
		var body: Node2D = world.props[cell]
		var d := body.position - focus
		if absf(d.x) > REACH.x or absf(d.y) > REACH.y or not body.visible:
			continue
		var s := body.get_child(0) as Sprite2D
		if s == null or s.texture == null or not s.visible:
			continue
		var kind := SeasonMath.kind_of(s.texture.resource_path)
		if kind == "oak" or kind == "pine":
			_crowns.append({"at": body.position, "pine": kind == "pine"})

func _add(f: Dictionary) -> void:
	if leaves.size() >= MAX:
		var oldest := 0
		for i in leaves.size():
			if float(leaves[i].rest) > float(leaves[oldest].rest):
				oldest = i
		leaves.remove_at(oldest)
	leaves.append(f)

func _colour() -> int:
	return _rng.randi_range(0, COLOURS.size() - 1)

func _shed() -> void:
	var c: Dictionary = _crowns[_rng.randi_range(0, _crowns.size() - 1)]
	var pine: bool = c.pine
	if pine and _rng.randf() < 0.5:
		return   # evergreens give far less, and only seeds
	var at: Vector2 = (c.at as Vector2) + Vector2(_rng.randf_range(-42, 42), _rng.randf_range(0, 44))
	var kind := LeafMath.SEED if pine or _rng.randf() < 0.08 else LeafMath.LEAF
	_add(LeafMath.shed(at, _rng.randf_range(34, 68), _rng.randf(), kind, _colour()))

func _drift_in(w: Vector2) -> void:
	var dir := w.normalized()
	var at := focus - dir * 200.0 + dir.orthogonal() * _rng.randf_range(-140, 140)
	var kind := LeafMath.SEED if _rng.randf() < 0.3 else LeafMath.LEAF
	var f := LeafMath.shed(at, _rng.randf_range(20, 60), _rng.randf(), kind, _colour())
	f["vel"] = w
	_add(f)

func _redraw() -> void:
	_drawn = not leaves.is_empty()
	queue_redraw()
	_air.queue_redraw()

func _draw() -> void:
	for f in leaves:
		var a := LeafMath.alpha(f)
		var h := float(f.h)
		var g := (f.pos as Vector2).round()
		# a soft little shadow: under the leaf it hugs it, then slides away and pales as the leaf rises
		var shade := Color(0.03, 0.06, 0.02, (0.34 - 0.18 * clampf(h / 60.0, 0.0, 1.0)) * a)
		var s := g + Vector2(roundf(h * 0.18), 0.0)
		draw_rect(Rect2(s + Vector2(-2, 0), Vector2(5, 2)), shade)
		draw_rect(Rect2(s + Vector2(-1, -1), Vector2(3, 4)), Color(shade, shade.a * 0.5))
		if h <= 0.0:
			_draw_one(self, f, g, a)

func _draw_air() -> void:
	for f in leaves:
		if float(f.h) > 0.0:
			_draw_one(_air, f, ((f.pos as Vector2) - Vector2(0, float(f.h))).round(), LeafMath.alpha(f))

func _draw_one(on: CanvasItem, f: Dictionary, p: Vector2, a: float) -> void:
	if int(f.kind) == LeafMath.SEED:
		_draw_seed(on, f, p, a)
		return
	var base: Color = COLOURS[int(f.colour)]
	var tones := [base, base.lightened(0.3), base.darkened(0.45)]
	var shape: Array = SHAPES[LeafMath.pose(f)]
	var rim := Color(base.darkened(0.72), 0.9 * a)
	for r in shape:   # a dark rim all round first: autumn grass and crowns share these hues
		on.draw_rect(Rect2(p + Vector2(r[0] - 1, r[1]), Vector2(r[2] + 2, 1)), rim)
		on.draw_rect(Rect2(p + Vector2(r[0], r[1] - 1), Vector2(r[2], 3)), rim)
	for r in shape:
		on.draw_rect(Rect2(p + Vector2(r[0], r[1]), Vector2(r[2], 1)), Color(tones[r[3]] as Color, a))

func _draw_seed(on: CanvasItem, f: Dictionary, p: Vector2, a: float) -> void:
	## A thistledown tuft: pale rays over a short stalk and a dark seed.
	var white := Color(1.0, 0.98, 0.9, a)
	var thin := Color(1.0, 0.98, 0.9, 0.7 * a)
	var lean := 1.0 if LeafMath.pose(f) % 2 == 0 else 0.0
	var top := p + Vector2(0, -2)
	on.draw_rect(Rect2(top + Vector2(-1, -1), Vector2(3, 2)), white)
	for o in [Vector2(-3, -2 + lean), Vector2(3, -2 - lean + 1), Vector2(0, -3), Vector2(-2, 1), Vector2(2, 1)]:
		on.draw_rect(Rect2(top + o, Vector2(1, 1)), thin)
	on.draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 2)), Color(0.75, 0.68, 0.5, a))
	on.draw_rect(Rect2(p + Vector2(0, 1), Vector2(2, 2)), Color(0.34, 0.22, 0.1, a))
