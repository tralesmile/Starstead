class_name FreightContractsView
extends CanvasLayer
## The contract board (FreightContracts), a page over the freight ledger: today's three offers and the two
## orders you can hold. FreightView owns it and hands it every input while it is open.

signal sound(name: String, gain: float, pitch: float)

const PANEL := FreightContracts.PANEL

var cursor := 0     # 0-2 offers, then your contracts
var msg := ""
var canvas: Control
var icons: Dictionary = DataDB.load_json("item_icons")
var item_tex: Texture2D = load("res://assets/sprites/items.png")

func _init() -> void:
	layer = 10
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

func open() -> void:
	cursor = 0
	msg = ""
	visible = true
	canvas.queue_redraw()

func offers() -> Array:
	return FreightContracts.offers(GameState.clock.day, GameState.freight.built, GameState.animals, GameState.contracts.points)

func rows() -> int:
	return offers().size() + GameState.contracts.active.size()

func act(i: int) -> void:
	var book: FreightContracts = GameState.contracts
	var list := offers()
	if i < list.size():
		var why := book.why_not_accept(list[i])
		if why != "":
			_no("You already signed that one today" if why == "taken" else "You can hold two contracts at a time")
			return
		book.accept(list[i], GameState.clock.day)
		msg = "Signed. Deliver by the end of day %d" % int(book.active.back()["due"])
		sound.emit("coin", 0.6, 1.2)
		return
	var k := i - list.size()
	if k >= book.active.size():
		return
	var good: String = book.active[k]["good"]
	var r := book.deliver(k, GameState.bag, GameState.chest, GameState.freight.crates)
	if int(r["moved"]) <= 0:
		_no("You have no %s to send yet" % TradeModel.item_name(good))
		return
	if r["finished"]:
		GameState.money += int(r["pay"])
		GameState.bump("contracts")
		msg = "Contract filled: $%d. You are a %s" % [int(r["pay"]), book.tier_name().to_lower()]
		sound.emit("coin", 1.0, 0.85)
		cursor = mini(cursor, rows() - 1)
	else:
		msg = "Sent %d %s" % [int(r["moved"]), TradeModel.item_name(good)]
		sound.emit("pickup", 0.8, 1.0)

func _no(why: String) -> void:
	msg = why
	sound.emit("error", 0.5, 1.0)

func handle(e: InputEvent) -> void:
	if e.is_action_pressed("pause") or e.is_action_pressed("inventory") or e.is_action_pressed("interact"):
		visible = false
		return
	var n := maxi(1, rows())
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		click(canvas.get_local_mouse_position())
	elif e.is_action_pressed("move_up"):
		cursor = posmod(cursor - 1, n)
	elif e.is_action_pressed("move_down"):
		cursor = posmod(cursor + 1, n)
	elif e is InputEventKey and e.pressed and not e.echo:
		var k := TargetMath.key_slot(e.keycode)
		if k >= 0 and k < n:
			cursor = k
		elif e.keycode == KEY_B or e.keycode == KEY_ENTER:
			act(cursor)
	canvas.queue_redraw()

func click(p: Vector2) -> void:
	var count := offers().size()
	for i in rows():
		var r := FreightContracts.offer_rect(i) if i < count else FreightContracts.active_rect(i - count)
		if r.has_point(p):
			cursor = i
			if FreightContracts.button_rect(r).has_point(p):
				act(i)
			return

func _process(_d: float) -> void:
	if visible:
		canvas.size = get_viewport().get_visible_rect().size
		canvas.queue_redraw()

