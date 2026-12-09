extends BaseTest
## The evening before a storm: the forecast, bracing the works, and the 18:00 warning.

func _all_built() -> FreightModel:
	var f := FreightModel.new()
	for s in FreightModel.outpost_ids():
		f.build(s, 999999)
	return f

## Runs nights until a storm is due; false if none came.
func _until_due(f: FreightModel, limit: int = 300) -> bool:
	for i in limit:
		if not f.forecast().is_empty():
			return true
		f.day_tick(Inventory.new(5))
		for s in f.down.keys():
			f.repair(s, 999999, true)
	return false

func test_forecast_matches_day_tick_every_night() -> void:
	var f := _all_built()
	var hits := 0
	for i in 400:
		var due := f.forecast()
		var before := f.to_dict()
		check_eq(f.forecast(), due)
		check_eq(f.to_dict(), before)   # asking changes nothing
		f.day_tick(Inventory.new(5))
		check_eq(f.struck, due)
		hits += due.size()
		if i % 3 == 0:   # leave some works down for a few nights
			for s in f.down.keys():
				f.repair(s, 999999, true)
		if i == 150:
			f.upgrade("tycho", 999999)
			f.upgrade("tycho", 999999)   # shielded from here on
		if i > 150:
			check(not "tycho" in due, "a shield keeps it off the forecast")
	check(hits > 20, "storms did happen")

func test_a_braced_site_is_spared_and_still_produces() -> void:
	var f := _all_built()
	check(_until_due(f), "a storm comes")
	var site: String = f.forecast()[0]
	f.crates[site] = {}
	var r := f.brace(site, 0, true)
	check(r["ok"] and r["cost"] == 0, "free on site, even with no money")
	check(f.is_braced(site) and not site in f.forecast(), "off the forecast")
	check_eq(f.brace(site, 999, true)["why"], "braced")
	f.day_tick(Inventory.new(5))
	check(not f.is_down(site) and not site in f.struck, "spared")
	check(f.crate_count(site) > 0, "still produced")
	check(not f.is_braced(site), "the brace is used up")

func test_bracing_from_elsewhere_costs_a_fee() -> void:
	var f := _all_built()
	check_eq(f.brace("marius", 999999, false)["why"], "fine")
	check(_until_due(f), "a storm comes")
	var site: String = f.forecast()[0]
	var fee := FreightModel.brace_cost(false)
	check(fee > 0 and fee < FreightModel.repair_cost(true), "cheaper than any repair")
	check_eq(f.brace(site, fee - 1, false)["why"], "money")
	var r := f.brace(site, fee, false)
	check(r["ok"] and r["cost"] == fee, "paid")

func test_brace_survives_saving() -> void:
	var f := _all_built()
	check(_until_due(f), "a storm comes")
	var site: String = f.forecast()[0]
	f.brace(site, 999999, false)
	var o := FreightModel.new()
	o.from_dict(JSON.parse_string(JSON.stringify(f.to_dict())))
	check(o.is_braced(site), "still braced")
	check_eq(o.to_dict(), f.to_dict())
	check_eq(o.forecast(), f.forecast())
	o.from_dict({})
	check(o.braced.is_empty(), "an old save has no braces")

func test_the_warning_comes_once_in_the_evening() -> void:
	var f := _all_built()
	check_eq(OutpostFx.evening_warning(f, 1, 19.0), "")   # new works: a quiet night
	check(_until_due(f), "a storm comes")
	var site: String = f.forecast()[0]
	check_eq(OutpostFx.evening_warning(f, 5, 17.9), "")
	var msg := OutpostFx.evening_warning(f, 5, 18.0)
	var o := FreightModel.outpost(site)
	check(String(o["hazard"]) in msg and String(o["name"]) in msg and "Brace" in msg, "names the hazard, the site and the cure: " + msg)
	check_eq(OutpostFx.evening_warning(f, 5, 20.0), "")
	check(OutpostFx.evening_warning(f, 6, 18.5) != "", "again the next evening")
