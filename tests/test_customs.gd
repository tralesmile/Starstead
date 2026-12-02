extends BaseTest

const P := {"moon_regolith": 22, "lunar_ice": 70, "ilmenite": 120}

func test_allowance_covers_common_goods_cheapest_duty_first() -> void:
	var t := CustomsModel.taxable({"moon_regolith": 2, "lunar_ice": 3})
	check_eq(t.get("lunar_ice", 0), 2, "allowance of 3 spent on regolith (10%) then 1 ice")
	check(not t.has("moon_regolith"))
	check(CustomsModel.taxable({"moon_regolith": 3}).is_empty())

func test_licensed_ilmenite_is_always_taxed() -> void:
	var t := CustomsModel.taxable({"ilmenite": 1})
	check_eq(t["ilmenite"], 1)
	check_eq(CustomsModel.duty(P, t), 48)

func test_catch_chance_rises_with_value_and_falls_with_street_rep() -> void:
	var small := CustomsModel.catch_chance(P, {"ilmenite": 1}, 0)
	var big := CustomsModel.catch_chance(P, {"ilmenite": 8}, 0)
	check(big > small)
	check(CustomsModel.catch_chance(P, {"ilmenite": 8}, 10) < big)
	check(CustomsModel.catch_chance(P, {"ilmenite": 99}, 0) <= CustomsModel.MAX_CATCH)
	check(CustomsModel.catch_chance(P, {"ilmenite": 1}, 999) >= CustomsModel.MIN_CATCH)
	check_eq(CustomsModel.catch_chance(P, {}, 0), 0.0)

func test_declaring_pays_duty_and_keeps_goods() -> void:
	var r := CustomsModel.settle(P, {"ilmenite": 2}, true, 1000, 0, 5, 1)
	check_eq(r["pay"], 96)
	check(r["seize"].is_empty())
	check_eq(CustomsModel.settle(P, {"ilmenite": 2}, true, 30, 0, 5, 1)["pay"], 30, "pays what you have")

func test_nothing_taxable_is_waved_through() -> void:
	var r := CustomsModel.settle(P, {"moon_regolith": 2}, false, 100, 0, 5, 1)
	check_eq(r["pay"], 0)
	check_eq(r["heat"], 0.0)

func test_slipping_through_sometimes_seizes_and_is_repeatable() -> void:
	var caught := 0
	var n := 400
	for s in n:
		var a := CustomsModel.settle(P, {"ilmenite": 5}, false, 1000, 0, 3, s)
		var b := CustomsModel.settle(P, {"ilmenite": 5}, false, 1000, 0, 3, s)
		check_eq(a["pay"], b["pay"], "same day and seed, same answer")
		if not a["seize"].is_empty():
			caught += 1
			check_eq(a["pay"], 300)
			check(a["heat"] > 0.0)
		else:
			check_eq(a["rep"], 1)
	var want := CustomsModel.catch_chance(P, {"ilmenite": 5}, 0)
	check(absf(float(caught) / n - want) < 0.08, "catch rate near %.2f, got %.2f" % [want, float(caught) / n])

func test_smuggling_ilmenite_beats_declaring_on_average() -> void:
	var g := {"ilmenite": 5}
	var duty := CustomsModel.duty(P, g)
	var expect_loss := CustomsModel.catch_chance(P, g, 0) * (CustomsModel.value(P, g) + CustomsModel.fine(P, g))
	check(expect_loss < duty * 1.5 and expect_loss > duty * 0.4, "risk is a real choice: %.0f vs duty %d" % [expect_loss, duty])
