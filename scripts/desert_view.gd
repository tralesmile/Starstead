class_name DesertView
extends RefCounted
## Sirocco Reach in play: its sky and scrub, the wells, the gusts that shove you (DesertMath) with streaming
## sand to warn you, tumbleweeds that ride them (Tumbleweed), and the sand maws that hunt your footfalls
## (SandMaw). MoonView builds the shared set.

const LIGHT := Color(1.0, 0.94, 0.84)
const SPACE := Color(0.2, 0.09, 0.08)
const ART := {"moon_rocks": "sirocco_props", "moon_ground": "sirocco_ground", "moon_craters": "sirocco_pools", "tycho_cliff": "sirocco_mesa", "moon_rift": "sirocco_rift"}
const GRAIN := Color(0.95, 0.72, 0.42, 0.95)

var view: MoonView
var model: MoonModel
var t := 0.0
var lee := false
var _wind: Node2D
var _sprites: Array = []
var _maw_tex: Texture2D
var _warned := false
var _blown_out := false   # this gust's whoosh has played
var weeds: Array[Tumbleweed] = []
var _weed_sprites: Array[Sprite2D] = []
var _weed_shadows: Node2D

func _init(v: MoonView, m: MoonModel) -> void:
	view = v
	model = m

func active() -> bool:
	return model.theme == "desert"

func build() -> void:
	_wind = null
	_sprites.clear()
	weeds.clear()
	_weed_sprites.clear()
	_weed_shadows = null
	t = 0.0
	_warned = false
	_blown_out = false
	if not active():
		return
	for wl in model.wells:
		var spot := MoonView.ORIGIN + MoonModel.cell_px(wl)
		var n := view._layer(-14, func(): pass)
		n.position = spot
		n.draw.connect(func(): _draw_well(n))
	_maw_tex = load("res://assets/sprites/sandmaw.png")
	var maws := model.maws_here()
	if maws != null:
		for m in maws.list:
			var s := Sprite2D.new()
			s.texture = _maw_tex
			s.region_enabled = true
			s.region_rect = Rect2(0, 0, 48, 40)
			s.offset = Vector2(0, -17)
			view._add(s)
			_sprites.append(s)
	_build_weeds()
	_wind = view._layer(28, _draw_wind)

func leave() -> void:
	view.player.drift = Vector2.ZERO
	_sprites.clear()
	weeds.clear()
	_weed_sprites.clear()
	_weed_shadows = null
	_wind = null

func gust() -> Dictionary:
	return DesertMath.gust(t)

## Water drain by the clock.
func heat() -> float:
	return DesertMath.heat(fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0))

func process(delta: float) -> void:
	var p := view.player
	if not active() or _wind == null:
		p.drift = Vector2.ZERO
		return
	if not p.is_physics_processing():
		return
	t += delta
	var g := gust()
	var at := view.local()
	lee = DesertMath.sheltered(at, g["dir"], model.solid)
	p.drift = Vector2.ZERO if view.buggy.driving else DesertMath.push(g, lee, p.sneaking, view.walk.airborne)
	if g["phase"] == "warn" and not _warned:
		_warned = true
		view.sound.emit("gust_warn", 0.7, 1.0)
	elif g["phase"] == "blow" and not _blown_out:
		_blown_out = true
		view.sound.emit("gust_blow", 0.4 if lee else 0.85, 1.0)   # muffled behind a rock
	elif g["phase"] == "calm":
		_warned = false
		_blown_out = false
	if g["phase"] == "blow" and not lee and p.drift.length() > 30.0 and randf() < delta * 14.0:
		view.kick(p.position + Vector2(0, 1), 3, p.drift, 20.0)
	_maw_step(delta, at)
	_weed_step(delta, at)
	_wind.queue_redraw()

