class_name JournalPages
extends RefCounted
## Pure paging and layout for the K quest journal (StoryView draws it; the fish log is JournalView).
## One page per quest group, split when its steps do not fit. `measure` is a Callable(String) -> pixel width.

const SCREEN := Vector2(640, 360)
const WINDOW := Rect2(100, 24, 440, 312)
const FONT_SIZE := 11
const FOOT_SIZE := 9
const LINE_H := 13.0
const ROW_PAD := 7.0          # a step's row is its lines plus this
const ROW_GAP := 3.0
const MARGIN := 12.0
const TEXT_X := 22.0          # step text starts right of the tick box
const HEAD_Y := 40.0          # quest heading baseline, from the window top
const LIST_Y := 49.0
const LIST_H := 188.0
const FOOT_Y := 249.0         # first footer baseline (debt, then reputation)
const FOOT_LINE_H := 11.0
const FOOT_LINES := 4
const ARROW := Vector2(30, 20)

static func text_width() -> float:
	return WINDOW.size.x - MARGIN * 2.0 - TEXT_X - 6.0

static func foot_width() -> float:
	return WINDOW.size.x - MARGIN * 2.0

static func wrap_px(text: String, width: float, measure: Callable) -> PackedStringArray:
	## Greedy word wrap by pixel width; a word wider than the whole line is cut.
	var out := PackedStringArray()
	var cur := ""
	for word in text.strip_edges().split(" "):   # empty words keep runs of spaces
		var joined: String = word if cur == "" else cur + " " + word
		if float(measure.call(joined)) <= width:
			cur = joined
			continue
		if cur != "":
			out.append(cur.strip_edges())
		cur = word
		while cur.length() > 1 and float(measure.call(cur)) > width:
			var n := cur.length() - 1
			while n > 1 and float(measure.call(cur.left(n))) > width:
				n -= 1
			out.append(cur.left(n))
			cur = cur.substr(n)
	if cur != "":
		out.append(cur.strip_edges())
	return out

static func parse(rows: PackedStringArray) -> Dictionary:
	## StoryModel.log_lines -> {groups: [{title, steps: [{state: "x"|">"|" ", text}]}], debt}. The last row is the debt.
	var groups := []
	for i in rows.size() - 1:
		var t := rows[i]
		if not t.begins_with("  "):
			groups.append({"title": t, "steps": []})
		elif not groups.is_empty():
			(groups[-1]["steps"] as Array).append({"state": t.substr(3, 1), "text": t.substr(6)})
	return {"groups": groups, "debt": "" if rows.is_empty() else rows[-1]}

static func row_height(line_count: int) -> float:
	return line_count * LINE_H + ROW_PAD

static func max_row_lines() -> int:
	return int((LIST_H - ROW_PAD) / LINE_H)

static func build(groups: Array, measure: Callable) -> Array:
	## -> pages [{title, part, parts, rows: [{state, lines, rect}]}]; rects are in screen pixels.
	var pages := []
	for g in groups:
		var own := [[]]
		var y := 0.0
		for s in g["steps"]:
			var lines := wrap_px(str(s["text"]), text_width(), measure)
			var from := 0
			while from < lines.size() or from == 0:   # a step taller than a page is carried over
				var piece: PackedStringArray = lines.slice(from, from + max_row_lines())
				var h := row_height(piece.size())
				if y + h > LIST_H and not (own[-1] as Array).is_empty():
					own.append([])
					y = 0.0
				var rect := Rect2(WINDOW.position + Vector2(MARGIN, LIST_Y + y), Vector2(WINDOW.size.x - MARGIN * 2.0, h))
				(own[-1] as Array).append({"state": s["state"], "lines": piece, "rect": rect})
				y += h + ROW_GAP
				from += max_row_lines()
		for i in own.size():
			pages.append({"title": g["title"], "part": i + 1, "parts": own.size(), "rows": own[i]})
	return pages

static func current_page(pages: Array) -> int:
	## The page holding the [>] step; with nothing left to do, the last page.
	for i in pages.size():
		for r in pages[i]["rows"]:
			if r["state"] == ">":
				return i
	return maxi(0, pages.size() - 1)

static func heading(page: Dictionary) -> String:
	return str(page["title"]) if int(page["parts"]) <= 1 else "%s (%d/%d)" % [page["title"], page["part"], page["parts"]]

static func turn(page: int, d: int, count: int) -> int:
	return clampi(page + d, 0, maxi(0, count - 1))

static func prev_rect() -> Rect2:
	return Rect2(Vector2(WINDOW.position.x + MARGIN, WINDOW.end.y - ARROW.y - 4.0), ARROW)

static func next_rect() -> Rect2:
	return Rect2(Vector2(WINDOW.end.x - MARGIN - ARROW.x, WINDOW.end.y - ARROW.y - 4.0), ARROW)

static func arrow_at(p: Vector2) -> int:
	## -1 = the back arrow, 1 = the forward arrow, 0 = neither.
	if prev_rect().has_point(p):
		return -1
	return 1 if next_rect().has_point(p) else 0

static func footer(debt: String, reputation: String, measure: Callable) -> Array:
	## [{text, debt}] wrapped footer lines; `measure` here measures at FOOT_SIZE.
	var out := []
	for pair in [[debt, true], [reputation, false]]:
		for line in wrap_px(str(pair[0]), foot_width(), measure):
			out.append({"text": line, "debt": pair[1]})
	return out.slice(0, FOOT_LINES)
