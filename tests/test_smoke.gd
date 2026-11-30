extends BaseTest
## Smoke bombs: the thrown arc, the cloud, the line-of-sight test, the dealer window, and chases that play the
## police frame by frame (PoliceModel.chase_tick, the same call PoliceView makes).

const DT := 1.0 / 60.0
const CHASER := 190.0

func _fly(blocked: Callable = Callable()) -> Dictionary:
	var p := SmokeMath.pot_new(Vector2.ZERO, Vector2.RIGHT)
	var peak := 0.0
	var t := 0.0
	var hops: Array = []
	var b := 0
	while not p["done"] and t < 5.0:
		SmokeMath.pot_step(p, DT, blocked)
		t += DT
		peak = maxf(peak, p["z"])
		check(float(p["z"]) >= 0.0)
		if int(p["bounces"]) != b:
			b = int(p["bounces"])
			hops.append(t)
	p["time"] = t
	p["peak"] = peak
	p["hops"] = hops
	return p

func test_pot_arcs_bounces_twice_and_comes_to_rest() -> void:
	var p := _fly()
	check(p["done"])
	check_eq(p["bounces"], SmokeMath.MAX_BOUNCES)
	check(float(p["peak"]) > SmokeMath.HAND_Z + 6.0, "it rises before it falls")
	check(float(p["time"]) > 0.7 and float(p["time"]) < 2.0, "flight %s s" % p["time"])
	var hops: Array = p["hops"]
	check(hops[1] - hops[0] < hops[0] * 0.7, "each bounce is shorter (damped)")
	check((p["pos"] as Vector2).x > 70.0 and (p["pos"] as Vector2).x < 130.0, "lands at %s" % p["pos"])
	check_eq((p["pos"] as Vector2).y, 0.0)

func test_pot_stops_at_a_wall() -> void:
	var p := _fly(func(at: Vector2) -> bool: return at.x > 60.0)
	check(p["done"])
	check((p["pos"] as Vector2).x <= 60.0, "never inside the wall: %s" % p["pos"])

func test_cloud_swells_then_thins_away() -> void:
	check_eq(SmokeMath.radius(0.0), 0.0)
	check(SmokeMath.radius(0.3) > 20.0 and SmokeMath.radius(0.3) < SmokeMath.RADIUS)
	check_eq(SmokeMath.radius(2.0), SmokeMath.RADIUS)
	check(SmokeMath.radius(5.5) < SmokeMath.RADIUS * 0.6)
	check_eq(SmokeMath.radius(SmokeMath.LIFE), 0.0)
	check_eq(SmokeMath.density(SmokeMath.LIFE), 0.0)
	check(SmokeMath.density(2.0) == 1.0 and SmokeMath.density(5.5) < 0.5)

func test_cloud_drifts_downwind() -> void:
	var calm := SmokeMath.wind_drift(0.0, 1.0)
	var storm := SmokeMath.wind_drift(1.0, 1.0)
	check(calm.normalized().distance_to(Vector2.from_angle(1.0)) < 0.001)
	check(storm.length() > calm.length() * 2.0)
	var c := SmokeMath.centre(Vector2(10, 10), 3.0, calm)
	check(c.distance_to(Vector2(10, 10) + calm * 3.0) < 0.001)

func test_line_of_sight_against_the_circle() -> void:
	var c := Vector2(100, 0)
	check(SmokeMath.blocks(Vector2.ZERO, Vector2(200, 0), c, 40.0), "straight through")
	check(SmokeMath.blocks(Vector2.ZERO, Vector2(200, 60), c, 40.0), "clips it")
	check(not SmokeMath.blocks(Vector2.ZERO, Vector2(200, 120), c, 40.0), "passes by")
	check(not SmokeMath.blocks(Vector2.ZERO, Vector2(40, 0), c, 40.0), "stops short of it")
	check(not SmokeMath.blocks(Vector2(150, 0), Vector2(220, 0), c, 40.0), "both beyond it")
	check(SmokeMath.blocks(c, Vector2(300, 0), c, 40.0), "looking out of it")
	check(SmokeMath.blocks(Vector2(300, 0), c, c, 40.0), "looking into it")
	check(not SmokeMath.blocks(Vector2.ZERO, Vector2(200, 0), c, SmokeMath.SMALL - 1.0), "a last wisp hides nothing")
	check(SmokeMath.any_blocks([{"pos": c, "r": 40.0}], Vector2.ZERO, Vector2(200, 0)))
	check(not SmokeMath.any_blocks([], Vector2.ZERO, Vector2(200, 0)))

func _chase(runner: Vector2, bomb: bool, seconds: float, on_player: bool = false, star_n: int = 2) -> Dictionary:
	## One officer CHASER px east. The player may throw east (or drop the pot at their own feet) and then moves at
	## `runner` px/s. Returns what happened; heat decays by the same rule PoliceView uses.
	var player := Vector2.ZERO
	var cop := Vector2(CHASER, 0)
	var memo := {}
	var grab := TelegraphMath.new_state()
	var pot := SmokeMath.pot_new(player, Vector2.RIGHT)
	var age := -1.0
	var origin := Vector2.ZERO
	if on_player:
		age = SmokeMath.GROW
	var heat := 20.0 * star_n
	var t := 0.0
	var arrest := -1.0
	var blind_grabs := 0
	while t < seconds and arrest < 0.0:
		t += DT
		player += runner * DT
		if bomb and not on_player:
			if not pot["done"]:
				SmokeMath.pot_step(pot, DT)
				if pot["done"]:
					age = 0.0
					origin = pot["pos"]
		if age >= 0.0:
			age += DT
		var clouds: Array = []
		if bomb and age >= 0.0 and age < SmokeMath.LIFE:
			clouds = [{"pos": SmokeMath.centre(origin, age, Vector2(0, SmokeMath.DRIFT)), "r": SmokeMath.radius(age)}]
		heat = WantedMath.decay(heat, DT, PoliceModel.any_sees_clear([cop], [memo], player, clouds))
		var r := PoliceModel.chase_tick(memo, grab, cop, player, star_n, DT, clouds)
		cop = r["pos"]
		if r["event"] == TelegraphMath.HIT:
			arrest = t
			if SmokeMath.any_blocks(clouds, cop, player):
				blind_grabs += 1
	return {"arrest": arrest, "heat": heat, "dist": cop.distance_to(player), "lost": memo["lost"], "blind_grabs": blind_grabs}

