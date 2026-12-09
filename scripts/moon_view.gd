class_name MoonView
extends Node
## Crater Marius in play (Act 3). Like the mine, the site is built far from the map and the player is moved in:
## low-gravity walking and leaps (MoonWalk), bootprints that stay, vacuum dust, suit air with a gauge and an
## arrow home, pickaxe mining, the claim flag, and the lander that flies you back. Rules: MoonModel.

signal message(msg: String)
signal sound(name: String, gain: float, pitch: float)
signal story_event(name: String)
signal ore_broken(id: String, n: int, pos: Vector2)
signal rescued(energy: float)
signal home_wanted
signal trade_wanted(market: String)
signal house_wanted

const ORIGIN := Vector2(40000, 40000)
const CELL_OFFSET := Vector2i(1250, 1250)   # ORIGIN / 32
const LIGHT := Color(0.93, 0.95, 1.0)
const SKY := 5 * 32.0                       # stars and Earth above the north rim
const STRIDE := 15.0                        # px between bootprints
const MAX_PRINTS := 400
const RIFT_BAND := 6.0                      # landing this close to the rift's solid strip drops you in

var world: Node2D
var player: Player
var model: MoonModel
var walk: MoonWalk
var active := false
var outside_pos := Vector2.ZERO
var nodes: Array = []
var ore_nodes: Dictionary = {}
var prints: Array = []        # {pos, dir, side}
var grains: Array = []        # {from, v, t, life}
var takeoff := Vector2.ZERO
var t := 0.0
var _walked := 0.0
var _last := Vector2.ZERO
var _side := 1.0
var _beep := 0.0
var _tex := {}
var _sky: Node2D
var _ground: Node2D
var _print_layer: Node2D
var _fx: Node2D
var _glint_layer: Node2D
var _aurora_layer: Node2D
var _glints: Array = []   # polar ice sheet sparkles (data "glints")
var _flag: Sprite2D
var _mast: Sprite2D
var _beacon: PointLight2D
var _hud: Control
var post_view: MoonPostView
var buggy: MoonBuggyView
var fauna_view: MoonFaunaView
var desert_view: DesertView
var stalker_view: StalkerView
var _mast_seen := false   # the Tycho story beat fires once per visit
var _span: Node2D

func setup(w: Node2D, p: Player, m: MoonModel) -> MoonView:
	world = w
	player = p
	model = m
	post_view = MoonPostView.new(self, m)
	buggy = MoonBuggyView.new(self)
	fauna_view = MoonFaunaView.new(self, m)
	desert_view = DesertView.new(self, m)
	stalker_view = StalkerView.new(self, m)
	var layer := CanvasLayer.new()
	layer.layer = 6
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.draw.connect(_draw_hud)
	_hud.visible = false
	layer.add_child(_hud)
	add_child(layer)
	return self

## The jungle planet swaps the grey set for its own sheets (same frame layout).
const JUNGLE_ART := {"moon_rocks": "jungle_props", "moon_ground": "jungle_ground", "moon_craters": "jungle_pools", "tycho_cliff": "jungle_tree", "moon_rift": "jungle_rift"}
const JUNGLE_LIGHT := Color(0.98, 1.0, 0.92)
var _spore_layer: Node2D

func jungle() -> bool:
	return model.theme == "jungle"

## Colour of the daylight on this site (main tints the frame with it).
func light() -> Color:
	if desert():
		return DesertView.LIGHT
	return JUNGLE_LIGHT if jungle() else LIGHT

func desert() -> bool:
	return model.theme == "desert"

func _t(name_: String) -> Texture2D:
	if model.theme == "jungle":
		name_ = String(JUNGLE_ART.get(name_, name_))
	elif model.theme == "desert":
		name_ = String(DesertView.ART.get(name_, name_))
	if not _tex.has(name_):
		_tex[name_] = load("res://assets/sprites/%s.png" % name_)
	return _tex[name_]

static func px(c: Vector2i) -> Vector2:
	return ORIGIN + Vector2(c) * 32.0

## The player's spot measured from the site's top-left corner.
func local() -> Vector2:
	return player.position - ORIGIN

func enter(day: int, return_to: Vector2) -> void:
	if active:
		return
	outside_pos = return_to
	model.carried = GameState.module.fitted
	model.set_day(day)
	model.air = model.air_cap()
	prints.clear()
	_glints = MoonWalk.glint_points(hash(model.site_id), model.glint_n, model.w, model.h) if model.glint_n > 0 else []
	grains.clear()
	_build()
	active = true
	walk = MoonWalk.new()
	player.lunar = walk
	player.move_v = Vector2.ZERO
	player.velocity = Vector2.ZERO
	player.knock = Vector2.ZERO
	player.position = ORIGIN + MoonModel.cell_px(model.arrive)
	player.facing = PlayerMath.Facing.DOWN
	player.cam_focus = player.position
	_last = player.position
	player.collision_mask = 3
	player.camera.limit_left = int(ORIGIN.x)
	player.camera.limit_top = int(ORIGIN.y - SKY)
	player.camera.limit_right = int(ORIGIN.x + model.w * 32)
	player.camera.limit_bottom = int(ORIGIN.y + model.h * 32)
	_hud.visible = true

func leave_site() -> void:
	if not active:
		return
	active = false
	fauna_view.leave()
	buggy.leave()
	desert_view.leave()
	stalker_view.leave()
	for n in nodes:
		if is_instance_valid(n):
			n.queue_free()
	nodes.clear()
	ore_nodes.clear()
	player.lunar = null
	player.hop_h = 0.0
	player.collision_mask = 1
	player.move_v = Vector2.ZERO
	player.position = outside_pos
	player.facing = PlayerMath.Facing.DOWN
	player.cam_focus = player.position
	var r := ChunkGrid.world_rect_px()
	player.camera.limit_left = int(r.position.x)
	player.camera.limit_top = int(r.position.y)
	player.camera.limit_right = int(r.end.x)
	player.camera.limit_bottom = int(r.end.y)
	_hud.visible = false

