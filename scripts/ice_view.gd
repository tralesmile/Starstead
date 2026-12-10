class_name IceView
extends Node2D
## Thaw warning on the winter lake shelf: hairline cracks spread under your boots toward its thin outer edge,
## the ice creaks faster the closer you get, and a hard turn at speed scrapes (IceMath).

signal creak(level: float)
signal scrape(gain: float)
signal fell_in(at: Vector2)     # the ice gave way under you (run 104)
signal hauled_out()
signal pike_seen()             # a Glacier Pike's shadow glides under the shelf (run 106)
signal holes_changed(centres: Array)   # World hides reeds/tufts standing over an open hole

var stress := 0.0
var holes := {}            # Vector2i -> day broken: open water with floating shards until the night refreezes it
var plunge_t := -1.0       # >= 0 while in the water / scrambling out
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _anim := 0.0
var _drips: Array = []     # [pos, vel, life] water falling off a soaked player
var _drip_cd := 0.0
var _steam: Array = []     # [base pos, age, life, seed] wisps rising off wet clothes (IceMath.steam_puff)
var _steam_acc := 0.0
var heat_cb: Callable      # () -> 0 outdoors, 1 warm room, 2 beside a stove/fire
var hole_layer: Node2D

var player: CharacterBody2D
var level := 0.0
var cell := Vector2i.ZERO
var _creak_t := 1.0
var _scrape_t := 0.0
var _last_dir := Vector2.ZERO
var pike_age := -1.0        # >= 0 while a sighting glides
var pike_mid := Vector2.ZERO
var pike_dir := Vector2.RIGHT
var _pike_cd := 8.0
var force_pike := false     # demo/screens: show one now
var _hole_n := 0
var force_level := -1.0   # demo/screens: pin the warning level

func setup(p: CharacterBody2D) -> void:
	player = p
	z_index = 1
	hole_layer = Node2D.new()
	hole_layer.z_index = -3   # under the player, over the ground
	hole_layer.draw.connect(_draw_holes)
	add_child(hole_layer)

func _process(delta: float) -> void:
	_anim += delta
	_tick_plunge(delta)
	_tick_drips(delta)
	_tick_steam(delta)
	_tick_pike(delta)
	if holes.size() != _hole_n:
		_hole_n = holes.size()
		holes_changed.emit(holes.keys().map(func(c): return _hole_centre(c)))
	if not holes.is_empty():
		for k in holes.keys():
			if int(holes[k]) != GameState.clock.day or GameState.clock.season() % 4 != 3:
				holes.erase(k)   # refrozen overnight (or thawed with the season)
		hole_layer.queue_redraw()
	if plunge_t >= 0.0:
		return
	if player == null or player.gen == null or player.indoors or GameState.clock.season() % 4 != 3:
		if level != 0.0:
			level = 0.0
			queue_redraw()
		return
	var c := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	var gen = player.gen
	var cs: float = gen.sdf_at(c.x, c.y)
	var ps := ShoreMath.sdf_bilinear(func(v: Vector2i) -> float: return gen.sdf_at(v.x, v.y), player.position / 32.0)
	var nl := IceMath.crack_level(GameState.clock.season(), cs, ps)
	if force_level >= 0.0 and PlayerMath.on_ice(3, cs):
		nl = force_level
	if PlayerMath.on_ice(3, cs) and not player.held_still:
		stress = IceMath.stress_step(stress, nl, delta)
		if IceMath.breaks(stress) or holes.has(c):
			_break(c)
			return
	else:
		stress = 0.0
	if absf(nl - level) > 0.01 or c != cell:
		level = nl
		cell = c
		queue_redraw()
	_creak_t -= delta
	var gap := IceMath.creak_gap(level)
	if gap != INF and _creak_t <= 0.0:
		_creak_t = gap
		creak.emit(level)
	_scrape_t -= delta
	var v: Vector2 = player.velocity
	if PlayerMath.on_ice(3, cs) and v.length() > 60.0:
		var dir := v.normalized()
		if _scrape_t <= 0.0 and _last_dir != Vector2.ZERO:
			var g := IceMath.scrape_gain(v.length(), dir.dot(_last_dir))
			if g > 0.12:
				_scrape_t = 0.25
				scrape.emit(g)
		_last_dir = dir
	elif v.length() < 20.0:
		_last_dir = Vector2.ZERO

