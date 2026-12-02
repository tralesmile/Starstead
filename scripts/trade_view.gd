class_name TradeView
extends CanvasLayer
## The price board window: this board's export order (deliver it whole), the wanted goods in your bag it buys
## over the stall price, and where else prices are good. Rules and layout: TradeModel.

signal closed
signal sound(name: String, gain: float, pitch: float)

const TRIMS := {"sawdust": WoodUI.Trim.SAWDUST, "iron": WoodUI.Trim.IRON, "gingham": WoodUI.Trim.GINGHAM, "hazard": WoodUI.Trim.HAZARD}

var canvas: Control
var items: Dictionary = DataDB.load_json("items")
var icons: Dictionary = DataDB.load_json("item_icons")
var item_tex: Texture2D = load("res://assets/sprites/items.png")
var menu: ShopMenu
var market_id := "homestead"
var cursor := 0
var msg := ""
var bad := false

func _init() -> void:
	layer = 8
	menu = ShopMenu.new(items)
	menu.planets = DataDB.load_json("planets")
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

func open(id: String) -> void:
	market_id = id
	FarmShopView.price_menu(menu, GameState.market, GameState.clock.day)
	msg = ""
	bad = false
	visible = true
	# start on the first thing you can do here
	var goods := _goods()
	cursor = 0 if _can_deliver() or goods.is_empty() else _order_rows()

func close() -> void:
	visible = false
	closed.emit()

func _day() -> int:
	return GameState.clock.day

func _order() -> Dictionary:
	return TradeModel.order(market_id, _day())

## 1 when the board posts orders (cursor 0 is the order card), else 0.
func _order_rows() -> int:
	return 0 if _order().is_empty() else 1

func _goods() -> Array:
	return TradeModel.wanted_goods(GameState.bag, market_id)

func _can_deliver() -> bool:
	return GameState.trade.can_deliver(GameState.bag, market_id, _day())

## Is there anything left to hand over here? When not, E closes the board.
func actionable() -> bool:
	return _can_deliver() or (not _goods().is_empty() and GameState.trade.room_left(market_id, _day()) > 0)

func act() -> void:
	var r: Dictionary
	if cursor < _order_rows():
		r = GameState.trade.deliver(GameState.bag, market_id, _day())
		if r["ok"]:
			GameState.money += int(r["pay"])
			GameState.bump("exports")
			sound.emit("coin", 1.0, 0.8)
	else:
		var goods := _goods()
		if goods.is_empty():
			return
		var g: Dictionary = goods[clampi(cursor - _order_rows(), 0, goods.size() - 1)]
		r = GameState.trade.sell_spot(GameState.bag, menu, market_id, String(g["id"]))
		if r["ok"]:
			GameState.money += int(r["money"])
			sound.emit("coin", 0.6, 1.1)
	msg = String(r["msg"])
	bad = not r["ok"]
	if bad:
		sound.emit("error", 0.7, 1.0)
	cursor = clampi(cursor, 0, maxi(_order_rows() + _goods().size() - 1, 0))

## The cursor entry under the mouse, or -1.
func _entry_at(p: Vector2) -> int:
	if _order_rows() == 1 and TradeModel.order_rect().has_point(p):
		return 0
	var n := _goods().size()
	var top := TradeModel.scroll_for(cursor - _order_rows(), n)
	for i in mini(TradeModel.SELL_ROWS, n):
		if TradeModel.sell_rect(i).has_point(p):
			return _order_rows() + top + i
	return -1

func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if e.is_action_pressed("pause"):
		close()
		return
	var click: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	if click or e is InputEventMouseMotion:
		var over := _entry_at(canvas.get_local_mouse_position())
		if over >= 0:
			# hovering only moves the cursor while the list is not scrolled, or the rows would run away from the mouse
			if click or TradeModel.scroll_for(cursor - _order_rows(), _goods().size()) == 0:
				cursor = over
			if click:
				act()
		return
	var count := _order_rows() + _goods().size()
	if e.is_action_pressed("move_up", true) and count > 0:
		cursor = posmod(cursor - 1, count)
	elif e.is_action_pressed("move_down", true) and count > 0:
		cursor = posmod(cursor + 1, count)
	elif e.is_action_pressed("interact") or e.is_action_pressed("use_tool"):
		if actionable():
			act()
		else:
			close()

func _process(_d: float) -> void:
	if not visible:
		return
	canvas.size = get_viewport().get_visible_rect().size
	canvas.queue_redraw()

func _icon(at: Vector2, id: String, size: float) -> void:
	canvas.draw_texture_rect_region(item_tex, Rect2(at, Vector2(size, size)), Rect2(int(icons.get(id, 0)) * 16, 0, 16, 16))

