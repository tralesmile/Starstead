class_name LeafView
extends Node2D
## The air by season (LeafMath): blossom petals off the oaks in spring, seed fluff off the meadow flowers in summer,
## leaves, seeds and acorns off the oaks and needle pairs off the pines in autumn, some drifting in from upwind, and now and then a small whirl that gathers them up
## (WhirlMath). This node draws the litter and the shadows under people and props; a child draws what is in the air.

const MAX := 80
const SPRING := 0
const SUMMER := 1
const AUTUMN := 2
const WINTER := 3
const PETALS := [Color(1.0, 0.72, 0.82), Color(1.0, 0.86, 0.91), Color(1.0, 0.97, 0.95), Color(0.97, 0.60, 0.74)]
const COLOURS := [Color(0.98, 0.80, 0.24), Color(1.0, 0.50, 0.08), Color(0.84, 0.21, 0.07), Color(0.60, 0.32, 0.12)]
const REACH := Vector2(220, 160)      # crowns this close to you shed
const KEEP := Vector2(320, 220)       # further off a leaf is forgotten
const ACORN_CHANCE := 0.07            # of the autumn drops off an oak
const NEEDLES := [Color(0.93, 0.72, 0.30), Color(0.80, 0.48, 0.16), Color(0.62, 0.34, 0.13), Color(0.66, 0.66, 0.24)]
## Each shape is rows of [x, y, width, shade]: 0 body, 1 lit edge, 2 dark vein / stalk.
const SHAPES := [
	[[-1, -2, 3, 1], [-3, -1, 6, 0], [-2, 0, 5, 0], [-1, 1, 2, 0], [-3, -1, 1, 1], [-1, 0, 3, 2], [2, 1, 1, 2]],   # flat
	[[0, -3, 3, 1], [-1, -2, 4, 0], [-2, -1, 4, 0], [-2, 0, 3, 0], [1, -2, 1, 2], [0, -1, 1, 2], [-1, 0, 1, 2], [-3, 1, 1, 2]],   # tilted /
	[[-2, -1, 5, 1], [-1, 0, 4, 0], [3, -1, 1, 2], [-3, 0, 1, 2]],                                                  # edge on
	[[-3, -3, 3, 1], [-3, -2, 4, 0], [-2, -1, 4, 0], [-1, 0, 3, 0], [-2, -2, 1, 2], [-1, -1, 1, 2], [0, 0, 1, 2], [2, 1, 1, 2]],     # tilted \
]

signal acorn_taken(at: Vector2)
var take_ok: Callable = func() -> bool: return true   # false when the bag is full
var world: World
var leaves: Array = []
var season := 0
var day := 1
var rain := 0.0
var air := 0.0   # rain figure for the wind only (StormFront)
var focus := Vector2.ZERO
var mover_vel := Vector2.ZERO
var driving := false
var breeze := 1.0          # demo: a windier day
var enabled := true
var clock := 0.0
var whirls: Array = []
var _whirl_t := 6.0
var _flowers: Array = []   # meadow flower feet near the focus (summer fluff)
var _air := Node2D.new()
var _crowns: Array = []    # [{at: trunk foot, pine: bool}] near the focus
var _scan_t := 0.0
var _last_season := -1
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
	return LeafMath.base_wind(maxf(rain, air), PlayerMath.wind_angle(day)) * breeze

func prewarm(seconds: float) -> void:
	_scan_t = 0.0
	var still := mover_vel
	mover_vel = Vector2.ZERO
	for i in int(seconds * 30.0):
		advance(1.0 / 30.0)
	mover_vel = still
	_redraw()

func _process(dt: float) -> void:
	if season % 4 != _last_season:
		_last_season = season % 4
		leaves.clear()
		whirls.clear()
		_scan_t = 0.0
	if season % 4 == WINTER or not enabled:
		leaves.clear()
		whirls.clear()
		if _drawn:
			_redraw()
		return
	if not visible:
		return   # indoors, underground, off-world: the litter waits
	advance(dt)
	if not leaves.is_empty() or not whirls.is_empty() or _drawn or DragonflyMath.amount(season, rain, fmod(GameState.clock.minutes + 360.0, 1440.0)) > 0.02 or GustMath.peak(clock, focus, wind()) > GustMath.MIN_PEAK:
		_redraw()

