class_name TrafficFx
extends Node2D
## Sound and water for the AI cars (open roads and city streets): the nearest few hum past with a Doppler bend
## (TrafficMath), and any of them driving through a rain puddle throws spray like your own car does.

const SPRAY_EVERY := 0.09
const EASE := 4.0            # loudness change per second, so a voice never clicks in or out

var road: RoadTrafficView
var city: CityTrafficView
var player: Node2D
var puddles: PuddleView
var voices: Array = []       # {player, body (Node2D or null), level}
var sprays := 0              # count, for QA
var _track: Dictionary = {}  # body instance id -> {pos, vel, spray_t}
var _ear := Vector2.INF

func setup(r: RoadTrafficView, c: CityTrafficView, p: Node2D, pud: PuddleView) -> void:
	road = r
	city = c
	player = p
	puddles = pud
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = EngineMath.RATE
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_end = EngineMath.LOOP_SAMPLES
	w.data = EngineMath.loop_samples(EngineMath.LOOP_SAMPLES, EngineMath.LOOP_CYCLES, 23)
	for i in TrafficMath.VOICES:
		var s := AudioStreamPlayer.new()
		s.stream = w
		s.volume_db = EngineMath.SILENT_DB
		add_child(s)
		voices.append({"player": s, "body": null, "level": 0.0})

func _bodies() -> Array:
	var out: Array = []
	for v in road.cars:
		out.append(v["node"])
	for v in city.cars.values():
		out.append(v["node"])
	return out

func _process(delta: float) -> void:
	if player == null or delta <= 0.0:
		return
	var bodies := _bodies()
	var seen: Dictionary = {}
	var spots: Array = []
	for b: Node2D in bodies:
		var id := b.get_instance_id()
		var t: Dictionary = _track.get(id, {"pos": b.position, "vel": Vector2.ZERO, "spray_t": 0.0})
		var vel: Vector2 = (b.position - t["pos"]) / delta
		if vel.length() > 600.0:
			vel = Vector2.ZERO   # a car placed or moved by hand, not driven
		t["pos"] = b.position
		t["vel"] = vel
		_spray(b, t, delta)
		seen[id] = t
		spots.append(b.position)
	_track = seen
	_sound(bodies, spots, delta)

func _spray(b: Node2D, t: Dictionary, delta: float) -> void:
	t["spray_t"] = float(t["spray_t"]) - delta
	var speed := (t["vel"] as Vector2).length()
	if puddles == null or float(t["spray_t"]) > 0.0 or speed < 50.0:
		return
	for wp in VehicleMath.wheel_points(b.position, b.rotation):
		var n := PuddleMath.spray_amount(speed, puddles.standing_water(wp))
		if n > 0:
			puddles.splash(wp, maxi(3, n / 3))
			t["spray_t"] = SPRAY_EVERY
			sprays += 1

func _sound(bodies: Array, spots: Array, delta: float) -> void:
	var ear := player.position
	var ear_vel := Vector2.ZERO if _ear == Vector2.INF else (ear - _ear) / delta
	if ear_vel.length() > 600.0:
		ear_vel = Vector2.ZERO   # a door or a bus ride, not movement
	_ear = ear
	var want: Array = []
	if not CarView._hushed():
		for i in TrafficMath.nearest(ear, spots):
			want.append(bodies[i])
	# a car keeps its voice while it stays among the nearest; newcomers take only silent ones
	for v in voices:
		if v["body"] != null and (not is_instance_valid(v["body"]) or v["body"] not in want) and float(v["level"]) <= 0.0:
			v["body"] = null
	for b in want:
		if voices.any(func(v) -> bool: return is_instance_valid(v["body"]) and v["body"] == b):
			continue
		for v in voices:
			if not is_instance_valid(v["body"]) and float(v["level"]) <= 0.0:
				v["body"] = b
				break
	for v in voices:
		var s: AudioStreamPlayer = v["player"]
		var target := 0.0
		if is_instance_valid(v["body"]):
			var b: Node2D = v["body"]
			var vel: Vector2 = _track[b.get_instance_id()]["vel"] if _track.has(b.get_instance_id()) else Vector2.ZERO
			if b in want:
				target = TrafficMath.level(ear.distance_to(b.position), vel.length())
			s.pitch_scale = TrafficMath.pitch(vel.length()) * TrafficMath.doppler(ear - b.position, vel, ear_vel)
		v["level"] = move_toward(float(v["level"]), target, EASE * delta)
		s.volume_db = TrafficMath.volume_db(float(v["level"]))
		if float(v["level"]) > 0.01 and not s.playing:
			s.play()
		elif float(v["level"]) <= 0.01 and s.playing:
			s.stop()
