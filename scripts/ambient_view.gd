class_name AmbientView
extends Node2D
## Fireflies at night, drifting leaves by day, dust puffs on footsteps. Whole-pixel squares, no textures.

const FIREFLIES := 14
const LEAVES := 8
var player: Player
var animals: AnimalView   # wild and tame critters breathe steam in the cold too
var t := 0.0
var _bt := 0.0       # run 158: breath phase, runs faster while winded
var _winded := 0.0
var _dt := 0.016
var crow_tex: Texture2D = load("res://assets/sprites/crow.png")
var _perch: Array = []     # ripe cells with a perched crow
var _perch_t := 99.0
var _fled := {}            # cell -> seconds since the crow was startled
var _fled_day := -1
var _flock_at := Vector2.ZERO   # where the dawn flock took off from, latched once a day
var _flock_day := -1
var _flock_plan := {}   # CrowMath.settle_clear: where each bird waits and which way the flock leaves
var parked_at := Callable()   # set by main: where the car stands
var crow_free := Callable()   # set by main: is this ground clear for a bird to stand on?
var air := 0.0    # rain figure for the wind: today's, or an incoming storm front (StormFront)
var rain := 0.0   # current rain 0..1, set by main (cloud shadows vanish under overcast)
var wet := 0.0    # ground wetness 0..1, set by main (SteamMath: evening steam after a rainy day)

func _ready() -> void:
	z_index = 40

func puff(at: Vector2, amount: int = 3, spread: float = 60.0, tint: Color = Color(0.8, 0.7, 0.55, 0.55)) -> void:
	var p := CPUParticles2D.new()
	p.position = at + Vector2(0, -1)
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = 0.35
	p.direction = Vector2(0, -1)
	p.spread = spread
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 14.0
	p.gravity = Vector2(0, -8)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = tint
	add_child(p)
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)

## A slow billow of dust thrown outward along `dir` (landing exhaust): bigger, slower to fade than puff().
func billow(at: Vector2, dir: Vector2, amount: int = 4, tint: Color = Color(0.82, 0.78, 0.7, 0.6)) -> void:
	var p := CPUParticles2D.new()
	p.position = at
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = amount
	p.lifetime = 0.9
	p.direction = dir
	p.spread = 22.0
	p.initial_velocity_min = 26.0
	p.initial_velocity_max = 52.0
	p.damping_min = 30.0
	p.damping_max = 45.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 6.0
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.75))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = ramp
	p.color = tint
	add_child(p)
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)

func _process(d: float) -> void:
	t += d
	_dt = d
	if player != null:
		_winded = AmbientMath.winded_step(_winded, player.sprinting, d)
	_bt += d * AmbientMath.breath_rate(_winded)
	queue_redraw()