func _add(n: Node) -> void:
	world.add_child(n)
	nodes.append(n)

func _layer(z: int, draw: Callable) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	n.draw.connect(draw)
	_add(n)
	return n

func _prop(tex: Texture2D, base: Vector2, size: Vector2, frame: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.region_enabled = true
	s.region_rect = Rect2(size.x * frame, 0, size.x, size.y)
	s.offset = Vector2(0, -size.y * 0.5)
	s.position = base
	_add(s)
	return s

func _body(rect: Rect2, bits: int = 1) -> StaticBody2D:
	var b := StaticBody2D.new()
	b.collision_layer = bits
	b.position = ORIGIN + rect.get_center()
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = rect.size
	cs.shape = rs
	b.add_child(cs)
	_add(b)
	return b

func _shadow(base: Vector2, width: float) -> void:
	var sh := World.make_shadow(width)
	sh.position = base + Vector2(0, -2)
	_add(sh)

func _build() -> void:
	var space := ColorRect.new()
	space.position = ORIGIN - Vector2(900, 700)
	space.size = Vector2(1800 + model.w * 32, 1400 + model.h * 32)
	space.color = Color(0.03, 0.09, 0.07) if jungle() else Color(0.015, 0.018, 0.045)
	if desert():
		space.color = DesertView.SPACE
	space.z_index = -22
	_add(space)
	_sky = _layer(-21, _draw_sky.bind())
	_ground = _layer(-20, _draw_ground.bind())
	_ground.modulate = model.tint
	_print_layer = _layer(-17, _draw_prints.bind())
	_glint_layer = _layer(-15, _draw_glints.bind())
	_aurora_layer = _layer(-21, _draw_aurora.bind())
	_fx = _layer(30, _draw_grains.bind())
	_spore_layer = null
	if jungle():
		_spore_layer = _layer(25, _draw_spores.bind())
		var glow := CanvasItemMaterial.new()
		glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_spore_layer.material = glow
	var w := model.w * 32.0
	var h := model.h * 32.0
	for r in [Rect2(0, 0, w, 32), Rect2(0, h - 32, w, 32), Rect2(0, 32, 32, h - 64), Rect2(w - 32, 32, 32, h - 64)]:
		_body(r)
	_body(Rect2(32, model.rift_y * 32.0 + 4, w - 64, 24), 2)   # layer 2: only boots on the ground hit it
	# the rim: a ring of boulders and spires round the basin (a wall of giant trees in the jungle)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	if jungle():
		_jungle_rim(rng)
	if desert():
		desert_view.rim(rng)
	var plain := not jungle() and not desert()
	for x in (model.w if plain else 0):
		for y in [0, model.h - 1]:
			if x % 2 == 0 or y > 0:
				_prop(_t("moon_rocks"), px(Vector2i(x, y)) + Vector2(16 + rng.randi_range(-5, 5), 30), Vector2(32, 48), 4 if rng.randf() < 0.3 and y > 0 else 0)
	for y in range(1, model.h - 1 if plain else 1):
		for x in [0, model.w - 1]:
			if y != model.rift_y:
				_prop(_t("moon_rocks"), px(Vector2i(x, y)) + Vector2(16 + rng.randi_range(-4, 4), 30), Vector2(32, 48), 4 if rng.randf() < 0.4 else 0)
	for c in model.rocks:
		var at: Vector2 = px(c) + Vector2(16, 30)
		_shadow(at, 22.0)
		_prop(_t("moon_rocks"), at, Vector2(32, 48), model.rocks[c])
		_body(Rect2(Vector2(c) * 32.0 + Vector2(4, 12), Vector2(24, 18)))
	ore_nodes.clear()
	for c in model.ores:
		var at: Vector2 = px(c) + Vector2(16, 30)
		var s := _prop(_t("moon_rocks"), at, Vector2(32, 48), int(MoonModel.ORES[model.ores[c]["kind"]]["frame"]))
		ore_nodes[c] = {"sprite": s, "body": _body(Rect2(Vector2(c) * 32.0 + Vector2(3, 10), Vector2(26, 20)))}
	var dome_base := ORIGIN + Vector2(model.dome.get_center().x * 32.0, model.dome.end.y * 32.0)
	_prop(_t("moon_dome"), dome_base, Vector2(192, 144), 0)
	_body(Rect2(Vector2(model.dome.position) * 32.0, Vector2(model.dome.size) * 32.0))
	var ship_base := px(model.lander) + Vector2(16, 30)
	_shadow(ship_base, 58.0)
	var ship := _prop(_t("moonship_flight"), ship_base, Vector2(64, 160), 0)
	ship.offset = Vector2(0, -76)
	_body(Rect2(Vector2(model.lander) * 32.0 + Vector2(-12, 6), Vector2(56, 24)))
	if model.has_post:   # the greenhouse and counter (Marius also has the rover bay and its timed lap)
		post_view.build()
	else:
		post_view.build_fence()
		post_view.build_board()
	fauna_view.build()
	desert_view.build()
	stalker_view.build()
	_build_module()
	_build_depot()
	buggy.build()   # a rover bay at every site (the timed lap stays at Crater Marius)
	for cl in model.cliffs:   # Tycho ridge outcrops: solid rock faces, alternate shapes
		var cb := px(cl) + Vector2(32, 34)
		_shadow(cb, 46.0 * model.shadow_len)
		var tall := 96.0 if jungle() else 64.0
		var cs := _prop(_t("tycho_cliff"), cb, Vector2(64, tall), (cl.x + cl.y) % 2)
		cs.offset = Vector2(0, -(tall * 0.5 - 2.0))
		_body(Rect2(Vector2(cl) * 32.0 + Vector2(2, 12), Vector2(60, 20)))
	if model.mast_cell.x >= 0:   # Tycho Ridge: radio mast with a slow red beacon
		var mb := px(model.mast_cell) + Vector2(16, 30)
		_shadow(mb, 20.0)
		_mast = _prop(_t(model.mast_art), mb, Vector2(32, 96), 0)
		_body(Rect2(Vector2(model.mast_cell) * 32.0 + Vector2(6, 12), Vector2(20, 16)))
		_beacon = PointLight2D.new()   # red pool that pulses with the beacon lamp
		_beacon.texture = Lantern.light_texture()
		_beacon.position = mb + Vector2(0, -84)
		_beacon.color = model.mast_light
		_beacon.texture_scale = 1.15
		_beacon.energy = 0.0
		_add(_beacon)
	_span = _layer(-16, func(): buggy.draw_span(_span))
	_flag = _prop(_t("moon_flag"), px(model.claim) + Vector2(16, 28), Vector2(32, 48), 0)
	_flag.visible = model.flag_planted and model.is_home_site()
	for spec in [[dome_base + Vector2(0, -30), Color(1.0, 0.76, 0.42), 2.2, 0.55], [ship_base + Vector2(0, -50), Color(0.5, 0.72, 1.0), 1.5, 0.45]]:
		var lamp := PointLight2D.new()
		lamp.texture = Lantern.light_texture()
		lamp.position = spec[0]
		lamp.color = spec[1]
		lamp.texture_scale = spec[2]
		lamp.energy = spec[3]
		_add(lamp)

## The farmhouse module beside the lander, porthole lit (Act 5).
func _build_module() -> void:
	if not model.module_rect.has_area():
		return
	var r := model.module_rect
	var base := ORIGIN + Vector2((r.position.x + r.size.x * 0.5) * 32.0, r.end.y * 32.0)
	_shadow(base, 84.0)
	_prop(load("res://assets/sprites/home_module.png"), base, Vector2(96, 80), 0)
	_body(Rect2(Vector2(r.position) * 32.0 + Vector2(2, 8), Vector2(r.size) * 32.0 - Vector2(4, 10)))
	var lamp := PointLight2D.new()
	lamp.texture = Lantern.light_texture()
	lamp.position = base + Vector2(0, -26)
	lamp.color = Color(1.0, 0.74, 0.4)
	lamp.texture_scale = 1.3
	lamp.energy = 0.6
	_add(lamp)

## Your outpost works and its freighter (FreightModel), once built on this world.
var _freighter: Sprite2D
var _lift_t := -1.0
var _works: Array = []   # the nodes of the outpost, so an upgrade or repair can redraw them

func _build_depot() -> void:
	_freighter = null
	_lift_t = -1.0
	model.depot_built = model.depot_rect.has_area() and GameState.freight.has_outpost(model.site_id)
	if not model.depot_built:
		return
	var r := model.depot_rect
	var base := _works_base()
	_build_works(base)
	var pad := ORIGIN + Vector2(r.position.x + 4.0, r.end.y) * 32.0
	_shadow(pad, 44.0)
	_freighter = _prop(load("res://assets/sprites/freighter.png"), pad, Vector2(64, 64), 0)
	var lamp := PointLight2D.new()
	lamp.texture = Lantern.light_texture()
	lamp.position = base + Vector2(-20, -30)
	lamp.color = Color(1.0, 0.76, 0.42)
	lamp.texture_scale = 1.1
	lamp.energy = 0.5
	_add(lamp)

## Redraws the works after an upgrade or a repair, in a puff of dust.
func refresh_depot() -> void:
	if not active or not model.depot_built:
		return
	for n in _works:
		nodes.erase(n)
		if is_instance_valid(n):
			n.queue_free()
	var base := _works_base()
	_build_works(base)
	for i in 4:
		kick(base + Vector2(-48 + i * 32, 2), 8, Vector2.ZERO, 30.0)

func _works_base() -> Vector2:
	var r := model.depot_rect
	return ORIGIN + Vector2(r.position.x + 1.5, r.end.y) * 32.0

## The works building with its upgrades and any storm damage.
func _build_works(base: Vector2) -> void:
	var r := model.depot_rect
	var first := nodes.size()
	_shadow(base, 84.0)
	_prop(load("res://assets/sprites/freight_depot.png"), base, Vector2(96, 80), FreightModel.outpost_ids().find(model.site_id))
	_body(Rect2(Vector2(r.position) * 32.0 + Vector2(2, 10), Vector2(r.size) * 32.0 - Vector2(4, 12)))
	OutpostFx.new().build(self, base, GameState.freight.level(model.site_id), GameState.freight.is_down(model.site_id))
	_works = nodes.slice(first)

## Raises the works where you stand (just bought in the ledger), with a burst of dust.
func raise_depot() -> void:
	if not active or model.depot_built or not model.depot_rect.has_area():
		return
	_build_depot()
	var r := model.depot_rect
	for i in 5:
		kick(ORIGIN + Vector2(r.position.x + 0.5 + i, r.end.y) * 32.0, 10, Vector2.ZERO, 34.0)

## The freighter leaves on its new standing order.
func launch_freighter() -> void:
	if _freighter != null and _lift_t < 0.0:
		_lift_t = 0.0
		sound.emit("freight_spool", 0.7, 1.0)

func _fly_freighter(delta: float) -> void:
	if _freighter == null or _lift_t < 0.0:
		return
	var r := model.depot_rect
	var pad := ORIGIN + Vector2(r.position.x + 4.0, r.end.y) * 32.0
	var before := _lift_t
	_lift_t += delta
	var h := FreightModel.lift_height(_lift_t)
	if before < FreightModel.SPOOL and _lift_t >= FreightModel.SPOOL:
		sound.emit("freight_liftoff", 0.8, 1.0)
	_freighter.region_rect.position.x = 64.0 if _lift_t < FreightModel.SPOOL else 128.0
	_freighter.position.x = pad.x + FreightModel.spool_shake(_lift_t)
	_freighter.offset.y = -32.0 - roundf(h)
	if before < FreightModel.SPOOL and h < 40.0:
		kick(pad, 2, Vector2.ZERO, 46.0)
	if h > 420.0:   # gone over the rim; the next one is already on the pad
		_lift_t = -1.0
		_freighter.region_rect.position.x = 0.0
		_freighter.offset.y = -32.0

func near_module() -> bool:
	return model.module_rect.has_area() and local().distance_to(model.module_door_px()) < 34.0

## Two staggered rows of giant trees and ferns around the basin.
func _jungle_rim(rng: RandomNumberGenerator) -> void:
	var tree := _t("tycho_cliff")
	var spots: Array = []
	for x in range(0, model.w, 2):
		spots.append(Vector2(x * 32.0 + 32.0, 30.0))
		spots.append(Vector2(x * 32.0 + 32.0, model.h * 32.0 + 14.0))
	for y in range(2, model.h - 1, 2):
		spots.append(Vector2(8.0, y * 32.0 + 28.0))
		spots.append(Vector2(model.w * 32.0 - 8.0, y * 32.0 + 28.0))
	for at in spots:
		if absf(at.y - (model.rift_y * 32.0 + 28.0)) < 48.0:
			continue   # the river runs out between the trunks
		var jit := Vector2(rng.randi_range(-8, 8), rng.randi_range(-5, 5))
		var s := _prop(tree, ORIGIN + at + jit, Vector2(64, 96), rng.randi_range(0, 1))
		s.offset = Vector2(0, -46)
		var shade := rng.randf_range(0.7, 0.9)
		s.modulate = Color(shade, shade, shade)
		if rng.randf() < 0.45:   # an odd cycad or boulder at the foot, never a picket line
			_prop(_t("moon_rocks"), ORIGIN + at + Vector2(rng.randi_range(8, 40), rng.randi_range(2, 14)), Vector2(32, 48), 4 if rng.randf() < 0.65 else 0)

## A wet teal-to-gold sky, a ringed neighbour world and two ridges of canopy.
func _draw_jungle_sky() -> void:
	var n := _sky
	var x0 := ORIGIN.x - 200.0
	var wide := model.w * 32.0 + 400.0
	var top := ORIGIN.y - SKY - 40.0
	var cols := [Color(0.1, 0.25, 0.36), Color(0.16, 0.45, 0.5), Color(0.45, 0.68, 0.58), Color(0.93, 0.82, 0.55)]
	var band := (ORIGIN.y + 30.0 - top) / 3.0
	for i in 3:
		var y := top + band * i
		n.draw_polygon(PackedVector2Array([Vector2(x0, y), Vector2(x0 + wide, y), Vector2(x0 + wide, y + band), Vector2(x0, y + band)]), PackedColorArray([cols[i], cols[i], cols[i + 1], cols[i + 1]]))
	var c := ORIGIN + Vector2(model.arrive.x * 32.0 + 170.0, -88.0)
	n.draw_circle(c, 34.0, Color(0.86, 0.9, 0.82, 0.8))
	n.draw_circle(c + Vector2(-7, -8), 22.0, Color(0.95, 0.96, 0.88, 0.7))
	var ring := PackedVector2Array()
	for i in 41:
		var a := TAU * i / 40.0
		ring.append(c + Vector2(cos(a) * 60.0, sin(a) * 12.0).rotated(-0.3))
	n.draw_polyline(ring, Color(0.98, 0.93, 0.75, 0.75), 3.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for layer_i in 2:
		var col := Color(0.14, 0.38, 0.33) if layer_i == 0 else Color(0.05, 0.2, 0.16)
		var x := x0
		while x < x0 + wide:
			var r := rng.randf_range(16.0, 34.0)
			n.draw_circle(Vector2(x, ORIGIN.y - 14.0 + 20.0 * layer_i - rng.randf_range(0.0, 22.0)), r, col)
			x += r * 1.1
		n.draw_rect(Rect2(x0, ORIGIN.y - 14.0 + 20.0 * layer_i, wide, 40.0), col)

func _draw_spores() -> void:
	var tt := Time.get_ticks_msec() / 1000.0
	var seen := Rect2(player.position - Vector2(360, 220), Vector2(720, 440))
	for i in 220:
		var s := MoonWalk.spore(i, tt, model.w, model.h)
		var at: Vector2 = ORIGIN + s["pos"]
		if not seen.has_point(at):
			continue
		var a: float = s["alpha"]
		var col := Color(0.55, 1.0, 0.6) if i % 3 else Color(1.0, 0.85, 0.4)
		_spore_layer.draw_circle(at, 3.5, Color(col, 0.12 * a))
		_spore_layer.draw_rect(Rect2(at.round() - Vector2(1, 1), Vector2(2, 2)), Color(col, 0.85 * a))

## Stars, and home hanging in the black above the north rim.
func _draw_sky() -> void:
	if jungle():
		_draw_jungle_sky()
		return
	if desert():
		desert_view.draw_sky(_sky)
		return
	var n := _sky
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 150:
		var at := ORIGIN + Vector2(rng.randf_range(-200, model.w * 32 + 200), rng.randf_range(-SKY - 40, 20)).round()
		var a := rng.randf_range(0.35, 0.95)
		n.draw_rect(Rect2(at, Vector2.ONE * (2.0 if rng.randf() < 0.08 else 1.0)), Color(0.9, 0.93, 1.0, a))
	if model.no_earth:
		draw_far_sun(n, ORIGIN + Vector2(model.mast_cell.x * 32.0 + 150, -92), 9.0)
	else:
		draw_earth(n, ORIGIN + Vector2(model.arrive.x * 32.0 + 190, -78), 46.0)

## A distant small sun: glare rings, a hard white disc.
static func draw_far_sun(n: CanvasItem, c: Vector2, r: float) -> void:
	for i in 4:
		n.draw_circle(c, r * (4.0 - i), Color(0.8, 0.92, 1.0, 0.035 + 0.03 * i))
	n.draw_circle(c, r * 1.15, Color(0.85, 0.95, 1.0, 0.5))
	n.draw_circle(c, r, Color(1.0, 1.0, 0.97))

## A little home world of our own making: ocean, two land shapes, cloud streaks and a night side.
static func draw_earth(n: CanvasItem, c: Vector2, r: float) -> void:
	n.draw_circle(c, r * 1.12, Color(0.35, 0.65, 1.0, 0.16))
	n.draw_circle(c, r, Color(0.13, 0.34, 0.66))
	n.draw_circle(c + Vector2(-0.12, -0.14) * r, r * 0.8, Color(0.19, 0.45, 0.78))
	for blob in [[[-0.55, -0.35], [-0.2, -0.55], [0.12, -0.4], [-0.05, -0.12], [-0.3, 0.02], [-0.52, -0.1]],
			[[0.05, 0.12], [0.38, 0.05], [0.5, 0.3], [0.28, 0.62], [0.12, 0.4]]]:
		var pts := PackedVector2Array()
		for p in blob:
			pts.append(c + Vector2(p[0], p[1]) * r)
		n.draw_colored_polygon(pts, Color(0.3, 0.55, 0.3))
	for streak in [[-0.7, -0.1, 0.55], [-0.15, -0.68, 0.5], [0.0, 0.3, 0.62], [-0.5, 0.52, 0.5], [0.22, -0.24, 0.45]]:
		var a := c + Vector2(streak[0], streak[1]) * r
		n.draw_line(a, a + Vector2(streak[2] * r, -0.05 * r), Color(1, 1, 1, 0.75), maxf(1.0, r * 0.07))
	var night := PackedVector2Array()
	for i in 13:
		var an := -PI * 0.5 + PI * i / 12.0
		night.append(c + Vector2(cos(an), sin(an)) * r)
	for i in 13:
		var an := PI * 0.5 - PI * i / 12.0
		night.append(c + Vector2(cos(an) * 0.45, sin(an)) * r)
	n.draw_colored_polygon(night, Color(0.01, 0.02, 0.08, 0.62))

func _draw_ground() -> void:
	var g := _t("moon_ground")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for y in model.h:
		for x in model.w:
			var f := rng.randi_range(0, 5)
			_ground.draw_texture_rect_region(g, Rect2(px(Vector2i(x, y)), Vector2(32, 32)), Rect2(f * 32, 0, 32, 32))
	# the lit lip of the north rim against the black
	if jungle():
		_draw_undergrowth()
	elif desert():
		desert_view.draw_scrub(_ground)
	else:
		_ground.draw_rect(Rect2(ORIGIN, Vector2(model.w * 32, 3)), Color(0.78, 0.8, 0.84))
	var cr := _t("moon_craters")
	for c in model.craters:
		_ground.draw_texture_rect_region(cr, Rect2(ORIGIN + (c["pos"] as Vector2), Vector2(128, 96)), Rect2(int(c["frame"]) * 128, 0, 128, 96))
	if model.rays > 0:   # Tycho: pale ejecta streaks fan out from the ridge crater, fading with distance
		var rr := RandomNumberGenerator.new()
		rr.seed = 77
		var src := ORIGIN + Vector2(model.w * 32.0 * 0.62, model.rift_y * 32.0 - 40.0)
		for i in model.rays:
			var a := rr.randf_range(0.0, TAU)
			var len := rr.randf_range(220.0, 620.0)
			var wd := float(rr.randi_range(2, 5))
			for k in 6:
				var f0 := float(k) / 6.0
				var f1 := float(k + 1) / 6.0
				_ground.draw_line(src + Vector2(cos(a), sin(a)) * (60.0 + len * f0), src + Vector2(cos(a), sin(a)) * (60.0 + len * f1), Color(0.93, 0.92, 0.88, 0.2 * (1.0 - f0)), wd)
	var rift := _t("moon_rift")
	for x in range(0, model.w):
		_ground.draw_texture_rect_region(rift, Rect2(px(Vector2i(x, model.rift_y)), Vector2(32, 32)), Rect2(0, 0, 32, 32))

## Low ferns and flowers you can walk through, thickest away from the river.
func _draw_undergrowth() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	for i in model.w * model.h / 5:
		var at := (ORIGIN + Vector2(rng.randf_range(34.0, model.w * 32.0 - 34.0), rng.randf_range(34.0, model.h * 32.0 - 20.0))).round()
		if absf(at.y - ORIGIN.y - model.rift_y * 32.0 - 16.0) < 34.0:
			continue
		var kind := rng.randi_range(0, 5)
		if kind < 4:   # a fan of fronds
			var base := Color(0.16, 0.42, 0.22) if kind < 2 else Color(0.22, 0.52, 0.26)
			for k in 5:
				var a := -PI * 0.5 + (k - 2) * 0.55
				var tip := at + Vector2(cos(a) * 9.0, sin(a) * 7.0 + absf(k - 2) * 1.5)
				_ground.draw_line(at + Vector2(1, 1), tip + Vector2(1, 1), Color(0.04, 0.12, 0.07, 0.5), 2.0)
				_ground.draw_line(at, tip, base, 2.0)
				_ground.draw_rect(Rect2(tip, Vector2(1, 1)), base.lightened(0.35))
		else:   # a bright bloom
			var bloom := Color(0.95, 0.45, 0.75) if kind == 4 else Color(1.0, 0.72, 0.28)
			for d in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
				_ground.draw_rect(Rect2(at + d, Vector2(2, 2)), bloom)
			_ground.draw_rect(Rect2(at, Vector2(2, 2)), Color(1.0, 0.95, 0.6))

func _draw_prints() -> void:
	for p in prints:
		var dir: Vector2 = p["dir"]
		var at: Vector2 = (p["pos"] as Vector2) + dir.orthogonal() * 3.5 * float(p["side"])
		var along := Vector2(3, 5) if absf(dir.y) > absf(dir.x) else Vector2(5, 3)
		var sk := float(p.get("skid", 0.0))
		if sk > 0.0:   # a scored scratch on the ice: longer along the slide, pale with a dark edge
			var ln := 6.0 + 10.0 * sk
			var a0 := at - dir * ln * 0.5
			_print_layer.draw_line(a0 + Vector2(1, 1), at + dir * ln * 0.5 + Vector2(1, 1), Color(0.15, 0.2, 0.3, 0.5), 1.0)
			_print_layer.draw_line(a0, at + dir * ln * 0.5, Color(0.9, 0.97, 1.0, 0.35 + 0.4 * sk), 1.0)
			continue
		var r := Rect2((at - along * 0.5).round(), along)
		var lip := Color(0.55, 0.7, 0.35, 0.25) if jungle() else Color(0.86, 0.88, 0.92, 0.4)
		var dent := Color(0.12, 0.1, 0.04, 0.4) if jungle() else Color(0.2, 0.2, 0.25, 0.55)
		if desert():
			lip = Color(1.0, 0.86, 0.6, 0.45)
			dent = Color(0.45, 0.2, 0.18, 0.4)
		_print_layer.draw_rect(Rect2(r.position + Vector2(1, 1), r.size), lip)   # the lit far edge
		_print_layer.draw_rect(r, dent)

## Green and violet curtains over the north rim (data \"aurora\" bands); only the strip the camera can see is drawn.
func _draw_aurora() -> void:
	if model.aurora <= 0:
		return
	var tt := Time.get_ticks_msec() / 1000.0
	var span := model.w * 32.0 + 400.0
	var cols := [Color(0.25, 1.0, 0.7), Color(0.55, 0.5, 1.0), Color(0.3, 0.9, 1.0)]
	var step := 10.0
	for band in model.aurora + 1:
		var c: Color = cols[band % cols.size()]
		var x := -200.0
		while x < span - 200.0:
			var k := MoonWalk.aurora_column(band, (x + 200.0) / span, tt)
			var base := float(k["base"])
			var top := base - float(k["height"])
			var a := float(k["alpha"])
			var x0 := ORIGIN.x + x
			var pts := PackedVector2Array([Vector2(x0, ORIGIN.y + top), Vector2(x0 + step, ORIGIN.y + top), Vector2(x0 + step, ORIGIN.y + base), Vector2(x0, ORIGIN.y + base)])
			_aurora_layer.draw_polygon(pts, PackedColorArray([Color(c, 0.0), Color(c, 0.0), Color(c, a), Color(c, a)]))
			x += step

func _draw_glints() -> void:
	var tt := Time.get_ticks_msec() / 1000.0
	var sun := MoonWalk.sun_angle(fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0))
	var gi := -1
	for g in _glints:
		gi += 1
		var a := MoonWalk.glint_alpha(tt, float(g["phase"])) * MoonWalk.sun_gain(MoonWalk.glint_face(gi), sun)
		if a <= 0.02:
			continue
		var at := ORIGIN + (g["pos"] as Vector2).round()
		var c := Color(0.85, 0.97, 1.0, a)
		_glint_layer.draw_rect(Rect2(at - Vector2(0, 1), Vector2(1, 3)), c)
		_glint_layer.draw_rect(Rect2(at - Vector2(1, 0), Vector2(3, 1)), c)
		_glint_layer.draw_rect(Rect2(at, Vector2(1, 1)), Color(1, 1, 1, a))

func _draw_grains() -> void:
	for g in grains:
		var at := MoonWalk.dust_pos(g["from"], g["v"], g["t"]).round()
		var gc := Color(0.5, 0.4, 0.24, 0.95) if jungle() else MoonWalk.grain_color(model.tint)
		_fx.draw_rect(Rect2(at, Vector2(2, 2)), DesertView.GRAIN if desert() else gc)

## Throws n grains of regolith from the boots.
func kick(at: Vector2, n: int, motion: Vector2, strength: float) -> void:
	for i in n:
		var v := MoonWalk.dust_vel(i, n, motion, strength)
		grains.append({"from": at, "v": v, "t": 0.0, "life": MoonWalk.dust_life(v)})

## Space: a low-gravity leap.
func leap() -> bool:
	if not active or walk == null or not walk.can_leap() or not player.is_physics_processing():
		return false
	takeoff = player.position
	player.move_v = walk.leap(player.move_v, Input.get_vector("move_left", "move_right", "move_up", "move_down") if player.auto_input == Vector2.ZERO else player.auto_input)
	player.collision_mask = 1
	var puff := MoonWalk.leap_dust(walk.ground_mult)
	kick(player.position, int(puff["n"]), Vector2.ZERO, float(puff["strength"]))
	sound.emit("step_wood", 0.7, 0.55)
	return true

func over_rift(local_pos: Vector2) -> bool:
	var top := model.rift_y * 32.0 + 4.0
	return local_pos.y > top - RIFT_BAND and local_pos.y < top + 24.0 + RIFT_BAND

func _touchdown() -> void:
	if over_rift(local()):
		player.position = takeoff
		player.move_v = Vector2.ZERO
		player.cam_focus = takeoff
		model.air = maxf(1.0, model.air - MoonModel.FALL_AIR)
		player.shake(2.0, 0.3)
		sound.emit("tree_fall", 0.6, 1.3)
		message.emit("You dropped into the rift and scrambled out. Scraped suit: air leaked. Take a run at it")
		return
	kick(player.position, 22, player.move_v, 34.0)
	player.squash_left = MoonWalk.land_squash(walk.land_speed)
	player.shake(0.8, 0.12)
	sound.emit("step_wood", 0.9, 0.45)

func _process(delta: float) -> void:
	if not _glints.is_empty() and active:
		_glint_layer.queue_redraw()
	if _aurora_layer != null and active and model.aurora > 0:
		_aurora_layer.queue_redraw()
	if _mast != null and is_instance_valid(_mast):
		var on := fmod(Time.get_ticks_msec() / 1000.0, 2.4) < 0.5
		_mast.region_rect.position.x = 32.0 if on else 0.0
		if _beacon != null and is_instance_valid(_beacon):
			_beacon.energy = lerpf(_beacon.energy, 0.7 if on else 0.0, 0.35)
	if not active:
		return
	t += delta
	for g in grains:
		g["t"] += delta
	grains = grains.filter(func(g): return g["t"] < g["life"])
	_fx.queue_redraw()
	if walk.landed:
		walk.landed = false
		_touchdown()
	buggy.process(delta)
	fauna_view.process(delta)
	_fly_freighter(delta)
	desert_view.process(delta)
	stalker_view.process(delta)
	if model.mast_cell.x >= 0 and not _mast_seen and local().distance_to(MoonModel.cell_px(model.mast_cell)) < 64.0:
		_mast_seen = true
		story_event.emit(model.mast_event)
	walk.ground_mult = MoonWalk.crater_mult(model.craters, local())
	walk.grip_mult = MoonWalk.ice_grip(model.slick) * model.boot_grip
	if _spore_layer != null:
		_spore_layer.queue_redraw()
	_span.queue_redraw()
	if not walk.airborne:
		player.collision_mask = 3
		var moved := player.position.distance_to(_last)
		if moved < 20.0:
			_walked += moved
		if _walked >= STRIDE and not buggy.driving:
			_walked = 0.0
			_side = -_side
			var dir := player.move_v.normalized() if player.move_v.length() > 5.0 else CombatModel.facing_vec(player.facing)
			prints.append({"pos": player.position, "dir": dir, "side": _side})
			if prints.size() > MAX_PRINTS:
				prints.pop_front()
			_print_layer.queue_redraw()
			kick(player.position, 3, player.move_v, 12.0)
	_last = player.position
	if player.is_physics_processing():
		match model.breathe(delta * (0.2 if buggy.driving else 1.0), local(), player.sprinting and not buggy.driving, desert_view.heat() if desert() else 1.0):
			"low":
				message.emit("Water low: find a well, the dome or the lander" if model.thirsty() else "Suit air low: get to the dome or the lander")
			"out":
				_rescue()
		if model.air <= MoonModel.AIR_LOW and not model.near_air(local()):
			_beep -= delta
			if _beep <= 0.0:
				_beep = 1.6
				sound.emit("reel_click", 0.7, 1.7)
	_hud.size = get_viewport().get_visible_rect().size
	_hud.queue_redraw()

func _rescue() -> void:
	if buggy.driving:
		buggy.dismount()
	player.position = ORIGIN + MoonModel.cell_px(model.arrive)
	player.move_v = Vector2.ZERO
	player.cam_focus = player.position
	_last = player.position
	walk.airborne = false
	walk.h = 0.0
	model.air = model.air_cap()
	rescued.emit(MoonModel.RESCUE_ENERGY)
	message.emit(("You ran dry and fainted. The lander drone dragged you back (-%d energy)" if model.thirsty() else "Your air ran out. The lander's tether hauled you home, dizzy (-%d energy)") % int(MoonModel.RESCUE_ENERGY))

func target_cell() -> Vector2i:
	return PlayerMath.facing_tile(player.position, player.facing) - CELL_OFFSET

## Pickaxe on the faced rock. Returns the toast text ("" = nothing happened).
func use_pickaxe(power: int) -> String:
	if not active or walk.airborne or buggy.driving or fauna_view.riding():
		return ""
	var c := target_cell()
	var res := model.hit_ore(c, power)
	if res.is_empty():
		return ""
	var node: Dictionary = ore_nodes.get(c, {})
	var at := px(c) + Vector2(16, 24)
	if res.has("id"):
		if not node.is_empty():
			node["sprite"].queue_free()
			node["body"].queue_free()
			ore_nodes.erase(c)
		kick(at, 26, Vector2.ZERO, 40.0)
		ore_broken.emit(String(res["id"]), int(res["n"]), at)
		return "Got %s" % String(res["id"]).replace("_", " ")
	kick(at, 8, Vector2.ZERO, 26.0)
	if not node.is_empty():
		var s: Sprite2D = node["sprite"]
		var x := s.position.x
		var tw := create_tween()
		tw.tween_property(s, "position:x", x + 2.0, 0.04)
		tw.tween_property(s, "position:x", x - 2.0, 0.04)
		tw.tween_property(s, "position:x", x, 0.04)
	return "Hit"

func near_lander() -> bool:
	return local().distance_to(MoonModel.cell_px(model.lander) + Vector2(0, 24)) < 56.0

func near_claim() -> bool:
	return local().distance_to(MoonModel.cell_px(model.claim)) < 44.0

func interact() -> bool:
	if not active or walk.airborne:
		return false
	if fauna_view.riding():   # the saddle comes first: E always gets you down
		return fauna_view.interact()
	if buggy.interact():
		return true
	if near_module() and not buggy.driving:
		house_wanted.emit()
		return true
	if fauna_view.interact():
		return true
	if near_lander() and not buggy.driving:
		home_wanted.emit()
		return true
	if (post_view.interact() if model.has_post else post_view.site_interact()):
		return true
	if model.is_home_site() and near_claim() and not model.flag_planted:
		model.flag_planted = true
		_flag.visible = true
		kick(px(model.claim) + Vector2(16, 28), 20, Vector2.ZERO, 30.0)
		sound.emit("coin", 0.9, 0.6)
		story_event.emit("moon_flag")
		return true
	return fauna_view.whistle()

func prompt() -> String:
	if not active:
		return ""
	if fauna_view.riding():
		return fauna_view.prompt()
	if buggy.driving or buggy.near_park():
		return buggy.prompt()
	if near_lander():
		return "{interact}: Fly home"
	if near_module():
		return "{interact}: Go into your house"
	if model.is_home_site() and near_claim() and not model.flag_planted:
		return "{interact}: Plant grandmother's claim flag"
	var fp := fauna_view.prompt()
	if fp != "":
		return fp
	var pp := post_view.prompt() if model.has_post else post_view.site_prompt()
	if pp != "":
		return pp
	if model.near_air(local()) and not model.air_free:
		return ("Drinking" if model.thirsty() else "Suit refilling") + "    Space: Leap    {use_tool}: Mine (pickaxe)"
	if fauna_view.can_whistle():
		return "{interact}: Whistle for your strider    Space: Leap"
	if desert():
		var g := desert_view.gust()
		if g["phase"] != "calm":
			return "In the lee of a rock" if desert_view.lee else "Sandstorm gust! Get behind a rock or brace (Ctrl)"
		if model.shaded(local()):
			return "Shade: water lasts longer    Space: Leap"
		return "Space: Leap    Ctrl: Creep (maws hunt footfalls)    {use_tool}: Mine / strike"
	return "Space: Leap    {use_tool}: Mine (pickaxe)"

func _draw_hud() -> void:
	var size := _hud.size
	buggy.draw_hud(_hud)
	var font := ThemeDB.fallback_font
	if not model.air_free:
		_draw_air(size, font)
	_draw_home_arrow(size, font)

func _draw_air(size: Vector2, font: Font) -> void:
	var box := Rect2(size.x - 172, 8, 164, 18)
	_hud.draw_rect(box, TextPlate.BG)
	_hud.draw_rect(box, TextPlate.RIM, false, 1.0)
	_hud.draw_string(font, box.position + Vector2(7, 13), model.gauge, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.92, 0.7))
	var f := HudBars.frac(model.air, model.air_cap())
	var col := HudBars.bar_color(f)
	if model.air <= MoonModel.AIR_LOW and fmod(t, 0.6) < 0.3:
		col = col.lightened(0.45)
	var left := 48.0 if model.thirsty() else 31.0
	if model.thirsty() and f > 0.3:
		col = Color(0.35, 0.72, 0.95)
	var bar := Rect2(box.position + Vector2(left, 5), Vector2(131.0 - left, 8))
	_hud.draw_rect(bar, Color(0.07, 0.05, 0.04))
	_hud.draw_rect(Rect2(bar.position + Vector2(1, 1), Vector2((bar.size.x - 2) * f, 6)), col)
	_hud.draw_string(font, box.position + Vector2(135, 13), "%d" % int(ceil(model.air)), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.92, 0.7))

