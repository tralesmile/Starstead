class_name GarageView
extends CanvasLayer
## Workshop workbench menu: 1 repair, 2 fill the tank, 3 repaint (money), 4 the body-kit page (money and materials).

signal closed
var canvas: Control
var car: CarView
var msg := ""
var repair_mult := 1.0   # set by open()
var kit_page := false
var preview: CarSprite    # your car as it will look, turning slowly beside the kit page
var _turn := 0.0
const PREVIEW_AT := Vector2(550, 196)
const ORIGIN := Vector2(170, 90)

func _init() -> void:
	layer = 9
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	var turntable := Node2D.new()
	turntable.position = PREVIEW_AT
	turntable.scale = Vector2(2, 2)
	add_child(turntable)
	preview = CarSprite.new()
	turntable.add_child(preview)
	turntable.visible = false
	visible = false

func open(mult: float = 1.0) -> void:
	repair_mult = mult   # below 1 only at the workbench of a garage you built
	visible = true
	msg = ""
	_show_kits(false)

func _show_kits(on: bool) -> void:
	kit_page = on
	(preview.get_parent() as Node2D).visible = on
	_turn = PI * 0.25
	if on:
		preview.set_paint(GarageModel.PAINTS[GameState.car_paint]["color"])
		preview.set_kits(CarKits.fitted_list(GameState.car_kits))

func close() -> void:
	visible = false
	closed.emit()

func _process(_d: float) -> void:
	if visible:
		if kit_page:
			_turn = fposmod(_turn + _d * 0.9, TAU)
			(preview.get_parent() as Node2D).rotation = _turn
		canvas.size = get_viewport().get_visible_rect().size
		canvas.queue_redraw()

func _repair_cost() -> int:
	return GarageModel.discounted(GarageModel.repair_cost(car.health, VehicleMath.HEALTH_MAX), repair_mult)

func _fit(i: int) -> void:
	if i == CarKits.ORDER.size():
		_show_kits(false)
		msg = ""
		return
	if i < 0 or i > CarKits.ORDER.size():
		return
	var id: String = CarKits.ORDER[i]
	var r := CarKits.choose(GameState.car_kits, id, GameState.money, GameState.bag)
	if r["error"] != "":
		msg = r["error"]
		return
	GameState.money -= int(r["cost"])
	var kit_name: String = CarKits.KITS[id]["name"]
	if int(r["cost"]) > 0:
		msg = "%s fitted (-$%d)" % [kit_name, r["cost"]]
	else:
		msg = "%s %s" % [kit_name, "back on" if CarKits.fitted(GameState.car_kits, id) else "stored in the shed"]
	preview.set_kits(CarKits.fitted_list(GameState.car_kits))

func _do(i: int) -> void:
	if kit_page:
		_fit(i)
		return
	if i == 3:
		_show_kits(true)
		msg = ""
		return
	var cost := 0
	match i:
		0:
			cost = _repair_cost()
		1:
			cost = GarageModel.fuel_cost(car.fuel, VehicleMath.FUEL_MAX)
		2:
			cost = GarageModel.PAINT_PRICE
		_:
			return
	var left := GarageModel.pay(GameState.money, cost)
	if left < 0:
		msg = "Nothing to do" if cost <= 0 else "Not enough money ($%d)" % cost
		return
	GameState.money = left
	match i:
		0:
			car.health = VehicleMath.HEALTH_MAX
			car.dents.clear()
			msg = "Repaired (-$%d)" % cost
		1:
			car.fuel = VehicleMath.FUEL_MAX
			msg = "Tank full (-$%d)" % cost
		2:
			GameState.car_paint = GarageModel.next_paint(GameState.car_paint)
			car.sprite.set_paint(GarageModel.PAINTS[GameState.car_paint]["color"])
			msg = "Painted %s (-$%d)" % [GarageModel.PAINTS[GameState.car_paint]["name"], cost]

func handle(e: InputEvent) -> bool:
	if not visible:
		return false
	if e.is_action_pressed("pause") or e.is_action_pressed("interact"):
		close()
		return true
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var p := canvas.get_local_mouse_position() - ORIGIN
		if p.x >= 0.0 and p.x < 300.0 and p.y >= 0.0:
			_do(int(p.y / 34.0))
	elif e is InputEventKey and e.pressed and not e.echo:
		_do(TargetMath.key_slot(e.keycode))
	return true

func _hover_row(rows: int) -> int:
	var mouse := canvas.get_local_mouse_position() - ORIGIN
	var i := int(mouse.y / 34.0) if mouse.x >= 0.0 and mouse.x < 300.0 and mouse.y >= 0.0 else -1
	return i if i < rows else -1