func _maw_step(delta: float, at: Vector2) -> void:
	var maws := model.maws_here()
	if maws == null:
		return
	var p := view.player
	var riding := view.buggy.driving
	var hear := SandMaw.hearing(p.move_v.length(), p.sprinting or riding, p.sneaking, view.walk.airborne)
	for ev in maws.step(delta, at, hear, view.walk.airborne, model.near_air(at), _free):
		var where: Vector2 = MoonView.ORIGIN + ev["pos"]
		match ev["kind"]:
			"boil":
				view.sound.emit("tree_fall", 0.35, 0.6)
				view.kick(where, 10, Vector2.ZERO, 18.0)
			"burst":
				view.sound.emit("tree_fall", 0.8, 0.8)
				view.kick(where, 30, Vector2.ZERO, 48.0)
				if (ev["pos"] as Vector2).distance_to(at) < 120.0:
					p.shake(1.5, 0.2)
			"bite":
				if riding:
					continue
				p.push(where, 1.3)
				model.drain(SandMaw.BITE_WATER)
				p.shake(2.5, 0.3)
				view.message.emit("A sand maw burst up under you and split your waterskin. Creep (Ctrl) or leap to stay unheard")
	for i in mini(_sprites.size(), maws.list.size()):
		var m: Dictionary = maws.list[i]
		var s: Sprite2D = _sprites[i]
		var state: String = m["state"]
		s.visible = state != "gone"
		var shake_x := sin(t * 55.0) * 2.0 if state == "boil" else 0.0
		s.position = (MoonView.ORIGIN + (m["pos"] as Vector2) + Vector2(shake_x, 0)).round()
		s.region_rect.position.x = 48.0 * frame_of(state, float(m["t"]))
		s.modulate = Color(1, 1, 1, 0.8) if state == "rest" else Color.WHITE
		if state == "hunt" and randf() < delta * 12.0:
			view.kick(s.position, 2, Vector2.ZERO, 12.0)

## Tumbleweeds are scenery with physics: no bodies, so they never block or hurt.
func _build_weeds() -> void:
	weeds = Tumbleweed.scatter(91, [model.arrive, Vector2i(25, 27)], 3, 2, Vector2i(model.w, model.h), _weed_blocked)
	_weed_shadows = view._layer(-13, _draw_weed_shadows)
	var tex: Texture2D = load("res://assets/sprites/tumbleweed.png")
	for w in weeds:
		var s := Sprite2D.new()
		s.texture = tex
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, 20, 20)
		view._add(s)
		_weed_sprites.append(s)
	_place_weeds()

## The rim is left open so they can blow off one side and come back on the other.
func _weed_blocked(c: Vector2i) -> bool:
	return model.rift(c) or (model.bounds(c) and model.solid(c))

func _weed_step(delta: float, at: Vector2) -> void:
	var size := Vector2(model.w, model.h) * 32.0
	for w in weeds:
		w.advance(delta, t, size, _weed_blocked)
		if not view.walk.airborne and w.bump(at, view.player.move_v):
			view.kick(MoonView.ORIGIN + w.pos, 4, view.player.move_v, 14.0)
	_place_weeds()
	_weed_shadows.queue_redraw()

func _place_weeds() -> void:
	for i in weeds.size():
		var w := weeds[i]
		var s := _weed_sprites[i]
		s.position = (MoonView.ORIGIN + w.pos).round()
		s.offset = Vector2(0, -8.0 - roundf(w.z))
		s.region_rect.position.x = 20.0 * Tumbleweed.frame_of(w.angle)
		s.modulate.a = w.fade

## A whole-pixel oval under each one, shrinking and paling as it hops.
func _draw_weed_shadows() -> void:
	for w in weeds:
		var at := (MoonView.ORIGIN + w.pos).round()
		var lift := clampf(w.z / 30.0, 0.0, 1.0)
		var half := roundf(8.0 - 3.0 * lift)
		var c := Color(0.3, 0.12, 0.22, (0.4 - 0.18 * lift) * w.fade)
		_weed_shadows.draw_rect(Rect2(at + Vector2(-half, 0), Vector2(half * 2.0, 2)), c)
		_weed_shadows.draw_rect(Rect2(at + Vector2(-half + 3, -1), Vector2(half * 2.0 - 6.0, 1)), c)
		_weed_shadows.draw_rect(Rect2(at + Vector2(-half + 3, 2), Vector2(half * 2.0 - 6.0, 1)), c)

