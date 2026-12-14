class_name ChimneyView
extends Node2D
## Draws one chimney's smoke (ChimneyMath) at the pot: soft shaded puffs like the campfire's, over roofs and trees.
## TownView feeds it the weather and clock. It only ticks and draws while the camera is near.

const MARGIN := 190.0   # px past the screen edge: a storm-blown plume still shows from here

var plume := ChimneyMath.new()
var day := 1
var rain := 0.0
var heat := 0.5
var _live := false

func _init() -> void:
	z_index = CampfireView.SMOKE_Z   # over roofs and treetops

func _process(delta: float) -> void:
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var view := get_viewport_rect().size / cam.zoom
	var near := Rect2(cam.get_screen_center_position() - view / 2.0, view).grow(MARGIN).has_point(global_position)
	if not near:
		if _live:
			_live = false
			plume.puffs.clear()
			queue_redraw()
		return
	if not _live:
		_live = true
		plume.prewarm(day, rain, heat)
	plume.advance(minf(delta, 0.25), day, rain, heat)
	queue_redraw()

func _draw() -> void:
	var grey := lerpf(0.84, 0.66, clampf(rain, 0.0, 1.0))
	for i in plume.puffs.size():   # oldest first, so fresh smoke sits on the thinning tail
		var q: Array = plume.puffs[i]
		var u: float = q[2] / q[3]
		var a := ChimneyMath.alpha(u, heat)
		var s: float = q[4]
		var r := ChimneyMath.radius(u, heat) * (0.78 + 0.44 * fposmod(s * 7.31, 1.0))   # uneven billows, not a string of beads
		var p := (q[0] as Vector2).round()
		var lobe := Vector2.from_angle(s * TAU) * r * 0.55
		draw_circle(p + Vector2(1, 1), r, Color(grey * 0.6, grey * 0.62, grey * 0.7, a * 0.4))   # shaded underside, lower right
		draw_circle((p + lobe).round(), r * 0.62, Color(grey * 0.94, grey * 0.95, grey, a * 0.45))
		draw_circle(p, r * 0.82, Color(grey, grey, grey * 1.04, a * 0.75))
		draw_circle((p + Vector2(-r * 0.28, -r * 0.3)).round(), r * 0.45, Color(grey + 0.14, grey + 0.14, grey + 0.15, a * 0.65))
