extends BaseTest

var table: Dictionary = DataDB.load_json("fish")

func _run(a: AuctionModel) -> void:
	var guard := 0
	while not a.sold and guard < 4000:
		a.tick(0.1)
		guard += 1

func test_hours() -> void:
	check(not AuctionModel.open_at(15.9), "closed before four")
	check(AuctionModel.open_at(16.0), "opens at four")
	check(not AuctionModel.open_at(20.0), "shut at eight")

func test_every_lot_sells_to_the_top_limit_zone() -> void:
	for day in 40:
		var a := AuctionModel.new()
		a.start(day, "carp", table["carp"], 4, 180)
		_run(a)
		check(a.sold and a.leader >= 0, "sold on day %d" % day)
		var sorted := a.limits.duplicate()
		sorted.sort()
		check(a.price <= sorted[-1], "nobody pays past their limit")
		check(a.price >= mini(sorted[-2], sorted[-1]) - a.step() * 2, "climbs to about the second limit")

func test_balance_against_the_stall() -> void:
	## Hands-off, over many days and fish, the auction pays a bit more than the stall after the fee, never wildly.
	var total := 0.0
	var n := 0
	var low := 9.0
	var high := 0.0
	for day in 112:
		for id in table:
			for count in [1, 6]:
				var a := AuctionModel.new()
				var value: int = int(table[id]["price"]) * count
				a.start(day, id, table[id], count, value)
				_run(a)
				var r := float(a.payout()) / value
				total += r
				low = minf(low, r)
				high = maxf(high, r)
				n += 1
	var mean := total / n
	check(mean > 0.95 and mean < 1.2, "mean %.2f" % mean)
	check(low > 0.6, "worst %.2f" % low)
	check(high < 1.6, "best %.2f" % high)

func test_keen_buyer_rotates_and_likes_count() -> void:
	var seen := {}
	for day in 14:
		seen[AuctionModel.keen_buyer(day)] = true
	check_eq(seen.size(), 4)
	check(AuctionModel.likes(0, table["carp"], 5), "bulk")
	check(not AuctionModel.likes(0, table["carp"], 4), "small lot")
	check(AuctionModel.likes(2, table["tuna"], 1), "sea")
	check(AuctionModel.likes(3, table["river_king"], 1), "legend")
	check_eq(AuctionModel.buyer_limit(1, 3, "perch", table["perch"], 2, 56), AuctionModel.buyer_limit(1, 3, "perch", table["perch"], 2, 56))

func test_calls_then_sold() -> void:
	var a := AuctionModel.new()
	a.start(2, "pike", table["pike"], 2, 180)
	var heard: Array = []
	for i in 600:
		var e := a.tick(0.1)
		if e != "":
			heard.append(e)
	check_eq(heard.slice(-3), ["once", "twice", "sold"])
	check_eq(a.payout(), a.price - AuctionModel.fee_for(a.price))

func _to_call(a: AuctionModel) -> void:
	var guard := 0
	while a.calls == 0 and guard < 2000:
		a.tick(0.05)
		guard += 1

func test_hype_on_the_beat_raises_and_off_the_beat_wastes() -> void:
	var raised := 0
	for day in 30:
		var a := AuctionModel.new()
		a.start(day, "tuna", table["tuna"], 3, 390)
		check_eq(a.hype(), "", "nothing to talk up while they are bidding")
		_to_call(a)
		check_eq(a.hype(), "early")
		check_eq(a.hypes_left, 1)
		check_eq(a.hype(), "", "once per call")
		var b := AuctionModel.new()
		b.start(day, "tuna", table["tuna"], 3, 390)
		_to_call(b)
		b.tick(0.5)
		var before := b.price
		var res := b.hype()
		if res == "bid":
			raised += 1
			check(b.price == before + b.step() and b.calls == 0, "one more step and the calls start again")
		else:
			check_eq(res, "flat")
	check(raised > 10, "talking up usually finds a bid: %d" % raised)

func test_walking_off_still_sells() -> void:
	var a := AuctionModel.new()
	a.start(5, "minnow", table["minnow"], 1, 12)
	a.finish()
	check(a.sold and a.payout() > 0, "sold")

func test_lots_list() -> void:
	var bag := Inventory.new()
	bag.add("minnow", 14)
	bag.add("tuna", 1)
	var l := AuctionModel.lots(bag, table)
	check_eq(l.size(), 2)
	check_eq(l[0], {"id": "tuna", "n": 1})   # 130 beats ten minnows (120)
	check_eq(l[1], {"id": "minnow", "n": 10})

func test_stand_is_on_the_quay_and_clear_of_props() -> void:
	check(HarbourModel.is_quay(AuctionModel.CELL), "on the quay")
	for p in HarbourModel.props():
		check(Vector2(p["cell"] - AuctionModel.CELL).length() > 1.0, "clear of " + p["kind"])
	check(Vector2(HarbourModel.BOARD - AuctionModel.CELL).length() > 2.0, "not on top of the board")

func test_window_fits_the_screen() -> void:
	var screen := Rect2(0, 0, 640, 360)
	check(screen.encloses(AuctionModel.BOX.grow(6)), "window and frame on screen")
	for i in AuctionModel.ROWS:
		check(AuctionModel.BOX.encloses(AuctionModel.row_rect(i)), "row %d inside" % i)
	check(AuctionModel.row_rect(AuctionModel.ROWS - 1).end.y < AuctionModel.BOX.end.y - 24, "room for the footer")
	for i in 4:
		check(AuctionModel.BOX.encloses(AuctionModel.seat_rect(i)), "seat %d inside" % i)
	check_eq(AuctionModel.row_at(AuctionModel.row_rect(2).get_center(), 3), 2)
	check_eq(AuctionModel.scroll_for(0, 12), 0)
	check_eq(AuctionModel.scroll_for(11, 12), 6)
