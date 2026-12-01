class_name TextPlate
extends Control
## A dark wooden backing that hugs a Label's text, so the goal line, hints and messages read over any ground
## (playtest run 60: pale goal text vanished against the white columns of Port Halden).
## Added as a child drawn behind its Label; it shows nothing while the label is empty.

const BG := Color(0.13, 0.08, 0.04, 0.74)
const RIM := Color(0.73, 0.49, 0.26, 0.85)
const PAD := Vector2(5, 1)

var _seen := ""

static func attach(label: Label) -> TextPlate:
	var p := TextPlate.new()
	p.show_behind_parent = true
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_child(p)
	return p

## The plate for text lines of these widths, in the label's own space.
static func plate_rect(widths: Array, line_h: float, spacing: float, label_w: float, centred: bool) -> Rect2:
	var w := 0.0
	for x in widths:
		w = maxf(w, float(x))
	if w <= 0.0:
		return Rect2()
	var h := widths.size() * line_h + maxi(widths.size() - 1, 0) * spacing
	var left := floorf((label_w - w) / 2.0) if centred else 0.0
	return Rect2(Vector2(left, 0), Vector2(ceilf(w), ceilf(h))).grow_individual(PAD.x, PAD.y, PAD.x, PAD.y)

func _process(_d: float) -> void:
	var l := get_parent() as Label
	var now := "%s|%s" % [l.text, l.size]
	if now != _seen:
		_seen = now
		queue_redraw()

func _draw() -> void:
	var l := get_parent() as Label
	if l.text == "":
		return
	var font := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	var widths: Array = []
	for line in l.text.split("\n"):
		widths.append(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var r := plate_rect(widths, font.get_height(fs), l.get_theme_constant("line_spacing"), l.size.x, l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER)
	if r.size.x <= 0.0:
		return
	draw_rect(Rect2(r.position + Vector2(1, 0), r.size - Vector2(2, 0)), BG)   # clipped corners
	draw_rect(Rect2(r.position + Vector2(0, 1), r.size - Vector2(0, 2)), BG)
	draw_rect(Rect2(r.position + Vector2(1, 0), Vector2(r.size.x - 2, 1)), RIM)
	draw_rect(Rect2(r.position + Vector2(1, r.size.y - 1), Vector2(r.size.x - 2, 1)), Color(0.36, 0.21, 0.10, 0.9))