func _draw_kits() -> void:
	var n := CarKits.ORDER.size() + 1
	var panel := Rect2(ORIGIN - Vector2(10, 34), Vector2(320, 34.0 * n + 60.0))
	WoodUI.panel(canvas, panel, "Body kits for your car", WoodUI.Trim.HAZARD)
	WoodUI.text(canvas, panel.position + Vector2(0, 15), "$%d" % GameState.money, 12, WoodUI.CREAM, panel.size.x - 10, HORIZONTAL_ALIGNMENT_RIGHT)
	var hover := _hover_row(n)
	for i in n:
		var y := ORIGIN.y + i * 34.0
		var box := Rect2(ORIGIN.x, y, 300, 31)
		if i == n - 1:
			WoodUI.row(canvas, box, i == hover, true)
			WoodUI.text(canvas, Vector2(ORIGIN.x + 6, y + 20), "%d. Back" % (i + 1), 11, WoodUI.INK)
			continue
		var id: String = CarKits.ORDER[i]
		var kit: Dictionary = CarKits.KITS[id]
		var mine := CarKits.owned(GameState.car_kits, id)
		var ok: bool = mine or CarKits.choose(GameState.car_kits.duplicate(), id, GameState.money, _bag_copy())["error"] == ""
		WoodUI.row(canvas, box, i == hover, ok)
		WoodUI.text(canvas, Vector2(ORIGIN.x + 6, y + 13), "%d. %s" % [i + 1, kit["name"]], 11, WoodUI.INK if ok else WoodUI.INK_SOFT)
		var needs := CarKits.needs_text(id)
		var line: String = kit["blurb"] if mine or needs == "" else "%s  (%s)" % [kit["blurb"], needs]
		WoodUI.text(canvas, Vector2(ORIGIN.x + 6, y + 26), line, 8, WoodUI.INK_SOFT)
		var tag := ("FITTED" if CarKits.fitted(GameState.car_kits, id) else "in shed") if mine else "$%d" % int(kit["price"])
		WoodUI.text(canvas, Vector2(ORIGIN.x + 220, y + 13), tag, 11, WoodUI.GOOD if CarKits.fitted(GameState.car_kits, id) else (WoodUI.PRICE if ok else WoodUI.BAD), 74, HORIZONTAL_ALIGNMENT_RIGHT)
	WoodUI.panel(canvas, Rect2(PREVIEW_AT - Vector2(62, 104), Vector2(124, 170)), "Preview", WoodUI.Trim.HAZARD)
	WoodUI.text(canvas, ORIGIN + Vector2(0, 34.0 * n + 16), msg if msg != "" else KeyBinds.fill("Click or press a number.   {interact} / Esc: leave"), 10, WoodUI.GOOD if msg != "" else WoodUI.INK)

func _bag_copy() -> Inventory:
	var b := Inventory.new()
	b.from_array(GameState.bag.to_array())
	return b

func _draw_all() -> void:
	if kit_page:
		_draw_kits()
		return
	var rows := [
		["1. Repair car" + ("  (%d%% off)" % roundi((1.0 - repair_mult) * 100.0) if repair_mult < 1.0 else ""), "Health %d%%" % int(car.health), _repair_cost(), car.health / VehicleMath.HEALTH_MAX],
		["2. Fill the tank", "Fuel %d%%" % int(100.0 * car.fuel / VehicleMath.FUEL_MAX), GarageModel.fuel_cost(car.fuel, VehicleMath.FUEL_MAX), car.fuel / VehicleMath.FUEL_MAX],
		["3. Repaint", "Now: %s" % GarageModel.PAINTS[GameState.car_paint]["name"], GarageModel.PAINT_PRICE, -1.0],
		["4. Body kits", "%d fitted" % CarKits.fitted_list(GameState.car_kits).size(), 0, -2.0],
	]
	var panel := Rect2(ORIGIN - Vector2(10, 34), Vector2(320, 34.0 * rows.size() + 60.0))
	WoodUI.panel(canvas, panel, "Your garage" if repair_mult < 1.0 else "Garage", WoodUI.Trim.HAZARD)
	WoodUI.text(canvas, panel.position + Vector2(0, 15), "$%d" % GameState.money, 12, WoodUI.CREAM, panel.size.x - 10, HORIZONTAL_ALIGNMENT_RIGHT)
	var mouse := canvas.get_local_mouse_position() - ORIGIN
	var hover := int(mouse.y / 34.0) if mouse.x >= 0.0 and mouse.x < 300.0 and mouse.y >= 0.0 else -1
	for i in rows.size():
		var y := ORIGIN.y + i * 34.0
		var cost: int = rows[i][2]
		var ok: bool = float(rows[i][3]) == -2.0 or (cost > 0 and cost <= GameState.money)
		WoodUI.row(canvas, Rect2(ORIGIN.x, y, 300, 31), i == hover, ok)
		WoodUI.text(canvas, Vector2(ORIGIN.x + 6, y + 13), rows[i][0], 11, WoodUI.INK if ok else WoodUI.INK_SOFT)
		WoodUI.text(canvas, Vector2(ORIGIN.x + 6, y + 26), rows[i][1], 9, WoodUI.INK_SOFT)
		var level: float = rows[i][3]
		if level == -2.0:   # opens a page: no gauge, swatch or price
			WoodUI.text(canvas, Vector2(ORIGIN.x + 220, y + 20), ">>", 11, WoodUI.INK, 70, HORIZONTAL_ALIGNMENT_RIGHT)
			continue
		if level >= 0.0:   # a gauge for health and fuel
			var bar := Rect2(ORIGIN.x + 100, y + 19, 110, 7)
			canvas.draw_rect(bar.grow(1), WoodUI.WOOD_D)
			canvas.draw_rect(bar, WoodUI.PAPER.darkened(0.3))
			canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(level, 0.0, 1.0), bar.size.y)), Color(0.85, 0.28, 0.18) if level < 0.3 else Color(0.35, 0.66, 0.22))
		else:
			canvas.draw_rect(Rect2(ORIGIN.x + 99, y + 18, 16, 9), WoodUI.WOOD_D)
			canvas.draw_rect(Rect2(ORIGIN.x + 100, y + 19, 14, 7), GarageModel.PAINTS[GameState.car_paint]["color"])
		WoodUI.text(canvas, Vector2(ORIGIN.x + 220, y + 20), "$%d" % cost if cost > 0 else "-", 11, WoodUI.PRICE if ok else (WoodUI.BAD if cost > 0 else WoodUI.INK_SOFT), 70, HORIZONTAL_ALIGNMENT_RIGHT)
	WoodUI.text(canvas, ORIGIN + Vector2(0, 34.0 * rows.size() + 16), msg if msg != "" else KeyBinds.fill("Click or press a number.   {interact} / Esc: leave"), 10, WoodUI.GOOD if msg != "" else WoodUI.INK)
