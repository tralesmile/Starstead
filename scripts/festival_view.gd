class_name FestivalView
extends CanvasLayer
## The festival's show window (pick an entry, then the standings and a rosette) and its wiring: prompts at the
## table and the stall, the morning notice and the plaza decorations (FestivalGround).

signal said(msg: String)
signal closed
signal sound(name: String, gain: float, pitch: float)

const PANEL := Rect2(170, 62, 300, 236)
const ROWS := 6
const REACH := 40.0

var ground := FestivalGround.new()
var canvas: Control
var entries: Array[String] = []
var selected := 0
var result: Dictionary = {}
var items: Dictionary = DataDB.load_json("items")
var icons: Dictionary = DataDB.load_json("item_icons")
var tex: Texture2D = load("res://assets/sprites/items.png")
var art: Texture2D = load(FestivalGround.SHEET)

func _init() -> void:
	layer = 9
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

func attach(parent: Node, world: Node2D, player: Node2D, wind: Callable) -> void:
	ground.world = world
	ground.player = player
	ground.wind_cb = wind
	ground.sound.connect(func(n: String, g: float, p: float): sound.emit(n, g, p))
	ground.fireworks_started.connect(func(): said.emit("Fireworks over the plaza!"))
	world.add_child(ground)
	parent.add_child(self)

## The window processes even while hidden: the plaza lives on.
func _process(delta: float) -> void:
	ground.sync(GameState.clock.day)
	ground.tick(delta, GameState.clock.minutes)
	if visible:
		canvas.size = get_viewport().get_visible_rect().size
		canvas.queue_redraw()

## "table", "stall" or "".
func spot(pos: Vector2) -> String:
	if FestivalModel.on(GameState.clock.day).is_empty():
		return ""
	if pos.distance_to(FestivalGround.TABLE + Vector2(0, 12)) < REACH:
		return "table"
	return "stall" if pos.distance_to(FestivalGround.STALL + Vector2(0, 12)) < REACH else ""

func prompt(pos: Vector2) -> String:
	var at := spot(pos)
	if at == "":
		return ""
	var f := FestivalModel.on(GameState.clock.day)
	if not FestivalModel.open_at(GameState.clock.minutes):
		return "The %s is open 10:00 to 22:00" % f["name"]
	if at == "stall":
		return "" if GameState.festival.treat_day == GameState.clock.day else "{interact}: Buy %s ($%d)" % [f["treat"], f["treat_price"]]
	return "Your entry is in. See you next season" if GameState.festival.entered == GameState.clock.day else "{interact}: Enter the %s show" % f["name"]

## E in the plaza. True when the press was used.
func interact(pos: Vector2) -> bool:
	var at := spot(pos)
	if at == "" or not FestivalModel.open_at(GameState.clock.minutes):
		return false
	if at == "stall":
		_treat()
		return true
	if GameState.festival.entered == GameState.clock.day:
		return false
	return open()

func _treat() -> void:
	var f := FestivalModel.on(GameState.clock.day)
	var r := GameState.festival.treat(GameState.clock.day, GameState.clock.minutes, GameState.money)
	if r["ok"]:
		GameState.money -= int(r["price"])
		GameState.energy.value = minf(Energy.MAX, GameState.energy.value + float(r["energy"]))
		sound.emit("coin", 0.6, 1.2)
		said.emit("%s from the stall: +%d energy" % [String(f["treat"]).capitalize(), r["energy"]])
	else:
		said.emit("You have had your %s today" % f["treat"] if r["why"] == "had" else "Not enough money")

func open() -> bool:
	var f := FestivalModel.on(GameState.clock.day)
	entries = FestivalModel.entries(GameState.bag, String(f["category"]))
	if entries.is_empty():
		said.emit("Nothing to show: the %s wants %s" % [f["name"], f["show"]])
		return true
	selected = 0
	result = {}
	visible = true
	return true

func close() -> void:
	visible = false
	closed.emit()

func enter_selected() -> void:
	if selected < 0 or selected >= entries.size():
		return
	var r := GameState.festival.enter(GameState.clock.day, GameState.clock.minutes, GameState.bag, entries[selected])
	if not r["ok"]:
		close()
		return
	result = r
	result["id"] = entries[selected]
	GameState.money += int(r["money"])
	for who in Friendship.cfg()["residents"]:
		GameState.friendship.add(who, int(r["friendship"]))
	if int(r["place"]) == 1:
		GameState.bump("festival_wins")
	if GameState.festival.shelf_due(int(r["place"])):
		GameState.decor.give("trophy_shelf")
		result["shelf"] = true
	sound.emit("coin" if int(r["place"]) < 4 else "drop", 0.8, 1.0)

