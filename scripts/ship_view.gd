class_name ShipView
extends CanvasLayer
## The Moon rocket window: the rocket so far, the five parts, what the next one still needs, and one button
## that does the next useful thing (hand over materials, start the assembly, call the crane). Rules: ShipModel.

signal closed
signal sound(name: String, gain: float, pitch: float)
signal lift_wanted
signal fly_wanted

const BOX := Rect2(100, 36, 440, 292)
const FRAME := Vector2(64, 160)

var canvas: Control
var icons: Dictionary = DataDB.load_json("item_icons")
var items: Dictionary = DataDB.load_json("items")
var item_tex: Texture2D = load("res://assets/sprites/items.png")
var ship_tex: Texture2D = load("res://assets/sprites/moonship.png")
var msg := ""
var bad := false

func _init() -> void:
	layer = 8
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

static func button_rect() -> Rect2:
	return Rect2(BOX.position + Vector2(112, 232), Vector2(BOX.size.x - 124, 24))

func open() -> void:
	msg = ""
	bad = false
	visible = true

func close() -> void:
	visible = false
	closed.emit()

## What the button does now: "deliver", "start", "lift", "fly" or "" (nothing: E leaves).
func action() -> String:
	var s: ShipModel = GameState.ship
	match s.state(GameState.clock.day):
		"done":
			return "fly"
		"crane":
			return "lift"
		"gather":
			if s.can_deliver(GameState.bag):
				return "deliver"
			if s.stocked() and GameState.money >= int(s.current()["money"]):
				return "start"
	return ""

func act() -> void:
	var s: ShipModel = GameState.ship
	bad = false
	match action():
		"deliver":
			var n := s.deliver(GameState.bag)
			msg = "Handed over %d. %s" % [n, "All materials are in." if s.stocked() else "More to bring."]
			sound.emit("pickup", 0.9, 0.8)
		"start":
			var nights := int(s.current()["nights"])
			var r := s.start(GameState.money, GameState.clock.day)
			if r["ok"]:
				GameState.money -= int(r["cost"])
				msg = "Assembly started. Come back in %d night%s." % [nights, "" if nights == 1 else "s"]
				sound.emit("coin", 1.0, 0.7)
		"lift":
			close()
			lift_wanted.emit()
		"fly":
			close()
			fly_wanted.emit()

func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if e.is_action_pressed("pause"):
		close()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		if button_rect().has_point(canvas.get_local_mouse_position()) and action() != "":
			act()
	elif e.is_action_pressed("interact"):
		if action() != "":
			act()
		else:
			close()

func _process(_d: float) -> void:
	if not visible:
		return
	canvas.size = get_viewport().get_visible_rect().size
	canvas.queue_redraw()

