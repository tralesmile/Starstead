extends BaseTest
## Wild finds in forests and on shores (RegionForage), and the journal's forage page (ForageJournal, ForageState).

func _gen(ch: Vector2i, stream: ChunkStream) -> WorldGen:
	return stream.gen_for(ch)

func _cells() -> Dictionary:
	var out := {"forest": [], "lake": [], "sea": []}
	for y in 40:
		for x in 40:
			out["forest"].append(Vector2i(x, y))
			out["lake"].append(Vector2i(x, y + 100))
			out["sea"].append(Vector2i(x, y + 200))
	return out

func test_every_find_is_a_modest_item_with_an_icon() -> void:
	var items = DataDB.load_json("items")
	var icons = DataDB.load_json("item_icons")
	for id in RegionForage.all_items():
		check(items.has(id), "%s in items.json" % id)
		check(icons.has(id), "%s has an icon" % id)
		check(int(items[id]["price"]) > 0 and int(items[id]["price"]) <= 30, "%s is a modest find" % id)

func test_seasonal_tables() -> void:
	check_eq(RegionForage.item_for("forest", 0, 0.1), "morel")
	check_eq(RegionForage.item_for("forest", 2, 0.1), "porcini")
	check_eq(RegionForage.item_for("lake", 1, 0.0), "water_mint")
	check_eq(RegionForage.item_for("sea", 6, 0.99), "shell", "wraps to autumn")

func test_spots_daily_deterministic_per_chunk_and_spread() -> void:
	var ch := Vector2i(1, 3)
	var a := RegionForage.spots(3, 0, ch, _cells())
	check_eq(JSON.stringify(a), JSON.stringify(RegionForage.spots(3, 0, ch, _cells())), "same day and chunk, same finds")
	check(JSON.stringify(a) != JSON.stringify(RegionForage.spots(4, 0, ch, _cells())), "a new day moves them")
	check(JSON.stringify(a) != JSON.stringify(RegionForage.spots(3, 0, Vector2i(1, 4), _cells())), "chunks differ")
	check_eq(a.size(), 4 + 3 + 4, "a few per habitat")
	check_eq(RegionForage.spots(3, 0, ch, _cells(), {}, true).size(), a.size() + 1, "one more in the forest after rain")
	for i in a.size():
		for j in range(i + 1, a.size()):
			var d: Vector2i = (a[i]["cell"] as Vector2i) - (a[j]["cell"] as Vector2i)
			check(maxi(absi(d.x), absi(d.y)) >= RegionForage.SPACING, "spread out")

func test_blocked_cells_drop_without_moving_others() -> void:
	var a := RegionForage.spots(5, 1, Vector2i(1, 3), _cells())
	var b := RegionForage.spots(5, 1, Vector2i(1, 3), _cells(), {a[0]["cell"]: true})
	check_eq(JSON.stringify(b), JSON.stringify(a.slice(1)), "tilled or built over: only that one goes")

func test_habitats_stay_on_open_dry_ground() -> void:
	var stream := ChunkStream.new(1)
	check(RegionForage.is_forest(stream.region_at(Vector2i(1, 3))["biome"]), "pine forest is forest")
	check(not RegionForage.is_forest(stream.region_at(ChunkGrid.HOME)["biome"]), "the homestead is not")
	var seen := {"forest": 0, "lake": 0, "sea": 0}
	for ch in [Vector2i(1, 3), Vector2i(1, 2), Vector2i(6, 5)]:
		var g := _gen(ch, stream)
		var cells := RegionForage.habitat_cells(g, RegionForage.is_forest(stream.region_at(ch)["biome"]))
		for h in cells:
			seen[h] += cells[h].size()
			for c in cells[h]:
				var l := ChunkGrid.local_cell(c)
				var t := g.tile_at(l.x, l.y)
				if WorldGen.is_water(t) or WorldGen.is_road(t) or l in g.trees or l in g.rocks or l in g.bushes or RegionForage.built_over(c) or g.sdf_at(l.x, l.y) < RegionForage.SHORE_MIN:
					check(false, "%s find cell %s is not open ground" % [h, c])
					return
				if h == "forest" and (l + Vector2i(0, 1)) in g.trees:
					check(false, "forest find hidden behind a crown at %s" % c)
					return
	for h in seen:
		check(seen[h] > 20, "%s has room (%d)" % [h, seen[h]])

func test_sea_coast_and_towns() -> void:
	check(RegionForage.is_sea_coast(Vector2i(230, HarbourModel.shore_y(230) - 1)))
	check(not RegionForage.is_sea_coast(Vector2i(20, 20)))
	check(RegionForage.is_sea_coast(ChunkGrid.origin_cell(Vector2i.ZERO) + Vector2i(2, 100)), "the world's rim")
	check(RegionForage.built_over(HarbourModel.BOARD), "not on the quay")

func test_found_and_taken_are_saved() -> void:
	var st := ForageState.new()
	st.pick(2, Vector2i(-90, -5))
	st.discover("morel")
	var st2 := ForageState.new()
	st2.from_dict(JSON.parse_string(JSON.stringify(st.to_dict())))
	check(st2.found.has("morel"), "found is saved")
	check_eq(st2.remaining(2, [{"cell": Vector2i(-90, -5)}]).size(), 0, "taken today is saved")
	st2.pick(3, Vector2i.ZERO)
	check(st2.found.has("morel"), "a new day keeps what was found")
	st2.from_dict({})
	check(st2.found.is_empty(), "old saves load")

func test_journal_rows() -> void:
	var items = DataDB.load_json("items")
	var rows := ForageJournal.rows(items, {"morel": true})
	var ids := {}
	for r in rows:
		ids[r["id"]] = r
	for id in WildForage.all_items() + RegionForage.all_items() + ForageJournal.ISLE_ITEMS:
		check(ids.has(id), "%s on the page" % id)
	check_eq(ids.size(), rows.size(), "each once")
	check_eq(ids["morel"]["name"], "Morel")
	check_eq(ids["morel"]["where"], "Forest")
	check_eq(ids["morel"]["seasons"], "Spr")
	check_eq(ids["porcini"]["name"], "???", "hidden until found")
	check(not ids["porcini"]["found"])
	check_eq(ids["shell"]["seasons"], "all year")
	check_eq(ids["shell"]["where"], "Sea shore, Gull Isle")
	check_eq(rows[0]["where"], "Meadow")

func test_journal_layout_fits_the_screen() -> void:
	var items = DataDB.load_json("items")
	var rows := ForageJournal.rows(items, {})
	var font := ThemeDB.fallback_font
	for i in rows.size():
		var r := ForageJournal.cell_rect(i, rows.size())
		check(FishJournal.PANEL.encloses(r), "cell %d %s" % [i, r])
		check(r.end.y < FishJournal.PANEL.end.y - 18.0, "cell %d clear of the footer" % i)
		check(r.size.y >= 24.0, "two text lines fit")
		for j in i:
			check(not r.intersects(ForageJournal.cell_rect(j, rows.size())), "cells %d %d overlap" % [i, j])
		var sub := "%s - %s" % [rows[i]["where"], rows[i]["seasons"]]
		check(font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x <= r.size.x - 32.0, "too long: " + sub)
		check(font.get_string_size(String(items[rows[i]["id"]]["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x <= r.size.x - 32.0, "name too long")
	for i in 2:
		check(FishJournal.PANEL.encloses(ForageJournal.tab_rect(i)))