func advance(dt: float) -> void:
	var w := wind()
	_scan_t -= dt
	if _scan_t <= 0.0:
		_scan_t = 1.0
		_scan()
	_spawn_t -= dt
	var sources := _flowers if season % 4 == SUMMER else _crowns
	if _spawn_t <= 0.0 and not sources.is_empty() and (season % 4 != SUMMER or rain < 0.2):
		# more sources and a gust both shake more loose
		var rate := (1.6 + 0.7 * minf(_crowns.size(), 10.0)) * LeafMath.gust(clock, focus, w)
		if season % 4 == SUMMER:
			rate = (0.35 + 0.08 * minf(_flowers.size(), 12.0)) * LeafMath.gust(clock, focus, w)
		_spawn_t = _rng.randf_range(0.6, 1.4) / rate
		if _rng.randf() < 0.25:
			_drift_in(w)
		else:
			_shed()
	_whirl_t -= dt
	if _whirl_t <= 0.0:
		_whirl_t = _rng.randf_range(9.0, 18.0)
		if rain < 0.4:
			var at := focus + Vector2(_rng.randf_range(-130, 130), _rng.randf_range(-70, 80))
			if not _on_water(at):
				raise_whirl(at)
	whirls = whirls.filter(func(x): return not WhirlMath.done(x, clock))
	var radius := clampf(12.0 + mover_vel.length() * 0.08, 14.0, 34.0)
	if driving:
		radius = maxf(radius, 30.0)
	var kept: Array = []
	for f in leaves:
		if not driving and LeafMath.collectable(f, focus, radius if mover_vel.length() <= 100.0 else LeafMath.PICK_REACH) and take_ok.call():
			f.rest = 1.0e6   # gone: done() drops it below
			acorn_taken.emit((f.pos as Vector2))
			continue
		LeafMath.stir(f, focus, mover_vel, radius)
		LeafMath.step(f, dt, w, clock, whirls)
		var d: Vector2 = (f.pos as Vector2) - focus
		if LeafMath.done(f) or absf(d.x) > KEEP.x or absf(d.y) > KEEP.y:
			continue
		if float(f.h) <= 0.0 and _on_water(f.pos):
			f.rest = float(f.rest) + dt * 4.0   # soaked: it sinks soon
		kept.append(f)
	leaves = kept
	clock += dt

func raise_whirl(at: Vector2) -> void:
	## A whirl rises here, with a handful of whatever lies about this season already caught in its skirt.
	var w := wind()
	whirls.append(WhirlMath.make(at, clock, _rng.randf_range(4.5, 7.0), w * 0.35, 1.0 if _rng.randf() < 0.5 else -1.0))
	for i in 7:
		var p := at + Vector2.from_angle(TAU * i / 7.0) * _rng.randf_range(7.0, 20.0)
		_add(LeafMath.shed(p, _rng.randf_range(0.0, 8.0), _rng.randf(), _kind(false), _colour()))

func _kind(pine: bool) -> int:
	match season % 4:
		SPRING: return LeafMath.PETAL
		SUMMER: return LeafMath.FLUFF
	if pine:
		return LeafMath.SEED if _rng.randf() < 0.1 else LeafMath.NEEDLE
	return LeafMath.SEED if _rng.randf() < 0.08 else LeafMath.LEAF

func _on_water(at: Vector2) -> bool:
	return world.gen.sdf_at(floori(at.x / 32.0), floori(at.y / 32.0)) < 0.0

