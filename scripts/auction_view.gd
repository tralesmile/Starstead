class_name AuctionView
extends CanvasLayer
## The quay auction window: pick one lot of fish, then watch four buyers climb. Just after "going once" or
## "going twice" lands, E (or Space, or a click) calls the catch up and may win one more bid. Rules: AuctionModel.

signal closed
signal sound(name: String, gain: float, pitch: float)

var canvas: Control
var model := AuctionModel.new()
var table: Dictionary = DataDB.load_json("fish")
var icons: Dictionary = DataDB.load_json("item_icons")
var item_tex: Texture2D = load("res://assets/sprites/items.png")
var buyer_tex: Texture2D = load("res://assets/sprites/auction_buyers.png")
var state := "pick"    # pick | bid | done
var cursor := 0
var msg := ""
var bad := false
var _jump: Array[float] = [0.0, 0.0, 0.0, 0.0]   # paddle hop after a bid

func _init() -> void:
	layer = 8
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

## "" when the stand will take a lot now, else why not.
func refusal(day: int, hour: float) -> String:
	if not AuctionModel.open_at(hour):
		return "Fish auction: every evening, 16:00 to 20:00"
	if GameState.auction_day == day:
		return "You have sold your lot for today. Come back tomorrow evening"
	if AuctionModel.lots(GameState.bag, table).is_empty():
		return "Fish auction: bring fish in your bag (one lot a day, up to %d of a kind)" % AuctionModel.MAX_LOT
	return ""

func open() -> void:
	state = "pick"
	cursor = 0
	msg = ""
	bad = false
	visible = true

func close() -> void:
	visible = false
	closed.emit()

func _lots() -> Array:
	return AuctionModel.lots(GameState.bag, table)

func stall_value(id: String, n: int) -> int:
	return GameState.market.price(int(table[id]["price"]), id, GameState.clock.day) * n

func put_up() -> void:
	var l := _lots()
	if state != "pick" or l.is_empty():
		return
	var id := String(l[cursor]["id"])
	var n := int(l[cursor]["n"])
	var value := stall_value(id, n)
	if not GameState.bag.remove(id, n):
		return
	GameState.auction_day = GameState.clock.day
	model.start(GameState.clock.day, id, table[id], n, value)
	state = "bid"
	msg = "Lot: %d x %s. Who'll open?" % [n, table[id]["name"]]
	bad = false
	sound.emit("knock", 0.7, 1.2)

func call_up() -> void:
	match model.hype():
		"bid":
			msg = "\"Look at the size of it!\" A paddle goes up!"
			bad = false
			_on_bid()
		"flat":
			msg = "You call it up, but nobody can stretch further"
			bad = true
		"early":
			msg = "Too soon: you talk over the auctioneer"
			bad = true
		"late":
			msg = "Too late: the moment has gone"
			bad = true

func _on_bid() -> void:
	_jump[model.leader] = 1.0
	sound.emit("coin", 0.6, 0.8 + 0.5 * clampf(float(model.price) / (model.value * 1.5), 0.0, 1.0))

func _event(e: String) -> void:
	match e:
		"bid":
			_on_bid()
		"once", "twice":
			msg = "Going %s...  %s" % [e, "call it up NOW?" if model.hypes_left > 0 else ""]
			bad = false
			sound.emit("reel_click", 1.0, 0.8 if e == "once" else 0.95)
		"sold":
			_settle()

func _settle() -> void:
	state = "done"
	var got := model.payout()
	GameState.money += got
	GameState.bump("auctions")
	msg = "Sold to the %s!" % AuctionModel.BUYERS[model.leader]["name"]
	bad = false
	sound.emit("knock", 1.0, 0.8)

