class_name WeaponFx
extends Node2D
## The streak a blade leaves: a fading crescent behind the sword, speed lines down the spear's lane,
## and a gold star where the spear's tip bites. Drawn in code, gone in a fraction of a second.

var shape := "sweep"
var face := Vector2.DOWN
var reach := 40.0
var tint := Color(1.0, 0.93, 0.78)
var _t := 0.0
static var hold := -1.0   # QA (--weapon-demo): freeze every streak at this age

static func spawn(parent: Node, at: Vector2, w: Dictionary, face_dir: Vector2) -> WeaponFx:
	if not w.has("shape"):
		return null   # clubs and fists leave no streak
	var fx := WeaponFx.new()
	fx.shape = w["shape"]
	fx.face = face_dir
	fx.reach = w["range"]
	fx.position = at + Vector2(0, 1)   # sorts just in front of the player...
	if face_dir == Vector2.UP:
		fx.position.y -= 2.0           # ...or just behind when swinging away
	parent.add_child(fx)
	return fx

static func tip_star(parent: Node, at: Vector2) -> WeaponFx:
	var fx := WeaponFx.new()
	fx.shape = "star"
	fx.position = at
	fx.z_index = 12
	parent.add_child(fx)
	return fx

func _process(delta: float) -> void:
	_t += delta
	if hold >= 0.0:
		_t = hold
	if _t >= WeaponMath.SMEAR_TIME:
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var k := clampf(_t / WeaponMath.SMEAR_TIME, 0.0, 1.0)
	var a := 1.0 - k
	var hand := Vector2(0, -15)
	if shape == "sweep":
		# a crescent that is widest at the leading edge, its tail catching up as it fades
		var mid := face.angle()
		var from := mid - 1.65 + 2.2 * k
		var to := mid + 1.65
		var outer := reach * 0.82
		var steps := 14
		var pts := PackedVector2Array()
		var inner := PackedVector2Array()
		for i in steps + 1:
			var u := float(i) / steps
			var ang := lerpf(from, to, u)
			var dir := Vector2(cos(ang), sin(ang) * 0.72)   # flattened for the 3/4 view
			pts.append(hand + dir * outer)
			inner.append(hand + dir * (outer - 1.0 - 8.0 * u))
		for i in steps:
			var u := float(i + 1) / steps
			draw_colored_polygon(PackedVector2Array([pts[i], pts[i + 1], inner[i + 1], inner[i]]), Color(tint, 0.75 * a * u))
		draw_polyline(pts, Color(1, 1, 1, 0.85 * a), 1.0)
	elif shape == "thrust":
		var side := face.orthogonal()
		for i in 3:
			var off := side * float(i - 1) * 4.0
			var tip := reach * (0.86 if i == 1 else 0.68) + 6.0 * k
			var tail := lerpf(reach * 0.2, tip, k)
			draw_line((hand + off + face * tail).round(), (hand + off + face * tip).round(), Color(tint, (0.9 if i == 1 else 0.55) * a), 1.0)
	else:
		var r := 3.0 + 7.0 * k
		for i in 4:
			var d := Vector2.from_angle(PI * 0.5 * i + 0.4 * k)
			draw_line(d * r * 0.35, d * r, Color(1.0, 0.85, 0.3, a), 2.0)
		draw_rect(Rect2(-1, -1, 3, 3), Color(1, 1, 0.85, a))
