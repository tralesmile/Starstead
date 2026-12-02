class_name ShipSite
extends Node2D
## The Moon rocket pad in the world beside the barn: pad, gantry crane, delivered crates, the rocket as far as
## you have built it, and the crane lift (a swinging load, CraneMath). Hold {use_tool} to haul on the tag lines.

signal story_event(name: String)
signal said(msg: String)
signal sound(name: String, gain: float, pitch: float)
signal dust(at: Vector2, n: int)
signal started
signal ended

const BASE := Vector2(42.5 * 32.0, 19.0 * 32.0 - 8.0)   # the rocket's foot (ShipModel.base_px)
const MAST := BASE + Vector2(-84, 0)                     # the crane mast's foot
const JIB_Y := -172.0                                    # jib underside, from the foot
const STACK_X := -52.0                                   # where parts wait, from the rocket
const GROUND_LEN := 122.0
const CARRY_LEN := 24.0
const SET_LEN: Array[float] = [112.0, 94.0, 74.0, 24.0, 106.0]   # cable length when each part seats
const SETTLE := 1.4                                      # seconds to admire it before control returns

var player: Player
var running := false
var lift: Dictionary = {}
var _after := 0.0
var _clock := 0.0
var _wind := 0.0
var _cam: Camera2D
var _from := Vector2.ZERO
var _shake := 0.0
var _t := 0.0
var _root: Node2D
var _rocket: Sprite2D
var _crates: Sprite2D
var _bars: Sprite2D
var _load: Sprite2D
var _cable: Node2D
var _bodies: Array[CollisionShape2D] = []
var _ui: Control
var _lamps: Array[PointLight2D] = []
var _booth: Sprite2D
var _barrier := 0.0   # seconds the customs arm stays up after you are waved through
var _booth_body: CollisionShape2D
const BOOTH_FOOT := Vector2(1436.0, 632.0)

func setup(p: Player) -> ShipSite:
	player = p
	y_sort_enabled = true
	var pad := Sprite2D.new()
	pad.texture = load("res://assets/sprites/moonship_pad.png")
	pad.centered = false
	pad.position = Vector2(ShipModel.RECT.position) * 32.0
	pad.z_index = -5
	add_child(pad)
	_root = Node2D.new()   # y-sorted at the rocket's foot, so you can walk behind it
	_root.position = BASE
	add_child(_root)
	var crane := _sprite("moonship_crane", MAST - BASE + Vector2(-16, -190))
	_root.add_child(crane)
	_rocket = _sprite("moonship", Vector2(-32, -158))
	_rocket.region_enabled = true
	_root.add_child(_rocket)
	_crates = _sprite("moonship_crates", Vector2(STACK_X - 40, -30))
	_crates.region_enabled = true
	_root.add_child(_crates)
	_bars = _sprite("moonship_crates", Vector2(STACK_X - 11, -25))
	_bars.region_enabled = true
	_root.add_child(_bars)
	for spec in [[MAST - BASE + Vector2(10, -150), Color(1.0, 0.76, 0.42), 2.6, 0.9], [Vector2(0, -46), Color(0.45, 0.72, 1.0), 1.4, 0.7]]:
		var lamp := PointLight2D.new()   # a work lamp on the crane, and the finished rocket's own blue glow
		lamp.texture = Lantern.light_texture()
		lamp.position = spec[0]
		lamp.color = spec[1]
		lamp.texture_scale = spec[2]
		lamp.energy = 0.0
		lamp.visible = false
		lamp.set_meta("dim", spec[3])
		lamp.add_to_group("night_lights")
		_root.add_child(lamp)
		_lamps.append(lamp)
	_cable = Node2D.new()
	_cable.draw.connect(_draw_cable)
	_root.add_child(_cable)
	_load = _sprite("moonship_parts", Vector2.ZERO)
	_load.region_enabled = true
	_load.visible = false
	_root.add_child(_load)
	for box in [[Vector2(0, -12), Vector2(58, 20)], [MAST - BASE + Vector2(0, -8), Vector2(18, 12)]]:
		var body := StaticBody2D.new()
		body.position = box[0]
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = box[1]
		cs.shape = rs
		body.add_child(cs)
		_root.add_child(body)
		_bodies.append(cs)
	_booth = _sprite("customs_booth", BOOTH_FOOT - Vector2(32, 60))   # the Vance customs checkpoint: built once you have flown
	_booth.region_enabled = true
	_booth.region_rect = Rect2(0, 0, 64, 64)
	_booth.z_index = 0
	add_child(_booth)
	for spec in [[Vector2(12, 11), Color(1.0, 0.7, 0.28), 1.8, 1.0], [Vector2(25, 39), Color(1.0, 0.8, 0.45), 1.0, 0.7]]:
		var bl := PointLight2D.new()   # the beacon lamp and the desk lamp glow after dark (hidden with the booth until you have flown)
		bl.texture = Lantern.light_texture()
		bl.position = spec[0]
		bl.color = spec[1]
		bl.texture_scale = spec[2]
		bl.energy = 0.0
		bl.visible = false
		bl.set_meta("dim", spec[3])
		bl.add_to_group("night_lights")
		_booth.add_child(bl)
	var bb := StaticBody2D.new()
	bb.position = BOOTH_FOOT + Vector2(-8, -8)
	_booth_body = CollisionShape2D.new()
	var brs := RectangleShape2D.new()
	brs.size = Vector2(34, 14)
	_booth_body.shape = brs
	bb.add_child(_booth_body)
	add_child(bb)
	var layer := CanvasLayer.new()
	layer.layer = 12
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	_ui.visible = false
	layer.add_child(_ui)
	add_child(layer)
	refresh()
	return self

