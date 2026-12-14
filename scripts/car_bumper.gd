class_name CarBumper
extends Node2D
## Run 113: your car's loose bumper (BumperMath), drawn over the sprite as a chunky chrome bar with a dark
## outline, plus its clack and the odd spark. Child of the rotating car body; it keeps itself upright like
## CarDents and rides the sprung body (body_off). CarView calls feed() each physics frame.

const OUTLINE := Color(0.094, 0.071, 0.086)
const CHROME := Color8(164, 168, 178)
const LIT := Color8(206, 210, 216)
const SPARK_LIFE := 0.22

var code := 0                 # BumperMath code: 0 = bolted on
var style := VehicleStyles.SEDAN
var body_off := Vector2.ZERO
var state := BumperMath.rest()
var _sparks: Array = []       # [{"p": world pos, "v": velocity, "age": s}]
var _clack: AudioStreamPlayer

func feed(delta: float, health: float, marks: Array, speed: float, rough: float) -> void:
	var was := code
	code = BumperMath.update_code(code, health, marks)
	if code != was:
		state = BumperMath.rest()
		if code != 0:
			state["a"] = 0.0      # it has just broken away: it drops and swings
	if code == 0:
		return
	state = BumperMath.step(state, speed, rough, delta)
	if float(state["clack"]) > 0.0:
		_play(float(state["clack"]))
	if state["spark"] and rough <= 0.7:   # metal on tarmac or stony path; grass gives no spark
		_spark()

func kerb(strength: float) -> void:
	if code != 0:
		state = BumperMath.kerb_kick(state, strength)

func crash(speed_into: float) -> void:
	if code != 0:
		state = BumperMath.crash_kick(state, speed_into)

func load_code(c: int) -> void:
	## A restored car: the same bumper as when saved, already hanging at rest.
	code = c
	state = BumperMath.rest()

func _play(level: float) -> void:
	if Sfx.all_muted or Sfx.vehicles_hushed or not is_inside_tree():
		return
	if _clack == null:
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = 22050
		w.data = BumperMath.clack_samples()
		_clack = AudioStreamPlayer.new()
		_clack.stream = w
		add_child(_clack)
	_clack.volume_db = lerpf(-24.0, -10.0, level)
	_clack.pitch_scale = 0.9 + 0.25 * absf(sin(float(state["t"]) * 37.0))
	_clack.play()

func _spark() -> void:
	var p := get_parent() as Node2D
	if p == null:
		return
	var h := _heading()
	var at := p.global_position + BumperMath.point(code, h, _half_len(), 1.0, 1.0) + Vector2(0, 2)
	var back := -Vector2.from_angle(p.global_rotation)
	for i in 3:
		_sparks.append({"p": at, "v": back.rotated((i - 1) * 0.5) * (50.0 + 20.0 * i) + Vector2(0, -35), "age": 0.04 * i})

func _heading() -> float:
	var p := get_parent() as Node2D
	return CarBody.frame_for(p.global_rotation) * TAU / CarBody.DIRS

func _half_len() -> float:
	return float(VehicleStyles.stats(style)["half_len"])

func _process(delta: float) -> void:
	var p := get_parent() as Node2D
	if p == null:
		return
	rotation = -p.global_rotation
	for i in range(_sparks.size() - 1, -1, -1):
		var s: Dictionary = _sparks[i]
		s["age"] += delta
		s["v"] += Vector2(0, 220.0 * delta)
		s["p"] += s["v"] * delta
		if s["age"] >= SPARK_LIFE:
			_sparks.remove_at(i)
	queue_redraw()

func _draw() -> void:
	var p := get_parent() as Node2D
	if p == null:
		return
	for s in _sparks:
		var at: Vector2 = ((s["p"] as Vector2) - p.global_position).round()
		var hot: float = 1.0 - float(s["age"]) / SPARK_LIFE
		draw_rect(Rect2(at, Vector2(1, 1)), Color(1.0, 0.55 + 0.4 * hot, 0.2, 0.5 + 0.5 * hot))
		draw_rect(Rect2(at - (s["v"] as Vector2).normalized().round(), Vector2(1, 1)), Color(1.0, 0.5, 0.15, 0.5 * hot))
	var h := _heading()
	if not BumperMath.end_shows(code, h):
		return
	var a: float = state["a"]
	var hl := _half_len()
	# the empty mounting where the bar used to sit
	for i in range(8, 29):
		var q := (BumperMath.point(code, h, hl, 0.0, i / 30.0) + body_off).round()
		draw_rect(Rect2(q, Vector2(2, 2)), Color(OUTLINE, 0.9))
	var pts := PackedVector2Array()
	for i in 41:
		var u := i / 40.0
		pts.append((BumperMath.point(code, h, hl, a, u) + body_off).round())
	for q in pts:
		draw_rect(Rect2(q + Vector2(-1, -1), Vector2(4, 4)), OUTLINE)
	for q in pts:
		draw_rect(Rect2(q, Vector2(2, 2)), CHROME)
	for q in pts:
		draw_rect(Rect2(q, Vector2(1, 1)), LIT)
	# the one bolt still holding it
	draw_rect(Rect2(pts[2], Vector2(2, 2)), OUTLINE)