func _unhandled_input(e: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	var click: bool = e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT
	var use: bool = e.is_action_pressed("interact") or e.is_action_pressed("use_tool")
	if e.is_action_pressed("pause"):
		if state == "bid":   # leaving never loses the fish: the room finishes without you
			model.finish()
			_settle()
		else:
			close()
		return
	if state == "bid":
		if use or click:
			call_up()
	elif state == "done":
		if use or click:
			close()
	else:
		var n := _lots().size()
		if n == 0:
			if use or click:
				close()
		elif e is InputEventMouseMotion or click:
			var over := AuctionModel.row_at(canvas.get_local_mouse_position(), n - AuctionModel.scroll_for(cursor, n))
			if over >= 0:
				if click:
					cursor = AuctionModel.scroll_for(cursor, n) + over
					put_up()
				elif AuctionModel.scroll_for(cursor, n) == 0:
					cursor = over
		elif e.is_action_pressed("move_up", true):
			cursor = posmod(cursor - 1, n)
		elif e.is_action_pressed("move_down", true):
			cursor = posmod(cursor + 1, n)
		elif use:
			put_up()

func _process(d: float) -> void:
	if not visible:
		return
	if state == "bid":
		_event(model.tick(d))
	for i in _jump.size():
		_jump[i] = maxf(0.0, _jump[i] - d * 3.0)
	canvas.size = get_viewport().get_visible_rect().size
	canvas.queue_redraw()

func _draw_all() -> void:
	var box := AuctionModel.BOX
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0, 0, 0, 0.4))
	WoodUI.panel(canvas, box, "Evening fish auction", WoodUI.Trim.GINGHAM)
	if state == "pick":
		_draw_pick(box)
	else:
		_draw_room(box)