func _draw() -> void:
	if plunge_t >= 0.0 and plunge_t < IceMath.PLUNGE_T + IceMath.CLIMB_T * 0.5:
		# the near half of the hole's water, drawn over the body: hides what has sunk below the surface
		var c := Vector2i(floori(_from.x / 32.0), floori(_from.y / 32.0))
		var hc := _hole_centre(c) - global_position
		var front := PackedVector2Array()
		for i in 13:
			var ang := PI * float(i) / 12.0
			front.append(_hole_pt(c, hc, ang))
		draw_colored_polygon(front, WATER_DEEP)
		var lit := PackedVector2Array()
		for i in 13:
			lit.append(_hole_pt(c, hc, PI * float(i) / 12.0).lerp(hc + Vector2(0, 3), 0.4).round())
		draw_colored_polygon(lit, WATER_LIT)
		for i in 12:   # lit ice lip along the near rim
			draw_line(_hole_pt(c, hc, PI * float(i) / 12.0, 1.5) + Vector2(0, 1), _hole_pt(c, hc, PI * float(i + 1) / 12.0, 1.5) + Vector2(0, 1), RIM, 1.0)
		var bob := sin(plunge_t * 7.0)
		draw_line(hc + Vector2(-9, round(bob * 0.6)), hc + Vector2(9, round(-bob * 0.6)), Color(0.75, 0.92, 1.0, 0.8), 1.0)   # waterline on the body
		var sp := 1.0 - clampf(plunge_t / 0.5, 0.0, 1.0)
		if sp > 0.0:   # splash crown on impact
			for i in 7:
				var a := -PI * float(i + 0.5) / 7.0
				draw_line(Vector2(hc.x + cos(a) * 8, hc.y), Vector2(hc.x + cos(a) * (10 + 6 * (1 - sp)), hc.y + sin(a) * 16.0 * sp), Color(0.85, 0.96, 1.0, sp), 1.0)
	for w in _steam:   # steam: a soft outer puff and a brighter core, pixel-snapped
		var st := IceMath.steam_puff(w[1], w[2], w[3])
		var c0: Vector2 = (w[0] + st["off"] - global_position).round()
		draw_circle(c0, st["r"] + 1.0, Color(0.92, 0.95, 1.0, 0.3 * st["a"]))
		draw_circle(c0, st["r"] * 0.6, Color(1.0, 1.0, 1.0, 0.55 * st["a"]))
	for d in _drips:
		draw_rect(Rect2((d[0] - global_position).round(), Vector2(1, 2)), Color(0.6, 0.85, 1.0, 0.85))
	var n := IceMath.crack_segments(level)
	if n <= 0:
		return
	var o := (Vector2(cell) + Vector2(0.5, 0.5)) * 32.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell) + 77
	for i in n:
		var a := rng.randf() * TAU
		var p := o + Vector2(rng.randf_range(-6, 6), rng.randf_range(-4, 4))
		var col_dark := Color(0.16, 0.28, 0.46, 0.55 * level)
		var col_lit := Color(0.95, 0.99, 1.0, 0.8 * level)
		for k in 3:
			var q := p + Vector2.from_angle(a + rng.randf_range(-0.7, 0.7)) * rng.randf_range(5.0, 9.0 + 6.0 * level)
			q = q.round()
			draw_line(p.round() + Vector2(0, 1), q + Vector2(0, 1), col_dark, 1.0)
			draw_line(p.round(), q, col_lit, 1.0)
			a += rng.randf_range(-0.9, 0.9)
			p = q

func _break(c: Vector2i) -> void:
	## The shelf gives way: drop into the water, bob, then scramble out onto the nearest bank.
	stress = 0.0
	level = 0.0
	holes[c] = GameState.clock.day
	plunge_t = 0.0
	_from = (Vector2(c) + Vector2(0.5, 0.5)) * 32.0
	var gen = player.gen
	var bank := IceMath.bank_cell(c, func(v: Vector2i) -> float: return gen.sdf_at(v.x, v.y))
	_to = (Vector2(bank) + Vector2(0.5, 0.5)) * 32.0
	if bank != c:
		_to = _from + (_to - _from).normalized() * maxf((_to - _from).length() - 10.0, 0.0)   # land on the bank's near edge
	player.position = _from
	player.move_v = Vector2.ZERO
	player.held_still = true
	queue_redraw()
	hole_layer.queue_redraw()
	fell_in.emit(_from)

