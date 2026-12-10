extends BaseTest
## The sea legends: sighted off the harbour pier, and a player on the pier can really cast to them.

const NEW := ["old_barnacle", "tidebell_ray"]

var _gens: Dictionary = {}

func _sdf(c: Vector2i) -> float:
	var ch := ChunkGrid.chunk_of_cell(c)
	if not _gens.has(ch):
		_gens[ch] = WorldGen.new(1, ch)
	var l := ChunkGrid.local_cell(c)
	return (_gens[ch] as WorldGen).sdf_at(l.x, l.y)

func _walkable_from_road_end() -> Array:
	## Every quay / pier cell a walker can get to from the end of the harbour road, going round the props.
	var blocked := {}
	for p in HarbourModel.props():
		blocked[p["cell"]] = true
	for p in HarbourProps.items():
		blocked[p["cell"]] = true
	var start := Vector2i(224, 97)
	var seen := {start: true}
	var queue: Array = [start]
	while not queue.is_empty():
		var c: Vector2i = queue.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if not seen.has(n) and not blocked.has(n) and HarbourModel.is_quay(n):
				seen[n] = true
				queue.append(n)
	return seen.keys()

func _casts_that_reach(fish: Dictionary, spot: Vector2i, hour: float) -> Array:
	## [stand cell, bobber cell] pairs using the game's own cast rule (Main._water_cell_ahead).
	var cfg: Dictionary = DataDB.load_json("fish_events")
	var out: Array = []
	for pc in _walkable_from_road_end():
		for dir in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var line: Array = []
			for k in range(1, CastMath.MAX_TILES + 1):
				line.append(_sdf(pc + dir * k) < 0.0)
			for want in range(CastMath.MIN_TILES, CastMath.MAX_TILES + 1):
				var i := CastMath.choose(line, want)
				if i >= 0 and FishEvents.hits(cfg, fish, pc + dir * (i + 1), spot, hour):
					out.append([pc, pc + dir * (i + 1)])
	return out

func test_sea_legends_can_be_cast_to_from_the_pier() -> void:
	var table: Dictionary = DataDB.load_json("fish")
	var cfg: Dictionary = DataDB.load_json("fish_events")
	var sea := 0
	for id in cfg["events"]:
		var fish: Dictionary = table[id]
		if not bool(fish.get("sea", false)):
			continue
		sea += 1
		var spot := FishEvents.spot_for(fish, [], _sdf)
		check(HarbourModel.is_sea(spot) and _sdf(spot) < -1.5, "%s circles open sea %s" % [id, spot])
		var hour := (float(fish["hours"][0]) + float(fish["hours"][1])) / 2.0
		var casts := _casts_that_reach(fish, spot, hour)
		check(not casts.is_empty(), "%s reachable from the quay" % id)
		check(casts.any(func(a): return HarbourModel.PIER.has_point(a[0]) or HarbourModel.HEAD.has_point(a[0])), "%s reachable from the pier" % id)
		if casts.is_empty():
			continue
		var bob: Vector2i = casts[0][1]
		check(HarbourModel.in_sea_area(bob), "that cast counts as sea fishing")
		var landed := Fishing.new(3)
		check(landed.cast(_sdf(bob), table, int(fish["seasons"][0]), {}, {"sea": true, "hour": hour, "event_fish": id, "event_boost": 1.0}))
		check_eq(landed.fish_id, id, "the sighted fish takes the hook")
	check_eq(sea, 3, "marlin + two more")

func test_new_legends_bite_unsighted_in_their_own_hours_only() -> void:
	## Fishing.legendary_for returns the first match, so sea legends must not share hours or one would hide another.
	var table: Dictionary = DataDB.load_json("fish")
	for id in NEW:
		var hour := float(table[id]["hours"][0]) + 0.5
		check_eq(Fishing.legendary_for(table, "deep", {"hour": hour, "caught": [], "sea": true}, 0.0), id)
		check_eq(Fishing.legendary_for(table, "deep", {"hour": hour, "caught": [], "sea": false}, 0.0) == id, false, "never in the lake")
		check(Fishing.legendary_for(table, "deep", {"hour": hour, "caught": [id], "sea": true}, 0.0) != id, "once only")
	var sea: Array = table.keys().filter(func(k): return bool(table[k].get("legendary", false)) and bool(table[k].get("sea", false)))
	for a in sea:
		for b in sea:
			if a < b:
				check(float(table[a]["hours"][1]) <= float(table[b]["hours"][0]) or float(table[b]["hours"][1]) <= float(table[a]["hours"][0]), "%s / %s hours" % [a, b])

func test_prices_sit_in_the_legend_band() -> void:
	var table: Dictionary = DataDB.load_json("fish")
	var items: Dictionary = DataDB.load_json("items")
	for id in NEW:
		check_eq(int(items[id]["price"]), int(table[id]["price"]))
		check(int(table[id]["price"]) > int(table["swordfish"]["price"]) * 3 and int(table[id]["price"]) <= int(table["river_king"]["price"]), id)
		check_eq(int(items[id]["stack"]), 1)

func test_legends_keep_their_seasons() -> void:
	var table: Dictionary = DataDB.load_json("fish")
	for id in table:
		var f: Dictionary = table[id]
		if not bool(f.get("legendary", false)):
			continue
		var seasons: Array = f["seasons"].map(func(v) -> int: return int(v))
		for season in 4:
			var hrs: Array = f.get("hours", [0, 24])
			var got := Fishing.legendary_for({id: f}, String(f["depth"]), {"rain": 1.0, "hour": float(hrs[0]), "caught": [], "sea": bool(f.get("sea", false)), "ice": bool(f.get("ice", false)), "season": season}, 0.0)
			check_eq(got == id, season in seasons, "%s in season %d" % [id, season])