## Sheet frame of a maw: 0 mound, 1 breaching, 2 jaws up, 3 sinking.
static func frame_of(state: String, at: float) -> int:
	if state != "up":
		return 0
	if at < 0.15:
		return 1
	return 3 if at > SandMaw.UP - 0.2 else 2

func _free(p: Vector2) -> bool:
	var c := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
	return model.bounds(c) and not model.rift(c) and not model.rocks.has(c) and not model.is_cliff(c) and not model.dome.has_point(c)

## A blow in front of the player: true when it drove a maw off.
func strike(reach_at: Vector2) -> bool:
	if not active() or not model.strike_maw(reach_at):
		return false
	var where := MoonView.ORIGIN + reach_at
	view.kick(where, 26, Vector2.ZERO, 40.0)
	view.ore_broken.emit(SandMaw.FANG, 1, where)
	view.message.emit("The maw shrieks and dives deep, leaving a fang")
	return true

## Airborne sand over the visible part of the site: comet-shaped streaks with a shadow under each (so they read
## against the bright ground), wavy ribbons and loose grains. Faint while the gust builds, thick while it blows,
## and thinned out round the player.
func _draw_wind() -> void:
	var g := gust()
	if g["phase"] == "calm":
		return
	var k := float(g["k"]) * 0.45 if g["phase"] == "warn" else 0.45 + 0.55 * float(g["k"])
	var dir: float = (g["dir"] as Vector2).x
	var seen: Rect2 = _wind.get_canvas_transform().affine_inverse() * Rect2(Vector2.ZERO, _wind.get_viewport_rect().size)
	var r := seen.grow(48.0)
	var area := r.get_area()
	_wind.draw_rect(r, Color(0.9, 0.6, 0.35, 0.14 * k))
	var body := view.player.position + Vector2(0, -16)
	# ribbons: long snaking trails that show which way it blows even in a still frame
	for i in int(area / 14000.0):
		var head := _blown(r, i * 211.7, i * 131.3, dir * (230.0 + 60.0 * fposmod(i * 0.618, 1.0)))
		var a := k * _clear(head, body)
		for n in 9:
			var q := head + Vector2(-dir * n * 7.0 - (7.0 if dir > 0.0 else 0.0), roundf(sin(n * 0.7 + i - t * 9.0) * 2.0))
			var fall := 1.0 - n / 10.0
			_wind.draw_rect(Rect2(q + Vector2(0, 2), Vector2(7, 1)), Color(0.45, 0.2, 0.18, 0.35 * a * fall))
			_wind.draw_rect(Rect2(q, Vector2(7, 2 if n < 4 else 1)), Color(1.0, 0.9, 0.66, 0.8 * a * fall))
	for i in int(area / 2200.0 * (0.4 + 0.6 * k)):
		var head := _blown(r, i * 97.31, i * 53.77 + sin(t * 2.0 + i) * 6.0, dir * (260.0 + 190.0 * fposmod(i * 0.618, 1.0)))
		var seg := roundf(3.0 + 5.0 * fposmod(i * 0.755, 1.0) * k)
		var a := k * _clear(head, body)
		var tall := 2.0 if i % 3 == 0 else 1.0
		for n in 3:
			var q := head + Vector2(-dir * seg * n - (seg if dir > 0.0 else 0.0), 0)
			_wind.draw_rect(Rect2(q + Vector2(0, tall), Vector2(seg, 1)), Color(0.45, 0.2, 0.18, [0.45, 0.3, 0.15][n] * a))
			_wind.draw_rect(Rect2(q, Vector2(seg, tall)), Color(1.0, 0.94, 0.76, [0.95, 0.65, 0.35][n] * a))
	for i in int(area / 1100.0 * k):
		var at := _blown(r, i * 71.9, i * 37.3 + sin(t * 7.0 + i) * 3.0, dir * (190.0 + 150.0 * fposmod(i * 0.414, 1.0)))
		var c := Color(0.5, 0.22, 0.18) if i % 3 == 0 else Color(1.0, 0.88, 0.6)
		_wind.draw_rect(Rect2(at, Vector2(2, 1)), Color(c, 0.8 * k * _clear(at, body)))