func _tick_plunge(delta: float) -> void:
	if plunge_t < 0.0:
		return
	plunge_t += delta
	if plunge_t < IceMath.PLUNGE_T:
		player.hop_h = -IceMath.plunge_sink(plunge_t)
		player.position = _from
	else:
		var u := (plunge_t - IceMath.PLUNGE_T) / IceMath.CLIMB_T
		player.hop_h = IceMath.climb_height(u)
		player.position = _from.lerp(_to, clampf(u, 0.0, 1.0)).round()
		if u >= 1.0:
			plunge_t = -1.0
			player.hop_h = 0.0
			player.held_still = false
			player.chill = IceMath.CHILL_T
			player.squash_left = 0.18
			hauled_out.emit()
	queue_redraw()

func _tick_steam(delta: float) -> void:
	if player == null:
		return
	var heat: int = int(heat_cb.call()) if heat_cb.is_valid() else 0
	player.dry_heat = heat
	if plunge_t < 0.0:
		_steam_acc += IceMath.steam_rate(player.chill, heat) * delta
	while _steam_acc >= 1.0:
		_steam_acc -= 1.0
		var sx := randf_range(-1.0, 1.0)
		_steam.append([player.position + Vector2(sx * 7.0, -randf_range(10, 26)), 0.0, randf_range(1.1, 1.8), sx])
	if _steam.is_empty():
		return
	for w in _steam:
		w[1] += delta
	_steam = _steam.filter(func(w) -> bool: return w[1] < w[2])
	queue_redraw()

func _tick_pike(delta: float) -> void:
	## Winter dawn on the shelf: now and then the legend's long shadow glides under the ice beside you.
	if pike_age >= 0.0:
		pike_age += delta
		if pike_age > IceMath.PIKE_LIFE:
			pike_age = -1.0
		hole_layer.queue_redraw()
		return
	if player == null or player.gen == null or player.indoors:
		return
	_pike_cd -= delta
	var hour := fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0)
	var c := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	var gen = player.gen
	var ready := force_pike or (_pike_cd <= 0.0 and IceMath.pike_window(GameState.clock.season(), hour) and PlayerMath.on_ice(3, gen.sdf_at(c.x, c.y)))
	if not ready:
		return
	_pike_cd = 40.0
	if not force_pike and randf() > 0.5:
		return
	force_pike = false
	var best := Vector2.ZERO   # toward the open water: the direction whose sample is wettest
	var bs := INF
	for i in 8:
		var d := Vector2.RIGHT.rotated(TAU * float(i) / 8.0)
		var q := player.position + d * 56.0
		var v: float = gen.sdf_at(floori(q.x / 32.0), floori(q.y / 32.0))
		if v < bs:
			bs = v
			best = d
	if bs >= 0.0:
		return
	pike_dir = Vector2(-best.y, best.x)   # it cruises along the shelf, not into the bank
	pike_mid = player.position + best * 44.0
	pike_age = 0.0
	pike_seen.emit()

func _draw_pike() -> void:
	## A long dark shape under the ice: body, fins and a sweeping tail, muted, fading where it meets land.
	var g := IceMath.pike_glide(pike_age)
	var p: Vector2 = pike_mid + pike_dir * IceMath.PIKE_SPAN * float(g["along"])
	var gen = player.gen
	if gen != null and float(gen.sdf_at(floori(p.x / 32.0), floori(p.y / 32.0))) >= 0.0:
		return
	var a: float = 0.32 * float(g["a"])
	var col := Color(0.05, 0.12, 0.18, a)
	var o := p - hole_layer.global_position
	var fwd := pike_dir
	var side := Vector2(-fwd.y, fwd.x)
	var body := PackedVector2Array()
	for i in 16:   # spindle: long, narrow, pointed snout
		var t := float(i) / 15.0
		body.append(o + fwd * lerpf(13.0, -13.0, t) + side * sin(t * PI) * 4.0)
	for i in 16:
		var t := 1.0 - float(i) / 15.0
		body.append(o + fwd * lerpf(13.0, -13.0, t) - side * sin(t * PI) * 4.0)
	hole_layer.draw_colored_polygon(body, col)
	var tb := o - fwd * 13.0
	var sw: float = float(g["tail"]) * 3.0
	hole_layer.draw_colored_polygon(PackedVector2Array([tb, tb - fwd * 7.0 + side * (4.0 + sw), tb - fwd * 5.0 + side * sw, tb - fwd * 7.0 - side * (4.0 - sw)]), col)
	for sgn in [-1.0, 1.0]:   # pectoral fins
		hole_layer.draw_line(o + fwd * 4.0 + side * 3.0 * sgn, o + fwd * 1.0 + side * 7.0 * sgn, col, 1.0)

