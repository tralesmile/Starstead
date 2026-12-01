class_name PuffFx
extends Node2D
## A drawn splinter/dirt/dust puff (motion: PuffMath).

static var hold := -1.0   # demo/QA: >= 0 freezes new puffs at this age

var style: Dictionary = {}
var back := Vector2.UP
var age := 0.0
var frozen := -1.0

static func spawn(parent: Node, at: Vector2, kind: String, back_dir: Vector2, z: int = 13) -> PuffFx:
	var f := PuffFx.new()
	f.style = PuffMath.style(kind)
	f.back = back_dir if back_dir.length() > 0.001 else Vector2.UP
	f.position = at
	f.z_index = z
	f.frozen = hold
	f.age = maxf(hold, 0.0)
	parent.add_child(f)
	return f

func _process(delta: float) -> void:
	if frozen >= 0.0:
		return
	age += delta
	if age >= float(style["life"]):
		queue_free()
		return
	queue_redraw()

func _draw() -> void:
	var k := age / float(style["life"])
	var a := PuffMath.alpha(k)
	var speed := float(style["speed"])
	var nd := int(style["dust"])
	for i in nd:
		var p := PuffMath.dust_pos(i, nd, back, speed, age + 0.03).round()
		var r := PuffMath.dust_radius(float(style["radius"]), i, k)
		draw_circle(p, r, Color(style["dust_color"] as Color, 0.75 * a))
		draw_circle(p + Vector2(-1, -1), r * 0.55, Color((style["dust_color"] as Color).lightened(0.3), 0.7 * a))
	var n := int(style["chips"])
	var col: Color = style["chip"]
	var long := float(style["len"])
	for i in n:
		var q := PuffMath.chip_pos(i, n, back, speed, age + 0.04).round()
		if long > 0.0:   # splinters: a dark-edged sliver, tumbling
			var half := Vector2.from_angle(i * 1.9 + age * 18.0) * long * 0.5
			draw_line(q - half, q + half, Color(0.22, 0.13, 0.06, a), 2.0)
			draw_line(q - half, q + half, Color(col, a), 1.0)
		else:
			draw_rect(Rect2(q - Vector2.ONE, Vector2(2, 2) if i % 2 == 0 else Vector2(3, 3)), Color(col, a))
