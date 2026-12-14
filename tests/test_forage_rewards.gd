extends BaseTest
## Field notes (ForageRewards): milestone payouts, saving them, the keen-eye double find, and the page layout.

func _bag() -> Inventory:
	var limits := {}
	var items := ForageRewards.items()
	for id in items:
		limits[id] = int(items[id]["stack"])
	return Inventory.new(30, limits)

func _state(n: int) -> ForageState:
	var f := ForageState.new()
	for id in ForageJournal.catalogue().keys().slice(0, n):
		f.discover(id)
	return f

func test_table_is_in_order_and_uses_real_items() -> void:
	var last := 0
	var keen := false
	var ids := {}
	for row in ForageRewards.table():
		check(not ids.has(row["id"]), "duplicate id")
		ids[row["id"]] = true
		check(ForageRewards.need(row) > last, "rising order")
		last = ForageRewards.need(row)
		for id in row.get("items", {}):
			check(ForageRewards.items().has(id), "unknown item " + id)
		keen = keen or float(row.get("keen", 0.0)) > 0.0
	check_eq(last, ForageRewards.total_kinds(), "ends at every kind")
	check(keen, "a keen eye milestone")

func test_each_milestone_pays_once() -> void:
	var bag := _bag()
	var f := _state(4)
	check_eq(ForageRewards.claim(f, bag)["message"], "")
	f = _state(5)
	var r := ForageRewards.claim(f, bag)
	check_eq(r["money"], 100)
	check_eq(bag.count("radish_seed"), 10)
	check(String(r["message"]).contains("5 kinds"), "says what was reached")
	var again := ForageRewards.claim(f, bag)
	check_eq(again["money"], 0)
	check_eq(again["message"], "")
	check_eq(bag.count("radish_seed"), 10)

func test_old_save_pays_all_reached_on_next_pickup() -> void:
	var f := ForageState.new()
	f.from_dict({"found": ForageJournal.catalogue().keys()})
	check_eq(f.claimed.size(), 0)
	var bag := _bag()
	var r := ForageRewards.pickup(f, bag, "morel", 3, Vector2i(4, 4))
	check_eq(f.claimed.size(), ForageRewards.table().size())
	check_eq(r["money"], 1850)
	check_eq(bag.count("sprinkler"), 3)
	check_eq(String(r["message"]).split("\n").size(), ForageRewards.table().size())
	check_eq(r["n"], 1, "keen eye starts with the find after it is earned")
	for line in String(r["message"]).split("\n"):
		check(line.length() <= 92, "toast line too long: " + line)

func test_full_bag_keeps_the_reward_waiting() -> void:
	var bag := Inventory.new(1, {})
	bag.add("stone", 1)
	var f := _state(5)
	check_eq(ForageRewards.claim(f, bag)["money"], 0)
	check_eq(f.claimed.size(), 0)
	check(String(ForageRewards.progress(f)["text"]).begins_with("Reward ready"))
	bag.remove("stone", 1)
	check_eq(ForageRewards.claim(f, bag)["money"], 100)

func test_claimed_is_saved() -> void:
	var f := _state(10)
	ForageRewards.claim(f, _bag())
	var g := ForageState.new()
	g.from_dict(JSON.parse_string(JSON.stringify(f.to_dict())))
	check_eq(g.claimed.keys(), f.claimed.keys())
	check_eq(ForageRewards.claim(g, _bag())["message"], "")

func test_keen_eye_is_deterministic_and_near_its_chance() -> void:
	var hits := 0
	for day in 40:
		for x in 50:
			var c := Vector2i(x, x % 7)
			var a := ForageRewards.double_find(day, c, 0.15)
			check_eq(a, ForageRewards.double_find(day, c, 0.15))
			check(not ForageRewards.double_find(day, c, 0.0), "no eye, no double")
			check(not a or ForageRewards.double_find(day, c, 0.3), "a better eye keeps the old doubles")
			hits += 1 if a else 0
	check(hits > 220 and hits < 380, "about 15%% of 2000, got %d" % hits)

func test_pickup_adds_the_second_one() -> void:
	var f := _state(10)
	var bag := _bag()
	ForageRewards.claim(f, bag)
	check_eq(ForageRewards.keen_chance(f.claimed), 0.15)
	var day := 0
	while not ForageRewards.double_find(day, Vector2i(9, 9), 0.15):
		day += 1
	bag.add("morel", 1)   # the view adds the first one
	check_eq(ForageRewards.pickup(f, bag, "morel", day, Vector2i(9, 9))["n"], 2)
	check_eq(bag.count("morel"), 2)

func test_progress_points_at_the_next_milestone() -> void:
	var f := _state(13)
	ForageRewards.claim(f, _bag())
	var p := ForageRewards.progress(f)
	check(String(p["text"]).begins_with("13/16  Next: $250, Strawberry Seeds x10"), p["text"])
	check(String(p["text"]).contains("Keen eye 15%"))
	check(absf(float(p["fill"]) - 13.0 / 16.0) < 0.001)

func test_page_layout_fits_the_screen() -> void:
	var screen := Rect2(0, 0, 640, 360)
	var n := ForageJournal.catalogue().size()
	var strip := ForageJournal.notes_rect()
	check(screen.encloses(FishJournal.PANEL.grow(6)))
	check(FishJournal.PANEL.encloses(strip) and strip.encloses(ForageJournal.notes_bar_rect()) and strip.encloses(ForageJournal.notes_text_rect()))
	check(strip.end.y <= FishJournal.PANEL.end.y - 18.0, "clear of the footer hint")
	for i in n:
		var cell := ForageJournal.cell_rect(i, n)
		check(cell.end.y <= strip.position.y, "row %d under the strip" % i)
		check(cell.size.y >= 25.0, "two text lines fit")

func test_every_progress_line_fits_its_box() -> void:
	var width := ForageJournal.notes_text_rect().size.x
	var f := _state(ForageRewards.total_kinds())
	var seen: Array = []
	for row in ForageRewards.table():   # the "ready" line, the longest form, and the counting line
		seen.append(ForageRewards.progress(f)["text"])
		var g := ForageState.new()
		g.claimed = f.claimed.duplicate()
		seen.append(ForageRewards.progress(g)["text"])
		f.claimed[row["id"]] = true
	seen.append(ForageRewards.progress(f)["text"])
	for t in seen:
		var w := ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, ForageJournal.NOTES_FONT).x
		check(w <= width, "%d px: %s" % [w, t])