## Where a wind-blown speck is now: anchored to the world, wrapped to the visible rect, on whole pixels.
func _blown(r: Rect2, x: float, y: float, speed: float) -> Vector2:
	return (r.position + Vector2(fposmod(x + speed * t - r.position.x, r.size.x), fposmod(y - r.position.y, r.size.y))).round()

## 0.15 over the player rising to 1 a little way off, so the sand never hides them.
static func _clear(at: Vector2, body: Vector2) -> float:
	return clampf((((at - body) * Vector2(0.8, 1.0)).length() - 16.0) / 28.0, 0.15, 1.0)

## A stone-ringed well: dark water, a glint and a little green round the lip.
func _draw_well(n: Node2D) -> void:
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.62))
	n.draw_circle(Vector2.ZERO, 30.0, Color(0.42, 0.5, 0.2, 0.55))
	n.draw_circle(Vector2.ZERO, 22.0, Color(0.2, 0.13, 0.12))
	n.draw_circle(Vector2.ZERO, 20.0, Color(0.62, 0.52, 0.46))
	n.draw_circle(Vector2.ZERO, 15.0, Color(0.05, 0.2, 0.3))
	n.draw_circle(Vector2(0, 2), 12.0, Color(0.1, 0.45, 0.55))
	n.draw_set_transform(Vector2.ZERO)
	for i in 10:
		var a := TAU * i / 10.0
		var s := Vector2(cos(a) * 18.0, sin(a) * 11.0).round()
		n.draw_rect(Rect2(s - Vector2(4, 3), Vector2(8, 6)), Color(0.24, 0.15, 0.14))
		n.draw_rect(Rect2(s - Vector2(3, 2), Vector2(6, 3)), Color(0.86, 0.74, 0.6))
	n.draw_rect(Rect2(-6, -1, 5, 1), Color(0.8, 0.97, 1.0))
	for tuft in [Vector2(-28, 4), Vector2(27, -6), Vector2(20, 14), Vector2(-18, -16)]:
		for k in 4:
			n.draw_line(tuft, tuft + Vector2((k - 1.5) * 3.0, -8.0 + absf(k - 1.5) * 2.0), Color(0.36, 0.55, 0.24), 1.0)

## A broken wall of mesas, spires and rubble round the basin, never a picket line.
func rim(rng: RandomNumberGenerator) -> void:
	var mesa := view._t("tycho_cliff")
	var props := view._t("moon_rocks")
	var w := model.w * 32.0
	var h := model.h * 32.0
	var spots: Array = []
	var x := 24.0
	while x < w:
		spots.append(Vector2(x, 28.0))
		spots.append(Vector2(x, h + 8.0))
		x += rng.randf_range(44.0, 62.0)
	var y := 90.0
	while y < h - 32.0:
		spots.append(Vector2(6.0, y))
		spots.append(Vector2(w - 6.0, y))
		y += rng.randf_range(48.0, 64.0)
	for at in spots:
		if absf(at.y - (model.rift_y * 32.0 + 28.0)) < 48.0:
			continue
		var base: Vector2 = MoonView.ORIGIN + at + Vector2(rng.randi_range(-6, 6), rng.randi_range(-8, 6))
		var s: Sprite2D
		if rng.randf() < 0.55:
			s = view._prop(mesa, base, Vector2(64, 64), rng.randi_range(0, 1))
		else:
			s = view._prop(props, base, Vector2(32, 48), 4 if rng.randf() < 0.6 else 0)
		var shade := rng.randf_range(0.78, 0.95)
		s.modulate = Color(shade, shade * 0.95, shade)
		if rng.randf() < 0.5:
			view._prop(props, base + Vector2(rng.randi_range(-24, 24), rng.randi_range(4, 14)), Vector2(32, 48), 0)

