class_name DayOneSim
extends RefCounted
## Scripted "sensible new player" day 1 (PLAYTEST question 6: is money/energy pacing fair over one day?).
## Uses the real models (FarmModel, ResourceNodes, ToolUse, ToolKit, Energy, GameClock, JobModel, MarketModel, Shop)
## and data/*.json. Only the new-game values that live in GameState/Main (which tests cannot load) are copied here;
## tests/test_day_one_pacing.gd checks those copies against the source text so they cannot drift.

const START_MONEY := 500                               # GameState.money
const STARTER_BAG := {"turnip_seed": 10, "turnip": 4}   # Main._ready on a new game (turnips are taming treats)
const START_REP := {"honest": 0, "street": 0}

## How long a human takes, in REAL seconds (the clock runs GameClock.GAME_MIN_PER_REAL_SEC game minutes per second).
const TILE_PX := 16.0
const STEP_S := 0.5          # step to the next tile and line up between swings
const THINK_S := 0.3         # aiming/reaction per action
const CRAFT_S := 8.0         # open the craft menu, pick, close
const SHOP_S := 25.0         # sell + buy at the counter
const LEGS := {"home_field": 12, "field_trees": 14, "field_barn": 70, "barn_trees": 40, "trees_shop": 80, "shop_home": 90}   # tiles

const FIELD_TILES := 10      # the starter seeds
const SEED := "turnip_seed"
const TREE_RESERVE := 0      # chop another tree only if a whole tree fits in the energy left

var items: Dictionary
var crops: Dictionary
var recipes: Dictionary
var jobs: JobModel
var clock := GameClock.new()
var energy := Energy.new()
var bag := Inventory.new(30)
var farm: FarmModel
var nodes := ResourceNodes.new()
var market := MarketModel.new()
var owned: Array = ToolKit.start()
var money: int = START_MONEY
var earned := 0
var spent := 0
var actions: Dictionary = {}      # action -> count
var timeline: Array = []          # [{t: "hh:mm", what, money, energy}]
var by_hour: Dictionary = {}      # hour -> {money, energy} at the end of that hour's last action
var friends := Friendship.new()
var energy_out_min := -1.0        # clock minutes when the first wanted action could not be paid for
var _tree_cells := 0

func _init() -> void:
	items = DataDB.load_json("items")
	crops = DataDB.load_json("crops")
	recipes = DataDB.load_json("crafting")
	jobs = JobModel.new(DataDB.load_json("jobs"))
	farm = FarmModel.new(crops)
	for id in STARTER_BAG:
		bag.add(id, int(STARTER_BAG[id]))

func hour_f() -> float:
	return GameClock.DAY_START_HOUR + clock.minutes / 60.0

func run() -> Dictionary:
	_walk("home_field")
	var field: Array = []
	for i in FIELD_TILES:
		field.append(Vector2i(i % 5, i / 5))
	for c in field:
		_tool("hoe", c)
	for c in field:
		_tool(SEED, c)
	# No watering can yet: chop a tree for wood and craft one (crafting.json).
	_walk("field_trees")
	_chop_tree()
	_craft("watering_can")
	_walk("field_trees")
	for c in field:
		_tool("watering_can", c)
	# Morning job if it is open and affordable (farmhand: 06-14, no rep needed).
	_walk("field_barn")
	_job()
	# Afternoon: chop while a whole tree still fits in the bar.
	_walk("barn_trees")
	var tree_cost := ResourceNodes.HP["tree"] * energy.cost_of("axe")
	while energy.value + energy.rested >= tree_cost + TREE_RESERVE:
		_chop_tree()
	if energy_out_min < 0.0:
		energy_out_min = clock.minutes   # the plan stops here because a tree no longer fits
	# Out of energy: walk the meadow for today's wild finds (WildForage, no energy).
	_forage()
	_walk("trees_shop")
	_social()
	_shop()
	_walk("shop_home")
	_log("bed")
	return summary()

func summary() -> Dictionary:
	return {"money": money, "earned": earned, "spent": spent, "energy": energy.value, "actions": actions.duplicate(),
		"energy_out_min": energy_out_min, "energy_out": _hhmm(energy_out_min), "bed": _hhmm(clock.minutes),
		"bed_min": clock.minutes, "by_hour": by_hour.duplicate(true), "timeline": timeline.duplicate(true),
		"friend_points": _friend_total(), "gifts": int(actions.get("gift", 0)), "greets": int(actions.get("greet", 0)), "seeds_bought": int(actions.get("buy_seed", 0)), "planted": farm.crops_planted(), "bag": bag.to_array()}

func _advance(real_s: float) -> void:
	clock.minutes += real_s * GameClock.GAME_MIN_PER_REAL_SEC

func _walk(leg: String) -> void:
	_advance(float(LEGS[leg]) * TILE_PX / PlayerMath.SPEED)

