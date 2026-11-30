class_name NeighboursPage
extends CanvasLayer
## The Neighbours window: today's "help wanted" request (accept it here), the ones you hold, and all residents with
## hearts, today's hello, presents left this week and tastes found. Rules and layout are in NeighbourRequests.
## Walk keys or the mouse pick a line, Use / Enter / a click accepts; the Friends key, Esc or a click outside closes.

signal message(text: String)
signal closed
signal opened

var canvas: Control
var cursor := 1   # 0 = today's offer, 1..8 = a resident
var note := ""
var items: Dictionary = DataDB.load_json("items")
var icons: Dictionary = DataDB.load_json("item_icons")
var tex: Texture2D = load("res://assets/sprites/items.png")
var _day := 0

func _init() -> void:
	layer = 9
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

func _process(_delta: float) -> void:
	if visible and _day != GameState.clock.day:
		_refresh()

func _refresh() -> void:
	_day = GameState.clock.day
	GameState.requests.expire(_day)
	canvas.queue_redraw()

func open() -> void:
	note = ""
	visible = true
	_refresh()
	cursor = 0 if GameState.requests.accept_refusal(_day, _have()) == "" else 1
	opened.emit()

func close() -> void:
	if visible:
		visible = false
		closed.emit()

## Main's one hook: true when the event belongs to this window. `can_open` says whether the Friends key may open it now.
func route(e: InputEvent, can_open: Callable) -> bool:
	if visible:
		handle(e)
		return true
	if e.is_action_pressed("neighbours") and bool(can_open.call()):
		open()
		return true
	return false

func accept() -> void:
	var r := GameState.requests.accept(GameState.clock.day, _have())
	note = String(r["line"])
	if r["ok"]:
		message.emit(note)
	canvas.queue_redraw()

func handle(e: InputEvent) -> void:
	if e is InputEventMouseMotion:
		var h := NeighbourRequests.entry_at(e.position)
		if h >= 0:
			cursor = h
	elif e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_RIGHT:
			close()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			var i := NeighbourRequests.entry_at(e.position)
			if i >= 0:
				cursor = i
				if i == 0:
					accept()
			elif not NeighbourRequests.PANEL.grow(6).has_point(e.position):
				close()
	elif e.is_action_pressed("pause") or e.is_action_pressed("neighbours") or e.is_action_pressed("inventory"):
		close()
	elif e.is_action_pressed("move_up", true):
		cursor = posmod(cursor - 1, NeighbourRequests.RESIDENTS + 1)
	elif e.is_action_pressed("move_down", true):
		cursor = posmod(cursor + 1, NeighbourRequests.RESIDENTS + 1)
	elif e.is_action_pressed("interact") or (e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER, KEY_KP_ENTER]):
		if cursor == 0:
			accept()
	canvas.queue_redraw()

func _icon(id: String, at: Vector2, size: float) -> void:
	canvas.draw_texture_rect_region(tex, Rect2(at, Vector2(size, size)), Rect2(int(icons.get(id, 0)) * 16, 0, 16, 16))

