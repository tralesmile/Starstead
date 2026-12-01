class_name TradeModel
extends RefCounted
## Pure rules of the price boards (data/trade.json). Each market region (tagged with its world, so the Moon and
## planets only need new entries) pays more for some goods and less for others, and posts a bulk export order:
## N of one item at a premium, good for `every` days, one claim each. A board also buys a few wanted goods a day
## over the stall price (ROOM units, sharing the stall's sell pressure). Anything a shop or the dealer will sell
## you (or that is crafted from such goods) is refused everywhere, so there is no buy-and-resell loop.

const ROOM := 8            # wanted units one board buys per day outside its order
const MIN_N := 2
const MAX_N := 20
const DEALER_GOODS := ["lockpick_set", "smoke_bomb", "fake_plates", "smuggle_crate"]

# --- window layout (pure, so tests can check it against the 640x360 screen) ---
const BOX := Rect2(90, 32, 460, 300)
const SELL_ROWS := 4       # wanted goods shown at once; the list scrolls with the cursor
const SELL_ROW_H := 22.0

static func order_rect() -> Rect2:
	return Rect2(BOX.position + Vector2(12, 56), Vector2(BOX.size.x - 24, 36))

static func sell_rect(i: int) -> Rect2:
	return Rect2(BOX.position + Vector2(12, 112 + i * SELL_ROW_H), Vector2(BOX.size.x - 24, SELL_ROW_H - 2))

static func scroll_for(cursor: int, count: int) -> int:
	return clampi(cursor - SELL_ROWS + 1, 0, maxi(0, count - SELL_ROWS))

# --- data ---
static var _cache: Dictionary = {}

static func _db(name: String) -> Dictionary:
	if not _cache.has(name):
		_cache[name] = DataDB.load_json(name)
	return _cache[name]

static func market_ids(world: String = "earth") -> Array:
	var out: Array = []
	for m in _db("trade")["markets"]:
		if String(m["world"]) == world:
			out.append(String(m["id"]))
	return out

static func market(id: String) -> Dictionary:
	for m in _db("trade")["markets"]:
		if String(m["id"]) == id:
			return m
	return {}

static func item_name(id: String) -> String:
	return String(_db("items").get(id, {}).get("name", id))

static func shop_goods() -> Dictionary:
	## id -> true for everything money can buy: shop stock, dealer stock and anything made from those.
	if _cache.has("_shop_goods"):
		return _cache["_shop_goods"]
	var out := {}
	var items := _db("items")
	for id in items:
		if bool(items[id].get("buy", false)) or items[id].has("buy_price"):
			out[id] = true
	for id in DEALER_GOODS:
		out[id] = true
	var recipes: Array = []
	for file in ["crafting", "butcher", "recipes"]:
		recipes.append_array(_db(file).values())
	var grew := true
	while grew:
		grew = false
		for r in recipes:
			var made := String(r.get("makes", ""))
			if out.has(made):
				continue
			for need in r.get("needs", {}):
				if out.has(need):
					out[made] = true
					grew = true
	_cache["_shop_goods"] = out
	return out

static func tradeable(id: String) -> bool:
	var items := _db("items")
	return items.has(id) and int(items[id]["price"]) > 0 and int(items[id]["stack"]) > 1 and not shop_goods().has(id)

static func pct(market_id: String, id: String) -> int:
	## How far over (+) or under (-) the stall price this market pays for `id`; 0 when it does not care.
	var m := market(market_id)
	var groups: Dictionary = _db("trade")["groups"]
	for side in ["wants", "gluts"]:
		for g in m.get(side, {}):
			if id in groups[g]["items"]:
				return int(m[side][g])
	return 0

static func price_line(market_id: String, side: String) -> String:
	## "crops +20%, preserves +15%" for the wants (or gluts) of a market.
	var parts: PackedStringArray = []
	var d: Dictionary = market(market_id).get(side, {})
	for g in d:
		parts.append("%s %+d%%" % [_db("trade")["groups"][g]["name"], int(d[g])])
	return ", ".join(parts)

static func pays_line(market_id: String) -> String:
	## "+30% for fish, +20% for hot meals"
	var parts: PackedStringArray = []
	var d: Dictionary = market(market_id).get("wants", {})
	for g in d:
		parts.append("+%d%% for %s" % [int(d[g]), _db("trade")["groups"][g]["name"]])
	return ", ".join(parts)

static func elsewhere(market_id: String) -> Array:
	## The other boards of this world worth hauling to (they want something or post orders).
	var out: Array = []
	for id in market_ids(String(market(market_id).get("world", "earth"))):
		var m := market(id)
		if id != market_id and (not m["wants"].is_empty() or m.has("order")):
			out.append(id)
	return out

# --- export orders ---
static func period_start(market_id: String, day: int) -> int:
	## First day of the order running on `day` (it can be 0 or less in the first days of a game).
	var o: Dictionary = market(market_id).get("order", {})
	var every := maxi(int(o.get("every", 1)), 1)
	return day - posmod(day - 1 - int(o.get("offset", 0)), every)

static func in_season(id: String, season: int) -> bool:
	## Crops and fish are only ordered in a season they can be had; everything else keeps.
	for file in ["crops", "fish"]:
		var table := _db(file)
		if table.has(id):
			var seasons: Array = table[id].get("season", table[id].get("seasons", []))
			return seasons.any(func(s) -> bool: return int(s) == season)
	return true