func _row(r: Rect2, i: int, c: Dictionary, line2: String, col2: Color, button: String, enabled: bool) -> void:
	var mouse := canvas.get_local_mouse_position()
	WoodUI.row(canvas, r, i == cursor, enabled)
	var well := Rect2(r.position + Vector2(6, 6), Vector2(28, 28))
	WoodUI.icon_well(canvas, well)
	canvas.draw_texture_rect_region(item_tex, Rect2(well.position + Vector2(2, 2), Vector2(24, 24)), Rect2(int(icons.get(c["good"], 0)) * 16, 0, 16, 16))
	var who := FreightContracts.client(c["client"])
	WoodUI.text(canvas, r.position + Vector2(42, 17), "%d x %s  for %s, %s" % [c["n"], TradeModel.item_name(c["good"]), who["name"], who["world"]], 11, WoodUI.INK, 362)
	WoodUI.text(canvas, r.position + Vector2(42, 32), line2, 9, col2, 362)
	WoodUI.text(canvas, r.position + Vector2(0, 25), "$%d" % int(c["pay"]), 13, WoodUI.PRICE, r.size.x - 90, HORIZONTAL_ALIGNMENT_RIGHT)
	var b := FreightContracts.button_rect(r)
	WoodUI.row(canvas, b, enabled and b.has_point(mouse), enabled)
	WoodUI.text(canvas, b.position + Vector2(0, 16), button, 10, WoodUI.INK if enabled else WoodUI.INK_SOFT, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_all() -> void:
	var book: FreightContracts = GameState.contracts
	WoodUI.panel(canvas, PANEL, "Freight Contracts", WoodUI.Trim.NIGHT)
	var tiers: Array = FreightContracts.data()["tiers"]
	var t := book.tier()
	var standing := "%s  (%d filled)" % [book.tier_name(), book.completed]
	if t + 1 < tiers.size():
		standing += "  -  %d more for %s" % [int(tiers[t + 1]["points"]) - book.points, String(tiers[t + 1]["name"]).to_lower()]
	WoodUI.text(canvas, PANEL.position + Vector2(10, 39), "Today's orders", 9, WoodUI.INK_SOFT, 100)
	WoodUI.text(canvas, PANEL.position + Vector2(0, 39), standing, 9, WoodUI.GOOD, PANEL.size.x - 10, HORIZONTAL_ALIGNMENT_RIGHT)
	var list := offers()
	for i in list.size():
		var o: Dictionary = list[i]
		var why := book.why_not_accept(o)
		var line := "%d days to deliver   pays %d%% over freight   you have %d" % [o["days"], tiers[t]["premium"],
			FreightContracts.stock(o["good"], GameState.bag, GameState.chest, GameState.freight.crates)]
		_row(FreightContracts.offer_rect(i), i, o, line, WoodUI.INK_SOFT, "Signed" if why == "taken" else "B Accept", why == "")
	WoodUI.text(canvas, PANEL.position + Vector2(10, 180), "Your contracts (%d of %d)" % [book.active.size(), int(FreightContracts.data()["max_active"])], 9, WoodUI.INK_SOFT, 200)
	for k in int(FreightContracts.data()["max_active"]):
		var r := FreightContracts.active_rect(k)
		if k >= book.active.size():
			WoodUI.row(canvas, r, false, false)
			WoodUI.text(canvas, r.position + Vector2(0, 24), "Free slot", 10, WoodUI.INK_SOFT, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
			continue
		var c: Dictionary = book.active[k]
		var have := FreightContracts.stock(c["good"], GameState.bag, GameState.chest, GameState.freight.crates)
		var left := int(c["due"]) - GameState.clock.day
		var line2 := "Sent %d of %d   you have %d   %s" % [c["done"], c["n"], have, "last day!" if left <= 0 else "%d days left" % (left + 1)]
		_row(r, list.size() + k, c, line2, WoodUI.BAD if left <= 0 else WoodUI.INK_SOFT, "B Deliver", have > 0)
		var bar := Rect2(r.position + Vector2(42, 35), Vector2(240, 3))
		canvas.draw_rect(bar, WoodUI.WOOD_D)
		canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(c["done"]) / float(c["n"]), bar.size.y)), WoodUI.GOOD)
	var hint := msg if msg != "" else KeyBinds.fill("1-5 row   B accept/deliver (crates, chest, bag)   {interact}/Esc back")
	WoodUI.text(canvas, Vector2(PANEL.position.x, PANEL.end.y - 8), hint, 9, WoodUI.INK if msg != "" else WoodUI.INK_SOFT, PANEL.size.x, HORIZONTAL_ALIGNMENT_CENTER)
