class_name TelegraphMark
extends Node2D
## The look of an enemy wind-up: a "!" over its head, plus a crouch and a red blink on its sprite.
## show_on() is safe to call every frame; progress -1 puts everything back.

static func show_on(node: Node2D, sprite: Sprite2D, k: float, height: float) -> void:
	var mark := node.get_node_or_null("Telegraph") as TelegraphMark
	if k < 0.0:
		if mark != null and mark.visible:
			mark.visible = false
			sprite.scale = mark.base_scale
			sprite.self_modulate = Color.WHITE
		return
	if mark == null:
		mark = TelegraphMark.new()
		mark.name = "Telegraph"
		mark.z_index = 15
		mark.visible = false
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		mark.material = mat
		node.add_child(mark)
	if not mark.visible:
		mark.visible = true
		mark.base_scale = sprite.scale
	mark.position = Vector2(0, -height - 2.0 * sin(minf(k * 3.0, 1.0) * PI))   # pops up as it appears
	sprite.scale = mark.base_scale * TelegraphMath.crouch(k)
	sprite.self_modulate = TelegraphMath.warn_tint(k)

var base_scale := Vector2.ONE

func _draw() -> void:
	draw_rect(Rect2(-3, -12, 6, 10), Color(0.15, 0.08, 0.05))
	draw_rect(Rect2(-3, -1, 6, 5), Color(0.15, 0.08, 0.05))
	draw_rect(Rect2(-1.5, -11, 3, 8), Color(1.0, 0.85, 0.2))
	draw_rect(Rect2(-1.5, 0, 3, 3), Color(1.0, 0.85, 0.2))
