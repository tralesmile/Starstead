class_name StoryView
extends CanvasLayer
## Story glue: forwards game events to GameState.story, pays rewards, shows a banner when a beat lands, and the K quest
## journal (a paged wooden window; paging and layout maths are in JournalPages, the last page is CalendarPage).

signal said(msg: String)
signal closed

var canvas: Control
var banner := ""
var banner_t := 0.0
var _poll_t := 0.0
var _was_drawing := false
var top_busy: Callable   # true while the wanted badge or the race line holds the top of the screen
var page := 0

func _init() -> void:
	layer = 9
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = true

func log_open() -> bool:
	return _log

var _log := false

func toggle_log() -> void:
	_log = not _log
	if _log:
		page = JournalPages.current_page(pages())
	canvas.queue_redraw()   # without this the closed log stays painted (no redraw once idle)
	if not _log:
		closed.emit()

func event(name: String) -> void:
	_land(GameState.story.notify(name))

static func _measure(size: int) -> Callable:
	return func(t: String) -> float: return ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x

func _parsed() -> Dictionary:
	return JournalPages.parse(GameState.story.log_lines(GameState.debt_paid, GameState.stats))

func pages() -> Array:
	return JournalPages.build(_parsed()["groups"], _measure(JournalPages.FONT_SIZE))

## The quest pages and the calendar after them.
func page_count() -> int:
	return pages().size() + 1

func turn(d: int) -> void:
	page = JournalPages.turn(page, d, page_count())
	canvas.queue_redraw()

var _fee_seen := -1

func poll(planted: int) -> void:
	_land(GameState.story.poll({"day": GameState.clock.day, "money": GameState.money, "planted": planted, "debt_paid": GameState.debt_paid,
		"rep_honest": GameState.rep_honest, "rep_street": GameState.rep_street, "stats": GameState.stats}))
	var fee: int = GameState.story.late_fee()
	if _fee_seen >= 0 and fee > _fee_seen:
		banner = "Vance's clerk sends a note: the debt is late. A $%d fee is added (pay at the Town Hall ledger)." % (fee - _fee_seen)
		banner_t = 7.0
		said.emit(banner)
	_fee_seen = fee
	var note := StoryModel.reminder(GameState.clock.day, GameState.story.due_day, GameState.story.debt_left(GameState.debt_paid), int(GameState.stats.get("debt_remind", -1)))
	if note != "" and banner_t <= 0.0:
		GameState.stats["debt_remind"] = GameState.clock.day
		banner = note
		banner_t = 7.0
		said.emit(note)

func _land(steps: Array) -> void:
	for s in steps:
		var r: Dictionary = s.get("reward", {})
		var extra := ""
		if int(r.get("money", 0)) > 0:
			GameState.money += int(r["money"])
			extra = "  (+$%d)" % int(r["money"])
		banner = StoryModel.say_for(s, StoryModel.side(GameState.rep_honest, GameState.rep_street)) + extra
		banner_t = 7.0
		said.emit(banner)

func handle(e: InputEvent) -> bool:
	if e is InputEventKey and e.is_action_pressed("quests"):
		toggle_log()
		return true
	if not _log:
		return false
	var click := e as InputEventMouseButton
	if e.is_action_pressed("pause") or e.is_action_pressed("inventory") or (click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT):
		toggle_log()
		return true
	if e.is_action_pressed("move_left"):   # A or the left arrow
		turn(-1)
	elif e.is_action_pressed("move_right"):
		turn(1)
	elif click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		turn(JournalPages.arrow_at(click.position))
	return e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton

func _process(delta: float) -> void:
	if not _log:   # a story banner waits behind the open journal
		banner_t = maxf(0.0, banner_t - delta)
	canvas.size = get_viewport().get_visible_rect().size
	if banner_t > 0.0 or _log or _was_drawing:
		canvas.queue_redraw()
	_was_drawing = banner_t > 0.0 or _log

func _draw_all() -> void:
	var font := ThemeDB.fallback_font
	if banner_t > 0.0 and banner != "" and not _log:
		var a := clampf(banner_t, 0.0, 1.0)
		var lines := Dialogue.wrap(banner, BannerLayout.chars(canvas.size.x))
		var r := BannerLayout.rect(canvas.size.x, lines.size(), top_busy.is_valid() and bool(top_busy.call()))
		canvas.draw_rect(r.grow(2), Color(0.35, 0.22, 0.08, 0.95 * a))
		canvas.draw_rect(r, Color(0.12, 0.1, 0.16, 0.93 * a))
		canvas.draw_string(font, r.position + Vector2(8, 12), "STORY", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1.0, 0.8, 0.35, a))
		for i in lines.size():
			canvas.draw_string(font, r.position + Vector2(8, 24 + i * 13), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, a))
	if _log:
		_draw_journal()

