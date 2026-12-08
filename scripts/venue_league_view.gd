class_name VenueLeagueView
extends CanvasLayer
## The wooden results card after a match day on your own venue (VenueLeague): today's two scores, the table and,
## after the last round, the champion. E or Esc closes it.

signal closed

const PANEL := Rect2(140, 62, 360, 232)
const ROW_H := 18.0
const COLS := [200.0, 232.0, 260.0, 288.0, 320.0]   # P W D L Pts, from the card's left edge

var card: Dictionary = {}
var canvas: Control

func _init() -> void:
	layer = 10
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

func open(result: Dictionary) -> void:
	card = result
	visible = true
	canvas.queue_redraw()

func close() -> void:
	visible = false
	closed.emit()

## Takes every key and click while it is up.
func handle(e: InputEvent) -> void:
	if e.is_action_pressed("interact") or e.is_action_pressed("pause"):
		close()

func _process(_d: float) -> void:
	if visible:
		canvas.size = get_viewport().get_visible_rect().size
		canvas.queue_redraw()

static func headline(c: Dictionary) -> String:
	match String(c["result"]):
		"win":
			return "You beat %s!" % c["rival"]
		"draw":
			return "A draw with %s" % c["rival"]
	return "%s beat you" % c["rival"]

static func other_line(c: Dictionary) -> String:
	var o: Array = c["other"]
	if o[2] == "draw":
		return "%s and %s drew" % [o[0], o[1]]
	return "%s beat %s" % ([o[0], o[1]] if o[2] == "win" else [o[1], o[0]])

static func footer(c: Dictionary) -> String:
	if c["champion"] == "":
		return "Next match day: %s" % c["next"]
	if int(c["prize"]) > 0:
		return "CHAMPION! The trophy is yours: +$%d" % c["prize"]
	return "%s takes the title this season" % c["champion"]

func _draw_all() -> void:
	if card.is_empty():
		return
	var title := String(VenueModel.data()["types"][card["type"]]["name"]) + " League"
	WoodUI.panel(canvas, PANEL, title, WoodUI.Trim.NIGHT)
	var p := PANEL.position
	var w := PANEL.size.x
	var c := HORIZONTAL_ALIGNMENT_CENTER
	WoodUI.text(canvas, p + Vector2(0, 40), "Season %d  -  round %d of %d" % [card["season"], card["round"], int(VenueLeague.data()["rounds"])], 9, WoodUI.INK_SOFT, w, c)
	WoodUI.text(canvas, p + Vector2(0, 60), headline(card), 14, WoodUI.GOOD if card["result"] == "win" else WoodUI.INK, w, c)
	WoodUI.text(canvas, p + Vector2(0, 76), other_line(card), 9, WoodUI.INK_SOFT, w, c)
	var heads := ["P", "W", "D", "L", "Pts"]
	for i in heads.size():
		WoodUI.text(canvas, p + Vector2(COLS[i], 94), heads[i], 9, WoodUI.INK_SOFT, 26, c)
	var rows: Array = card["table"]
	for i in rows.size():
		var row: Dictionary = rows[i]
		var r := Rect2(p + Vector2(10, 100 + i * ROW_H), Vector2(w - 20, ROW_H - 2))
		WoodUI.row(canvas, r, row["you"], true)
		WoodUI.text(canvas, r.position + Vector2(8, 12), "%d  %s" % [i + 1, row["name"]], 10, WoodUI.INK, 180)
		var vals := [row["p"], row["w"], row["d"], row["l"], row["pts"]]
		for k in vals.size():
			WoodUI.text(canvas, Vector2(p.x + COLS[k], r.position.y + 12), str(vals[k]), 10, WoodUI.INK, 26, c)
	WoodUI.text(canvas, p + Vector2(0, 192), footer(card), 11, WoodUI.PRICE if card["champion"] != "" else WoodUI.INK, w, c)
	WoodUI.text(canvas, p + Vector2(0, PANEL.size.y - 12), KeyBinds.fill("{interact} / Esc: close"), 9, WoodUI.INK_SOFT, w, c)
