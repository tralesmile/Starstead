extends BaseTest
## The K quest journal's paging and layout (JournalPages), measured with a fixed-width fake font.

func _px(t: String) -> float:
	return t.length() * 6.0

func _story() -> StoryModel:
	return StoryModel.new(JSON.parse_string(FileAccess.get_file_as_string("res://data/story.json")))

func _pages(m: StoryModel, paid: int = 0) -> Array:
	return JournalPages.build(JournalPages.parse(m.log_lines(paid))["groups"], _px)

func _group(n: int, text: String = "Do a thing") -> Array:
	var steps := []
	for i in n:
		steps.append({"state": " ", "text": text})
	return [{"title": "Long", "steps": steps}]

func test_parse_splits_titles_steps_and_debt() -> void:
	var d := JournalPages.parse(PackedStringArray(["Letter", "  [x] One", "  [>] Two (1/2)", "Visit", "  [ ] Three", "Vance debt: cleared"]))
	check_eq(d["groups"].size(), 2)
	check_eq(d["groups"][0]["steps"][1], {"state": ">", "text": "Two (1/2)"})
	check_eq(d["groups"][1]["title"], "Visit")
	check_eq(d["debt"], "Vance debt: cleared")

func test_wrap_keeps_lines_inside_the_width() -> void:
	var lines := JournalPages.wrap_px("alpha beta gamma delta " + "x".repeat(70), 90.0, _px)
	for l in lines:
		check(_px(l) <= 90.0, "too wide: " + l)
	check_eq("".join(lines).replace(" ", ""), "alphabetagammadelta" + "x".repeat(70), "nothing lost")
	check_eq(JournalPages.wrap_px("", 90.0, _px).size(), 0)

func test_one_page_per_quest() -> void:
	var m := _story()
	var pages := _pages(m)
	check_eq(pages.size(), m.quests.size())
	for i in pages.size():
		check_eq(JournalPages.heading(pages[i]), str(m.quests[i]["title"]))

func test_long_group_splits_and_keeps_every_step() -> void:
	var pages := JournalPages.build(_group(30), _px)
	check(pages.size() > 1, "split")
	var n := 0
	for p in pages:
		n += p["rows"].size()
	check_eq(n, 30)
	check_eq(JournalPages.heading(pages[0]), "Long (1/%d)" % pages.size())

func test_a_step_taller_than_a_page_is_carried_over() -> void:
	var text := "word ".repeat(1500).strip_edges()
	var pages := JournalPages.build(_group(1, text), _px)
	var got := 0
	for p in pages:
		for r in p["rows"]:
			got += r["lines"].size()
	check(pages.size() > 1, "carried over")
	check_eq(got, JournalPages.wrap_px(text, JournalPages.text_width(), _px).size())

func test_everything_stays_in_the_window_and_on_screen() -> void:
	var screen := Rect2(Vector2.ZERO, JournalPages.SCREEN)
	var win := JournalPages.WINDOW
	check(screen.encloses(win.grow(6)), "frame on screen")
	var list := Rect2(win.position + Vector2(0, JournalPages.LIST_Y), Vector2(win.size.x, JournalPages.LIST_H))
	for pages in [_pages(_story()), JournalPages.build(_group(30, "a long step ".repeat(12)), _px)]:
		for p in pages:
			var bottom := list.position.y
			for r in p["rows"]:
				check(list.encloses(r["rect"]), "row outside the list: %s" % r["rect"])
				check(r["rect"].position.y >= bottom, "rows overlap")
				bottom = r["rect"].end.y
				for l in r["lines"]:
					check(_px(l) <= JournalPages.text_width(), "line too wide")
	check(JournalPages.FOOT_Y + (JournalPages.FOOT_LINES - 1) * JournalPages.FOOT_LINE_H + 3 <= JournalPages.prev_rect().position.y - win.position.y, "footer clear of the arrows")
	check(win.encloses(JournalPages.prev_rect()) and win.encloses(JournalPages.next_rect()), "arrows inside")

func test_opens_on_the_current_step() -> void:
	var m := _story()
	check_eq(JournalPages.current_page(_pages(m)), 0)
	for q in 2:
		for s in m.quests[q]["steps"]:
			m.done[str(s["id"])] = true
	check_eq(JournalPages.current_page(_pages(m)), 2)
	for q in m.quests:
		for s in q["steps"]:
			m.done[str(s["id"])] = true
	check_eq(JournalPages.current_page(_pages(m)), m.quests.size() - 1, "finished: last page")
	check_eq(JournalPages.current_page([]), 0)

func test_current_step_on_a_split_page() -> void:
	var g := _group(30)
	g[0]["steps"][29]["state"] = ">"
	var pages := JournalPages.build(g, _px)
	check_eq(JournalPages.current_page(pages), pages.size() - 1)

func test_turning_stops_at_the_ends() -> void:
	check_eq(JournalPages.turn(0, -1, 6), 0)
	check_eq(JournalPages.turn(0, 1, 6), 1)
	check_eq(JournalPages.turn(5, 1, 6), 5)
	check_eq(JournalPages.turn(0, 1, 0), 0)

func test_arrow_clicks() -> void:
	check_eq(JournalPages.arrow_at(JournalPages.prev_rect().get_center()), -1)
	check_eq(JournalPages.arrow_at(JournalPages.next_rect().get_center()), 1)
	check_eq(JournalPages.arrow_at(JournalPages.WINDOW.get_center()), 0)

func test_footer_wraps_the_longest_debt_and_reputation() -> void:
	var rep := ReputationModel.summary(100, 100)
	var debt := "Vance debt: $2000 of $2500 paid, due day 28  (late fees $500)"
	var foot := JournalPages.footer(debt, rep, _px)
	check(foot.size() <= JournalPages.FOOT_LINES)
	var all := ""
	for l in foot:
		check(_px(l["text"]) <= JournalPages.foot_width(), "footer line too wide")
		all += l["text"]
	check_eq(all.replace(" ", ""), (debt + rep).replace(" ", ""), "nothing cut")
