extends BaseTest
## Wild finds have a use: forage dishes on the stove and forage tastes among the neighbours.

const DISHES := ["leek_soup", "morel_omelette", "berry_fool", "shore_chowder", "mushroom_skillet", "winter_hotpot"]

func _forage() -> Array:
	return WildForage.all_items() + RegionForage.all_items()

func _season_finds(season: int) -> Array:
	var out: Array = []
	for e in WildForage.TABLE[season]:
		out.append(e[0])
	for habitat in RegionForage.TABLE:
		for e in RegionForage.TABLE[habitat][season]:
			out.append(e[0])
	return out

func test_every_ingredient_exists() -> void:
	var items: Dictionary = DataDB.load_json("items")
	var icons: Dictionary = DataDB.load_json("item_icons")
	var recipes: Dictionary = DataDB.load_json("recipes")
	for id in recipes:
		var made := String(recipes[id]["makes"])
		check(items.has(made) and icons.has(made), "%s: no item or icon" % id)
		for n in recipes[id]["needs"]:
			check(items.has(n), "%s: unknown ingredient %s" % [id, n])

func test_new_dishes_cook_from_forage() -> void:
	var items: Dictionary = DataDB.load_json("items")
	var recipes: Dictionary = DataDB.load_json("recipes")
	var finds := _forage()
	for id in DISHES:
		check(recipes.has(id), id)
		var wild := 0
		var total := 0
		var raw := 0
		for n in recipes[id]["needs"]:
			var k := int(recipes[id]["needs"][n])
			total += k
			raw += int(items[n]["price"]) * k
			if n in finds:
				wild += k
		check(wild * 3 >= total * 2, "%s is mostly forage" % id)
		var gain := float(items[id]["price"]) / float(raw)
		check(gain > 1.3 and gain < 1.6, "%s: cooking is modestly better than selling raw (%.2f)" % [id, gain])
		check(int(items[id]["energy"]) > 0, "%s feeds you" % id)
		var inv := Inventory.new()
		for n in recipes[id]["needs"]:
			inv.add(n, int(recipes[id]["needs"][n]))
		check(CookModel.cook(inv, recipes[id]), "%s cooks" % id)
		check_eq(inv.count(id), 1)

func test_every_season_has_a_dish_from_its_own_finds() -> void:
	var recipes: Dictionary = DataDB.load_json("recipes")
	var finds := _forage()
	for season in 4:
		var now := _season_finds(season)
		var ok := false
		for id in DISHES:
			var wild: Array = recipes[id]["needs"].keys().filter(func(n): return n in finds)
			if wild.all(func(n): return n in now):
				ok = true
		check(ok, "season %d has no forage dish" % season)

func test_stove_menu_fits_the_screen() -> void:
	var recipes: Dictionary = DataDB.load_json("recipes")
	var n := recipes.size()
	var screen := Rect2(0, 0, 640, 360)
	var panel := CraftGrid.list_panel(n)
	check(screen.encloses(panel.grow(6)), "panel on screen: %s" % panel)
	for i in n:
		var r := CraftGrid.list_rect(i, n)
		check(panel.encloses(r), "row %d inside the panel" % i)
		check_eq(CraftGrid.list_index_at(r.get_center(), n), i)
		for j in i:
			check(not r.intersects(CraftGrid.list_rect(j, n)), "rows %d and %d overlap" % [j, i])

func test_row_text_is_not_cut_off() -> void:
	var items: Dictionary = DataDB.load_json("items")
	var recipes: Dictionary = DataDB.load_json("recipes")
	var f := ThemeDB.fallback_font
	var n := recipes.size()
	var narrow := n > CraftGrid.LIST_MAX
	var room := CraftGrid.list_rect(0, n).size.x - 36.0
	var full := Inventory.new()
	for id in recipes:
		var label := "0. %s   (+%d energy)" % [recipes[id]["name"], int(items[recipes[id]["makes"]]["energy"])]
		var needs := CookModel.ingredient_text(full, recipes[id])
		check(f.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 9 if narrow else 10).x <= room, label)
		check(f.get_string_size(needs, HORIZONTAL_ALIGNMENT_LEFT, -1, 8 if narrow else 9).x <= room, needs)

func test_forage_tastes_exist_and_fit() -> void:
	var items: Dictionary = DataDB.load_json("items")
	var recipes: Dictionary = DataDB.load_json("recipes")
	var finds := _forage()
	var f := ThemeDB.fallback_font
	var friends := Friendship.new()
	for who in Friendship.cfg()["residents"]:
		var r: Dictionary = Friendship.cfg()["residents"][who]
		var wild := 0
		for id in r["loved"] + r["liked"]:
			check(items.has(id), "%s: unknown taste %s" % [who, id])
			if id in finds or id in DISHES:
				check(id in finds or recipes.has(id), "%s: %s cannot be cooked" % [who, id])
				wild += 1
		check(wild >= 1, "%s has no forage taste" % who)
		# the hint shares a line of the present window (GiftView: panel width - 146 at size 9)
		var hint := String(r["hint"])
		check(f.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x <= Friendship.PANEL.size.x - 146.0, "%s hint is cut off" % who)
		# the neighbours page lists every taste found out on one line
		friends.known[who] = {}
		for id in r["loved"] + r["liked"] + r["disliked"]:
			friends.known[who][id] = true
		var t := NeighbourRequests.tastes(friends, who)
		for line in NeighbourRequests.taste_lines(who, t, "\"%s\"" % hint):
			var w := f.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
			check(w <= NeighbourRequests.PANEL.size.x - 20.0, "%s taste line is %d px: %s" % [who, int(w), line])
