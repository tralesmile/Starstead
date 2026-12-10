class_name CarSprite
extends Node2D
## A car drawn from 32 headings in three layers (wheels, tinted paint, trim). Add it as a child of any node that
## rotates with the car's heading: it stays upright and picks the matching frame. feed() drives the sprung body.

static var _tex: Dictionary = {}   # style -> [wheels, paint, trim]

var style := ""

const KIT_FRAME_H := 90.0    # kit sheets are taller than the sedan's (the wing stands above it)
const KIT_GROUND := 56.0
## drawn in this order, so the wing sits over the rack and both over the stripes
const KIT_DRAW := ["stripes", "bull_bar", "roof_rack", "spoiler"]

var kit_ids: Array = []
var _kit_layers: Array[Sprite2D] = []

var wheels: Sprite2D
var paint: Sprite2D
var trim: Sprite2D
var _body: Node2D
var _spring := CarBody.rest()
var _prev_vel := Vector2.ZERO
var _heading := 0.0

func _init() -> void:
	wheels = _layer()
	add_child(wheels)
	_body = Node2D.new()
	add_child(_body)
	paint = _layer()
	_body.add_child(paint)
	trim = _layer()
	_body.add_child(trim)
	set_style(VehicleStyles.SEDAN)
	set_paint(GarageModel.PAINTS[0]["color"])

func _layer() -> Sprite2D:
	var s := Sprite2D.new()
	s.hframes = 8
	s.vframes = 4
	return s

func set_style(id: String) -> void:
	## Swaps the body (VehicleStyles.ORDER): its three sheets, its draw offset and how its springs behave.
	if id == style or not VehicleStyles.STATS.has(id):
		return
	style = id
	if not _tex.has(id):
		var prefix := "car" if id == VehicleStyles.SEDAN else "car_" + id
		var set_: Array = []
		for n in ["wheels", "paint", "trim"]:
			set_.append(load("res://assets/sprites/%s_%s.png" % [prefix, n]))
		_tex[id] = set_
	var layers: Array = [wheels, paint, trim]
	for i in 3:
		(layers[i] as Sprite2D).texture = _tex[id][i]
		(layers[i] as Sprite2D).offset = VehicleStyles.offset(id)

func set_kits(ids: Array) -> void:
	## Body kits drawn over the trim (sedan only: the sheets are cut to its shape). They ride on the springs.
	var want: Array = []
	if style == VehicleStyles.SEDAN:
		for id in KIT_DRAW:
			if ids.has(id):
				want.append(id)
	if want == kit_ids:
		return
	kit_ids = want
	for s in _kit_layers:
		s.queue_free()
	_kit_layers.clear()
	for id in want:
		var s := _layer()
		s.texture = load("res://assets/sprites/car_kit_%s.png" % id)
		s.offset = Vector2(0, KIT_FRAME_H * 0.5 - KIT_GROUND)
		s.frame = trim.frame
		_body.add_child(s)
		_kit_layers.append(s)

func set_paint(c: Color) -> void:
	paint.modulate = c

func feed(vel: Vector2, heading: float, delta: float) -> void:
	## Call once per frame with the car's velocity: the body leans, dives and settles.
	var st := VehicleStyles.stats(style)
	_spring = CarBody.step(_spring, CarBody.accel(_prev_vel, vel, heading, delta), delta, float(st["soft"]), float(st["lean"]))
	_prev_vel = vel

func bump(strength: float, front: bool) -> void:
	_spring = CarBody.bump(_spring, strength, front)

func crash(local_normal: Vector2, speed_into: float) -> void:
	_spring = CarBody.crash_kick(_spring, local_normal, speed_into)

func body_offset() -> Vector2:
	return _body.position

func heave() -> float:
	return float(_spring.get("heave", 0.0))

func settle(vel: Vector2 = Vector2.ZERO) -> void:
	## After a teleport (restore, race grid, hot-wire) so the jump is not read as a crash.
	_spring = CarBody.rest()
	_prev_vel = vel

func lean() -> Vector2:
	return CarBody.lean_offset(_spring, _heading)

func _ready() -> void:
	_sync()

func _process(_delta: float) -> void:
	_sync()

func _sync() -> void:
	var p := get_parent() as Node2D
	if p == null:
		return
	_heading = p.global_rotation
	rotation = -_heading
	var f := CarBody.frame_for(_heading)
	wheels.frame = f
	paint.frame = f
	trim.frame = f
	for s in _kit_layers:
		s.frame = f
	_body.position = (lean() + CarBody.heave_offset(_spring)).round()