func _text(at: Vector2, s: String, size: int, col: Color = WoodUI.INK, width: float = -1.0, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	WoodUI.text(canvas, BOX.position + at, s, size, col, width, align)

func _item_name(id: String) -> String:
	return str(items.get(id, {}).get("name", id))

func _draw_all() -> void:
	var s: ShipModel = GameState.ship
	var day: int = GameState.clock.day
	var st := s.state(day)
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0, 0, 0, 0.4))
	WoodUI.panel(canvas, BOX, "Your Moon Rocket", WoodUI.Trim.NIGHT)
	WoodUI.plank_note(canvas, BOX, "Day %d    $%d" % [day, GameState.money])
	# the rocket so far, against a night sky
	var sky := Rect2(BOX.position + Vector2(12, 32), Vector2(88, 224))
	canvas.draw_rect(sky.grow(1), WoodUI.WOOD_D)
	canvas.draw_rect(sky, Color(0.10, 0.13, 0.26))
	for i in 18:
		canvas.draw_rect(Rect2(sky.position + Vector2(5 + (i * 37) % 78, 5 + (i * 53) % 190), Vector2(1, 1)), Color(1, 1, 0.9, 0.7))
	canvas.draw_texture_rect_region(ship_tex, Rect2(sky.position + Vector2(1, 12), FRAME * 1.34), Rect2(Vector2(FRAME.x * s.installed, 0), FRAME))
	# the five parts
	for i in s.parts.size():
		var y := 42.0 + i * 14.0
		var done := i < s.installed
		var now := i == s.installed
		var mark := "[x]" if done else ("[>]" if now else "[ ]")
		_text(Vector2(112, y), "%s  %s" % [mark, s.parts[i]["name"]], 11, WoodUI.GOOD if done else (WoodUI.INK if now else WoodUI.INK_SOFT))
	canvas.draw_line(BOX.position + Vector2(112, 108), BOX.position + Vector2(BOX.size.x - 12, 108), Color(WoodUI.INK_SOFT, 0.5), 1.0)
	if st == "done":
		_text(Vector2(112, 132), "She is finished and standing on your own pad.", 11, WoodUI.GOOD)
		_text(Vector2(112, 148), "Crater Marius is two hours away.", 10, WoodUI.INK_SOFT)
		_text(Vector2(112, 164), "Fuel for there and back: $%d" % MoonModel.FUEL_COST, 11)
		_text(Vector2(112, 180), "Take off before 21:00. Bring a pickaxe.", 10, WoodUI.INK_SOFT)
		_text(Vector2(112, 196), "Trips flown: %d" % GameState.moon.trips, 10, WoodUI.INK_SOFT)
	else:
		var p := s.current()
		_text(Vector2(112, 122), "Next: %s" % p["name"], 12)
		var row := 0
		for id in p["items"]:
			var r := Rect2(BOX.position + Vector2(112, 130 + row * 22), Vector2(BOX.size.x - 124, 20))
			var have := s.delivered(id) if st == "gather" else s.need(id)
			var full := have >= s.need(id)
			WoodUI.row(canvas, r, false, not full)
			canvas.draw_texture_rect_region(item_tex, Rect2(r.position + Vector2(4, 2), Vector2(16, 16)), Rect2(int(icons.get(id, 0)) * 16, 0, 16, 16))
			WoodUI.text(canvas, r.position + Vector2(26, 14), _item_name(id), 11)
			var note := "in" if full else "%d of %d in    bag: %d" % [have, s.need(id), QualityMath.count_any(GameState.bag, id)]
			WoodUI.text(canvas, r.position + Vector2(0, 14), note, 10, WoodUI.GOOD if full else WoodUI.INK_SOFT, r.size.x - 8, HORIZONTAL_ALIGNMENT_RIGHT)
			row += 1
		var line := "Shipwrights' pay: $%d    Assembly: %d night%s" % [p["money"], p["nights"], "" if int(p["nights"]) == 1 else "s"]
		if st == "building":
			line = "Being assembled. Ready in %d night%s." % [s.nights_left(day), "" if s.nights_left(day) == 1 else "s"]
		elif st == "crane":
			line = "Assembled and waiting on the ground."
		_text(Vector2(112, 213), line, 10)
	var b := button_rect()
	var a := action()
	var label: String = {"deliver": "Hand over materials", "start": "Pay and start assembly", "lift": "Lift it into place", "fly": "Fly to the Moon ($%d fuel)" % MoonModel.FUEL_COST, "": ""}[a]
	if a == "" and st == "gather":
		label = "Bring more materials" if not s.stocked() else "Not enough money yet"
	if label != "":
		WoodUI.row(canvas, b, a != "", a != "")
		WoodUI.text(canvas, b.position + Vector2(0, 16), label, 12, WoodUI.INK if a != "" else WoodUI.INK_SOFT, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_text(Vector2(112, 272), msg, 11, WoodUI.BAD if bad else WoodUI.GOOD, BOX.size.x - 124)
	var foot := "Click or {interact}: do it    Esc: leave" if a != "" else "{interact} or Esc: leave"
	_text(Vector2(14, BOX.size.y - 7), KeyBinds.fill(foot), 9, WoodUI.INK, BOX.size.x - 28, HORIZONTAL_ALIGNMENT_CENTER)
