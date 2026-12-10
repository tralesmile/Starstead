extends BaseTest
## Run 112: energy-free wild finds on the home meadow (WildForage).

func _meadow() -> Array:
	var out: Array = []
	for y in range(4, 61):
		for x in range(4, 61):
			out.append(Vector2i(x, y))
	return out

func test_every_find_is_a_real_item_with_an_icon() -> void:
	var items = DataDB.load_json("items")
	var icons = DataDB.load_json("item_icons")
	for id in WildForage.all_items():
		check(items.has(id), "%s in items.json" % id)
		check(icons.has(id), "%s has an icon" % id)
		check(int(items[id]["price"]) > 0 and int(items[id]["price"]) <= 30, "%s is a modest find" % id)

func test_seasonal_items() -> void:
	check_eq(WildForage.item_for(0, 0.1), "wild_leek")
	check_eq(WildForage.item_for(1, 0.9), "elderflower")
	check_eq(WildForage.item_for(2, 0.1), "chanterelle")
	check_eq(WildForage.item_for(3, 0.99), "holly")
	check_eq(WildForage.item_for(4, 0.1), "wild_leek", "wraps to spring")

func test_spots_are_daily_deterministic_spread_and_near_home() -> void:
	var a := WildForage.spots(3, 0, _meadow())
	var b := WildForage.spots(3, 0, _meadow())
	check_eq(JSON.stringify(a), JSON.stringify(b), "same day, same finds")
	check_eq(a.size(), WildForage.SPOTS)
	check(JSON.stringify(a) != JSON.stringify(WildForage.spots(4, 0, _meadow())), "a new day moves them")
	for i in a.size():
		check(WildForage.near_home(a[i]["cell"]), "on the home meadow")
		for j in range(i + 1, a.size()):
			var d: Vector2i = (a[i]["cell"] as Vector2i) - (a[j]["cell"] as Vector2i)
			check(maxi(absi(d.x), absi(d.y)) >= WildForage.SPACING, "spread out")

func test_blocked_cells_and_rain() -> void:
	var blocked := {}
	for c in _meadow():
		if c.x < 40:
			blocked[c] = true
	for f in WildForage.spots(5, 1, _meadow(), blocked):
		check((f["cell"] as Vector2i).x >= 40, "never on tilled soil or under a building")
	check_eq(WildForage.spots(5, 1, _meadow(), {}, true).size(), WildForage.SPOTS + WildForage.RAIN_EXTRA, "one more after rain")
	check_eq(WildForage.spots(5, 1, []).size(), 0, "no meadow, no finds")

func test_picked_finds_stay_gone_today_only() -> void:
	var st := IsleState.new()
	var spots := WildForage.spots(2, 0, _meadow())
	st.pick(2, spots[0]["cell"])
	check_eq(st.remaining(2, spots).size(), spots.size() - 1)
	check_eq(st.remaining(3, WildForage.spots(3, 0, _meadow())).size(), WildForage.SPOTS, "tomorrow is fresh")
	var st2 := IsleState.new()
	st2.from_dict(st.to_dict())
	check_eq(st2.remaining(2, spots).size(), spots.size() - 1, "saved")

func test_sway_is_small() -> void:
	for i in 50:
		check(absf(WildForage.sway(float(i) * 0.3, Vector2i(i, 2 * i), 1.0)) <= 0.12)

func test_lean_away_from_walker() -> void:
	check(WildForage.lean_from(Vector2(100, 0), Vector2(80, 0)) > 0.0, "walker on the left: leans right")
	check(WildForage.lean_from(Vector2(100, 0), Vector2(120, 0)) < 0.0, "walker on the right: leans left")
	check_eq(WildForage.lean_from(Vector2(100, 0), Vector2(300, 0)), 0.0, "far away: upright")
	check(WildForage.lean_from(Vector2(100, 0), Vector2(90, 0)) > WildForage.lean_from(Vector2(100, 0), Vector2(60, 0)), "closer leans more")

func _settle(fps: float, secs: float) -> Array:
	var st := [0.0, 0.0]
	var peak := 0.0
	var n := int(secs * fps)
	for i in n:
		var target := 0.2 if i < int(0.5 * fps) else 0.0
		st = WildForage.lean_step(st[0], st[1], target, 1.0 / fps)
		peak = maxf(peak, st[0])
	return [st[0], st[1], peak]

func test_lean_spring_is_frame_rate_independent_and_settles() -> void:
	var a := _settle(30.0, 2.0)
	var b := _settle(120.0, 2.0)
	check(absf(float(a[0]) - float(b[0])) < 0.002, "same pose at 30 and 120 fps")
	check(absf(float(a[2]) - float(b[2])) < 0.004, "same peak at 30 and 120 fps")
	check(float(a[2]) > 0.2 and float(a[2]) < 0.3, "springy: overshoots the lean a little (%.3f)" % float(a[2]))
	check(absf(float(a[0])) < 0.01 and absf(float(a[1])) < 0.05, "upright again after you pass")

func test_both_finds_of_a_season_turn_up() -> void:
	var leeks := 0
	var total := 0
	for day in range(1, 29):
		for f in WildForage.spots(day, 0, _meadow()):
			total += 1
			if f["item"] == "wild_leek":
				leeks += 1
	var share := float(leeks) / float(total)
	check(share > 0.35 and share < 0.75, "leeks %.2f of spring finds" % share)
	var first := {}
	for f in WildForage.spots(1, 0, _meadow()):
		first[f["item"]] = true
	check(first.size() == 2, "day 1 already shows both spring finds")
