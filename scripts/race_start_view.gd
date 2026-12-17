class_name RaceStartView
extends Control
## Top-centre light gantry for the standing start plus the launch banner. Drawn, no textures.

var t := -1.0          # time since the grid formed; < 0 hides the gantry
var banner := ""
var banner_t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1, 1)

func show_banner(text: String) -> void:
	banner = text
	banner_t = 1.8
	queue_redraw()

func _process(delta: float) -> void:
	if banner_t > 0.0:
		banner_t -= delta
		queue_redraw()
	if t >= 0.0:
		queue_redraw()

func _draw() -> void:
	var cx := get_viewport_rect().size.x * 0.5
	if t >= 0.0 and t < RaceStart.GO_T + 0.9:
		var w := 132.0
		var r := Rect2(cx - w * 0.5, 44.0, w, 36.0)
		draw_rect(r.grow(2.0), Color(0.05, 0.05, 0.07))
		draw_rect(r, Color(0.16, 0.17, 0.2))
		draw_rect(Rect2(r.position, Vector2(w, 2.0)), Color(0.32, 0.34, 0.4))
		var lit := RaceStart.lights(t)
		var go := RaceStart.is_go(t)
		for i in RaceStart.LIGHTS:
			var c := Vector2(cx - 40.0 + 40.0 * i, 62.0)
			var on := (i < lit) or go
			var col := Color(0.2, 0.9, 0.3) if go else Color(0.95, 0.15, 0.12)
			draw_circle(c, 10.0, Color(0.04, 0.04, 0.05))
			draw_circle(c, 8.0, col if on else Color(0.24, 0.1, 0.1))
			if on:
				draw_circle(c + Vector2(-2, -2), 2.5, Color(1, 1, 1, 0.55))
				draw_circle(c, 13.0, Color(col.r, col.g, col.b, 0.16))
	if banner_t > 0.0 and banner != "":
		var f := ThemeDB.fallback_font
		var a := clampf(banner_t / 0.5, 0.0, 1.0)
		var col2 := Color(1.0, 0.35, 0.3, a) if banner == "FALSE START" else Color(1.0, 0.9, 0.3, a)
		var y := 104.0 - (1.8 - banner_t) * 6.0
		var tw := f.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		var plate := Rect2(roundf(cx - tw * 0.5) - 8.0, y - f.get_ascent(16) - 2.0, ceilf(tw) + 16.0, f.get_height(16) + 4.0)
		draw_rect(plate, Color(TextPlate.BG, TextPlate.BG.a * a))
		draw_rect(plate, Color(TextPlate.RIM, TextPlate.RIM.a * a), false, 1.0)
		draw_string(f, Vector2(cx - 79.0, y + 1.0), banner, HORIZONTAL_ALIGNMENT_CENTER, 160.0, 16, Color(0, 0, 0, a))
		draw_string(f, Vector2(cx - 80.0, y), banner, HORIZONTAL_ALIGNMENT_CENTER, 160.0, 16, col2)