## Warm dusty sky: a big low sun, a small white one, and three bands of far dunes.
func draw_sky(n: Node2D) -> void:
	var o := MoonView.ORIGIN
	var x0 := o.x - 200.0
	var wide := model.w * 32.0 + 400.0
	var top := o.y - MoonView.SKY - 40.0
	var cols := [Color(0.29, 0.14, 0.3), Color(0.66, 0.27, 0.3), Color(0.93, 0.5, 0.28), Color(1.0, 0.8, 0.47)]
	var band := (o.y + 20.0 - top) / 3.0
	for i in 3:
		var y := top + band * i
		n.draw_polygon(PackedVector2Array([Vector2(x0, y), Vector2(x0 + wide, y), Vector2(x0 + wide, y + band), Vector2(x0, y + band)]), PackedColorArray([cols[i], cols[i], cols[i + 1], cols[i + 1]]))
	var sun := o + Vector2(model.arrive.x * 32.0 + 150.0, -76.0)
	for i in 4:
		n.draw_circle(sun, 52.0 - 8.0 * i, Color(1.0, 0.75, 0.4, 0.08 + 0.05 * i))
	n.draw_circle(sun, 24.0, Color(1.0, 0.92, 0.66))
	MoonView.draw_far_sun(n, sun + Vector2(-112, -34), 6.0)
	for layer_i in 3:
		var col: Color = [Color(0.72, 0.34, 0.3), Color(0.58, 0.26, 0.24), Color(0.42, 0.18, 0.2)][layer_i]
		var pts := PackedVector2Array([Vector2(x0, o.y + 40.0)])
		var x := x0
		while x <= x0 + wide + 24.0:
			var y := o.y - 34.0 + 18.0 * layer_i - 14.0 * sin(x * 0.011 + layer_i * 2.3) - 6.0 * sin(x * 0.029 + layer_i)
			pts.append(Vector2(x, y))
			x += 24.0
		pts.append(Vector2(x, o.y + 40.0))
		n.draw_colored_polygon(pts, col)

## Dry scrub, pebbles and the odd bleached rib, all walk-through.
func draw_scrub(ground: Node2D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 53
	for i in model.w * model.h / 8:
		var at := (MoonView.ORIGIN + Vector2(rng.randf_range(34.0, model.w * 32.0 - 34.0), rng.randf_range(34.0, model.h * 32.0 - 20.0))).round()
		if absf(at.y - MoonView.ORIGIN.y - model.rift_y * 32.0 - 16.0) < 34.0:
			continue
		var kind := rng.randi_range(0, 9)
		if kind < 5:   # a dry thorn tuft with its shadow
			ground.draw_rect(Rect2(at + Vector2(-3, 1), Vector2(10, 2)), Color(0.35, 0.16, 0.2, 0.35))
			for k in 5:
				var tip := at + Vector2((k - 2) * 3.0, -7.0 + absf(k - 2) * 1.5)
				ground.draw_line(at, tip, Color(0.5, 0.34, 0.18), 1.0)
				ground.draw_rect(Rect2(tip, Vector2(1, 1)), Color(0.98, 0.84, 0.5))
		elif kind < 9:   # pebbles
			for k in 3:
				var q := at + Vector2(rng.randi_range(-7, 7), rng.randi_range(-4, 4))
				ground.draw_rect(Rect2(q + Vector2(1, 1), Vector2(3, 2)), Color(0.35, 0.16, 0.2, 0.4))
				ground.draw_rect(Rect2(q, Vector2(3, 2)), Color(0.68, 0.38, 0.26))
				ground.draw_rect(Rect2(q, Vector2(2, 1)), Color(0.96, 0.72, 0.5))
		else:   # ribs of something large
			for k in 4:
				var q := at + Vector2(k * 6.0, 0)
				ground.draw_arc(q, 7.0 - k, PI * 1.05, PI * 1.75, 8, Color(0.97, 0.91, 0.78), 2.0)