func _tool(tool: String, cell: Vector2i) -> String:
	_advance(PoseMath.swing_time(tool) + STEP_S + THINK_S)
	var msg := ToolUse.apply(tool, cell, farm, bag, clock.season(), null, nodes, energy)
	if msg == "Too tired" and energy_out_min < 0.0:
		energy_out_min = clock.minutes
	if msg != "" and msg != "Too tired":
		_count(tool)
	_log(tool + ": " + msg)
	return msg

func _chop_tree() -> void:
	_tree_cells += 1
	var cell := Vector2i(100 + _tree_cells * 3, 0)
	nodes.add("tree", cell)
	for i in ResourceNodes.HP["tree"]:
		if _tool("axe", cell).begins_with("Got") or energy.value + energy.rested < energy.cost_of("axe"):
			break
	_advance(3.0)   # pick up the drops, walk to the next tree

func _craft(id: String) -> void:
	_advance(CRAFT_S)
	if ToolKit.craft(owned, recipes[id], bag) == "":
		_count("craft_" + id)
	_log("craft " + id)

func _job() -> void:
	for id in jobs.ids():
		if not jobs.unlocked(id, {}):
			continue
		var r := jobs.work_shift(id, hour_f(), START_REP, energy.value, 0)
		if not bool(r["ok"]):
			continue
		money += int(r["pay"])
		earned += int(r["pay"])
		energy.value -= float(r["energy_cost"])
		clock.minutes = jobs.minutes_after_shift(id, clock.minutes)
		_count("job_" + id)
		_log("shift " + id)
		return
	_log("no job open")

func _shop() -> void:
	_advance(SHOP_S)
	# Sell everything sellable except seeds and the taming treats.
	var ids := {}
	for s in bag.slots:
		if s != null:
			ids[String(s.id)] = true
	for id: String in ids:
		if id == SEED or id == "turnip" or not items.has(id) or id.ends_with("_bait"):
			continue
		var n := bag.count(id)
		for i in n:
			var p := market.price(Shop.sell_price(items, id), id, clock.day)
			bag.remove(id, 1)
			market.record(id, 1)
			money += p
			earned += p
			_count("sell")
	# Reinvest up to half of today's takings in seeds (never the starting purse).
	var price := Shop.buy_price(items, SEED)
	var budget := earned / 2
	while budget >= price:
		var m := Shop.buy(bag, items, SEED, 1, money)
		if m < 0:
			break
		spent += money - m
		budget -= money - m
		money = m
		_count("buy_seed")
	_log("shop")

const FORAGE_LEG := 14     # tiles between two finds on the meadow

func _forage() -> void:
	var meadow: Array = []
	for y in range(8, 57):
		for x in range(8, 57):
			meadow.append(Vector2i(x, y))
	for f in WildForage.spots(clock.day, clock.season(), meadow):
		_advance(float(FORAGE_LEG) * TILE_PX / PlayerMath.SPEED)
		if bag.add(String(f["item"]), 1) == 0:
			_count("forage")
	_log("forage")

func _count(what: String) -> void:
	actions[what] = int(actions.get(what, 0)) + 1

func _log(what: String) -> void:
	timeline.append({"t": _hhmm(clock.minutes), "what": what, "money": money, "energy": energy.value})
	by_hour[int(hour_f())] = {"money": money, "energy": energy.value}

static func _hhmm(m: float) -> String:
	if m < 0.0:
		return "--:--"
	var h := GameClock.DAY_START_HOUR + int(m) / 60
	return "%02d:%02d" % [h % 24, int(m) % 60]

const SOCIAL_S := 12.0     # walk up, say hello or open the gift window
const GREETS := 3          # neighbours met on the way through town

## Energy-free afternoon: greet neighbours and give the best present the bag holds (Friendship, no energy).
func _social() -> void:
	var names: Array = Friendship.cfg()["residents"].keys()
	for i in mini(GREETS, names.size()):
		_advance(SOCIAL_S)
		friends.add(String(names[i]), int(Friendship.cfg()["greet_points"]))
		_count("greet")
	for _g in 2:
		var best := {"pts": 0}
		for slot in bag.to_array():
			if slot == null:
				continue
			var id := String(slot.get("id", ""))
			for who in names:
				var pts := Friendship.gift_points(String(who), id, false)
				if pts > int(best["pts"]) and friends.gift_refusal(String(who), clock.day) == "":
					best = {"pts": pts, "who": String(who), "id": id}
		if int(best["pts"]) <= 0:
			break
		_advance(SOCIAL_S)
		if friends.give(best["who"], best["id"], clock.day).get("ok", false):
			bag.remove(best["id"], 1)
			_count("gift")
	_log("social")

func _friend_total() -> int:
	var t := 0
	for k in friends.points:
		t += int(friends.points[k])
	return t