static func order(market_id: String, day: int) -> Dictionary:
	## {} when the market posts no orders, else {item, n, pay, pct, list, start, until}. Same answer for every day of a period.
	var m := market(market_id)
	if not m.has("order"):
		return {}
	var o: Dictionary = m["order"]
	var start := period_start(market_id, day)
	var season := ((maxi(start, 1) - 1) / GameClock.DAYS_PER_SEASON) % 4
	var pool: Array = []
	for id in o["pool"]:
		if tradeable(id) and pct(market_id, id) > 0 and in_season(id, season):
			pool.append(String(id))
	if pool.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("order:%s:%d" % [market_id, start])
	var item: String = pool[rng.randi_range(0, pool.size() - 1)]
	var base := int(_db("items")[item]["price"])
	var n := clampi(roundi(float(o["target"]) * rng.randf_range(0.8, 1.2) / base), MIN_N, MAX_N)
	var over := pct(market_id, item) + int(o["bonus"])
	return {"item": item, "n": n, "pay": roundi(base * n * (100 + over) / 100.0), "pct": over, "list": base * n,
		"start": start, "until": start + maxi(int(o["every"]), 1) - 1}

# --- saved state ---
var claimed: Dictionary = {}   # market id -> start day of the order you delivered
var used: Dictionary = {}      # market id -> {"day", "n"}: wanted units sold there that day

func is_claimed(market_id: String, day: int) -> bool:
	return claimed.has(market_id) and int(claimed[market_id]) == period_start(market_id, day)

func can_deliver(bag: Inventory, market_id: String, day: int) -> bool:
	var o := order(market_id, day)
	return not o.is_empty() and not is_claimed(market_id, day) and bag.count(o["item"]) >= int(o["n"])

func deliver(bag: Inventory, market_id: String, day: int) -> Dictionary:
	## {ok, pay, msg}. All or nothing; the caller adds the pay.
	var o := order(market_id, day)
	if o.is_empty():
		return {"ok": false, "pay": 0, "msg": "No orders are posted here"}
	if is_claimed(market_id, day):
		return {"ok": false, "pay": 0, "msg": "Already delivered. New order on day %d" % (int(o["until"]) + 1)}
	var short: int = int(o["n"]) - bag.count(o["item"])
	if short > 0 or not bag.remove(o["item"], int(o["n"])):
		return {"ok": false, "pay": 0, "msg": "You need %d more %s" % [maxi(short, 1), item_name(o["item"])]}
	claimed[market_id] = int(o["start"])
	return {"ok": true, "pay": int(o["pay"]), "msg": "Delivered %d x %s for $%d" % [o["n"], item_name(o["item"]), o["pay"]]}

# --- spot sales of wanted goods ---
func room_left(market_id: String, day: int) -> int:
	var u: Dictionary = used.get(market_id, {})
	return ROOM - (int(u.get("n", 0)) if int(u.get("day", -999)) == day else 0)

static func wanted_goods(bag: Inventory, market_id: String) -> Array:
	## [{id, n, pct}] for what you carry that this board pays extra for, dearest bonus first.
	var out: Array = []
	var seen := {}
	for s in bag.slots:
		if s == null or seen.has(s.id):
			continue
		seen[s.id] = true
		var p := pct(market_id, s.id)
		if p > 0 and tradeable(s.id):
			out.append({"id": String(s.id), "n": bag.count(s.id), "pct": p})
	var items := _db("items")
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var va: int = int(items[a["id"]]["price"]) * int(a["pct"])
		var vb: int = int(items[b["id"]]["price"]) * int(b["pct"])
		return va > vb if va != vb else String(a["id"]) < String(b["id"]))
	return out

static func spot_price(stall_price: int, bonus_pct: int) -> int:
	return maxi(1, roundi(stall_price * (100 + bonus_pct) / 100.0))

func sell_spot(bag: Inventory, menu: ShopMenu, market_id: String, id: String) -> Dictionary:
	## Sells one wanted unit at the stall's price (bonuses and sell pressure included) plus the market's premium.
	var p := pct(market_id, id)
	if p <= 0 or not tradeable(id):
		return {"ok": false, "money": 0, "msg": "This board does not buy that"}
	if room_left(market_id, menu.day) <= 0:
		return {"ok": false, "money": 0, "msg": "The buyer has no more room today"}
	var money := spot_price(menu._sell_now(id), p)
	if not bag.remove(id, 1):
		return {"ok": false, "money": 0, "msg": "You have none left"}
	if menu.market != null:
		menu.market.record(id, 1)
	used[market_id] = {"day": menu.day, "n": ROOM - room_left(market_id, menu.day) + 1}
	return {"ok": true, "money": money, "msg": "Sold %s for $%d" % [item_name(id), money]}

func to_dict() -> Dictionary:
	return {"claimed": claimed.duplicate(), "used": used.duplicate(true)}

func from_dict(d: Dictionary) -> void:
	claimed = {}
	used = {}
	for k in d.get("claimed", {}):
		claimed[str(k)] = int(d["claimed"][k])
	for k in d.get("used", {}):
		used[str(k)] = {"day": int(d["used"][k].get("day", -999)), "n": int(d["used"][k].get("n", 0))}