func _draw_journal() -> void:
	var data := _parsed()
	var list := pages()
	var win := JournalPages.WINDOW
	var left := win.position.x + JournalPages.MARGIN
	var inner := JournalPages.foot_width()
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0.05, 0.03, 0.02, 0.45))
	WoodUI.panel(canvas, win, "Journal  -  %s" % GameState.story.current_act(), WoodUI.Trim.SAWDUST)
	WoodUI.plank_note(canvas, win, "%d/%d beats" % [GameState.story.steps_done(), GameState.story.total_steps()])
	page = clampi(page, 0, list.size())
	if page == list.size():
		CalendarPage.draw(canvas, GameState.clock.day)
	else:
		WoodUI.text(canvas, Vector2(left, win.position.y + JournalPages.HEAD_Y), JournalPages.heading(list[page]), 12, WoodUI.INK, inner)
		for r in list[page]["rows"]:
			_draw_step(r)
	var y := win.position.y + JournalPages.FOOT_Y
	canvas.draw_rect(Rect2(left, y - 11.0, inner, 1), Color(0.36, 0.21, 0.10, 0.45))
	for line in JournalPages.footer(data["debt"], ReputationModel.summary(GameState.rep_honest, GameState.rep_street), _measure(JournalPages.FOOT_SIZE)):
		WoodUI.text(canvas, Vector2(left, y), line["text"], JournalPages.FOOT_SIZE, WoodUI.PRICE if line["debt"] else WoodUI.GOOD, inner)
		y += JournalPages.FOOT_LINE_H
	_draw_arrow(JournalPages.prev_rect(), -1, page > 0)
	_draw_arrow(JournalPages.next_rect(), 1, page < list.size())
	var mid := JournalPages.prev_rect().end.x + 6.0
	var mid_w := JournalPages.next_rect().position.x - 6.0 - mid
	var base := JournalPages.prev_rect().position.y
	WoodUI.text(canvas, Vector2(mid, base + 9), "Page %d of %d" % [page + 1, list.size() + 1], 10, WoodUI.INK, mid_w, HORIZONTAL_ALIGNMENT_CENTER)
	WoodUI.text(canvas, Vector2(mid, base + 19), KeyBinds.fill("{move_left}/{move_right} or arrows turn the page.  {quests} or Esc closes."), 8, WoodUI.INK_SOFT, mid_w, HORIZONTAL_ALIGNMENT_CENTER)

func _draw_step(r: Dictionary) -> void:
	var rect: Rect2 = r["rect"]
	var state := str(r["state"])
	WoodUI.row(canvas, rect, state == ">", true)
	var box := Rect2(rect.position + Vector2(6, 5), Vector2(10, 10))
	WoodUI.icon_well(canvas, box)
	if state == "x":
		canvas.draw_polyline(PackedVector2Array([box.position + Vector2(2, 5), box.position + Vector2(4, 8), box.position + Vector2(9, 1)]), WoodUI.GOOD, 2.0)
	elif state == ">":
		canvas.draw_colored_polygon(PackedVector2Array([box.position + Vector2(3, 2), box.position + Vector2(8, 5), box.position + Vector2(3, 8)]), WoodUI.BAD)
	var col := WoodUI.GOOD if state == "x" else (WoodUI.INK if state == ">" else WoodUI.INK_SOFT)
	var lines: PackedStringArray = r["lines"]
	for i in lines.size():
		WoodUI.text(canvas, rect.position + Vector2(JournalPages.TEXT_X, 14 + i * JournalPages.LINE_H), lines[i], JournalPages.FONT_SIZE, col, JournalPages.text_width())

func _draw_arrow(r: Rect2, d: int, enabled: bool) -> void:
	var hover := enabled and r.has_point(canvas.get_local_mouse_position())
	canvas.draw_rect(r, WoodUI.WOOD_D if enabled else WoodUI.INK_SOFT)
	canvas.draw_rect(r.grow(-1), (WoodUI.GOLD.lightened(0.25) if hover else WoodUI.GOLD) if enabled else WoodUI.PAPER.darkened(0.2))
	var c := r.get_center()
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(6 * d, 0), c + Vector2(-4 * d, -6), c + Vector2(-4 * d, 6)]), WoodUI.INK if enabled else WoodUI.INK_SOFT)
