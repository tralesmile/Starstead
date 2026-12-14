extends BaseTest
## Wild finds come out plain, silver or gold by foraging level, and whatever takes a find takes the better ones too.
## Also the neighbour wants for the forage dishes.

const DISHES := ["leek_soup", "morel_omelette", "berry_fool", "shore_chowder", "mushroom_skillet", "winter_hotpot"]

func _finds() -> Array:
	return WildForage.all_items() + RegionForage.all_items()

func _bag() -> Inventory:
	return Inventory.new(30, {})

## [plain, silver, gold] over 2000 (day, cell) pairs at a level.
func _spread(level: int) -> Array:
	var out := [0, 0, 0]
	for day in 40:
		for x in 50:
			out[QualityMath.forage_roll(level, day, Vector2i(x, x % 7))] += 1
	return out

func test_quality_is_deterministic_and_grows_with_level() -> void:
	for day in 30:
		var c := Vector2i(day, 3)
		check_eq(QualityMath.forage_roll(4, day, c), QualityMath.forage_roll(4, day, c))
	var low := _spread(0)
	check_eq(low[2], 0, "no gold at level 0")
	check(low[1] > 100 and low[1] < 230, "about 8%% silver: %d" % low[1])
	var mid := _spread(5)
	check(mid[2] > 140 and mid[2] < 270, "about 10%% gold: %d" % mid[2])
	check(mid[1] > 370 and mid[1] < 550, "about 23%% silver: %d" % mid[1])
	check(_spread(QualityMath.BOTANIST_LEVEL - 1)[0] > 0)

func test_botanist_finds_are_never_plain() -> void:
	for level in [QualityMath.BOTANIST_LEVEL, 10]:
		var s := _spread(level)
		check_eq(s[0], 0, "level %d" % level)
		check(s[1] > s[2] and s[2] > 0)

func test_every_find_has_both_variants() -> void:
	var items: Dictionary = DataDB.load_json("items")
	var icons: Dictionary = DataDB.load_json("item_icons")
	for id in _finds():
		var s: String = id + "_silver"
		var g: String = id + "_gold"
		check(items.has(s) and items.has(g), id)
		check_eq(items[s]["rarity"], "silver")
		check_eq(items[g]["rarity"], "gold")
		check(int(items[s]["price"]) > int(items[id]["price"]) and int(items[g]["price"]) > int(items[s]["price"]), "%s prices" % id)
		check(String(items[g]["name"]).begins_with("Gold "), g)
		check_eq(int(icons[s]), int(icons[id]))
		check_eq(int(icons[g]), int(icons[id]))

func test_cooking_and_gifts_take_variants() -> void:
	var recipes: Dictionary = DataDB.load_json("recipes")
	for dish in DISHES:
		var inv := _bag()
		for n in recipes[dish]["needs"]:
			inv.add(n + ("_gold" if n in _finds() else ""), int(recipes[dish]["needs"][n]))
		check(CookModel.cook(inv, recipes[dish]), dish)
		check_eq(inv.count(dish), 1)
	for who in Friendship.cfg()["residents"]:
		var r: Dictionary = Friendship.cfg()["residents"][who]
		for kind in ["loved", "liked"]:
			for id in r[kind]:
				if id in _finds():
					check_eq(Friendship.reaction(who, id + "_silver"), kind)
					check_eq(Friendship.reaction(who, id + "_gold"), kind)

func test_keen_eye_and_journal_with_a_variant() -> void:
	var f := ForageState.new()
	for id in ForageJournal.catalogue().keys().slice(0, 10):
		f.discover(id)
	var bag := _bag()
	ForageRewards.claim(f, bag)
	var day := 0
	while not ForageRewards.double_find(day, Vector2i(9, 9), ForageRewards.keen_chance(f.claimed)):
		day += 1
	bag.add("cockle_gold", 1)
	f.found.erase("cockle")
	check_eq(ForageRewards.pickup(f, bag, "cockle_gold", day, Vector2i(9, 9))["n"], 2)
	check_eq(bag.count("cockle_gold"), 2, "the second one is as good as the first")
	check(f.found.has("cockle") and not f.found.has("cockle_gold"), "the journal records the kind")

func test_moon_rocket_takes_fine_sea_glass() -> void:
	var s := ShipModel.new({"parts": [{"items": {"sea_glass": 3}, "money": 0, "nights": 1}]})
	var bag := _bag()
	bag.add("sea_glass_silver", 1)
	bag.add("sea_glass_gold", 3)
	check_eq(s.deliver(bag), 3)
	check(s.stocked())
	check_eq(bag.count("sea_glass_gold"), 1)

func test_dish_and_forage_wants_are_only_asked_when_they_can_be_had() -> void:
	var recipes: Dictionary = DataDB.load_json("recipes")
	var asked := {}
	for who in NeighbourRequests.cfg()["residents"]:
		for w in NeighbourRequests.cfg()["residents"][who]:
			var id := String(w["item"])
			if not (id in DISHES or id in _finds()):
				continue
			asked[id] = true
			var needs: Array = recipes[id]["needs"].keys() if id in DISHES else [id]
			if id != "shell":   # shells wash up all year (Gull Isle too)
				check(w.has("seasons"), "%s: no seasons" % id)
			for season in w.get("seasons", []):
				for n in needs:
					if n in _finds():
						check(_grows(n, int(season)), "%s asked in season %d without %s" % [id, season, n])
			if "egg" in needs:
				check("chicken" in w.get("needs", []), "%s needs hens" % id)
			var font := ThemeDB.fallback_font
			var line := "\"%s\"  Pays $%d, friendship +%d, %d days" % [w["ask"], NeighbourRequests.reward_cash(id, int(w["n"])), 60, 5]
			check(font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x <= 408.0, line)
			var head := "Help wanted: %s needs %d x %s" % [who, int(w["n"]), NeighbourRequests.name_of(id)]
			check(font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x <= 408.0, head)
	for dish in DISHES:
		check(asked.has(dish), "%s is never asked for" % dish)
	check(asked.has("wild_berry") and asked.has("porcini"))

func _grows(id: String, season: int) -> bool:
	var cat: Dictionary = ForageJournal.catalogue()
	return cat[id]["seasons"].has(season)
