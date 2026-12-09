class_name NameTags
extends Node2D
## Draws every townsfolk name tag in one pass (small plate, crisp text), so they never pile on each other.
## One per world: NameTags.of(world). Layout rules: NameTagMath.

const SCALE := 0.5
const FONT := 15
const HEAD := Vector2(0, -47)

var player: Node2D
var show_all := false      # QA: tags at any distance
var entries: Array = []    # {body, name, detail, shout, hidden}

static func of(world: Node) -> NameTags:
	var n := world.get_node_or_null("NameTags") as NameTags
	if n == null:
		n = NameTags.new()
		n.name = "NameTags"
		n.z_index = 40
		world.add_child(n)
	return n

## Returns the entry: change "detail" (shown only up close) or set "shout" (a line shown at any distance).
func add(body: Node2D, who: String) -> Dictionary:
	var e := {"body": body, "name": who, "detail": "", "shout": ""}
	entries.append(e)
	return e

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	entries = entries.filter(func(e: Dictionary) -> bool: return is_instance_valid(e["body"]))
	var cam := get_viewport().get_camera_2d()
	if cam == null:
		return
	var from: Vector2 = player.position if player != null else cam.get_screen_center_position()
	var seen := Rect2(cam.get_screen_center_position() - Vector2(400, 260), Vector2(800, 520))
	var font := ThemeDB.fallback_font
	var items: Array = []
	var texts: Array[String] = []
	var nearest := INF
	for e in entries:
		var body: Node2D = e["body"]
		if body.is_visible_in_tree() and seen.has_point(body.position):
			nearest = minf(nearest, body.position.distance_to(from))
	var live: Array = []
	for e in entries:
		var body: Node2D = e["body"]
		if not body.is_visible_in_tree() or not seen.has_point(body.position) or bool(e.get("hidden", false)):
			continue
		var dist := body.position.distance_to(from)
		var shout: String = e["shout"]
		var text: String = shout
		if text == "":
			var close: bool = dist <= NameTagMath.CLOSE and dist <= nearest and e["detail"] != ""
			text = e["detail"] if close else e["name"]
		if show_all:
			dist = minf(dist, NameTagMath.FULL)
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT).x
		items.append({"anchor": body.position + HEAD, "size": Vector2(ceilf(width * SCALE) + 6.0, 10.0), "dist": dist, "shout": shout != ""})
		texts.append(text)
		live.append(e)
	var placed := NameTagMath.layout(items)
	for i in placed.size():
		var a: float = placed[i]["alpha"]
		if a <= 0.01:
			continue
		var r: Rect2 = placed[i]["rect"]
		r.position = r.position.round()
		draw_rect(r.grow_individual(0, -0.5, 0, -0.5), Color(0.13, 0.08, 0.05, 0.62 * a))
		draw_rect(r.grow_individual(-1, 0, -1, 0), Color(0.13, 0.08, 0.05, 0.62 * a), false, 0.5)
		draw_set_transform(r.position + Vector2(3, 7.7), 0.0, Vector2(SCALE, SCALE))
		var col := Color(1.0, 0.8, 0.55, a) if items[i]["shout"] else Color(1.0, 0.96, 0.82, a)
		draw_string(font, Vector2.ZERO, texts[i], HORIZONTAL_ALIGNMENT_LEFT, -1, FONT, col)
		draw_set_transform(Vector2.ZERO)