func _draw_requests(day: int) -> void:
	var q := GameState.requests
	var o := q.open_offer(day, _have())
	var r := NeighbourRequests.offer_rect()
	var why := q.accept_refusal(day)
	WoodUI.row(canvas, r, cursor == 0, why == "")
	if o.is_empty():
		WoodUI.text(canvas, r.position + Vector2(8, 20), "Today's request is taken. A new one is posted tomorrow.", 10, WoodUI.INK_SOFT)
	else:
		WoodUI.icon_well(canvas, Rect2(r.position + Vector2(5, 5), Vector2(21, 21)))
		_icon(String(o["item"]), r.position + Vector2(7.5, 7.5), 16)
		WoodUI.text(canvas, r.position + Vector2(32, 13), "Help wanted: %s needs %d x %s" % [o["who"], o["n"], NeighbourRequests.name_of(o["item"])], 11, WoodUI.INK, 408)
		WoodUI.text(canvas, r.position + Vector2(32, 26), "\"%s\"  Pays $%d, friendship +%d, %d days" % [o["ask"], o["cash"], o["points"], int(NeighbourRequests.cfg()["days"])], 9, WoodUI.INK_SOFT, 408)
		var b := Rect2(r.end.x - 90, r.position.y + 6, 82, 19)
		canvas.draw_rect(b, WoodUI.WOOD_D if why == "" else WoodUI.INK_SOFT)
		canvas.draw_rect(b.grow(-1), WoodUI.GOLD if why == "" else WoodUI.PAPER.darkened(0.2))
		WoodUI.text(canvas, b.position + Vector2(0, 14), "Accept" if why == "" else "Hands full", 10, WoodUI.INK, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	for i in NeighbourRequests.MAX_SHOWN:
		var a := NeighbourRequests.accepted_rect(i)
		if i >= q.accepted.size():
			WoodUI.text(canvas, a.position + Vector2(8, 11), "(free job slot)", 9, WoodUI.INK_SOFT)
			continue
		var j: Dictionary = q.accepted[i]
		var have := mini(NeighbourRequests.held(GameState.bag, j["item"]), int(j["n"]))
		var full := have >= int(j["n"])
		var left := NeighbourRequests.days_left(j, day)
		canvas.draw_rect(a, WoodUI.PAPER.darkened(0.08))
		_icon(String(j["item"]), a.position + Vector2(6, 0.5), 14)
		WoodUI.text(canvas, a.position + Vector2(26, 11), "%s: %s %d/%d%s" % [j["who"], NeighbourRequests.name_of(j["item"]), have, j["n"], "  - go and see them!" if full else ""], 10, WoodUI.GOOD if full else WoodUI.INK, 330)
		WoodUI.text(canvas, a.position + Vector2(356, 11), "last day!" if left <= 1 else "%d days left" % left, 9, WoodUI.BAD if left <= 1 else WoodUI.INK_SOFT, 100)
		WoodUI.text(canvas, a.position + Vector2(456, 11), "$%d  +%d" % [j["cash"], j["points"]], 10, WoodUI.PRICE, a.size.x - 462, HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_all() -> void:
	var f := GameState.friendship
	var day: int = GameState.clock.day
	var panel := NeighbourRequests.PANEL
	WoodUI.panel(canvas, panel, "Neighbours", WoodUI.Trim.GINGHAM)
	WoodUI.plank_note(canvas, panel, "%s or Esc to close" % KeyBinds.label("neighbours"))
	_draw_requests(day)
	var head := NeighbourRequests.resident_rect(0).position.y - 4.0
	for col in [[8, "Resident"], [128, "Hearts"], [262, "Hello today"], [346, "Presents left"], [446, "Tastes found"]]:
		WoodUI.text(canvas, Vector2(NeighbourRequests.resident_rect(0).position.x + col[0], head), col[1], 9, WoodUI.INK_SOFT)
	var who_list: Array = Friendship.cfg()["residents"].keys()
	var per := float(Friendship.cfg()["per_heart"])
	for i in mini(who_list.size(), NeighbourRequests.RESIDENTS):
		var who := String(who_list[i])
		var r := NeighbourRequests.resident_rect(i)
		WoodUI.row(canvas, r, cursor == i + 1, true)
		var y := r.position.y + 13.0
		WoodUI.text(canvas, Vector2(r.position.x + 8, y), who, 10, WoodUI.INK, 116)
		for h in int(Friendship.cfg()["max_hearts"]):
			GiftView.heart(canvas, Vector2(r.position.x + 128 + h * 15, r.position.y + 5), clampf(f.points_of(who) / per - h, 0.0, 1.0))
		var met := f.greeted_today(who, day)
		WoodUI.text(canvas, Vector2(r.position.x + 262, y), "yes" if met else "not yet", 10, WoodUI.GOOD if met else WoodUI.INK_SOFT)
		var left := NeighbourRequests.gifts_left(f, who, day)
		var given_today := int((f.gifts.get(who, {}) as Dictionary).get("day", -1)) == day
		WoodUI.text(canvas, Vector2(r.position.x + 346, y), "%d this week%s" % [left, " *" if given_today and left > 0 else ""], 10, WoodUI.INK if left > 0 else WoodUI.INK_SOFT)
		var t := NeighbourRequests.tastes(f, who)
		WoodUI.text(canvas, Vector2(r.position.x + 446, y), "%d of %d" % [t["found"], t["total"]], 10)
	var foot := NeighbourRequests.resident_rect(NeighbourRequests.RESIDENTS - 1).end.y
	var lines: Array[String] = []
	if cursor >= 1:
		var who := String(who_list[cursor - 1])
		var t := NeighbourRequests.tastes(f, who)
		var parts: Array[String] = []
		for pair in [["loved", "Loves"], ["liked", "Likes"], ["disliked", "Dislikes"]]:
			if not (t[pair[0]] as Array).is_empty():
				parts.append("%s: %s" % [pair[1], ", ".join(t[pair[0]])])
		lines.append(("%s.  %s" % [who, "  ".join(parts)]) if not parts.is_empty() else "%s: give presents to find out what they like." % who)
		lines.append(("\"%s\"" % f.hint(who)) if f.hint(who) != "" else "At one heart they let slip what they love.   * = had a present today")
	else:
		lines.append("Click Accept or press %s to take the job." % KeyBinds.label("interact"))
		lines.append("Bring the goods and press %s on them. A job that runs out costs nothing." % KeyBinds.label("interact"))
	if note != "" and cursor == 0:
		lines[0] = note
	for k in lines.size():
		WoodUI.text(canvas, Vector2(panel.position.x + 10, foot + 11 + k * 11), lines[k], 9, WoodUI.INK, panel.size.x - 20)

func _have() -> Array:
	return NeighbourRequests.progress(GameState.animals, int(GameState.stats.get("cave_visits", 0)) > 0 or int(GameState.skill_xp.get("mining", 0)) > 0)