func _draw() -> void:
	if player == null:
		return
	var mins: float = GameState.clock.minutes
	var night := AmbientMath.night_factor(mins)
	var tod := fmod(mins + 360.0, 1440.0)   # minutes since midnight (clock.minutes counts from 06:00); DewMath/Golden/Butterfly/Bat/Frost windows use this
	var c := player.position.round()
	var tint := DayNight.tint(mins)
	var unlit := Color(1.0 / maxf(tint.r, 0.2), 1.0 / maxf(tint.g, 0.2), 1.0 / maxf(tint.b, 0.2))  # cancel the night tint so the glow stays bright
	var cs := CloudMath.strength(mins, rain, GameState.clock.season())
	if cs > 0.02:
		for i in CloudMath.COUNT:
			var cp := CloudMath.pos(i, t, c)
			var cr := CloudMath.radius(i)
			for band in 3:   # stepped soft edge: three nested ellipses
				var f := 1.0 - 0.28 * float(band)
				draw_colored_polygon(CloudMath.ellipse(cp, cr * f), Color(0.05, 0.1, 0.18, 0.07 * cs))
	var steam := SteamMath.amount(wet, rain, mins)
	if steam > 0.02:
		for i in SteamMath.COUNT:
			var sp := SteamMath.phase(i, t)
			var sa := SteamMath.alpha(sp) * steam * 0.42
			if sa < 0.01:
				continue
			var at := c + SteamMath.base(i, t) + Vector2(SteamMath.drift(i, sp, air), -SteamMath.lift(sp))
			var w := 10.0 + 8.0 * sp
			draw_rect(Rect2((at - Vector2(w * 0.5, 2)).round(), Vector2(w, 4)), Color(0.9, 0.93, 0.95, sa))
			draw_rect(Rect2((at - Vector2(w * 0.3, 3)).round(), Vector2(w * 0.6, 6)), Color(0.9, 0.93, 0.95, sa * 0.7))
	var dew := 0.0 if player.indoors else DewMath.amount(rain, tod)
	if dew > 0.02:
		for i in DewMath.COUNT:
			var dg := DewMath.glint(i, t) * dew
			if dg < 0.05:
				continue
			var dp := (c + DewMath.base(i, t)).round()
			draw_rect(Rect2(dp - Vector2(1, 0), Vector2(3, 1)), Color(1.0, 0.98, 0.85, 0.35 * dg) * unlit)
			draw_rect(Rect2(dp - Vector2(0, 1), Vector2(1, 3)), Color(1.0, 0.98, 0.85, 0.35 * dg) * unlit)
			draw_rect(Rect2(dp, Vector2(1, 1)), Color(1.0, 1.0, 0.95, 0.4 + 0.5 * dg) * unlit)
	var gold := 0.0 if player.indoors else GoldenMath.amount(rain, tod)
	if gold > 0.02:
		for i in GoldenMath.COUNT:
			var gg := GoldenMath.glow(i, t) * gold
			if gg < 0.05:
				continue
			var gp := (c + GoldenMath.base(i, t)).round()
			draw_rect(Rect2(gp - Vector2(1, 1), Vector2(3, 3)), Color(1.0, 0.8, 0.35, 0.16 * gg) * unlit)
			draw_rect(Rect2(gp, Vector2(1, 1)), Color(1.0, 0.9, 0.55, 0.3 + 0.5 * gg) * unlit)
	var fly := 0.0 if player.indoors else ButterflyMath.amount(GameState.clock.season(), rain, tod)
	if fly > 0.02:
		for i in ButterflyMath.COUNT:
			if not ButterflyMath.visible(i, fly):
				continue
			var bp := (c + ButterflyMath.base(i, t)).round()
			var bw := ButterflyMath.wing(i, t)
			var span := 1.0 + 2.0 * bw
			var bc := ButterflyMath.tint(i)
			draw_rect(Rect2(bp + Vector2(1, 2), Vector2(2, 1)), Color(0, 0, 0, 0.18))  # ground shadow
			draw_rect(Rect2(bp - Vector2(span, 1), Vector2(span, 2)), bc)
			draw_rect(Rect2(bp + Vector2(1, -1), Vector2(span, 2)), bc)
			draw_rect(Rect2(bp, Vector2(1, 2)), Color(0.15, 0.1, 0.1))
	var petals := 0.0 if player.indoors else PetalMath.amount(GameState.clock.season(), rain, tod)
	if petals > 0.02:
		for i in PetalMath.COUNT:
			if not PetalMath.visible(i, petals):
				continue
			var pa := PetalMath.fade(i, t)
			if pa < 0.08:
				continue
			var pp := (c + PetalMath.base(i, t)).round()
			var pw := 1.0 + 2.0 * PetalMath.flip(i, t)
			var pc := Color(1.0, 0.8, 0.86, 0.9 * pa) if i % 3 != 0 else Color(1.0, 0.95, 0.95, 0.9 * pa)
			draw_rect(Rect2(pp, Vector2(pw, 2)), pc)
			draw_rect(Rect2(pp + Vector2(1, 2), Vector2(1, 1)), Color(0.9, 0.55, 0.65, 0.6 * pa))
	var shim := 0.0 if player.indoors else ShimmerMath.amount(GameState.clock.season(), rain, tod)
	if shim > 0.02:
		for i in ShimmerMath.COUNT:
			if not ShimmerMath.visible(i, shim):
				continue
			var sa := ShimmerMath.fade(i, t) * shim
			if sa < 0.05:
				continue
			var sp := (c + ShimmerMath.base(i, t)).round()
			for r in 4:
				var sx := roundf(ShimmerMath.wobble(i, r, t))
				draw_rect(Rect2(sp + Vector2(sx - 6.0, float(r) * 2.0), Vector2(12, 1)), Color(1.0, 0.97, 0.88, 0.1 * sa) * unlit)
	var pol := 0.0 if player.indoors else PollenMath.amount(GameState.clock.season(), rain, tod)
	if pol > 0.02:
		for i in PollenMath.COUNT:
			if not PollenMath.visible(i, pol):
				continue
			var pla := PollenMath.fade(i, t) * pol
			if pla < 0.05:
				continue
			var plp := (c + PollenMath.base(i, t)).round()
			draw_rect(Rect2(plp, Vector2(1, 1)), Color(1.0, 0.95, 0.5, 0.75 * pla) * unlit)
			if i % 3 == 0:
				draw_rect(Rect2(plp + Vector2(1, 0), Vector2(1, 1)), Color(1.0, 0.95, 0.6, 0.35 * pla) * unlit)
	var mid := 0.0 if player.indoors else MidgeMath.amount(GameState.clock.season(), rain, tod)
	if mid > 0.02:
		for s in MidgeMath.SWARMS:
			if not MidgeMath.visible(s, mid):
				continue
			var mc := c + MidgeMath.centre(s, t)
			for j in MidgeMath.PER:
				draw_rect(Rect2((mc + MidgeMath.speck(s, j, t)).round(), Vector2(1, 1)), Color(0.12, 0.1, 0.08, 0.6 * minf(1.0, mid * 1.5)) * unlit)
	var gos := 0.0 if player.indoors else GossamerMath.amount(GameState.clock.season(), rain, tod)
	if gos > 0.02:
		for i in GossamerMath.COUNT:
			if not GossamerMath.visible(i, gos):
				continue
			var gp := (c + GossamerMath.base(i, t)).round()
			var gq := (gp + GossamerMath.tip(i, t)).round()
			draw_line(gp, gq, Color(0.95, 0.95, 1.0, 0.4 * GossamerMath.glint(i, t) * minf(1.0, gos * 1.5)) * unlit, 1.0)
	var glt := 0.0 if player.indoors else SnowGlintMath.amount(GameState.clock.season(), rain, tod)
	if glt > 0.02:
		for i in SnowGlintMath.COUNT:
			if not SnowGlintMath.visible(i, glt):
				continue
			var fl := SnowGlintMath.flash(i, t)
			if fl > 0.05:
				var sp := (c + SnowGlintMath.spot(i)).round()
				draw_rect(Rect2(sp, Vector2(1, 1)), Color(1.0, 1.0, 0.95, fl * minf(1.0, glt * 1.5)) * unlit)
				if fl > 0.6:
					draw_rect(Rect2(sp + Vector2(-1, 0), Vector2(3, 1)), Color(1.0, 1.0, 0.95, 0.35 * fl) * unlit)
					draw_rect(Rect2(sp + Vector2(0, -1), Vector2(1, 3)), Color(1.0, 1.0, 0.95, 0.35 * fl) * unlit)
	var mist := 0.0 if player.indoors else MistMath.amount(GameState.clock.season(), rain, tod)
	if mist > 0.02:
		for i in MistMath.COUNT:
			if not MistMath.visible(i, mist):
				continue
			var ma := MistMath.fade(i, t) * mist
			if ma < 0.05:
				continue
			var mp := (c + MistMath.base(i, t)).round()
			for r in 3:
				var hw := MistMath.row_half(r)
				draw_rect(Rect2(mp + Vector2(-hw, float(r) * 3.0), Vector2(hw * 2.0, 3)), Color(0.88, 0.92, 0.95, 0.13 * ma) * unlit)
	var bats := 0.0 if player.indoors else BatMath.amount(GameState.clock.season(), rain, tod)
	if bats > 0.02:
		for i in BatMath.COUNT:
			if not BatMath.visible(i, bats):
				continue
			var tp := (c + BatMath.base(i, t)).round()
			var bw2 := BatMath.wing(i, t)
			var bcol := Color(0.07, 0.05, 0.1, 0.9)
			var wy := -1.0 - 2.0 * bw2
			draw_rect(Rect2(tp - Vector2(1, 0), Vector2(2, 2)), bcol)
			draw_rect(Rect2(tp + Vector2(-4, wy), Vector2(3, 2)), bcol)
			draw_rect(Rect2(tp + Vector2(1, wy), Vector2(3, 2)), bcol)
	var frost := 0.0 if player.indoors else FrostMath.amount(GameState.clock.season(), rain, tod)
	if frost > 0.02:
		for i in FrostMath.COUNT:
			var fg := FrostMath.glint(i, t) * frost
			if fg < 0.05:
				continue
			var fp := (c + FrostMath.base(i, t)).round()
			draw_rect(Rect2(fp - Vector2(2, 0), Vector2(5, 1)), Color(0.8, 0.92, 1.0, 0.3 * fg) * unlit)
			draw_rect(Rect2(fp - Vector2(0, 2), Vector2(1, 5)), Color(0.8, 0.92, 1.0, 0.3 * fg) * unlit)
			draw_rect(Rect2(fp, Vector2(1, 1)), Color(0.95, 0.99, 1.0, 0.35 + 0.55 * fg) * unlit)
	var flies := AmbientMath.firefly_amount(night, rain)
	if flies > 0.05:
		for i in FIREFLIES:
			var g := AmbientMath.firefly_glow(i, t) * flies
			if g < 0.05:
				continue
			for k in [3, 2, 1]:
				var tp := (c + AmbientMath.firefly_trail(i, t, k)).round()
				draw_rect(Rect2(tp - Vector2(0.5, 0.5), Vector2(1, 1)), Color(1.0, 0.95, 0.5, 0.16 * g * (4 - k) / 3.0) * unlit)
			var p := (c + AmbientMath.firefly_pos(i, t)).round()
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(5, 5)), Color(1.0, 0.95, 0.4, 0.3 * g) * unlit)
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(3, 3)), Color(1.0, 0.98, 0.6, 0.5 + 0.5 * g) * unlit)
	var cold := AmbientMath.breath_cold(GameState.clock.season(), mins)
	var age := AmbientMath.breath_age(_bt)
	if cold > 0.05 and age >= 0.0 and not player.indoors:
		var fx: float = {PlayerMath.Facing.LEFT: -1.0, PlayerMath.Facing.RIGHT: 1.0}.get(player.facing, 0.0)
		var mouth := c + Vector2(fx * 5.0, -28.0 if player.facing != PlayerMath.Facing.UP else -30.0)
		var reach := AmbientMath.breath_reach(cold) * AmbientMath.winded_size(_winded)
		for i in 3:
			var bp := AmbientMath.breath_puff(age, i)
			var sz := roundf(bp.z * reach)
			var fade := (1.0 - clampf(age - 0.12 * float(i), 0.0, 1.0)) * cold
			var o := Vector2(bp.x * reach * (fx if fx != 0.0 else 0.0), bp.y * reach).round()
			draw_rect(Rect2(mouth + o - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), Color(0.93, 0.97, 1.0, 0.8 * fade) * unlit)
	if cold > 0.15 and animals != null and not player.indoors:
		var ci := 0
		for cr in animals.critters:
			ci += 1
			var node: Node2D = cr["node"]
			if node == null or node.position.distance_to(c) > 340.0:
				continue
			var big: float = 1.0 if cr["id"] in ["cow", "horse", "deer", "boar"] else 0.6
			var cw := float(cr.get("winded", 0.0))
			cr["bt"] = float(cr.get("bt", t)) + _dt * AmbientMath.breath_rate(cw)   # own phase so panting does not jump
			var aa := AmbientMath.animal_breath_age(float(cr["bt"]), ci, big)
			if aa < 0.0:
				continue
			var sp: Sprite2D = cr["sprite"]
			var dirx := -1.0 if sp.flip_h else 1.0
			var mouth_at: Vector2 = (AnimalView.LOOK.get(cr["id"], {}) as Dictionary).get("mouth", Vector2(9.0, -14.0) * big)
			var mp: Vector2 = node.position + Vector2(dirx * mouth_at.x, mouth_at.y)
			var bsz := roundf(AmbientMath.animal_breath_size(big, aa) * AmbientMath.winded_size(cw))
			for k in 2:
				var ak := clampf(aa - 0.15 * float(k), 0.0, 1.0)
				draw_rect(Rect2((mp + Vector2(dirx * ak * 7.0, -ak * 5.0)).round() - Vector2(bsz, bsz) * 0.5, Vector2(bsz, bsz)), Color(0.93, 0.97, 1.0, 0.7 * (1.0 - ak) * cold) * unlit)
	var ca := CrowMath.age(mins)
	if ca >= 0.0 and rain < 0.6 and not player.indoors:
		_draw_flock(c, ca)
	_draw_perched_crows(c, mins, t)
	var storm := WeatherMath.tree_wind(maxf(rain, air), 0.0).y
	if storm > 0.05 and not player.indoors:
		var wa := PlayerMath.wind_angle(GameState.clock.day)
		var down := Vector2.from_angle(wa)
		for i in int(AmbientMath.GALE_LEAVES * storm):
			var gp := (c + AmbientMath.gale_leaf(i, t, wa)).round()
			var flat := int(t * 9.0 + i) % 2 == 0   # tumbling: flips between a flat and an upright leaf
			var lc := Color(0.72, 0.84, 0.26) if i % 3 else Color(0.95, 0.68, 0.2)
			draw_line(gp - down * 7.0, gp, Color(lc, 0.3), 1.0)
			# a two-step leaf with a darker spine, tilting one way then the other as it tumbles
			var tilt := Vector2(2, 1) if flat else Vector2(1, 2)
			draw_rect(Rect2(gp, Vector2(3, 2)), lc.lightened(0.35))
			draw_rect(Rect2(gp + tilt, Vector2(2, 2) if flat else Vector2(1, 2)), lc)
			draw_rect(Rect2(gp + tilt * 2.0, Vector2(1, 1)), lc.darkened(0.35))
	if night < 0.5:
		for i in LEAVES:
			var p := (c + AmbientMath.leaf_pos(i, t)).round()
			draw_rect(Rect2(p, Vector2(2, 1)), Color(0.55, 0.65, 0.2, 0.8 * (1.0 - night * 2.0)))