func _sprite(name_: String, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/sprites/%s.png" % name_)
	s.centered = false
	s.position = at
	return s

func active() -> bool:
	return ShipModel.site_open(GameState.story.done)

## True when the pad takes this cell, so it cannot be tilled or built on.
func blocks(cell: Vector2i) -> bool:
	return active() and ShipModel.RECT.has_point(cell)

func prompt() -> String:
	if running or not active() or not ShipModel.near_site(player.position):
		return ""
	var s: ShipModel = GameState.ship
	match s.state(GameState.clock.day):
		"crane":
			return "{interact}: Moon rocket (a part is ready to lift)"
		"building":
			return "{interact}: Moon rocket (assembling)"
		"done":
			return "{interact}: Your Moon rocket (look over it, or fly)"
	return "{interact}: Work on your Moon rocket (%d of %d parts)" % [s.installed, s.parts.size()]

func refresh() -> void:
	var on := active()
	visible = on
	for cs in _bodies:
		if cs.disabled == on:
			cs.set_deferred("disabled", not on)
	if not on:
		return
	var flown: bool = GameState.moon.trips > 0
	_booth.visible = flown
	_booth_body.set_deferred("disabled", not flown)
	_booth.region_rect.position.x = 64.0 if _barrier > 0.0 else 0.0
	var s: ShipModel = GameState.ship
	_lamps[1].enabled = s.complete()
	_rocket.region_rect = Rect2(64.0 * s.installed, 0, 64, 160)
	var st := s.state(GameState.clock.day)
	var waiting := st == "building" or st == "crane"
	_show_pile(_crates, 0, 0 if running or waiting else ShipModel.pile_stage(s.current().get("items", {}), s.stock, false))
	_show_pile(_bars, 1, 0 if running or waiting else ShipModel.pile_stage(s.current().get("items", {}), s.stock, true))
	if not running:
		_load.visible = waiting
		if waiting:   # the assembled part sits on the ground under the jib
			_load.region_rect = Rect2(48.0 * s.installed, 0, 48, 48)
			_load.position = Vector2(STACK_X - 24, JIB_Y + GROUND_LEN - 2.0)
			_load.rotation = 0.0

func _show_pile(sprite: Sprite2D, row: int, stage: int) -> void:
	sprite.visible = stage > 0
	sprite.region_rect = Rect2(40.0 * maxi(stage - 1, 0), 32.0 * row, 40, 32)

## Starts the crane. False when no part is waiting.
func start_lift(wind: float) -> bool:
	var s: ShipModel = GameState.ship
	if running or s.state(GameState.clock.day) != "crane":
		return false
	running = true
	_after = 0.0
	_t = 0.0
	_wind = wind
	lift = CraneMath.new_state(STACK_X, 0.0, GROUND_LEN, CARRY_LEN, SET_LEN[s.installed % SET_LEN.size()])
	_load.region_rect = Rect2(48.0 * s.installed, 0, 48, 48)
	_load.visible = true
	_crates.visible = false
	_bars.visible = false
	_from = player.camera.get_screen_center_position()
	_cam = Camera2D.new()
	_cam.zoom = player.camera.zoom
	_cam.position = _from
	add_child(_cam)
	_cam.make_current()
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	_ui.visible = true
	_place_load()
	sound.emit("reel_click", 0.8, 0.5)
	started.emit()
	return true

func handle(e: InputEvent) -> bool:
	if not running:
		return false
	if _t > 0.5 and (e.is_action_pressed("interact") or e.is_action_pressed("pause")):
		finish()
	return true

## Ends the scene (also the skip): the part is seated whatever the crane was doing.
func finish() -> void:
	if not running:
		return
	if lift.get("phase", "") != "done":
		_seat()
	running = false
	_ui.visible = false
	_cam.queue_free()
	_cam = null
	player.camera.make_current()
	player.set_physics_process(true)
	refresh()
	ended.emit()

func _seat() -> void:
	lift["phase"] = "done"
	var p: Dictionary = GameState.ship.install(GameState.clock.day)
	if p.is_empty():
		return
	_load.visible = false
	_rocket.region_rect = Rect2(64.0 * GameState.ship.installed, 0, 64, 160)
	_shake = 3.0
	sound.emit("tree_fall", 0.8, 0.8)
	sound.emit("coin", 0.6, 0.6)
	dust.emit(BASE + Vector2(0, -4), 18)
	said.emit(str(p.get("say", "")))
	story_event.emit("ship_part")
	if GameState.ship.complete():
		story_event.emit("ship_done")

func _place_load() -> void:
	var at := Vector2(float(lift["x"]), JIB_Y)
	var a := -float(lift["angle"])   # a load displaced to +x tips its lower end that way
	_load.rotation = a
	_load.position = at + Vector2(0, float(lift["len"])).rotated(a) + Vector2(-24, -2).rotated(a)
	_cable.queue_redraw()

func _draw_cable() -> void:
	if not running or lift.get("phase", "") == "done":
		return
	var top := Vector2(float(lift["x"]), JIB_Y)
	var p := CraneMath.load_pos(lift)
	var foot := Vector2(p.x, JIB_Y + p.y)
	_cable.draw_rect(Rect2(top + Vector2(-5, -3), Vector2(10, 5)), Color(0.14, 0.12, 0.1))   # trolley
	_cable.draw_rect(Rect2(top + Vector2(-4, -3), Vector2(8, 2)), Color(0.72, 0.5, 0.24))
	_cable.draw_line(top, foot, Color(0.13, 0.1, 0.08), 2.0)
	_cable.draw_line(top + Vector2(-0.5, 0), foot + Vector2(-0.5, 0), Color(0.78, 0.68, 0.46), 0.7)

func _process(delta: float) -> void:
	_clock += delta
	_barrier = maxf(0.0, _barrier - delta)
	refresh()
	if not running:
		return
	_t += delta
	if lift["phase"] != "done":
		var before := str(lift["phase"])
		CraneMath.step(lift, _wind, Input.is_action_pressed("use_tool"), delta)
		if before != str(lift["phase"]) and lift["phase"] != "done":
			sound.emit("reel_click", 0.6, 0.55)
		if lift["touched"]:
			_seat()
		else:
			_place_load()
	else:
		_after += delta
		if _after >= SETTLE:
			finish()
			return
	_cable.queue_redraw()
	_shake = move_toward(_shake, 0.0, 7.0 * delta)
	_cam.position = _from.lerp(BASE + Vector2(-20, -70), smoothstep(0.0, 1.0, _t))
	_cam.offset = Vector2(sin(_clock * 71.0), cos(_clock * 53.0)) * _shake
	_ui.size = get_viewport().get_visible_rect().size
	_ui.queue_redraw()

func _draw_ui() -> void:
	var size := _ui.size
	var font := ThemeDB.fallback_font
	var line := "The part is seated." if lift.get("phase", "") == "done" else KeyBinds.fill("Hold {use_tool} to steady the load    {interact} / Esc: skip")
	var w := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
	_ui.draw_rect(Rect2((size.x - w) * 0.5 - 8, size.y - 30, w + 16, 19), Color(0.16, 0.1, 0.05, 0.85))
	_ui.draw_string(font, Vector2((size.x - w) * 0.5, size.y - 17), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1.0, 0.92, 0.7))

## The customs arm swings up for a few seconds once you are through.
func raise_barrier() -> void:
	_barrier = 6.0
