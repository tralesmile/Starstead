extends BaseTest
## Seeded balance over a whole year (112 days) against the existing ladders (jobs, crops, fish).

const DAYS := 112

func test_year_of_orders_stays_inside_the_ladders() -> void:
	var jobs: Dictionary = DataDB.load_json("jobs")
	var low_shift := 1e9
	var top_shift := 0.0
	for id in jobs:
		low_shift = minf(low_shift, float(jobs[id]["pay"]))
		top_shift = maxf(top_shift, float(jobs[id]["pay"]) * float(jobs[id]["ranks"][-1]["pay_mult"]))
	var paid := 0.0
	var listed := 0.0
	var worst_extra := 0.0
	var t := TradeModel.new()
	for day in range(1, DAYS + 1):
		var today := 0.0
		for mid in TradeModel.market_ids():
			var o := TradeModel.order(mid, day)
			if o.is_empty() or t.is_claimed(mid, day):
				continue
			var bag := Inventory.new(30, {})
			bag.add(o["item"], int(o["n"]))
			var r := t.deliver(bag, mid, day)   # a perfect trader: every order, the first day it is up
			check(r["ok"], "%s day %d" % [mid, day])
			var ratio := float(o["pay"]) / float(o["list"])
			check(ratio >= 1.25 and ratio <= 1.56, "%s %s pays %.2fx list" % [mid, o["item"], ratio])
			check(int(o["pay"]) <= 600, "%s day %d: no single order is a jackpot ($%d)" % [mid, day, o["pay"]])
			paid += int(r["pay"])
			listed += int(o["list"])
			today += int(o["pay"]) - int(o["list"])
		worst_extra = maxf(worst_extra, today)
	var per_day := paid / DAYS
	var extra := (paid - listed) / DAYS
	print("TRADE BALANCE per day: orders $%.0f, over the stall $%.0f, best day over $%.0f (job shift $%.0f-$%.0f)" % [per_day, extra, worst_extra, low_shift, top_shift])
	check(per_day > 150.0 and per_day < 600.0, "order income per day $%.0f" % per_day)
	check(extra > low_shift, "hauling every order beats the smallest job shift ($%.0f)" % extra)
	check(extra < top_shift, "but stays under the best job shift ($%.0f)" % extra)
	check(worst_extra < top_shift * 2.0, "best single day bonus $%.0f" % worst_extra)

func test_spot_room_bounds_the_daily_bonus() -> void:
	## Filling every board's room with its best everyday (non-legendary, non-rare) goods stays a side income.
	var items: Dictionary = DataDB.load_json("items")
	for mid in TradeModel.market_ids():
		for id in items:
			var p := TradeModel.pct(mid, id)
			if p > 0 and int(items[id]["price"]) <= 135:
				check(TradeModel.ROOM * int(items[id]["price"]) * p / 100 <= 350, "%s %s bonus per day" % [mid, id])