func _tick_drips(delta: float) -> void:
	if player == null:
		return
	var wet: bool = player.chill > 0.0 and plunge_t < 0.0
	_drip_cd -= delta
	if wet and _drip_cd <= 0.0:
		_drip_cd = lerpf(0.35, 0.08, clampf(player.chill / IceMath.CHILL_T, 0.0, 1.0))
		_drips.append([player.position + Vector2(randf_range(-6, 6), -randf_range(8, 30)), Vector2(randf_range(-6, 6), 10.0), 0.0])
	if _drips.is_empty():
		return
	for d in _drips:
		d[2] += delta
		d[1].y += 260.0 * delta
		d[0] += d[1] * delta
	_drips = _drips.filter(func(d) -> bool: return d[0].y < player.position.y + 2.0 and d[2] < 1.0)
	queue_redraw()

const WATER_DEEP := Color(0.06, 0.2, 0.3)
const WATER_LIT := Color(0.1, 0.34, 0.45)
const RIM := Color(0.86, 0.95, 1.0, 0.95)

func _hole_centre(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * 32.0 + Vector2(0, 2)   # at the feet

func _hole_pt(c: Vector2i, hc: Vector2, ang: float, grow: float = 0.0) -> Vector2:
	## Jagged hole edge: 12 seeded radii, interpolated round the ellipse.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(c) + 913
	var rs: Array = []
	for i in 12:
		rs.append(rng.randf_range(11.0, 14.0))
	var f := fposmod(ang / TAU * 12.0, 12.0)
	var i0 := int(f) % 12
	var r: float = lerpf(rs[i0], rs[(i0 + 1) % 12], f - floorf(f)) + grow
	return (hc + Vector2(cos(ang) * r, sin(ang) * r * 0.72)).round()

func _draw_holes() -> void:
	## Broken ice: dark open water with a jagged lit rim and shards bobbing in it.
	if pike_age >= 0.0:
		_draw_pike()
	for c in holes:
		var o := _hole_centre(c) - hole_layer.global_position
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(c) + 31
		var pts := PackedVector2Array()
		var rim := PackedVector2Array()
		var lo := PackedVector2Array()
		for i in 24:
			var ang := TAU * float(i) / 24.0
			pts.append(_hole_pt(c, o, ang))
			rim.append(_hole_pt(c, o, ang, 1.5) + Vector2(0, 1))
			lo.append(_hole_pt(c, o, ang).lerp(o + Vector2(0, 3), 0.45).round())
		hole_layer.draw_colored_polygon(rim, RIM)
		hole_layer.draw_colored_polygon(pts, WATER_DEEP)
		hole_layer.draw_colored_polygon(lo, WATER_LIT)
		# floating shards
		for k in 4:
			var sp := o + Vector2(rng.randf_range(-7, 7), rng.randf_range(-3, 3)) + IceMath.floe_offset(k, _anim)
			var w := rng.randf_range(3.0, 5.0)
			var sh := PackedVector2Array([sp + Vector2(-w, 0), sp + Vector2(-w * 0.3, -2), sp + Vector2(w, -1), sp + Vector2(w * 0.5, 1.5)])
			hole_layer.draw_colored_polygon(sh, Color(0.8, 0.92, 0.98))
			hole_layer.draw_line(sp + Vector2(-w * 0.3, -2), sp + Vector2(w, -1), Color(1, 1, 1), 1.0)
		# ripple ring
		var rr := 6.0 + fmod(_anim * 5.0, 6.0)
		hole_layer.draw_arc(o + Vector2(0, 1), rr, 0.0, TAU, 16, Color(0.7, 0.88, 0.95, 0.5 * (1.0 - (rr - 6.0) / 6.0)), 1.0)