func _scan() -> void:
	_crowns.clear()
	_flowers.clear()
	if season % 4 == SUMMER:
		for f in world.flower_sprites:
			var d: Vector2 = (f as Sprite2D).position - focus
			if absf(d.x) < REACH.x and absf(d.y) < REACH.y and (f as Sprite2D).visible:
				_flowers.append(f.position)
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
	if season % 4 == SUMMER:
		var from: Vector2 = _flowers[_rng.randi_range(0, _flowers.size() - 1)]
		var tuft := LeafMath.shed(from, _rng.randf_range(6, 14), _rng.randf(), LeafMath.FLUFF, 0)
		tuft["vh"] = _rng.randf_range(10.0, 24.0)    # it pops off the head and floats up first
		_add(tuft)
		return
	var c: Dictionary = _crowns[_rng.randi_range(0, _crowns.size() - 1)]
	var pine: bool = c.pine
	if pine and (season % 4 == SPRING or _rng.randf() < 0.5):
		return   # evergreens give far less: only seeds, and no blossom
	var at: Vector2 = (c.at as Vector2) + Vector2(_rng.randf_range(-42, 42), _rng.randf_range(0, 44))
	if season % 4 == AUTUMN and not pine and _rng.randf() < ACORN_CHANCE:
		drop_acorn(at, _rng.randf_range(34, 60))
		return
	var kind := _kind(pine)
	_add(LeafMath.shed(at, _rng.randf_range(34, 68), _rng.randf(), kind, _colour()))
	if kind == LeafMath.NEEDLE:   # they come away in twos and threes
		for i in 2:
			_add(LeafMath.shed(at + Vector2(_rng.randf_range(-9, 9), _rng.randf_range(-6, 6)), _rng.randf_range(34, 68), _rng.randf(), kind, _colour()))

func drop_acorn(at: Vector2, height: float) -> void:
	## It glances off the twigs on the way, so it lands moving and hops off to one side.
	var nut := LeafMath.shed(at, height, _rng.randf(), LeafMath.ACORN, 0)
	nut["vel"] = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(10.0, 30.0)
	_add(nut)

func _drift_in(w: Vector2) -> void:
	var dir := w.normalized()
	var at := focus - dir * 200.0 + dir.orthogonal() * _rng.randf_range(-140, 140)
	var kind := _kind(false)
	if season % 4 == AUTUMN and _rng.randf() < 0.3:
		kind = LeafMath.SEED   # only the light things travel that far
	var f := LeafMath.shed(at, _rng.randf_range(20, 60), _rng.randf(), kind, _colour())
	f["vel"] = w
	_add(f)

func _redraw() -> void:
	_drawn = not leaves.is_empty() or not whirls.is_empty() or GustMath.peak(clock, focus, wind()) > GustMath.MIN_PEAK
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
	var span := get_viewport_rect().size / get_viewport_transform().get_scale()
	for r: Dictionary in GustMath.ruffles(clock, focus, wind(), span.length() * 0.5):
		var rp: Vector2 = r.pos
		if absf(rp.x - focus.x) > span.x * 0.5 or absf(rp.y - focus.y) > span.y * 0.5 or not _on_water(rp):
			continue
		var ra := float(r.alpha)
		var rl := float(r.len)
		var q := rp.round()
		_air.draw_rect(Rect2(q, Vector2(rl, 1)), Color(0.03, 0.12, 0.24, 0.6 * ra))
		_air.draw_rect(Rect2(q + Vector2(3, -1), Vector2(rl * 0.6, 1)), Color(0.85, 0.95, 1.0, 0.5 * ra))
		_air.draw_rect(Rect2(q + Vector2(-2, 1), Vector2(rl * 0.5, 1)), Color(0.03, 0.12, 0.24, 0.35 * ra))
	_draw_dragonflies()
	if season % 4 != WINTER:
		var reach := (get_viewport_rect().size / get_viewport_transform().get_scale()).length() * 0.5
		for l: Dictionary in GustMath.streaks(clock, focus, wind(), reach):
			_air.draw_line((l.from as Vector2).round(), (l.to as Vector2).round(), Color(1, 1, 1, float(l.alpha)), 1.0)
	for w in whirls:
		_draw_whirl(w)
	for f in leaves:
		if float(f.h) > 0.0:
			_draw_one(_air, f, ((f.pos as Vector2) - Vector2(0, float(f.h))).round(), LeafMath.alpha(f))

