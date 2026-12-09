extends BaseTest

func _room() -> Dictionary:
	return InteriorModel.layout("farmhouse")

func _bag(wood: int) -> Inventory:
	var b := Inventory.new()
	b.add("wood", wood)
	return b

func test_catalogue_pieces_all_have_art() -> void:
	for d in HomeDecor.catalog():
		check(ResourceLoader.exists("res://assets/sprites/%s.png" % d["sprite"]), "art for %s" % d["id"])
		check(String(d["kind"]) in ["solid", "rug", "wall"], "kind of %s" % d["id"])
		check(int(d["comfort"]) > 0 and (int(d["price"]) > 0 or bool(d.get("gift", false))), "numbers of %s" % d["id"])

func test_place_buys_then_pick_up_keeps_and_replaces_free() -> void:
	var h := HomeDecor.new()
	var bag := _bag(20)
	var r := h.place(_room(), "armchair", Vector2i(1, 3), bag, 500)
	check(r["ok"] and r["money"] == 180, "bought")
	check(bag.count("wood") == 10, "wood taken")
	check(h.pick_up(Vector2i(1, 3)) == "armchair", "picked up")
	check(h.owned.get("armchair", 0) == 1 and h.placed.is_empty(), "in stock")
	r = h.place(_room(), "armchair", Vector2i(7, 3), bag, 0)
	check(r["ok"] and r["money"] == 0 and bag.count("wood") == 10 and h.owned.is_empty(), "free from stock")

func test_cannot_afford() -> void:
	var h := HomeDecor.new()
	check(h.place(_room(), "piano", Vector2i(6, 3), _bag(99), 100)["why"] == "money", "money")
	check(h.place(_room(), "piano", Vector2i(6, 3), _bag(2), 5000)["why"] == "wood", "wood")
	check(h.placed.is_empty(), "nothing placed")

func test_floor_rules() -> void:
	var h := HomeDecor.new()
	var room := _room()
	check(h.why_not(room, "plant", Vector2i(0, 1)) == "taken", "on the bed")
	check(h.why_not(room, "sofa", Vector2i(8, 3)) == "room", "sticks out")
	check(h.why_not(room, "plant", Vector2i(4, 5)) == "door", "door cell")
	check(h.why_not(room, "plant", Vector2i(4, 4)) == "door", "before the door")
	check(h.why_not(room, "rug_runner", Vector2i(0, 4)) == "", "rug on bare floor")
	check(h.why_not(room, "rug_round", Vector2i(3, 2)) == "taken", "rug on the rug")
	h.place(room, "rug_runner", Vector2i(0, 4), _bag(0), 500)
	check(h.why_not(room, "plant", Vector2i(1, 4)) == "", "a fern may stand on a rug")

func test_wall_rules() -> void:
	var h := HomeDecor.new()
	var room := _room()
	check(h.why_not(room, "painting", Vector2i(1, -1)) == "", "free wall")
	check(h.why_not(room, "painting", Vector2i(2, -1)) == "wall", "window")
	check(h.why_not(room, "painting", Vector2i(1, 2)) == "wall", "not on the floor")
	h.place(room, "painting", Vector2i(1, -1), _bag(9), 500)
	check(h.why_not(room, "clock", Vector2i(1, -1)) == "taken", "one per spot")

func test_never_walls_off_the_bed() -> void:
	var h := HomeDecor.new()
	var room := _room()
	var bag := _bag(99)
	# the bed stands at x 0, y 1..2: close its three open sides one by one
	check(h.place(room, "plant", Vector2i(1, 1), bag, 999)["ok"], "first")
	check(h.place(room, "plant", Vector2i(1, 2), bag, 999)["ok"], "second")
	check(h.place(room, "plant", Vector2i(0, 3), bag, 999)["why"] == "blocks", "would seal the bed in")