func _draw_flock(c: Vector2, ca: float) -> void:
	if GameState.clock.day != _flock_day:   # the flock belongs to the ground it showed up on, not to the walking player
		_flock_day = GameState.clock.day
		_flock_at = c
		_flock_plan = CrowMath.settle_clear(c, crow_free, parked_at.call()) if crow_free.is_valid() else {}
	var fade := CrowMath.alpha(ca)
	for i in CrowMath.COUNT:   # every shadow first, so no shadow lies across another bird
		var g := (_flock_at + _shift(i) + CrowMath.ground(i, ca, _bias())).round()
		var h := CrowMath.altitude(i, ca)
		var sz := CrowMath.shadow_size(h)
		var shade := Color(0.02, 0.04, 0.08, CrowMath.shadow_alpha(h) * fade)
		var left := g.x - floorf(sz.x * 0.5)
		draw_rect(Rect2(left, g.y - 1.0, sz.x, sz.y - 1.0), shade)   # two stacked bars: a pixel oval
		draw_rect(Rect2(left + 1.0, g.y + sz.y - 2.0, sz.x - 2.0, 1.0), shade)
	for i in CrowMath.COUNT:
		var up := CrowMath.airborne(i, ca) or CrowMath.altitude(i, ca) > 0.0
		var fr := CrowMath.frame(i, t) if up else CrowMath.STAND_FRAME
		_draw_crow((_flock_at + _shift(i) + CrowMath.pos(i, ca, _bias())).round(), fr, fade)