func _draw_dragonflies() -> void:
	var amt := DragonflyMath.amount(season, rain, fmod(GameState.clock.minutes + 360.0, 1440.0)) if enabled else 0.0
	if amt < 0.02:
		return
	var span := get_viewport_rect().size / get_viewport_transform().get_scale()
	var c0 := floori((focus.x - span.x * 0.5) / DragonflyMath.CELL)
	var c1 := floori((focus.x + span.x * 0.5) / DragonflyMath.CELL)
	var r0 := floori((focus.y - span.y * 0.5) / DragonflyMath.CELL)
	var r1 := floori((focus.y + span.y * 0.5) / DragonflyMath.CELL)
	for cx in range(c0, c1 + 1):
		for cy in range(r0, r1 + 1):
			if not DragonflyMath.present(cx, cy, amt):
				continue
			var a := DragonflyMath.anchor(cx, cy)
			if not _on_water(a):
				continue
			var p := (a + DragonflyMath.offset(cx, cy, clock) - Vector2(0, 5)).round()
			var col := DragonflyMath.tint(cx, cy)
			var w := DragonflyMath.wing(clock, cx, cy)
			var fast := DragonflyMath.darting(cx, cy, clock)
			_air.draw_rect(Rect2(p + Vector2(-1, 6), Vector2(3, 1)), Color(0.02, 0.1, 0.2, 0.22))  # shadow on the water
			_air.draw_rect(Rect2(p + Vector2(-1, 0), Vector2(5, 1)), col)  # long body
			_air.draw_rect(Rect2(p + Vector2(-2, 0), Vector2(1, 1)), col.lightened(0.3))  # head
			var wa := 0.35 + 0.4 * w if not fast else 0.7
			var wc := Color(0.9, 0.97, 1.0, wa)
			_air.draw_rect(Rect2(p + Vector2(0, -2), Vector2(3, 1)), wc)
			_air.draw_rect(Rect2(p + Vector2(0, 1), Vector2(3, 1)), wc)

func _draw_one(on: CanvasItem, f: Dictionary, p: Vector2, a: float) -> void:
	match int(f.kind):
		LeafMath.SEED:
			_draw_seed(on, f, p, a)
			return
		LeafMath.PETAL:
			_draw_petal(on, f, p, a)
			return
		LeafMath.FLUFF:
			_draw_fluff(on, p, a)
			return
		LeafMath.NEEDLE:
			_draw_needle(on, f, p, a)
			return
		LeafMath.ACORN:
			_draw_acorn(on, f, p, a)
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

func _draw_petal(on: CanvasItem, f: Dictionary, p: Vector2, a: float) -> void:
	## A small cupped blossom petal, turning as it goes; the rose rim keeps it readable on bright grass.
	var base: Color = PETALS[int(f.colour) % PETALS.size()]
	var rim := Color(0.45, 0.16, 0.28, 0.85 * a)
	var rows: Array = [
		[[-1, -1, 3], [-2, 0, 4], [-1, 1, 2]],
		[[0, -2, 2], [-1, -1, 3], [-2, 0, 3], [-1, 1, 1]],
		[[-2, 0, 4], [-1, 1, 3]],
		[[-2, -1, 3], [-1, 0, 4], [0, 1, 2]]][LeafMath.pose(f)]
	for r in rows:
		on.draw_rect(Rect2(p + Vector2(r[0] - 1, r[1]), Vector2(r[2] + 2, 1)), rim)
		on.draw_rect(Rect2(p + Vector2(r[0], r[1] - 1), Vector2(r[2], 3)), rim)
	for i in rows.size():
		var r: Array = rows[i]
		var tone := base.lightened(0.35) if i == 0 else base
		on.draw_rect(Rect2(p + Vector2(r[0], r[1]), Vector2(r[2], 1)), Color(tone, a))

func _draw_fluff(on: CanvasItem, p: Vector2, a: float) -> void:
	## A dandelion parachute: a loose crown of fine hairs (never a solid dot, or it reads as snow) on a thin stalk
	## with a brown seed hanging under it.
	var hair := Color(1.0, 0.98, 0.86, 0.8 * a)
	var tip := Color(1.0, 0.98, 0.86, 0.45 * a)
	for o in [Vector2(0, -3), Vector2(-1, -2), Vector2(1, -2)]:
		on.draw_rect(Rect2(p + o, Vector2.ONE), hair)
	for o in [Vector2(-2, -3), Vector2(2, -3), Vector2(0, -4), Vector2(-2, -1), Vector2(2, -1)]:
		on.draw_rect(Rect2(p + o, Vector2.ONE), tip)
	on.draw_rect(Rect2(p + Vector2(0, -1), Vector2(1, 2)), Color(0.86, 0.82, 0.62, 0.7 * a))
	on.draw_rect(Rect2(p + Vector2(0, 1), Vector2(1, 2)), Color(0.46, 0.3, 0.12, a))