func test_comfort_rewards_variety_and_tiers_rise() -> void:
	var h := HomeDecor.new()
	check(h.rested_bonus() == 0 and h.tier_name() == "Bare", "bare")
	h.placed = [{"id": "plant", "cell": Vector2i(1, 4)}, {"id": "plant", "cell": Vector2i(2, 4)}]
	check(h.comfort() == 3, "repeat counts half: %d" % h.comfort())
	h.placed.append_array([{"id": "sofa", "cell": Vector2i(6, 3)}])
	check(h.rested_bonus() == 6, "homely")
	h.placed.append_array([{"id": "piano", "cell": Vector2i(6, 4)}, {"id": "aquarium", "cell": Vector2i(0, 4)}, {"id": "catbed", "cell": Vector2i(7, 2)}, {"id": "lamp", "cell": Vector2i(2, 2)}])
	check(h.rested_bonus() == 20 and h.tier_name() == "Grand", "grand at %d" % h.comfort())

func test_save_roundtrip() -> void:
	var h := HomeDecor.new()
	h.place(_room(), "clock", Vector2i(3, -1), _bag(9), 999)
	h.owned["plant"] = 2
	var j: Dictionary = JSON.parse_string(JSON.stringify(h.to_dict()))
	var b := HomeDecor.new()
	b.from_dict(j)
	check(b.placed == h.placed and b.owned == h.owned, "same after json")
	b.from_dict({})
	check(b.placed.is_empty(), "old save")

func test_wobble_leans_away_and_settles() -> void:
	var w := DecorWobble.new()
	check(not w.kick(10.0, 1.0, 1.0), "creeping")
	check(w.kick(90.0, 1.0, 1.0), "walking")
	var low := 0.0
	var high := 0.0
	for i in 240:
		var a := w.step(1.0 / 60.0)
		low = minf(low, a)
		high = maxf(high, a)
	check(low < -0.05, "leans away from a walker on the right: %f" % low)
	check(high > 0.01, "rocks back")
	check(w.resting(), "settles within 4 s")

func test_wobble_mass_and_frame_rate() -> void:
	var light := DecorWobble.new()
	var heavy := DecorWobble.new()
	light.kick(90.0, -1.0, 1.0)
	heavy.kick(90.0, -1.0, 5.0)
	var a := light.step(0.1)
	var b := heavy.step(0.1)
	check(absf(a) > absf(b) * 3.0, "heavy stirs less")
	var fast := DecorWobble.new()
	fast.kick(90.0, -1.0, 1.0)
	for i in 6:
		fast.step(1.0 / 60.0)
	check(absf(fast.lean - a) < 0.005, "frame independent: %f vs %f" % [fast.lean, a])

func test_window_light_follows_the_sun() -> void:
	var morning := WindowLight.patch(7.5, 0.0)
	var noon := WindowLight.patch(12.5, 0.0)
	var evening := WindowLight.patch(18.0, 0.0)
	var night := WindowLight.patch(23.0, 0.0)
	check(float(morning["slant"]) < -30.0 and float(evening["slant"]) > 30.0, "slants swing")
	check(float(noon["length"]) < float(evening["length"]), "long at dusk")
	check((evening["color"] as Color).b < (noon["color"] as Color).b, "golden evening")
	check((night["color"] as Color).b > (night["color"] as Color).r and float(night["alpha"]) < float(noon["alpha"]), "moonlight")
	check(float(WindowLight.patch(12.0, 1.0)["alpha"]) < float(noon["alpha"]) * 0.5, "rain dims")
	var poly := WindowLight.polygon(Vector2(40, 0), evening, 0.0, 100.0, 60.0)
	for v in poly:
		check(v.x >= 0.0 and v.x <= 100.0 and v.y <= 60.0, "inside the room")

func test_rested_energy_is_spent_first() -> void:
	var e := Energy.new()
	e.rested = 6.0
	e.spend("axe")
	check(e.value == 100.0 and e.rested == 2.0, "rested first")
	e.spend("axe")
	check(e.value == 98.0 and e.rested == 0.0, "then the rest")
	e.value = 1.0
	e.rested = 3.0
	check(e.can_use("axe"), "together they are enough")
	e.new_day(false)
	check(e.rested == 0.0, "a new day clears it")

func test_indoor_camera_shows_the_wall_then_the_door() -> void:
	check_eq(WindowLight.look_y(40.0, 6), 42.0, "back wall in view")
	check_eq(WindowLight.look_y(180.0, 6), 118.0, "doorway in view")
	var mid := WindowLight.look_y(130.0, 6)
	check(mid > 42.0 and mid < 118.0, "eases between")
	check_eq(WindowLight.look_y(80.0, 3), 32.0, "a small room holds still")
