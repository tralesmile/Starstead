class_name CustomsView
extends CanvasLayer
## The Vance customs desk at the home pad. After a flight home the inspector looks at what you carry: pay the
## duty, or slip the goods through and risk a search. Rules: CustomsModel. Shown only when something is taxable.

signal settled(result: Dictionary)
signal closed

const BOX := Rect2(130, 60, 380, 230)
const ROW_H := 30.0

var canvas: Control
var running := false
var phase := "ask"          # ask, then done
var cursor := 0
var carry: Dictionary = {}
var goods: Dictionary = {}
var result: Dictionary = {}
var prices: Dictionary = {}
var seed_n := 0
var t := 0.0
var _stamps: Texture2D = load("res://assets/sprites/customs_stamps.png")
var _items: Dictionary = DataDB.load_json("items")

func _init() -> void:
	layer = 25
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

static func carried(bag: Inventory) -> Dictionary:
	var out := {}
	for id in CustomsModel.DUTY:
		var n := bag.count(id)
		if n > 0:
			out[id] = n
	return out

## True when the inspector has something to say (the desk then opens).
var suspicion := 0.0   # extra search chance from fenced goods

func begin(bag: Inventory, day: int, extra: float = 0.0) -> bool:
	suspicion = extra
	carry = carried(bag)
	goods = CustomsModel.taxable(carry)
	prices = {}
	for id in CustomsModel.DUTY:
		prices[id] = int(_items.get(id, {}).get("price", 0))
	if goods.is_empty():
		return false
	seed_n = day * 7 + bag.count("ilmenite")
	phase = "ask"
	cursor = 0
	t = 0.0
	result = {}
	running = true
	visible = true
	canvas.queue_redraw()
	return true

func options() -> Array:
	var duty := CustomsModel.duty(prices, goods)
	var risk := roundi(CustomsModel.catch_chance(prices, goods, GameState.rep_street, suspicion) * 100.0)
	return [
		{"declare": true, "text": "Declare it and pay the duty", "right": "$%d" % mini(duty, GameState.money)},
		{"declare": false, "text": "Slip it through", "right": "%d%% risk of a search" % risk},
	]

func choose(i: int) -> void:
	var o: Dictionary = options()[clampi(i, 0, 1)]
	result = CustomsModel.settle(prices, carry, bool(o["declare"]), GameState.money, GameState.rep_street, GameState.clock.day, seed_n, suspicion)
	phase = "done"
	t = 0.0
	settled.emit(result)
	canvas.queue_redraw()

func finish() -> void:
	running = false
	visible = false
	closed.emit()

func handle(e: InputEvent) -> bool:
	if not running:
		return false
	if e is InputEventKey and e.pressed and not e.echo or e is InputEventMouseButton and e.pressed:
		if phase == "ask":
			if e.is_action_pressed("move_up") or e.is_action_pressed("ui_up"):
				cursor = 0
			elif e.is_action_pressed("move_down") or e.is_action_pressed("ui_down"):
				cursor = 1
			elif e.is_action_pressed("interact") or e.is_action_pressed("ui_accept"):
				choose(cursor)
		elif t > 0.5 and (e.is_action_pressed("interact") or e.is_action_pressed("ui_accept") or e.is_action_pressed("pause")):
			finish()
		canvas.queue_redraw()
	return true

func _process(delta: float) -> void:
	if running:
		t += delta
		canvas.queue_redraw()

func _line(y: float, s: String, size: int, col: Color = WoodUI.INK, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	WoodUI.text(canvas, BOX.position + Vector2(14, y), s, size, col, BOX.size.x - 28, align)

func _goods_line() -> String:
	var parts: PackedStringArray = []
	for id in goods:
		parts.append("%d x %s" % [goods[id], String(_items.get(id, {}).get("name", id))])
	return ", ".join(parts)

func _draw_all() -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0, 0, 0, 0.45))
	WoodUI.panel(canvas, BOX, "Vance Customs", WoodUI.Trim.HAZARD)
	if phase == "ask":
		_line(40, "Welcome home. You carry taxable off-world goods:", 11, WoodUI.INK, HORIZONTAL_ALIGNMENT_CENTER)
		_line(55, _goods_line(), 11, WoodUI.PRICE, HORIZONTAL_ALIGNMENT_CENTER)
		_line(70, "Ilmenite is licensed ore. The first %d common goods pass free." % CustomsModel.ALLOWANCE, 9, WoodUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		var opts := options()
		for i in opts.size():
			var r := Rect2(BOX.position + Vector2(14, 96 + i * (ROW_H + 6)), Vector2(BOX.size.x - 28, ROW_H))
			WoodUI.row(canvas, r, cursor == i, true)
			WoodUI.text(canvas, r.position + Vector2(10, 19), String(opts[i]["text"]), 12)
			WoodUI.text(canvas, r.position + Vector2(0, 19), String(opts[i]["right"]), 11, WoodUI.PRICE if i == 0 else WoodUI.BAD, r.size.x - 10, HORIZONTAL_ALIGNMENT_RIGHT)
		_line(BOX.size.y - 10, KeyBinds.fill("{move_up}/{move_down}: choose    {interact}: confirm"), 9, WoodUI.INK, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var seized: bool = not result["seize"].is_empty()
		var frame := 1 if seized else 0
		var slide := clampf(t / 0.25, 0.0, 1.0)
		var size := Vector2(48, 24) * (2.0 + (1.0 - slide) * 1.5)      # the stamp slams down from large
		var centre := BOX.position + Vector2(BOX.size.x * 0.5, 78)
		canvas.draw_texture_rect_region(_stamps, Rect2(centre - size * 0.5, size), Rect2(frame * 48, 0, 48, 24), Color(1, 1, 1, slide))
		_line(130, String(result["msg"]), 11, WoodUI.BAD if seized else WoodUI.GOOD, HORIZONTAL_ALIGNMENT_CENTER)
		if seized:
			_line(148, "The inspector keeps: " + _goods_line(), 9, WoodUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		elif int(result["rep"]) > 0:
			_line(148, "Street reputation +1", 9, WoodUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		if t > 0.5:
			_line(BOX.size.y - 10, KeyBinds.fill("{interact}: leave"), 9, WoodUI.INK, HORIZONTAL_ALIGNMENT_CENTER)
