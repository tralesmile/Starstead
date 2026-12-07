class_name CafeView
extends CanvasLayer
## Manager's desk of your cafe franchise: collect the till, hire staff, pick the menu special, upgrade.
## Rules live in BusinessModel. Arrows choose, Enter / click does it, E / Esc closes.

signal closed
signal message(text: String)
const BOX := Rect2(110, 40, 420, 280)
const ROW_H := 22.0
var canvas: Control
var cursor := 0
var msg := ""

func _init() -> void:
	layer = 9
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

func open() -> void:
	cursor = 0
	msg = ""
	visible = true

func close() -> void:
	visible = false
	closed.emit()

static func rows() -> Array:
	## [{kind, id}] in menu order.
	var out := [{"kind": "till", "id": ""}]
	for id in BusinessModel.STAFF:
		out.append({"kind": "staff", "id": id})
	for id in BusinessModel.MENUS:
		out.append({"kind": "menu", "id": id})
	out.append({"kind": "upgrade", "id": ""})
	return out

func row_rect(i: int) -> Rect2:
	return Rect2(BOX.position.x + 14, BOX.position.y + 44 + i * ROW_H, BOX.size.x - 28, ROW_H - 2.0)

func act(i: int) -> void:
	var rs := rows()
	if i < 0 or i >= rs.size():
		return
	var b: BusinessModel = GameState.business
	var r: Dictionary = rs[i]
	match String(r["kind"]):
		"till":
			if b.till <= 0:
				msg = "The till is empty"
				return
			var got := b.till
			GameState.money = int(b.collect(GameState.money)["cash"])
			GameState.bump("business_collects")
			msg = "Collected $%d" % got
			message.emit("Collected $%d from the %s" % [got, b.name_for_level()])
		"staff":
			var id := String(r["id"])
			if id in b.staff:
				b.dismiss(id)
				msg = "%s let go" % BusinessModel.STAFF[id]["name"]
			else:
				match b.can_hire(id):
					"": b.hire(id); msg = "%s hired" % BusinessModel.STAFF[id]["name"]
					"level": msg = "Needs the level %d cafe" % int(BusinessModel.STAFF[id]["level"])
					"full": msg = "No free staff room: upgrade or let someone go"
		"menu":
			b.set_menu(String(r["id"]))
			msg = "Today's special: %s" % BusinessModel.MENUS[r["id"]]["name"]
		"upgrade":
			var u := b.buy(GameState.money, GameState.rep_honest)
			if u["ok"]:
				GameState.money = int(u["cash"])
				msg = "%s ready!" % b.name_for_level()
			else:
				msg = "Fully upgraded" if u["why"] == "maxed" else "That costs $%d" % b.next_cost()

func _row_at(p: Vector2) -> int:
	for i in rows().size():
		if row_rect(i).has_point(p):
			return i
	return -1

func handle(e: InputEvent) -> void:
	if e.is_action_pressed("pause") or e.is_action_pressed("interact") or e.is_action_pressed("inventory"):
		close()
		return
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var at := _row_at(canvas.get_local_mouse_position())
		if at >= 0:
			cursor = at
			act(at)
	elif e.is_action_pressed("move_up", true):
		cursor = posmod(cursor - 1, rows().size())
	elif e.is_action_pressed("move_down", true):
		cursor = posmod(cursor + 1, rows().size())
	elif e.is_action_pressed("use_tool") or (e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER)):
		act(cursor)

func _process(_d: float) -> void:
	if visible:
		canvas.size = get_viewport().get_visible_rect().size
		canvas.queue_redraw()

func _draw_all() -> void:
	var b: BusinessModel = GameState.business
	WoodUI.panel(canvas, BOX, "%s - manager's desk" % b.name_for_level(), WoodUI.Trim.GINGHAM)
	WoodUI.plank_note(canvas, BOX, "$%d" % GameState.money)
	var day: int = GameState.clock.day
	var tonight := BusinessModel.net_profit(b.level, day, false, b.menu, b.staff)
	WoodUI.text(canvas, BOX.position + Vector2(14, 36), "Tonight (dry): about $%d after $%d wages   Staff %d/%d" % [tonight, BusinessModel.wages(b.staff, b.level), b.staff.size(), b.level], 10, WoodUI.GOOD, BOX.size.x - 28)
	var hover := _row_at(canvas.get_local_mouse_position())
	var rs := rows()
	for i in rs.size():
		var r := row_rect(i)
		var kind := String(rs[i]["kind"])
		var id := String(rs[i]["id"])
		WoodUI.row(canvas, r, hover == i or cursor == i, true)
		var left := ""
		var right := ""
		match kind:
			"till":
				left = "Collect the till"
				right = "$%d" % b.till
			"staff":
				var s: Dictionary = BusinessModel.STAFF[id]
				var on := id in b.staff
				left = "%s  (+%d%% takings)" % [s["name"], roundi(float(s["bonus"]) * 100.0)]
				right = "HIRED - let go" if on else ("level %d" % int(s["level"]) if int(s["level"]) > b.level else "hire")
			"menu":
				left = "%s %s" % ["(*)" if b.menu == id else "( )", BusinessModel.MENUS[id]["name"]]
				right = String(BusinessModel.MENUS[id]["note"])
			"upgrade":
				left = "Upgrade the cafe"
				right = "maxed" if b.level >= BusinessModel.MAX_LEVEL else "$%d" % b.next_cost()
		WoodUI.text(canvas, r.position + Vector2(6, 15), left, 10, WoodUI.INK, r.size.x * 0.5)
		WoodUI.text(canvas, r.position + Vector2(0, 15), right, 9, WoodUI.PRICE if kind != "menu" else WoodUI.INK_SOFT, r.size.x - 6, HORIZONTAL_ALIGNMENT_RIGHT)
	var y := BOX.position.y + 44 + rs.size() * ROW_H + 6
	WoodUI.text(canvas, Vector2(BOX.position.x + 14, y + 6), msg if msg != "" else "Each hire costs 8%% of base takings a night. Pick the special that fits the weather.", 10, WoodUI.INK, BOX.size.x - 28)
	WoodUI.text(canvas, Vector2(BOX.position.x + 14, y + 20), KeyBinds.fill("Arrows / click choose   {use_tool} / Enter: do it   {interact} / Esc: close"), 9, WoodUI.INK_SOFT, BOX.size.x - 28)
