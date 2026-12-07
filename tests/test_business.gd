extends BaseTest

func test_buy_rules() -> void:
	var b := BusinessModel.new()
	check_eq(b.can_buy(5000, 0), "rep")
	check_eq(b.can_buy(100, 5), "cash")
	var r := b.buy(2000, 5)
	check(r.ok)
	check_eq(r.cash, 800)
	check_eq(b.level, 1)
	check_eq(b.can_buy(1000, 0), "cash")   # upgrades no longer need rep
	check(b.buy(9999, 0).ok and b.buy(9999, 0).ok)
	check_eq(b.level, 3)
	check_eq(b.can_buy(99999, 9), "maxed")

func test_profit_ladder_and_determinism() -> void:
	for d in 14:
		check_eq(BusinessModel.night_profit(2, d), BusinessModel.night_profit(2, d))
		check(BusinessModel.night_profit(1, d) < BusinessModel.night_profit(3, d))
		check(BusinessModel.night_profit(2, d, true) <= BusinessModel.night_profit(2, d, false))
	check_eq(BusinessModel.night_profit(0, 3), 0)

func test_payback_is_slow_enough() -> void:
	## Deed + upgrades must take at least 20 average days to pay back so it never beats a good farm.
	var total := 0
	for lvl in [1, 2, 3]:
		total += BusinessModel.PRICES[lvl - 1]
	var avg3 := 0.0
	for d in 28:
		avg3 += BusinessModel.night_profit(3, d)
	avg3 /= 28.0
	check(float(total) / avg3 > 20.0, "payback %.1f days" % (float(total) / avg3))

func test_till_cap_collect_and_save() -> void:
	var b := BusinessModel.new()
	b.buy(5000, 5)
	for d in 40:
		b.day_tick(d)
	check(b.till <= BusinessModel.PROFIT[1] * 2 * BusinessModel.CAP_DAYS)
	var held := b.till
	var r := b.collect(100)
	check_eq(r.cash, 100 + held)
	check_eq(b.till, 0)
	var c := BusinessModel.new()
	c.from_dict(b.to_dict())
	check_eq(c.level, 1)
	check_eq(c.total_earned, b.total_earned)

func test_staff_rules_and_wages() -> void:
	var b := BusinessModel.new()
	check_eq(b.can_hire("cook"), "level")
	b.buy(9999, 5)
	check_eq(b.can_hire("cook"), "")
	check_eq(b.can_hire("waiter"), "level")
	check(b.hire("cook"))
	check_eq(b.can_hire("cook"), "hired")
	check_eq(b.can_hire("barista"), "level")
	b.buy(9999, 5)
	check(b.hire("waiter"))
	check_eq(b.can_hire("barista"), "level")   # level 3 needed
	check(b.dismiss("cook") and not b.dismiss("cook"))
	check_eq(BusinessModel.wages(["cook", "waiter"], 2), int(round(120.0 * 0.08 * 2.0)))
	check_eq(BusinessModel.wages([], 3), 0)

func test_menu_fits_the_day() -> void:
	check(BusinessModel.menu_mult("coffee", 1, true) > BusinessModel.menu_mult("coffee", 1, false))
	check(BusinessModel.menu_mult("pastry", 5, false) > BusinessModel.menu_mult("pastry", 2, false))
	check(BusinessModel.menu_mult("lunch", 2, false) > BusinessModel.menu_mult("lunch", 6, false))
	check_eq(BusinessModel.menu_mult("house", 3, true), 1.0)
	var b := BusinessModel.new()
	check(b.set_menu("pastry") and not b.set_menu("sushi"))
	check_eq(b.menu, "pastry")

func test_staff_pay_for_themselves_but_payback_stays_slow() -> void:
	var total := 0
	for p in BusinessModel.PRICES:
		total += p
	var crew := ["cook", "waiter", "barista"]
	var plain := 0.0
	var full := 0.0
	for d in 28:
		plain += BusinessModel.net_profit(3, d, false, "house", [])
		full += BusinessModel.net_profit(3, d, false, "lunch" if d % 7 < 5 else "pastry", crew)
	check(full > plain * 1.2, "crew adds %.0f vs %.0f" % [full, plain])
	check(float(total) / (full / 28.0) > 14.0, "payback %.1f" % (float(total) / (full / 28.0)))
	check(BusinessModel.net_profit(1, 3, false, "house", ["cook"]) >= BusinessModel.net_profit(1, 3, false, "house", []))

func test_staff_menu_save_roundtrip() -> void:
	var b := BusinessModel.new()
	b.buy(9999, 5)
	b.buy(9999, 5)
	b.hire("cook")
	b.hire("waiter")
	b.set_menu("coffee")
	var c := BusinessModel.new()
	c.from_dict(b.to_dict())
	check_eq(c.staff, ["cook", "waiter"])
	check_eq(c.menu, "coffee")
	check_eq(c.to_dict(), b.to_dict())
	var old := BusinessModel.new()
	old.from_dict({"level": 2, "till": 5, "total": 9})
	check_eq(old.menu, "house")
	check(old.staff.is_empty())
