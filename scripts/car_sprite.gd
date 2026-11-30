class_name CarSprite
extends Node2D
## A car drawn from 32 headings in three layers (wheels, tinted paint, trim). Add it as a child of any node that
## rotates with the car's heading: it stays upright and picks the matching frame. feed() drives the sprung body.

static var _tex: Dictionary = {}   # style -> [wheels, paint, trim]

var style := ""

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

func set_paint(c: Color) -> void:
	paint.modulate = c

func feed(vel: Vector2, heading: float, delta: float) -> void:
	## Call once per frame with the car's velocity: the body leans, dives and settles.
	var st := VehicleStyles.stats(style)
	_spring = CarBody.step(_spring, CarBody.accel(_prev_vel, vel, heading, delta), delta, float(st["soft"]), float(st["lean"]))
	_prev_vel = vel

func bump(strength: float, front: bool) -> void:
	_spring = CarBody.bump(_spring, strength, front)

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
	_body.position = (lean() + CarBody.heave_offset(_spring)).round()