func _line(y: float, s: String, size: int, col: Color = WoodUI.INK, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	WoodUI.text(canvas, TradeModel.BOX.position + Vector2(14, y), s, size, col, TradeModel.BOX.size.x - 28, align)

func _draw_all() -> void:
	var box := TradeModel.BOX
	var m := TradeModel.market(market_id)
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0, 0, 0, 0.4))
	WoodUI.panel(canvas, box, String(m["name"]), int(TRIMS.get(m.get("trim", "sawdust"), WoodUI.Trim.SAWDUST)))
	WoodUI.plank_note(canvas, box, "Day %d    $%d" % [_day(), GameState.money])
	if m["wants"].is_empty() and not m.has("order"):
		_line(40, "The stall here pays the normal price.", 11, WoodUI.INK, HORIZONTAL_ALIGNMENT_CENTER)
		_line(53, "Haul goods to these buyers to earn more.", 10, WoodUI.INK_SOFT, HORIZONTAL_ALIGNMENT_CENTER)
		_draw_elsewhere(78, 58)
	else:
		_line(37, "Pays more: " + TradeModel.price_line(market_id, "wants"), 10, WoodUI.GOOD)
		if not m["gluts"].is_empty():
			_line(49, "Pays less (not buying): " + TradeModel.price_line(market_id, "gluts"), 9, WoodUI.BAD)
		_draw_order()
		_draw_goods()
		_line(212, "Elsewhere", 10, WoodUI.INK_SOFT)
		canvas.draw_line(box.position + Vector2(70, 209), box.position + Vector2(box.size.x - 14, 209), Color(WoodUI.INK_SOFT, 0.5), 1.0)
		if TradeModel.elsewhere(market_id).is_empty() and String(m["world"]) != "earth":
			_line(225, "Back on Earth: Port Halden pays %s" % TradeModel.pays_line("halden"), 10)
		_draw_elsewhere(225, 25)
	_line(278, msg, 11, WoodUI.BAD if bad else WoodUI.GOOD, HORIZONTAL_ALIGNMENT_CENTER)
	var foot := "Click or {interact}: hand over    {move_up}/{move_down}: move    Esc: leave" if actionable() else "{interact} or Esc: leave"
	_line(box.size.y - 7, KeyBinds.fill(foot), 9, WoodUI.INK, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_order() -> void:
	var o := _order()
	if o.is_empty():
		return
	var r := TradeModel.order_rect()
	var done: bool = GameState.trade.is_claimed(market_id, _day())
	WoodUI.row(canvas, r, cursor == 0, not done)
	var well := Rect2(r.position + Vector2(5, 4), Vector2(28, 28))
	WoodUI.icon_well(canvas, well)
	_icon(well.position + Vector2(2, 2), String(o["item"]), 24.0)
	var have: int = GameState.bag.count(o["item"])
	WoodUI.text(canvas, r.position + Vector2(40, 15), "Export order: %d x %s" % [o["n"], TradeModel.item_name(o["item"])], 12)
	var left := int(o["until"]) - _day()
	var when := "today only" if left <= 0 else "open until day %d" % int(o["until"])
	if done:
		WoodUI.text(canvas, r.position + Vector2(40, 29), "Delivered. A new order goes up on day %d." % (int(o["until"]) + 1), 9, WoodUI.GOOD)
		WoodUI.text(canvas, r.position + Vector2(0, 22), "DONE", 14, WoodUI.GOOD, r.size.x - 10, HORIZONTAL_ALIGNMENT_RIGHT)
		return
	var ready := have >= int(o["n"])
	WoodUI.text(canvas, r.position + Vector2(40, 29), "In your bag: %d of %d    %s" % [mini(have, int(o["n"])), o["n"], when], 9, WoodUI.GOOD if ready else WoodUI.INK_SOFT)
	WoodUI.text(canvas, r.position + Vector2(0, 16), "$%d" % int(o["pay"]), 14, WoodUI.PRICE, r.size.x - 10, HORIZONTAL_ALIGNMENT_RIGHT)
	WoodUI.text(canvas, r.position + Vector2(0, 30), "list $%d  +%d%%" % [o["list"], o["pct"]], 9, WoodUI.INK_SOFT, r.size.x - 10, HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_goods() -> void:
	var room: int = GameState.trade.room_left(market_id, _day())
	var goods := _goods()
	_line(106, "Also buying from your bag, one at a time (room for %d more today)" % room, 10, WoodUI.INK_SOFT)
	if goods.is_empty():
		WoodUI.text(canvas, TradeModel.sell_rect(1).position + Vector2(0, 14), "You carry nothing this board pays extra for.", 10, WoodUI.INK_SOFT, TradeModel.sell_rect(1).size.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var top := TradeModel.scroll_for(cursor - _order_rows(), goods.size())
	for i in mini(TradeModel.SELL_ROWS, goods.size()):
		var g: Dictionary = goods[top + i]
		var id := String(g["id"])
		var r := TradeModel.sell_rect(i)
		WoodUI.row(canvas, r, cursor == _order_rows() + top + i, room > 0)
		_icon(r.position + Vector2(5, 2), id, 16.0)
		WoodUI.text(canvas, r.position + Vector2(28, 14), "%d x %s" % [g["n"], TradeModel.item_name(id)], 11)
		var stall := menu._sell_now(id)
		WoodUI.text(canvas, r.position + Vector2(0, 14), "stall $%d   +%d%%" % [stall, g["pct"]], 9, WoodUI.INK_SOFT, r.size.x - 60, HORIZONTAL_ALIGNMENT_RIGHT)
		WoodUI.text(canvas, r.position + Vector2(0, 14), "$%d" % TradeModel.spot_price(stall, int(g["pct"])), 12, WoodUI.PRICE, r.size.x - 8, HORIZONTAL_ALIGNMENT_RIGHT)
	if goods.size() > TradeModel.SELL_ROWS:
		_line(106, "%d kinds (arrows scroll)" % goods.size(), 9, WoodUI.INK_SOFT, HORIZONTAL_ALIGNMENT_RIGHT)

## Two lines per other board: what it pays extra for, then its order of the moment.
func _draw_elsewhere(y: float, step: float) -> void:
	for id in TradeModel.elsewhere(market_id):
		var m := TradeModel.market(id)
		_line(y, "%s pays %s" % [m["short"], TradeModel.pays_line(id)], 10)
		var o := TradeModel.order(id, _day())
		if not o.is_empty():
			var done: bool = GameState.trade.is_claimed(id, _day())
			var s := "delivered, new order day %d" % (int(o["until"]) + 1) if done else "wants %d x %s for $%d (until day %d)" % [o["n"], TradeModel.item_name(o["item"]), o["pay"], o["until"]]
			_line(y + 12, "    Order: " + s, 9, WoodUI.INK_SOFT)
		y += step
