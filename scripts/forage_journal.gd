class_name ForageJournal
extends RefCounted
## Pure rows and layout for the journal's forage page (JournalView): every wild find, its season, where it grows.

const PLACES := ["Meadow", "Forest", "Lake shore", "Sea shore", "Gull Isle"]
const ISLE_ITEMS := ["shell", "kelp", "sea_glass", "pearl"]   # IsleModel.item_for: all year
const COLS := 3
const COL_W := 196.0
const ROW_H := 29.0
const NOTES_H := 18.0        # the Field notes progress strip between the finds and the footer
const BAR_W := 74.0
const NOTES_FONT := 9

static func _add(out: Dictionary, id: String, place: int, season: int) -> void:
	var e: Dictionary = out.get(id, {"places": {}, "seasons": {}})
	e["places"][place] = true
	e["seasons"][season] = true
	out[id] = e

static func catalogue() -> Dictionary:
	## item -> {places, seasons}, read from the spawn tables so the page cannot drift from the game.
	var out := {}
	for s in WildForage.TABLE:
		for e in WildForage.TABLE[s]:
			_add(out, e[0], 0, s)
	for hi in RegionForage.HABITATS.size():
		var tab: Dictionary = RegionForage.TABLE[RegionForage.HABITATS[hi]]
		for s in tab:
			for e in tab[s]:
				_add(out, e[0], 1 + hi, s)
	for id in ISLE_ITEMS:
		for s in 4:
			_add(out, id, 4, s)
	return out

static func rows(items: Dictionary, found: Dictionary) -> Array:
	## [{id, name ("???" until found), found, seasons, where}], by first place then season.
	var cat := catalogue()
	var out: Array = []
	for id in cat:
		var places: Array = cat[id]["places"].keys()
		places.sort()
		var seasons: Array = cat[id]["seasons"].keys()
		seasons.sort()
		var names: Array = []
		for p in places.slice(0, 2):
			names.append(PLACES[p])
		var got := found.has(id)
		out.append({"id": id, "name": String(items[id]["name"]) if got else "???", "found": got,
			"seasons": FishJournal.season_text(seasons), "where": ", ".join(names),
			"order": int(places[0]) * 100 + int(seasons[0]) * 10})
	out.sort_custom(func(a, b): return a["order"] < b["order"] if a["order"] != b["order"] else String(a["id"]) < String(b["id"]))
	return out

static func tab_rect(i: int) -> Rect2:
	## The Fish / Forage tabs on the journal's title plank.
	return Rect2(Vector2(FishJournal.PANEL.end.x - 134.0 + i * 66.0, FishJournal.PANEL.position.y + 2.0), Vector2(62, 16))

static func cell_rect(i: int, n: int) -> Rect2:
	var per := (n + COLS - 1) / COLS
	var h := minf(ROW_H, floorf((FishJournal.PANEL.size.y - 52.0 - NOTES_H) / float(per)))
	return Rect2(FishJournal.PANEL.position + Vector2(8 + (i / per) * COL_W, 30 + (i % per) * h), Vector2(COL_W - 4.0, h - 2.0))

static func notes_rect() -> Rect2:
	return Rect2(FishJournal.PANEL.position + Vector2(8, FishJournal.PANEL.size.y - 24.0 - NOTES_H), Vector2(FishJournal.PANEL.size.x - 16.0, NOTES_H))

static func notes_bar_rect() -> Rect2:
	var r := notes_rect()
	return Rect2(r.position + Vector2(6, 6), Vector2(BAR_W, 6))

static func notes_text_rect() -> Rect2:
	var r := notes_rect()
	var x := notes_bar_rect().end.x + 8.0
	return Rect2(x, r.position.y, r.end.x - x - 4.0, r.size.y)