func name_of(id: String) -> String:
	var base := QualityMath.base_id(id)
	var n := String(items.get(base, {}).get("name", base.capitalize()))
	return ("Gold " if id.ends_with("_gold") else ("Silver " if id.ends_with("_silver") else "")) + n

static func row_rect(i: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(14, 44 + i * 26), Vector2(PANEL.size.x - 28, 24))

func _top() -> int:
	return clampi(selected - ROWS + 1, 0, maxi(0, entries.size() - ROWS))

func handle(e: InputEvent) -> bool:
	if not visible:
		return false
	var confirm: bool = e.is_action_pressed("interact") or (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ENTER)
	if e.is_action_pressed("pause") or e.is_action_pressed("inventory") or (confirm and not result.is_empty()):
		close()
	elif result.is_empty():
		if e.is_action_pressed("move_up"):
			selected = posmod(selected - 1, entries.size())
		elif e.is_action_pressed("move_down"):
			selected = posmod(selected + 1, entries.size())
		elif confirm:
			enter_selected()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var p := canvas.get_local_mouse_position()
			for i in mini(ROWS, entries.size() - _top()):
				if row_rect(i).has_point(p):
					if selected == _top() + i:
						enter_selected()
					else:
						selected = _top() + i
	canvas.queue_redraw()
	return true

func _icon(id: String, at: Vector2) -> void:
	var key := id if icons.has(id) else QualityMath.base_id(id)
	if icons.has(key):
		canvas.draw_texture_rect_region(tex, Rect2(at, Vector2(16, 16)), Rect2(int(icons[key]) * 16, 0, 16, 16))

func _draw_all() -> void:
	if not visible:
		return
	var f := FestivalModel.on(GameState.clock.day)
	if f.is_empty():
		return
	WoodUI.panel(canvas, PANEL, "%s show" % f["name"], WoodUI.Trim.SAWDUST)
	var x := PANEL.position.x
	var y := PANEL.position.y
	if result.is_empty():
		WoodUI.text(canvas, Vector2(x, y + 36), "Show %s. You take it home again." % f["show"], 10, WoodUI.INK_SOFT, PANEL.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		for i in mini(ROWS, entries.size() - _top()):
			var id := entries[_top() + i]
			var r := row_rect(i)
			WoodUI.row(canvas, r, _top() + i == selected, true)
			_icon(id, r.position + Vector2(6, 4))
			WoodUI.text(canvas, r.position + Vector2(28, 16), name_of(id), 12, WoodUI.INK, 180)
			WoodUI.text(canvas, r.position + Vector2(0, 16), "%d pts" % FestivalModel.score(id), 11, WoodUI.INK_SOFT, r.size.x - 8, HORIZONTAL_ALIGNMENT_RIGHT)
		WoodUI.text(canvas, Vector2(x, y + PANEL.size.y - 14), KeyBinds.fill("{interact}: enter it   Esc: not yet"), 10, WoodUI.INK_SOFT, PANEL.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	var place := int(result["place"])
	if place == 1:
		canvas.draw_texture_rect_region(art, Rect2(Vector2(x + PANEL.size.x * 0.5 - 64, y - 42), FRAME_SIZE * 2.0), Rect2(7 * 64, 0, 64, 96))
	WoodUI.text(canvas, Vector2(x, y + 104), ["First prize!", "Second place", "Third place", "No ribbon this time"][place - 1], 14, WoodUI.INK, PANEL.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var rows: Array = result["rows"]
	for i in rows.size():
		var r := Rect2(x + 30, y + 114 + i * 22, PANEL.size.x - 60, 20)
		WoodUI.row(canvas, r, bool(rows[i]["you"]), true)
		var who: String = "You: " + name_of(result["id"]) if rows[i]["you"] else String(rows[i]["name"])
		WoodUI.text(canvas, r.position + Vector2(8, 14), "%d.  %s" % [i + 1, who], 11, WoodUI.INK, r.size.x - 50)
		WoodUI.text(canvas, r.position + Vector2(0, 14), "%d" % rows[i]["score"], 11, WoodUI.INK_SOFT, r.size.x - 8, HORIZONTAL_ALIGNMENT_RIGHT)
	if result.get("shelf", false):
		WoodUI.text(canvas, Vector2(x, y + PANEL.size.y - 32), "A trophy shelf for the farmhouse is yours.", 10, WoodUI.PRICE, PANEL.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var prize := "$%d, " % result["money"] if int(result["money"]) > 0 else ""
	WoodUI.text(canvas, Vector2(x, y + PANEL.size.y - 18), "%severy neighbour likes you more (+%d)" % [prize, result["friendship"]], 10, WoodUI.INK_SOFT, PANEL.size.x, HORIZONTAL_ALIGNMENT_CENTER)

const FRAME_SIZE := Vector2(64, 96)
