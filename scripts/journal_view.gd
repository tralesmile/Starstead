class_name JournalView
extends CanvasLayer
## J opens the journal: the fish page (every species with icon, silhouette until caught, count, best size and where to
## find it) and the forage page (every wild find, ForageJournal). Tab, left/right or a click on the tabs switches.

var page := 0   # 0 fish, 1 forage
var items: Dictionary = DataDB.load_json("items")
var canvas: Control
var table: Dictionary = DataDB.load_json("fish")
var icons: Dictionary = DataDB.load_json("item_icons")
var tex: Texture2D = load("res://assets/sprites/items.png")
signal closed

func _init() -> void:
	layer = 9
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

func toggle() -> void:
	visible = not visible
	if not visible:
		closed.emit()

func handle(e: InputEvent) -> bool:
	if e is InputEventKey and e.is_action_pressed("journal"):
		toggle()
		return true
	if visible and e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_TAB or e.is_action_pressed("move_left") or e.is_action_pressed("move_right")):
		page = 1 - page
		return true
	if visible and e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var p: Vector2 = canvas.make_canvas_position_local(e.position)
		for i in 2:
			if ForageJournal.tab_rect(i).has_point(p):
				page = i
		return true
	if visible and (e.is_action_pressed("pause") or e.is_action_pressed("inventory")):
		toggle()
		return true
	return visible and (e is InputEventKey or e is InputEventMouseButton)

func _process(_d: float) -> void:
	if visible:
		canvas.size = get_viewport().get_visible_rect().size
		canvas.queue_redraw()

func _draw_tabs() -> void:
	for i in 2:
		var r := ForageJournal.tab_rect(i)
		canvas.draw_rect(r, WoodUI.PAPER if i == page else WoodUI.WOOD)
		canvas.draw_rect(r, WoodUI.OUTLINE, false, 1.0)
		WoodUI.text(canvas, r.position + Vector2(0, 12), ["Fish", "Forage"][i], 10, WoodUI.INK if i == page else WoodUI.CREAM, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_footer() -> void:
	var panel := FishJournal.PANEL
	var hint := KeyBinds.fill("Left/right or click a tab: %s page     {journal} or Esc to close" % ["forage", "fish"][page])
	WoodUI.text(canvas, Vector2(panel.position.x, panel.end.y - 8), hint, 9, WoodUI.INK_SOFT, panel.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_forage() -> void:
	var rows := ForageJournal.rows(items, GameState.forage.found)
	var got := rows.filter(func(r): return r["found"]).size()
	WoodUI.panel(canvas, FishJournal.PANEL, "Forage journal   %d/%d found" % [got, rows.size()])
	for i in rows.size():
		var r: Dictionary = rows[i]
		var cell := ForageJournal.cell_rect(i, rows.size())
		WoodUI.row(canvas, cell, false, r["found"])
		var ir := Rect2(cell.position + Vector2(6, floorf((cell.size.y - 16.0) * 0.5)), Vector2(16, 16))
		WoodUI.icon_well(canvas, ir.grow(3))
		canvas.draw_texture_rect_region(tex, ir, Rect2(int(icons.get(r["id"], 0)) * 16, 0, 16, 16), Color.WHITE if r["found"] else Color(0.0, 0.0, 0.0, 0.7))
		WoodUI.text(canvas, cell.position + Vector2(29, 12), String(r["name"]), 10, WoodUI.INK if r["found"] else WoodUI.INK_SOFT, cell.size.x - 32.0)
		WoodUI.text(canvas, cell.position + Vector2(29, 23), "%s - %s" % [r["where"], r["seasons"]], 8, WoodUI.INK_SOFT, cell.size.x - 32.0)
	_draw_field_notes()

func _draw_field_notes() -> void:
	var p := ForageRewards.progress(GameState.forage)
	WoodUI.row(canvas, ForageJournal.notes_rect(), false, true)
	var bar := ForageJournal.notes_bar_rect()
	canvas.draw_rect(bar, WoodUI.SLOT_BG)
	canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(p["fill"]), bar.size.y)), WoodUI.GOOD)
	canvas.draw_rect(bar, WoodUI.OUTLINE, false, 1.0)
	var t := ForageJournal.notes_text_rect()
	WoodUI.text(canvas, t.position + Vector2(0, 12), String(p["text"]), ForageJournal.NOTES_FONT, WoodUI.INK, t.size.x)

func _draw_all() -> void:
	if page == 1:
		_draw_forage()
	else:
		_draw_fish()
	_draw_tabs()
	_draw_footer()

func _draw_fish() -> void:
	var rows := FishJournal.rows(table, GameState.journal.entries)
	var panel := FishJournal.PANEL
	WoodUI.panel(canvas, panel, "Fish journal   %d/%d species" % [GameState.journal.species_caught(), table.size()])
	for i in rows.size():
		var r: Dictionary = rows[i]
		var cell := FishJournal.cell_rect(i, rows.size())
		var legend := bool(table[r["id"]].get("legendary", false))
		WoodUI.row(canvas, cell, false, r["caught"])
		if legend:
			canvas.draw_rect(Rect2(cell.position, Vector2(3, cell.size.y)), Color(0.93, 0.68, 0.12))
		var ir := Rect2(cell.position + Vector2(7, 6), Vector2(16, 16))
		WoodUI.icon_well(canvas, ir.grow(3))
		var col := Color.WHITE if r["caught"] else Color(0.0, 0.0, 0.0, 0.7)
		canvas.draw_texture_rect_region(tex, ir, Rect2(int(icons.get(r["id"], 0)) * 16, 0, 16, 16), col)
		var place := "%s %s, %s" % [String(r["depth"]).capitalize(), "sea" if bool(table[r["id"]].get("sea", false)) else "lake", r["seasons"]]
		WoodUI.text(canvas, cell.position + Vector2(32, 13), String(r["name"]), 10, WoodUI.INK if r["caught"] else WoodUI.INK_SOFT)
		WoodUI.text(canvas, cell.position + Vector2(32, 25), ("Legendary - " + place) if legend else place, 8, WoodUI.INK_SOFT)
		if r["caught"]:
			WoodUI.text(canvas, cell.position + Vector2(180, 19), "x%d  best %d cm" % [r["count"], r["best"]], 10, WoodUI.GOOD, 104, HORIZONTAL_ALIGNMENT_RIGHT)
		else:
			WoodUI.text(canvas, cell.position + Vector2(180, 19), "not yet", 9, WoodUI.INK_SOFT, 104, HORIZONTAL_ALIGNMENT_RIGHT)
