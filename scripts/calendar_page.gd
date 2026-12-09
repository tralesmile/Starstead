class_name CalendarPage
extends RefCounted
## The journal's last page: this season's four weeks with today, weekends and the festival marked.
## Pure layout (cells, marks, the line under the grid) plus the drawing StoryView calls.

const SEASONS := ["Spring", "Summer", "Autumn", "Winter"]
const DAY_NAMES := ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
const CELL := Vector2(56, 32)
const GRID_Y := 62.0   # from the window top

static func cell_rect(i: int) -> Rect2:
	var x := JournalPages.WINDOW.position.x + (JournalPages.WINDOW.size.x - CELL.x * 7.0) * 0.5
	return Rect2(Vector2(x + (i % 7) * CELL.x, JournalPages.WINDOW.position.y + GRID_Y + (i / 7) * CELL.y), CELL - Vector2(2, 2))

## 28 cells of the season holding `day`: {day (absolute), number, today, past, weekend, festival}.
static func cells(day: int) -> Array:
	var per := GameClock.DAYS_PER_SEASON
	var first := (maxi(1, day) - 1) / per * per + 1
	var out: Array = []
	for i in per:
		var d := first + i
		out.append({"day": d, "number": i + 1, "today": d == day, "past": d < day,
			"weekend": i % 7 >= 5, "festival": String(FestivalModel.on(d).get("name", ""))})
	return out

static func heading(day: int) -> String:
	var per := GameClock.DAYS_PER_SEASON
	var season := (maxi(1, day) - 1) / per
	return "Calendar  -  %s, year %d" % [SEASONS[season % 4], season / 4 + 1]

static func note(day: int) -> String:
	var n := FestivalModel.next_from(day)
	if n.is_empty():
		return ""
	var f: Dictionary = n["festival"]
	var when: String = "Today" if n["in_days"] == 0 else ("Tomorrow" if n["in_days"] == 1 else "In %d days" % n["in_days"])
	return "%s: the %s. Show %s; play the %s." % [when, f["name"], f["show"], f["game"]["name"]]

static func draw(c: CanvasItem, day: int) -> void:
	var win := JournalPages.WINDOW
	var left := win.position.x + JournalPages.MARGIN
	var inner := JournalPages.foot_width()
	WoodUI.text(c, Vector2(left, win.position.y + 38), heading(day), 12, WoodUI.INK, inner)
	for i in 7:
		var r := cell_rect(i)
		WoodUI.text(c, Vector2(r.position.x, win.position.y + GRID_Y - 5), DAY_NAMES[i], 9, WoodUI.INK_SOFT, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var list := cells(day)
	for i in list.size():
		var it: Dictionary = list[i]
		var r := cell_rect(i)
		c.draw_rect(r, WoodUI.WOOD_D)
		c.draw_rect(r.grow(-1), Color(0.90, 0.80, 0.58) if it["weekend"] else Color(0.97, 0.92, 0.76))
		WoodUI.text(c, r.position + Vector2(4, 11), str(it["number"]), 9, WoodUI.INK_SOFT if it["past"] else WoodUI.INK, 20)
		if it["past"]:
			c.draw_line(r.position + Vector2(6, r.size.y - 6), r.end - Vector2(6, 16), Color(0.45, 0.3, 0.18, 0.45), 1.0)
		if it["festival"] != "":
			var at := r.position + Vector2(r.size.x - 12, 5)
			c.draw_line(at, at + Vector2(0, 11), WoodUI.OUTLINE, 1.0)
			c.draw_colored_polygon(PackedVector2Array([at, at + Vector2(9, 3), at + Vector2(0, 7)]), Color(0.84, 0.24, 0.2))
			WoodUI.text(c, r.position + Vector2(0, 26), it["festival"], 8, WoodUI.BAD, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		if it["today"]:
			c.draw_rect(r.grow(1), Color(0.95, 0.68, 0.12), false, 2.0)
	var y := cell_rect(27).end.y + 20.0
	var lines := JournalPages.wrap_px(note(day), inner, func(t: String) -> float: return ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x)
	for line in lines:
		WoodUI.text(c, Vector2(left, y), line, 11, WoodUI.INK, inner, HORIZONTAL_ALIGNMENT_CENTER)
		y += 13.0