func _draw_whirl(w: Dictionary) -> void:
	## Dust turning round the eye: three broken rings, wider and fainter the higher they ride.
	var s := WhirlMath.strength(w, clock)
	if s <= 0.0:
		return
	var at := WhirlMath.centre(w, clock)
	var turn := (clock - float(w.born)) * 7.0 * float(w.spin)
	for ring in 3:
		var r := 7.0 + ring * 5.0
		var up := 2.0 + ring * 9.0
		for i in 9:
			var ang := turn * (1.0 - ring * 0.18) + TAU * i / 9.0 + ring
			var front := 0.5 + 0.5 * sin(ang)
			var q := (at + Vector2(cos(ang) * r, sin(ang) * r * 0.42 - up)).round()
			var tail := (at + Vector2(cos(ang - 0.28 * float(w.spin)) * r, sin(ang - 0.28 * float(w.spin)) * r * 0.42 - up)).round()
			var col := Color(1.0, 0.96, 0.8, s * (0.5 + 0.4 * front) * (1.0 - ring * 0.2))
			_air.draw_line(tail + Vector2(0, 1), q + Vector2(0, 1), Color(0.30, 0.22, 0.08, col.a * 0.6), 1.0)
			_air.draw_line(tail, q, col, 1.0)
			if i % 3 == ring:   # grit riding in the ring
				_air.draw_rect(Rect2(q + Vector2(0, -2), Vector2(2, 2)), Color(0.86, 0.74, 0.5, col.a))

func _draw_needle(on: CanvasItem, f: Dictionary, p: Vector2, a: float) -> void:
	## A pine needle pair: two thin blades splayed from one dark sheath, at one of four turns.
	var base: Color = NEEDLES[int(f.colour) % NEEDLES.size()]
	var turn := PI * 0.5 * LeafMath.pose(f) + float(f.seed) * 0.9
	var root := p - (Vector2.from_angle(turn) * 4.0).round()
	for side in [-0.28, 0.28]:
		var tip := p + (Vector2.from_angle(turn + side) * 5.5).round()
		on.draw_line(root + Vector2(0, 1), tip + Vector2(0, 1), Color(0.2, 0.1, 0.03, 0.7 * a), 1.0)
		on.draw_line(root, tip, Color(base if side < 0.0 else base.lightened(0.25), a), 1.0)
	on.draw_rect(Rect2(root + Vector2(-1, -1), Vector2(2, 2)), Color(0.3, 0.17, 0.07, a))

## An acorn upright, pixel rows [x, y, width, tone]: 0 stalk, 1 cap, 2 cap scale, 3 nut, 4 nut glint. Turned in quarters.
const ACORN_ROWS := [[0, -3, 1, 0], [-1, -2, 3, 1], [-2, -1, 5, 2], [-1, 0, 3, 3], [-1, 1, 3, 3], [0, 2, 1, 3], [-1, 0, 1, 4]]
const ACORN_TONES := [Color(0.24, 0.12, 0.03), Color(0.54, 0.32, 0.12), Color(0.42, 0.23, 0.08), Color(0.90, 0.66, 0.28), Color(1.0, 0.92, 0.62)]

func _draw_acorn(on: CanvasItem, f: Dictionary, p: Vector2, a: float) -> void:
	## A tan nut in a scaly brown cap with its stalk, turning as it rolls.
	var turn := LeafMath.pose(f)
	var cells: Array = []
	for r in ACORN_ROWS:
		for k in int(r[2]):
			var q := Vector2i(int(r[0]) + k, int(r[1]))
			for t in turn:
				q = Vector2i(-q.y, q.x)
			cells.append([Vector2(q) + Vector2(0, -2), int(r[3])])
	var rim := Color(0.16, 0.07, 0.01, 0.9 * a)
	for c in cells:
		on.draw_rect(Rect2(p + c[0] + Vector2(-1, 0), Vector2(3, 1)), rim)
		on.draw_rect(Rect2(p + c[0] + Vector2(0, -1), Vector2(1, 3)), rim)
	for c in cells:
		var tone: Color = ACORN_TONES[c[1]]
		if c[1] == 2 and int(absf((c[0] as Vector2).x + (c[0] as Vector2).y)) % 2 == 0:
			tone = ACORN_TONES[1].lightened(0.2)
		on.draw_rect(Rect2(p + c[0], Vector2.ONE), Color(tone, a))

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
