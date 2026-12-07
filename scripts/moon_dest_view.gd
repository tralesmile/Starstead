class_name MoonDestView
extends CanvasLayer
## Destination board at the rocket: pick which Moon site to fly to (number key or click). Fuel price differs by site.

signal chosen(site_id: String)
signal closed
var canvas: Control
var rows: Array = []   # [{id, name, fuel, ok, why}]
var msg := ""

func _init() -> void:
	layer = 9
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

## Rows for the sites the pilot may choose: why = "" when affordable.
static func options(trips: int, money: int, current: String, bag = null) -> Array:
	var out := []
	for id in MoonModel.sites_open(trips, bag):
		var d := MoonModel.site_data(id)
		var fuel := int(d.get("fuel", MoonModel.FUEL_COST))
		out.append({"id": id, "name": String(d.get("name", id)), "fuel": fuel, "ok": money >= fuel, "why": "need $%d" % fuel, "here": id == current})
	return out

func open(options_: Array) -> void:
	rows = options_
	msg = ""
	visible = true

func close() -> void:
	visible = false
	closed.emit()

func _process(_d: float) -> void:
	if visible:
		canvas.size = get_viewport().get_visible_rect().size
		canvas.queue_redraw()

func pick(i: int) -> void:
	if i < 0 or i >= rows.size():
		return
	var r: Dictionary = rows[i]
	if not bool(r["ok"]):
		msg = "Cannot fly there: " + String(r["why"])
		return
	visible = false
	chosen.emit(String(r["id"]))

func handle(e: InputEvent) -> bool:
	if not visible:
		return false
	if e.is_action_pressed("pause") or e.is_action_pressed("inventory") or e.is_action_pressed("interact"):
		close()
		return true
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		pick(WoodUI.bus_row_at(canvas.get_local_mouse_position(), rows.size()))
	elif e is InputEventKey and e.pressed and not e.echo:
		var k := TargetMath.key_slot(e.keycode)
		if k >= 0:
			pick(k)
	return true

func _draw_all() -> void:
	var panel := WoodUI.bus_window(rows.size())
	WoodUI.panel(canvas, panel, "Launch board: where to?", WoodUI.Trim.NIGHT)
	WoodUI.plank_note(canvas, panel, "fuel is paid at lift-off")
	var hover := WoodUI.bus_row_at(canvas.get_local_mouse_position(), rows.size())
	for i in rows.size():
		var r: Dictionary = rows[i]
		var rr := WoodUI.bus_row_rect(i)
		var o := rr.position
		var ok := bool(r["ok"])
		WoodUI.row(canvas, rr, i == hover, ok)
		WoodUI.icon_well(canvas, Rect2(o + Vector2(3, 1), Vector2(21, 21)))
		WoodUI.text(canvas, o + Vector2(3, 16), str((i + 1) % 10), 11, WoodUI.INK if ok else WoodUI.INK_SOFT, 21, HORIZONTAL_ALIGNMENT_CENTER)
		WoodUI.text(canvas, o + Vector2(32, 16), String(r["name"]), 12, WoodUI.INK if ok else WoodUI.INK_SOFT, 178)
		if ok:
			WoodUI.text(canvas, o + Vector2(214, 16), "$%d fuel" % r["fuel"], 11, WoodUI.PRICE, rr.size.x - 222, HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			WoodUI.text(canvas, o + Vector2(214, 16), String(r["why"]), 11, WoodUI.BAD, rr.size.x - 222, HORIZONTAL_ALIGNMENT_RIGHT)
	var fy := WoodUI.BUS_ORIGIN.y + rows.size() * WoodUI.BUS_ROW
	var w := WoodUI.BUS_W
	WoodUI.text(canvas, Vector2(WoodUI.BUS_ORIGIN.x, fy + 13), msg if msg != "" else "Farther worlds take longer to reach. Take off before 21:00.", 10, WoodUI.BAD if msg != "" else WoodUI.INK, w, HORIZONTAL_ALIGNMENT_CENTER)
	WoodUI.text(canvas, Vector2(WoodUI.BUS_ORIGIN.x, fy + 27), KeyBinds.fill("Click a site or press its number.   {interact} / Esc: back"), 10, WoodUI.INK_SOFT, w, HORIZONTAL_ALIGNMENT_CENTER)