func test_without_smoke_a_walker_stays_in_sight() -> void:
	var r := _chase(Vector2(-90, 0), false, 6.0)
	check(not r["lost"])
	check(float(r["heat"]) > 36.0, "seen all the way, the heat barely cools: %s" % r["heat"])

func test_smoke_lets_a_walker_break_away() -> void:
	_break_away(Vector2(-90, 0))

func test_smoke_lets_a_sprinter_break_away() -> void:
	_break_away(Vector2(-130, 0))

func _break_away(runner: Vector2) -> void:
	var r := _chase(runner, true, 12.0)
	check_eq(r["arrest"], -1.0)
	check(r["lost"], "the officer never finds you again")
	check(float(r["dist"]) > PoliceModel.SIGHT, "and is out of sight: %s" % r["dist"])
	check_eq(r["heat"], 0.0)

func test_no_arrest_through_smoke_but_arrest_returns_after_it_fades() -> void:
	# the pot at your own feet: the officer walks right up to you and still cannot grab
	var hid := _chase(Vector2.ZERO, true, SmokeMath.FADE_AT - SmokeMath.GROW, true)
	check_eq(hid["arrest"], -1.0)
	check(float(hid["dist"]) <= PoliceModel.ARREST_RADIUS, "they are right on top of you")
	var after := _chase(Vector2.ZERO, true, 12.0, true)
	check(float(after["arrest"]) > SmokeMath.FADE_AT - SmokeMath.GROW, "caught once it thins: %s" % after["arrest"])
	check(float(after["arrest"]) < SmokeMath.LIFE + 1.5, "and promptly: %s" % after["arrest"])
	check_eq(after["blind_grabs"], 0)

func test_standing_still_after_a_throw_still_ends_in_arrest() -> void:
	var r := _chase(Vector2.ZERO, true, 12.0)
	check(float(r["arrest"]) > 0.0, "smoke buys time, it is not a shield")
	check_eq(r["blind_grabs"], 0)

func test_blind_officer_goes_to_the_last_seen_spot_and_drops_the_grab() -> void:
	var memo := {}
	var grab := TelegraphMath.new_state()
	PoliceModel.chase_tick(memo, grab, Vector2(150, 0), Vector2.ZERO, 2, DT, [])
	grab["wind"] = 0.3
	var clouds := [{"pos": Vector2(75, 0), "r": 40.0}]
	var r := PoliceModel.chase_tick(memo, grab, Vector2(150, 0), Vector2(0, 5), 2, DT, clouds)
	check(r["blind"])
	check_eq(memo["last"], Vector2.ZERO)
	check_eq(grab["wind"], -1.0)
	check((r["pos"] as Vector2).x < 150.0 and (r["pos"] as Vector2).y == 0.0, "walks to where you were")

func test_dealer_sells_smoke_one_tier_up() -> void:
	check_eq(DealerModel.unlock_tier("smoke_bomb"), DealerModel.unlock_tier("lockpick_set") + 1)
	var locked: Array = DealerModel.entries(15, 0, false).filter(func(e): return e["locked"])
	check_eq(locked.size(), 1)
	check_eq(locked[0]["id"], "smoke_bomb")
	check(not DealerModel.buy("smoke_bomb", 500, 15, 0, false)["ok"])
	var r := DealerModel.buy("smoke_bomb", 500, 30, 0, false)
	check(r["ok"])
	check_eq(r["money"], 500 - DealerModel.SMOKE_PRICE)
	check_eq(DealerModel.entries(0, 0, false).filter(func(e): return e["locked"]).size(), 3)

func test_dealer_give_is_all_or_nothing() -> void:
	var bag := Inventory.new(1, {"smoke_bomb": 3})
	check(DealerModel.give(bag, "smoke_bomb", 2))
	check(not DealerModel.give(bag, "smoke_bomb", 2))
	check_eq(bag.count("smoke_bomb"), 2)

func test_dealer_window_fits_the_screen_and_rows_hit() -> void:
	var screen := Rect2(0, 0, 640, 360)
	check(screen.encloses(DealerModel.BOX.grow(6)))
	var n := DealerModel.entries(30, 1, false).size()
	for i in n:
		var row := DealerModel.row_rect(i)
		check(DealerModel.BOX.encloses(row), "row %d leaves the window" % i)
		check(row.position.y >= DealerModel.BOX.position.y + WoodUI.TITLE_H + 24.0, "below title and standing line")
		check_eq(DealerModel.row_at(row.get_center(), n), i)
		if i > 0:
			check(not row.intersects(DealerModel.row_rect(i - 1)))
	check(DealerModel.BOX.end.y - DealerModel.row_rect(n - 1).end.y >= 36.0, "room for the message and key lines")
	check_eq(DealerModel.row_at(Vector2(5, 5), n), -1)

func test_smoke_bomb_is_a_placeable_with_an_icon() -> void:
	check("smoke_bomb" in ToolKit.ALWAYS)
	check(DataDB.load_json("items").has("smoke_bomb"))
	check(DataDB.load_json("item_icons").has("smoke_bomb"))
