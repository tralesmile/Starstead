class_name DealerView
extends CanvasLayer
## Wooden back-alley dealer window: click a row (or W/S then E) to buy, Esc closes. Street tier gates it and
## each row (DealerModel.unlock_tier).

signal closed
var canvas: Control
var cursor := 0
var msg := ""
var bad := false
var police: PoliceView
var icons: Dictionary = DataDB.load_json("item_icons")
var item_tex: Texture2D = load("res://assets/sprites/items.png")

func _init() -> void:
	layer = 8
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

func open() -> void:
	cursor = 0
	bad = not ReputationModel.dealer_open(GameState.rep_street)
	msg = "Nobody sells to a Nobody. Get Known first." if bad else ""
	visible = true

func close() -> void:
	visible = false
	closed.emit()

func _stars() -> int:
	return 0 if police == null else police.stars()

func _entries() -> Array:
	return DealerModel.entries(GameState.rep_street, _stars(), GameState.bag.count("lockpick_set") > 0, GameState.bag.count(HotPlates.ID) > 0)

func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	var n := _entries().size()
	if e.is_action_pressed("pause"):
		close()
	elif e is InputEventMouseMotion:
		var over := DealerModel.row_at(canvas.get_local_mouse_position(), n)
		if over >= 0:
			cursor = over
	elif e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var hit := DealerModel.row_at(canvas.get_local_mouse_position(), n)
			if hit >= 0:
				cursor = hit
				_buy()
	elif e.is_action_pressed("move_up", true):
		cursor = posmod(cursor - 1, n)
	elif e.is_action_pressed("move_down", true):
		cursor = posmod(cursor + 1, n)
	elif e.is_action_pressed("interact") or e.is_action_pressed("use_tool"):
		_buy()

func _buy() -> void:
	var id := String(_entries()[cursor]["id"])
	var r := DealerModel.buy(id, GameState.money, GameState.rep_street, _stars(), GameState.bag.count("lockpick_set") > 0, GameState.bag.count(HotPlates.ID) > 0)
	msg = String(r["msg"])
	bad = not bool(r["ok"])
	if bad:
		return
	if id == "bribe":
		if police != null:
			police.clear_heat()
	elif not DealerModel.give(GameState.bag, id, DealerModel.SMOKE_PACK if id == "smoke_bomb" else 1):
		msg = "Bag full"
		bad = true
		return
	GameState.money = int(r["money"])

func _process(_d: float) -> void:
	if visible:
		canvas.size = get_viewport().get_visible_rect().size
		canvas.queue_redraw()

func _draw_all() -> void:
	var box := DealerModel.BOX
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0, 0, 0, 0.4))
	WoodUI.panel(canvas, box, "Back-alley dealer", WoodUI.Trim.HAZARD)
	canvas.draw_rect(Rect2(box.end.x - 58, box.position.y + 4, 52, 14), WoodUI.WOOD_D)   # keep the plank grain off the cash
	WoodUI.plank_note(canvas, box, "$%d" % GameState.money)
	WoodUI.text(canvas, box.position + Vector2(0, 40), ReputationModel.summary(GameState.rep_honest, GameState.rep_street), 9, WoodUI.INK_SOFT, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var es := _entries()
	for i in es.size():
		_draw_row(DealerModel.row_rect(i), es[i], i == cursor)
	WoodUI.text(canvas, Vector2(box.position.x, box.end.y - 23), msg, 11, WoodUI.BAD if bad else WoodUI.GOOD, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	WoodUI.text(canvas, Vector2(box.position.x, box.end.y - 7), KeyBinds.fill("Click or {interact}: buy    {move_up}/{move_down}: move    Esc: close"), 9, WoodUI.INK, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_row(r: Rect2, it: Dictionary, picked: bool) -> void:
	var id := String(it["id"])
	var locked := bool(it["locked"])
	var usable := not locked and bool(it["ok"])
	WoodUI.row(canvas, r, picked, usable)
	var well := Rect2(r.position + Vector2(4, 4), Vector2(30, 30))
	WoodUI.icon_well(canvas, well)
	var dim := Color(0.25, 0.18, 0.12, 0.6) if locked else Color.WHITE
	if id == "bribe":
		_draw_cash(well.position + Vector2(3, 7), dim)
	else:
		canvas.draw_texture_rect_region(item_tex, Rect2(well.position + Vector2(3, 3), Vector2(24, 24)), Rect2(int(icons.get(id, 0)) * 16, 0, 16, 16), dim)
	WoodUI.text(canvas, r.position + Vector2(42, 16), String(it["label"]), 12, WoodUI.INK if usable else WoodUI.INK_SOFT, 230)
	var note := String(it["note"])
	var note_col := WoodUI.INK_SOFT
	if locked:
		note = "Locked - needs " + DealerModel.unlock_text(id)
		note_col = WoodUI.BAD
		_draw_lock(well.position + Vector2(18, 15))
	elif id == "lockpick_set" and not bool(it["ok"]):
		note = "You carry one already"
	elif id == HotPlates.ID and not bool(it["ok"]):
		note = "In your bag: they go on the next hot car"
	elif id == "smoke_bomb":
		var have: int = GameState.bag.count(id)
		if have > 0:
			WoodUI.text(canvas, r.position + Vector2(160, 16), "(have %d)" % have, 9, WoodUI.GOOD)
	WoodUI.text(canvas, r.position + Vector2(42, 30), note, 9, note_col, r.size.x - 48)
	var price := "--" if (id == "bribe" and not bool(it["ok"])) else "$%d" % int(it["price"])
	var afford: bool = GameState.money >= int(it["price"])
	WoodUI.text(canvas, r.position + Vector2(0, 17), price, 12, WoodUI.INK_SOFT if not usable else (WoodUI.PRICE if afford else WoodUI.BAD), r.size.x - 8, HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_cash(at: Vector2, tint: Color) -> void:
	## A fat roll-off of banknotes with a coin in front.
	for k in [2, 1, 0]:
		var note := Rect2(at + Vector2(k * 2, -k * 3 + 3), Vector2(20, 12))
		canvas.draw_rect(note, WoodUI.OUTLINE * tint)
		canvas.draw_rect(note.grow(-1), Color(0.48, 0.66, 0.34) * tint)
	canvas.draw_rect(Rect2(at + Vector2(7, 6), Vector2(6, 6)), Color(0.72, 0.84, 0.54) * tint)
	canvas.draw_circle(at + Vector2(19, 15), 5.0, WoodUI.OUTLINE * tint)
	canvas.draw_circle(at + Vector2(19, 15), 3.8, Color(0.96, 0.74, 0.2) * tint)
	canvas.draw_rect(Rect2(at + Vector2(17, 13), Vector2(2, 2)), Color(1.0, 0.93, 0.6) * tint)

func _draw_lock(at: Vector2) -> void:
	canvas.draw_arc(at + Vector2(6, 6), 4.0, PI, TAU, 10, WoodUI.OUTLINE, 3.0)
	canvas.draw_arc(at + Vector2(6, 6), 4.0, PI, TAU, 10, Color(0.75, 0.78, 0.82), 1.0)
	canvas.draw_rect(Rect2(at + Vector2(0, 5), Vector2(12, 10)), WoodUI.OUTLINE)
	canvas.draw_rect(Rect2(at + Vector2(1, 6), Vector2(10, 8)), Color(0.95, 0.74, 0.2))
	canvas.draw_rect(Rect2(at + Vector2(5, 8), Vector2(2, 4)), WoodUI.OUTLINE)
