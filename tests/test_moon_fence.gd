extends BaseTest

func test_fence_pays_a_premium_then_drops() -> void:
	check_eq(MoonFence.unit_price(100, "ilmenite", 0), 160)
	check_eq(MoonFence.unit_price(100, "ilmenite", MoonFence.FREE_UNITS), 160, "full rate through the free units")
	check(MoonFence.unit_price(100, "ilmenite", 6) < 160)
	check_eq(MoonFence.unit_price(100, "ilmenite", 99), 80, "floor is half the premium price")
	check(not MoonFence.buys("turnip"))

func test_selling_builds_suspicion_that_fades() -> void:
	var f := MoonFence.new()
	f.new_day(1)
	var bag := Inventory.new(30, {})
	bag.add("ilmenite", 5)
	bag.add("turnip", 2)
	var r := f.sell_all(bag, {"ilmenite": 100})
	check_eq(r["units"], 5)
	check_eq(bag.count("ilmenite"), 0)
	check_eq(bag.count("turnip"), 2, "farm goods stay")
	check(f.suspicion() > 0.0)
	check(f.suspicion() <= MoonFence.SUSPECT_CAP)
	f.new_day(2)
	check(f.suspicion() < 5.0 * MoonFence.SUSPECT_PER_UNIT, "forgotten over time")
	f.new_day(5)
	check_eq(f.suspicion(), 0.0)
	check_eq(f.sold.size(), 0, "glut resets daily")

func test_suspicion_raises_the_customs_search_chance() -> void:
	var prices := {"ilmenite": 100}
	var goods := {"ilmenite": 2}
	var a := CustomsModel.catch_chance(prices, goods, 0)
	var b := CustomsModel.catch_chance(prices, goods, 0, 0.2)
	check(b > a)
	check(b <= CustomsModel.MAX_CATCH)

func test_save_round_trip_and_layout() -> void:
	var f := MoonFence.new()
	f.new_day(3)
	f.heat = 4.0
	var g := MoonFence.new()
	g.from_dict(f.to_dict())
	check_eq(g.heat, 4.0)
	check_eq(g.sold_day, 3)
	check(MoonFence.solid_cell(MoonFence.CELL))
	check(MoonPost.solid_cell(MoonPost.BOARD))
	var m := MoonModel.new()
	m.set_day(3)
	check(not m.ores.has(MoonFence.CELL) and not m.ores.has(MoonPost.BOARD), "no ore on the new props")

func test_moon_board_orders_earth_goods() -> void:
	var o := TradeModel.order("crater_marius", 4)
	check(not o.is_empty())
	check(TradeModel.pct("crater_marius", o["item"]) > 0)
	check_eq(TradeModel.order("crater_marius", 4), TradeModel.order("crater_marius", 4))

func test_touchdown_jolt_is_short_whole_pixels_and_softer_on_the_moon() -> void:
	check_eq(LandingMath.jolt(0.0, false), Vector2.ZERO)
	check_eq(LandingMath.jolt(1.0, false), Vector2.ZERO, "settled")
	var peak_e := 0.0
	var peak_m := 0.0
	for i in 40:
		var dt := 0.01 + i * 0.02
		var e := LandingMath.jolt(dt, false)
		var m := LandingMath.jolt(dt, true)
		check_eq(e, e.round(), "whole pixels")
		peak_e = maxf(peak_e, e.length())
		peak_m = maxf(peak_m, m.length())
	check(peak_e > 0.0)
	check(peak_m < peak_e, "the Moon thump is softer")
	check(peak_e <= 6.0, "never a violent shake")

func test_tycho_has_its_own_dealer_and_rates() -> void:
	var m := MoonModel.new()
	m.switch_site("tycho")
	check_eq(m.site_id, "tycho")
	check(m.fence_cell != MoonFence.CELL, "Tycho's dealer stands by its own lander")
	check(m.solid(m.fence_cell), "the dealer is solid")
	check(not m.rocks.has(m.fence_cell) and not m.ores.has(m.fence_cell), "kept clear of rocks and ore")
	check(float(m.fence_premium["lunar_ice"]) > float(MoonFence.PREMIUM["lunar_ice"]), "ice is scarce on the ridge")
	check(float(m.fence_premium["ilmenite"]) < float(MoonFence.PREMIUM["ilmenite"]), "ilmenite is plentiful on the ridge")
	check_eq(MoonFence.unit_price(100, "ilmenite", 0, m.fence_premium), 130)
	m.switch_site("marius")
	check_eq(m.fence_cell, MoonFence.CELL)
	check_eq(MoonFence.unit_price(100, "ilmenite", 0, m.fence_premium), 160)

func test_glut_is_counted_per_site() -> void:
	var f := MoonFence.new()
	f.new_day(1)
	var bag := Inventory.new(30, {})
	bag.add("ilmenite", 8)
	var tycho := {"ilmenite": 1.3}
	f.sell_all(bag, {"ilmenite": 100}, "tycho", tycho)
	check_eq(int(f.sold.get("tycho/ilmenite", 0)), 8)
	check_eq(int(f.sold.get("ilmenite", 0)), 0, "Marius counter untouched")
	bag.add("ilmenite", 1)
	var r := f.sell_all(bag, {"ilmenite": 100}, "marius")
	check_eq(r["money"], 160, "Marius still pays full price")