func _footer(box: Rect2, s: String) -> void:
	WoodUI.text(canvas, Vector2(box.position.x, box.end.y - 8), KeyBinds.fill(s), 9, WoodUI.INK, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _fish_icon(at: Vector2, id: String, size: float) -> void:
	canvas.draw_texture_rect_region(item_tex, Rect2(at, Vector2(size, size)), Rect2(int(icons.get(id, 0)) * 16, 0, 16, 16))

func _draw_pick(box: Rect2) -> void:
	var keen: Dictionary = AuctionModel.BUYERS[AuctionModel.keen_buyer(GameState.clock.day)]
	WoodUI.text(canvas, box.position + Vector2(0, 39), "One lot a day. Tonight the %s is keen (%s)." % [keen["name"], keen["line"]], 10, WoodUI.INK, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	WoodUI.text(canvas, box.position + Vector2(14, 53), "Your lot", 9, WoodUI.INK_SOFT)
	WoodUI.text(canvas, box.position + Vector2(0, 53), "Stall would pay", 9, WoodUI.INK_SOFT, box.size.x - 20, HORIZONTAL_ALIGNMENT_RIGHT)
	var l := _lots()
	var top := AuctionModel.scroll_for(cursor, l.size())
	for i in mini(AuctionModel.ROWS, l.size()):
		var it: Dictionary = l[top + i]
		var r := AuctionModel.row_rect(i)
		var id := String(it["id"])
		WoodUI.row(canvas, r, top + i == cursor, true)
		var well := Rect2(r.position + Vector2(3, 2), Vector2(22, 21))
		WoodUI.icon_well(canvas, well)
		_fish_icon(well.position + Vector2(3, 2), id, 16.0)
		WoodUI.text(canvas, r.position + Vector2(32, 17), "%d x %s" % [it["n"], table[id]["name"]], 12)
		WoodUI.text(canvas, r.position + Vector2(0, 17), "$%d" % stall_value(id, int(it["n"])), 12, WoodUI.PRICE, r.size.x - 8, HORIZONTAL_ALIGNMENT_RIGHT)
	if l.size() > AuctionModel.ROWS:
		WoodUI.text(canvas, Vector2(box.position.x, box.end.y - 22), "%d of %d kinds (scroll with the arrows)" % [cursor + 1, l.size()], 9, WoodUI.INK_SOFT, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	_footer(box, "Click or {interact}: put it up    {move_up}/{move_down}: move    Esc: leave")

func _draw_room(box: Rect2) -> void:
	for i in AuctionModel.BUYERS.size():
		var r := AuctionModel.seat_rect(i)
		var lead := model.leader == i
		var out := not lead and (model.limits[i] < model.next_price())
		WoodUI.row(canvas, r, lead, not out)
		var hop := -sin(_jump[i] * PI) * 5.0
		var face := Rect2(r.position + Vector2(11, 12 + hop), Vector2(64, 64))
		canvas.draw_texture_rect_region(buyer_tex, face, Rect2(i * 32, 0, 32, 32), Color(0.62, 0.58, 0.54) if out else Color.WHITE)
		if lead:   # their numbered paddle, up in the air
			var at := r.position + Vector2(66, 22 + hop)
			canvas.draw_line(at + Vector2(0, 8), at + Vector2(-4, 26), WoodUI.OUTLINE, 3.0)
			canvas.draw_circle(at, 10.0, WoodUI.OUTLINE)
			canvas.draw_circle(at, 8.5, WoodUI.GOLD)
			WoodUI.text(canvas, at + Vector2(-10, 4), str(i + 1), 11, WoodUI.INK, 20, HORIZONTAL_ALIGNMENT_CENTER)
		WoodUI.text(canvas, r.position + Vector2(0, 87), String(AuctionModel.BUYERS[i]["name"]), 9, WoodUI.INK_SOFT if out else WoodUI.INK, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		if out and state == "bid":
			WoodUI.text(canvas, r.position + Vector2(4, 11), "out", 9, WoodUI.BAD)
	_fish_icon(box.position + Vector2(24, 158), model.lot_id, 32.0)
	WoodUI.text(canvas, box.position + Vector2(64, 171), "%d x %s" % [model.count, table[model.lot_id]["name"]], 12)
	WoodUI.text(canvas, box.position + Vector2(64, 186), "Stall would pay $%d" % model.value, 9, WoodUI.INK_SOFT)
	var bid := "$%d" % model.price
	WoodUI.text(canvas, box.position + Vector2(0, 182), bid, 24, WoodUI.PRICE, box.size.x - 20, HORIZONTAL_ALIGNMENT_RIGHT)
	WoodUI.text(canvas, box.position + Vector2(0, 160), "opening call" if model.leader < 0 else "bid", 9, WoodUI.INK_SOFT, box.size.x - 20, HORIZONTAL_ALIGNMENT_RIGHT)
	WoodUI.text(canvas, box.position + Vector2(0, 208), msg, 11, WoodUI.BAD if bad else WoodUI.GOOD, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	if state == "done":
		WoodUI.text(canvas, box.position + Vector2(0, 229), "Hammer $%d, house cut $%d, you get $%d" % [model.price, AuctionModel.fee_for(model.price), model.payout()], 12, WoodUI.INK, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var diff := model.payout() - model.value
		WoodUI.text(canvas, box.position + Vector2(0, 244), ("$%d more than the stall" % diff) if diff >= 0 else ("$%d less than the stall tonight" % -diff), 10, WoodUI.GOOD if diff >= 0 else WoodUI.BAD, box.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		_footer(box, "Click, {interact} or Esc: leave")
		return
	_draw_call_bar(box)
	_footer(box, "{interact} or click: call it up (%d left)    Esc: let it finish" % model.hypes_left)

## The time left on "going once / twice", with the stretch where calling it up works painted green.
func _draw_call_bar(box: Rect2) -> void:
	var bar := Rect2(box.position + Vector2(90, 224), Vector2(200, 12))
	canvas.draw_rect(bar.grow(2), WoodUI.OUTLINE)
	canvas.draw_rect(bar, WoodUI.WOOD_D)
	var live := model.calls > 0 and model.hypes_left > 0 and not model.hyped_this_call
	var px := bar.size.x / AuctionModel.CALL_T
	canvas.draw_rect(Rect2(bar.position + Vector2(AuctionModel.SWEET.x * px, 0), Vector2((AuctionModel.SWEET.y - AuctionModel.SWEET.x) * px, bar.size.y)), Color(0.36, 0.72, 0.28) if live else Color(0.36, 0.5, 0.3, 0.45))
	if model.calls > 0:
		var x := clampf(model.call_age, 0.0, AuctionModel.CALL_T) * px
		canvas.draw_rect(Rect2(bar.position + Vector2(x - 2, -3), Vector2(4, bar.size.y + 6)), WoodUI.OUTLINE)
		canvas.draw_rect(Rect2(bar.position + Vector2(x - 1, -2), Vector2(2, bar.size.y + 4)), WoodUI.CREAM)
	for k in AuctionModel.HYPES:   # one little megaphone pip per call left
		var at := Vector2(bar.end.x + 14 + k * 16, bar.position.y + 6)
		canvas.draw_circle(at, 6.0, WoodUI.OUTLINE)
		canvas.draw_circle(at, 4.5, WoodUI.GOLD if k < model.hypes_left else WoodUI.WOOD)