func _shift(i: int) -> Vector2:
	var s: Array = _flock_plan.get("shift", [])
	return s[i] if i < s.size() else Vector2.ZERO

func _bias() -> float:
	return float(_flock_plan.get("bias", 0.0))

func _draw_crow(feet: Vector2, fr: int, a: float) -> void:
	## crow.png cells have the standing bird's feet on row 18; flight frames share that body line.
	var cell := float(CrowMath.CELL)
	draw_texture_rect_region(crow_tex, Rect2(feet - Vector2(cell * 0.5, 18.0), Vector2(cell, cell)), Rect2(fr * cell, 0, cell, cell), Color(1, 1, 1, a))

func _draw_perched_crows(c: Vector2, mins: float, tt: float) -> void:
	if GameState.clock.day != _fled_day:
		_fled.clear()
		_fled_day = GameState.clock.day
	var d := get_process_delta_time()
	_perch_t += d
	if not CrowMath.perch_window(mins) or rain > 0.6 or player.indoors:
		return
	if _perch_t > 0.6:
		_perch_t = 0.0
		var ripe: Array = []
		var farm := GameState.farm
		for cell in farm.soil:
			if Vector2(cell * 32).distance_to(c) < 420.0 and farm.is_ripe(cell) and not farm.scared(cell):
				ripe.append(cell)
		_perch = CrowMath.perch_cells(ripe, GameState.clock.day)
	var i := 0
	for cell in _perch:
		var base := (Vector2(cell) + Vector2(0.5, 0.55)) * 32.0
		i += 1
		if not _fled.has(cell) and CrowMath.startled(c, base):
			_fled[cell] = 0.0
		if _fled.has(cell):
			_fled[cell] += d
			var ft: float = _fled[cell]
			if ft >= CrowMath.FLEE_TIME:
				continue
			var cp := (base + CrowMath.flee_offset(i, ft, base - c)).round()
			var a := CrowMath.flee_alpha(ft)
			draw_rect(Rect2(base + Vector2(-4, 4), Vector2(8, 2)), Color(0, 0, 0, 0.1 * a))
			_draw_crow(cp + Vector2(0, 6), CrowMath.frame(i, tt), a)
			continue
		var dip := roundf(CrowMath.peck(i, tt))
		var p := base.round()
		draw_rect(Rect2(p + Vector2(-4, 3), Vector2(9, 2)), Color(0, 0, 0, 0.18))      # shadow on the crop row
		draw_rect(Rect2(p + Vector2(-4, -4), Vector2(8, 6)), Color(0.08, 0.08, 0.12))  # body
		draw_rect(Rect2(p + Vector2(-5, -3), Vector2(3, 3)), Color(0.14, 0.14, 0.2))   # wing sheen
		draw_rect(Rect2(p + Vector2(3, -6 + dip), Vector2(4, 4)), Color(0.08, 0.08, 0.12))   # head
		draw_rect(Rect2(p + Vector2(7, -5 + dip), Vector2(3, 2)), Color(0.9, 0.65, 0.2))    # beak
		draw_rect(Rect2(p + Vector2(5, -5 + dip), Vector2(1, 1)), Color(0.9, 0.9, 0.9))      # eye
