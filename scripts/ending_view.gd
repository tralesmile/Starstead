class_name EndingView
extends CanvasLayer
## The end of the story: the homestead painting, a few pages about the life you actually led, then back to it
## (the world stays open; nothing is locked).

signal finished

const FADE := 1.2

var running := false
var page := 0
var t := 0.0
var pages: Array = []
var _canvas: Control
var _art: Texture2D

func _init() -> void:
	layer = 70   # above the region banner
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_draw_all)
	add_child(_canvas)
	visible = false

## The pages depend on the road you took. life = {days, honest, street, outposts, freight, animals}.
static func text_pages(life: Dictionary) -> Array:
	var street := int(life.get("street", 0)) > int(life.get("honest", 0))
	var road := "The Vances never did learn all of it. Half the coast owes you a favour, and the other half locks its doors when you smile." if street \
		else "Port Halden waves when you pass. The people who once weighed you up now save you the good seat."
	return [
		"You light her lantern and hang it high.\nFar off, past the Moon and the ice and the green and the sand, small lights answer it.",
		"%d days since you read her letter.\n%s" % [int(life.get("days", 1)), road],
		"%s on other worlds. $%d carried home by freighter.\nThe debt is a story you tell. The homestead is full." % [
			("%d outpost" % int(life.get("outposts", 0))) + ("" if int(life.get("outposts", 0)) == 1 else "s"), int(life.get("freight", 0))],
		"STARSTEAD\nShe found something on the Moon first. You found where you live.\nThe days go on: there is always another morning on the farm.",
	]

func start(life: Dictionary) -> void:
	if _art == null:
		_art = load("res://assets/sprites/ending.png")
	pages = text_pages(life)
	page = 0
	t = 0.0
	running = true
	visible = true

func next() -> void:
	if not running:
		return
	if page >= pages.size() - 1:
		stop()
		return
	page += 1
	t = FADE

func stop() -> void:
	if not running:
		return
	running = false
	visible = false
	finished.emit()

func handle(e: InputEvent) -> bool:
	if not running:
		return false
	if e.is_action_pressed("pause"):
		stop()
	elif t > 0.5 and (e.is_action_pressed("interact") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT)):
		next()
	return true

func _process(delta: float) -> void:
	if not running:
		return
	t += delta
	_canvas.size = get_viewport().get_visible_rect().size
	_canvas.queue_redraw()

func _draw_all() -> void:
	var size := _canvas.size
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.07))
	var a := clampf(t / FADE, 0.0, 1.0)
	var at := ((size - Vector2(640, 360)) * 0.5).floor()
	_canvas.draw_texture(_art, at, Color(1, 1, 1, a))
	var font := ThemeDB.fallback_font
	var lines: PackedStringArray = []
	for part in String(pages[page]).split("\n"):
		lines.append(part)
	var y := at.y + 262.0
	_canvas.draw_rect(Rect2(at.x, y - 20, 640, 86), Color(0.02, 0.03, 0.08, 0.55 * a))
	for i in lines.size():
		var big := page == pages.size() - 1 and i == 0
		var h := font.get_multiline_string_size(lines[i], HORIZONTAL_ALIGNMENT_CENTER, 580, 18 if big else 11).y
		_canvas.draw_multiline_string(font, Vector2(at.x + 30, y + (6 if big else 0)), lines[i], HORIZONTAL_ALIGNMENT_CENTER, 580, 18 if big else 11, -1, Color(1.0, 0.86, 0.5, a) if big else Color(0.96, 0.93, 0.84, a))
		y += h + (6 if big else 3)
	_canvas.draw_string(font, Vector2(at.x, at.y + 352), KeyBinds.fill("{interact}: next    Esc: skip    %d/%d" % [page + 1, pages.size()]), HORIZONTAL_ALIGNMENT_CENTER, 640, 9, Color(0.7, 0.7, 0.8, a))
