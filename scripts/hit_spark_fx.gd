class_name HitSparkFx
extends Node2D
## A short star flash plus a spark burst at the contact point of a blow (look: TelegraphMath.spark_style).

static var hold := -1.0   # demo/QA: >= 0 freezes new bursts at this age

var style: Dictionary = {}
var age := 0.0
var frozen := -1.0
var follow: Node2D = null     # the struck body: the burst rides along with it
var follow_off := Vector2.ZERO

func stick_to(body: Node2D) -> void:
	follow = body
	follow_off = position - body.position

static func spawn(parent: Node, at: Vector2, material: String, finisher: bool = false) -> HitSparkFx:
	var f := HitSparkFx.new()
	f.style = TelegraphMath.spark_style(material, finisher)
	f.position = at
	f.z_index = 14
	f.frozen = hold
	f.age = maxf(hold, 0.0)
	f.material = CanvasItemMaterial.new()
	(f.material as CanvasItemMaterial).light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	parent.add_child(f)
	return f

func _process(delta: float) -> void:
	if follow != null:
		if is_instance_valid(follow):
			position = follow.position + follow_off
		else:
			follow = null   # the body is gone: finish where it was
	if frozen >= 0.0:
		return
	age += delta
	if age >= float(style["life"]):
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var c: Color = style["color"]
	var life := float(style["life"])
	var fl := float(style["flash"])
	if age < fl:
		var r := float(style["star"]) * (1.0 - 0.4 * age / fl)
		_star(r + 2.0, c)
		_star(r * 0.6, Color(1.0, 1.0, 0.92))
	var n := int(style["n"])
	var a := clampf(1.5 * (1.0 - age / life), 0.0, 1.0)
	for i in n:
		var p := TelegraphMath.spark_pos(i, n, float(style["speed"]), age + 0.03)
		var q := TelegraphMath.spark_pos(i, n, float(style["speed"]), maxf(age - 0.005, 0.0))
		draw_line(q.round(), p.round(), Color(c, a), 2.0)
		draw_rect(Rect2(p.round() - Vector2.ONE, Vector2(2, 2)), Color(1.0, 1.0, 0.85, a))

func _star(r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 8:
		pts.append(Vector2.from_angle(TAU * i / 8.0) * (r if i % 2 == 0 else r * 0.3))
	draw_colored_polygon(pts, col)
