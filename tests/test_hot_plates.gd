extends BaseTest
## Fake plates: officers recognising a hot car, what the plates stop, the chop bonus and the dealer row.

const DT := 1.0 / 60.0

func _drive(secs: float, plated: bool, near: bool, heat: float = 0.0, look: float = 0.0) -> Dictionary:
	var r := {"look": look, "heat": heat, "known": false}
	for i in int(round(secs / DT)):
		var s := HotPlates.tick(r["look"], DT, true, plated, near, r["heat"])
		r = {"look": s["look"], "heat": float(r["heat"]) + float(s["add"]), "known": s["known"]}
	return r

func test_cruising_past_is_safe_then_heat_creeps_up() -> void:
	check_eq(_drive(1.4, false, true)["heat"], 0.0)
	var r := _drive(5.5, false, true)
	check(r["known"])
	check(absf(float(r["heat"]) - 4.0 * HotPlates.RATE) < 0.2, "heat %s" % r["heat"])

func test_recognition_stops_at_two_stars() -> void:
	var r := _drive(60.0, false, true)
	check(absf(float(r["heat"]) - HotPlates.CAP) < 0.001)
	check_eq(WantedMath.stars(HotPlates.CAP - 0.001), 2)
	check_eq(HotPlates.tick(HotPlates.NOTICE, DT, true, false, true, 80.0)["add"], 0.0, "never takes heat away")

func test_look_fades_out_of_range() -> void:
	var r := _drive(2.0, false, false, 0.0, HotPlates.NOTICE)
	check_eq(r["look"], 0.0)
	check_eq(r["heat"], 0.0)

func test_plates_and_clean_cars_are_ignored() -> void:
	var r := _drive(30.0, true, true)
	check_eq(r["heat"], 0.0)
	check(not r["known"])
	check_eq(HotPlates.tick(HotPlates.NOTICE, DT, false, false, true, 0.0)["add"], 0.0)

func test_officer_range_and_smoke() -> void:
	var car := Vector2.ZERO
	check(HotPlates.officer_near([Vector2(140, 0)], car))
	check(not HotPlates.officer_near([Vector2(160, 0)], car))
	check(not HotPlates.officer_near([], car))
	check(not HotPlates.officer_near([Vector2(140, 0)], car, [{"pos": Vector2(70, 0), "r": 40.0}]))

func test_fit_and_chop_bonus() -> void:
	check(HotPlates.should_fit(true, false, 1))
	check(not HotPlates.should_fit(true, true, 1))
	check(not HotPlates.should_fit(false, false, 1))
	check(not HotPlates.should_fit(true, false, 0))
	check_eq(HotPlates.chop_price(240, false), 240)
	check_eq(HotPlates.chop_price(240, true), 288)

func test_dealer_sells_one_set() -> void:
	var r := DealerModel.buy(HotPlates.ID, 500, 15, 0, false)
	check(r["ok"])
	check_eq(r["money"], 500 - DealerModel.PLATES_PRICE)
	check(not DealerModel.buy(HotPlates.ID, 500, 15, 0, false, true)["ok"], "one spare set at a time")
	check(not DealerModel.buy(HotPlates.ID, 500, 0, 0, false)["ok"], "street tier gates it")
	check(DataDB.load_json("items").has(HotPlates.ID))
	check(DataDB.load_json("item_icons").has(HotPlates.ID))
