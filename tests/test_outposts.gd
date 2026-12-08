extends BaseTest

func _built(sites: Array) -> FreightModel:
	var f := FreightModel.new()
	for s in sites:
		f.build(s, 99999)
	return f

func _run_until_hit(f: FreightModel, site: String, limit: int = 200) -> int:
	for i in limit:
		f.day_tick(Inventory.new(5))
		if f.is_down(site):
			return i + 1
	return -1

func test_every_world_has_its_own_hazard() -> void:
	var seen := {}
	for s in FreightModel.outpost_ids():
		seen[FreightModel.outpost(s)["hazard"]] = true
	check(seen.size() == FreightModel.outpost_ids().size(), "six different hazards")

func test_upgrades_cost_and_raise_the_yield() -> void:
	var f := _built(["shackleton"])
	check(f.level("shackleton") == 1 and f.level("tycho") == 0, "levels")
	check(f.upgrade("tycho", 99999)["why"] == "outpost", "nothing to upgrade")
	check(f.upgrade("shackleton", 10)["why"] == "money", "too poor")
	var r := f.upgrade("shackleton", 99999)
	check(r["ok"] and r["cost"] == 3600, "60% of the build price")
	check(FreightModel.yields_at("shackleton", 2)["lunar_ice"] == 9, "6 -> 9")
	f.upgrade("shackleton", 99999)
	f.upgrade("shackleton", 99999)
	check(f.level("shackleton") == 4 and f.next_upgrade("shackleton").is_empty(), "top")
	check(f.upgrade("shackleton", 99999)["why"] == "max", "no more")
	f.day_tick(Inventory.new(5))
	check(f.crate_count("shackleton") == 12, "doubled")

func test_upgrades_pay_for_themselves() -> void:
	for s in FreightModel.outpost_ids():
		var m := String(FreightModel.destinations(s)[0])
		var gain := FreightModel.night_value(s, m, 4) - FreightModel.night_value(s, m, 1)
		var cost := int(FreightModel.outpost(s)["cost"]) * (60 + 45 + 110) / 100
		check(gain > 0 and cost / gain < 80, "%s pays back in %d nights" % [s, cost / maxi(gain, 1)])

func test_weather_waits_then_stops_the_works() -> void:
	var f := _built(["kryos"])
	var night := _run_until_hit(f, "kryos")
	check(night > int(FreightModel.data()["hazard"]["calm_nights"]), "grace first, hit on night %d" % night)
	check(f.struck == ["kryos"], "told once")
	var held := f.crate_count("kryos")
	f.day_tick(Inventory.new(5))
	check(f.crate_count("kryos") == held and f.struck.is_empty(), "nothing gathered while down")

func test_shield_keeps_the_weather_out() -> void:
	var f := _built(["kryos"])
	f.upgrade("kryos", 99999)
	f.upgrade("kryos", 99999)
	check(_run_until_hit(f, "kryos") == -1, "never")

func test_repair_cheaper_on_site() -> void:
	var f := _built(["kryos"])
	check(f.repair("kryos", 99999, true)["why"] == "fine", "nothing broken")
	_run_until_hit(f, "kryos")
	check(f.upgrade("kryos", 99999)["why"] == "down", "repair first")
	check(FreightModel.repair_cost(true) < FreightModel.repair_cost(false), "crew costs more")
	check(not f.repair("kryos", 100, true)["ok"], "poor")
	check(f.repair("kryos", 99999, false)["cost"] == 900 and not f.is_down("kryos"), "fixed")

func test_saved_and_old_saves_load() -> void:
	var f := _built(["kryos", "marius"])
	f.upgrade("marius", 99999)
	_run_until_hit(f, "kryos")
	var g := FreightModel.new()
	g.from_dict(JSON.parse_string(JSON.stringify(f.to_dict())))
	check(g.level("marius") == 2 and g.is_down("kryos") and g.nights == f.nights, "kept")
	var old := FreightModel.new()
	old.from_dict({"built": {"tycho": true}})
	check(old.level("tycho") == 1 and not old.is_down("tycho"), "old save")

func test_smoke_rises_fades_and_loops() -> void:
	for i in OutpostFx.PUFFS:
		for k in 20:
			var p := OutpostFx.puff(i, k * 0.17)
			check(p["pos"].y <= 0.0 and p["a"] >= 0.0 and p["a"] <= 0.62, "in range")
	check(is_equal_approx(OutpostFx.puff(0, 0.5)["pos"].y, -0.5 / OutpostFx.PUFF_LIFE * 46.0), "height by age")
