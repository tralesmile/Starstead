class_name ArrowSplashFx
extends Node2D
## An arrow landing in water: a crown of droplets, spreading rings, and the wooden shaft that dips in, bobs up,
## floats for a moment and sinks. Frees itself. The static maths is pure (tests/test_arrow_splash.gd).

const LIFE := 2.8
const CROWN_TIME := 0.5     # droplets are back in the water by now
const DROPS := 14
const RINGS := 3
const RING_GAP := 0.2       # s between ring starts
const RING_LIFE := 0.95
const DIP_TIME := 0.28      # nose-in, tail up
const SINK_AT := 1.7        # floats until here, then goes under

var age := 0.0
var way := Vector2.RIGHT    # the arrow's flight direction
var tex: Texture2D

static func spawn(parent: Node, at: Vector2, travel: Vector2, arrow_tex: Texture2D) -> ArrowSplashFx:
	var f := ArrowSplashFx.new()
	f.position = at.round()
	f.way = travel.normalized() if travel.length() > 0.001 else Vector2.RIGHT
	f.tex = arrow_tex
	f.z_index = 12
	parent.add_child(f)
	return f

static func drop_pos(i: int, t: float, travel: Vector2) -> Vector2:
	## Droplet i of the crown at age t, px from the entry point (y up is negative). Thrown in a ring, pushed a
	## little onward by the arrow; every second one goes higher.
	var ang := TAU * (float(i) + 0.5) / float(DROPS)
	var out := 30.0 + 9.0 * float(i % 3)
	var up := 74.0 if i % 2 == 0 else 50.0
	var flat := Vector2(cos(ang) * out, sin(ang) * out * 0.45) + travel.normalized() * 16.0
	return flat * t + Vector2(0.0, -up * t + 0.5 * 330.0 * t * t)

static func drop_alive(i: int, t: float) -> bool:
	## Until it falls back to the surface.
	var up := 74.0 if i % 2 == 0 else 50.0
	return t >= 0.0 and t < 2.0 * up / 330.0

static func ring(i: int, t: float) -> Vector2:
	## Ring i at age t: (radius px, alpha). Alpha 0 before it starts and after it dies.
	var a := (t - RING_GAP * float(i)) / RING_LIFE
	if a < 0.0 or a >= 1.0:
		return Vector2.ZERO
	return Vector2(3.0 + (24.0 - 4.0 * float(i)) * (1.0 - (1.0 - a) * (1.0 - a)), (1.0 - a) * (0.95 - 0.18 * float(i)))

static func shaft(t: float) -> Dictionary:
	## The floating shaft at age t: tilt (0 = flat, 1 = nose-in with the tail high), bob px, alpha, wet (0..1 sinking).
	var sink := clampf((t - SINK_AT) / (LIFE - SINK_AT), 0.0, 1.0)
	var tilt := 1.0 - smoothstep(DIP_TIME * 0.5, DIP_TIME * 2.0, t)
	var bob := sin(t * 7.0) * 1.5 * clampf(1.4 - t * 0.6, 0.35, 1.0) + sink * 4.0
	return {"tilt": tilt, "bob": bob, "alpha": 1.0 - sink * sink, "wet": sink}

func _process(delta: float) -> void:
	age += delta
	if age >= LIFE:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	for i in RINGS:
		var r := ring(i, age)
		if r.y <= 0.0:
			continue
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
		draw_arc(Vector2(0, 2), r.x + 1.0, 0.0, TAU, 28, Color(0.05, 0.2, 0.25, r.y * 0.45), 1.5)
		draw_arc(Vector2.ZERO, r.x, 0.0, TAU, 28, Color(0.86, 0.96, 1.0, r.y), 1.5)
	draw_set_transform(Vector2.ZERO)
	_draw_shaft()
	if age < 0.24:   # the crown's wall: short spikes standing round the hole, falling back
		var k := age / 0.24
		var h := sin(minf(1.0, k * 1.4) * PI * 0.8)
		for j in 9:
			var ang := TAU * float(j) / 9.0
			var foot := Vector2(cos(ang) * (4.0 + 5.0 * k), sin(ang) * (2.0 + 2.5 * k))
			var top := foot + Vector2(cos(ang) * 3.0, -(5.0 + 5.0 * float(j % 2)) * h)
			draw_line(foot, top, Color(0.72, 0.9, 0.96, 0.95 - 0.4 * k), 2.0)
			draw_rect(Rect2(top.round() - Vector2.ONE, Vector2(2, 2)), Color(1, 1, 1, 1.0 - 0.4 * k))
		draw_rect(Rect2(-3, -1, 6, 2), Color(1, 1, 1, 0.9 * (1.0 - k)))
	if age < CROWN_TIME:
		for i in DROPS:
			if drop_alive(i, age):
				var p := drop_pos(i, age, way).round()
				var big := i % 3 == 0
				draw_rect(Rect2(p - Vector2.ONE, Vector2(3, 3) if big else Vector2(2, 2)), Color(0.9, 0.97, 1.0, 0.95))
				if big:
					draw_rect(Rect2(p - Vector2.ONE, Vector2(1, 1)), Color.WHITE)

func _draw_shaft() -> void:
	## Only the shaft and fletching: the heavy head hangs under the surface.
	if tex == null:
		return
	var s := shaft(age)
	var side := -1.0 if way.x < 0.0 else 1.0
	var flat := way.angle() * 0.35 if side > 0.0 else PI + angle_difference(PI, way.angle()) * 0.35
	var steep := PI / 2.0 - side * 0.55   # nose down, leaning the way it flew
	var ang := lerp_angle(flat, steep, float(s["tilt"]))
	var wet := float(s["wet"])
	var at := Vector2(0.0, float(s["bob"]))
	draw_set_transform(at, ang, Vector2.ONE)
	draw_texture_rect_region(tex, Rect2(-11, -2.5, 11, 5), Rect2(0, 0, 11, 5), Color(1.0 - 0.55 * wet, 1.0 - 0.25 * wet, 1.0 - 0.1 * wet, float(s["alpha"])))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(at.x - 3, 1, 6, 1), Color(0.85, 0.95, 1.0, 0.7 * float(s["alpha"])))   # the waterline where it goes under