## An arrow back to the lander when it is off screen.
func _draw_home_arrow(size: Vector2, font: Font) -> void:
	var home := ORIGIN + MoonModel.cell_px(model.lander)
	var on_screen: Vector2 = player.get_viewport().get_canvas_transform() * home
	if Rect2(Vector2(24, 60), size - Vector2(48, 150)).has_point(on_screen):
		return
	var dir := (on_screen - size * 0.5).normalized()
	var at := size * 0.5 + dir * minf(size.x * 0.42 / maxf(absf(dir.x), 0.01), size.y * 0.23 / maxf(absf(dir.y), 0.01))
	var side := dir.orthogonal()
	var gold := Color(1.0, 0.83, 0.3)
	_hud.draw_colored_polygon(PackedVector2Array([at + dir * 12.0, at - dir * 4.0 + side * 9.0, at - dir * 4.0 - side * 9.0]), Color(0.1, 0.07, 0.03))
	_hud.draw_colored_polygon(PackedVector2Array([at + dir * 9.0, at - dir * 2.0 + side * 6.0, at - dir * 2.0 - side * 6.0]), gold)
	_hud.draw_string(font, at - dir * 22.0 + Vector2(-20, 4), "Lander", HORIZONTAL_ALIGNMENT_CENTER, 40, 9, gold)
