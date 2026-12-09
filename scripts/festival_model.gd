class_name FestivalModel
extends RefCounted
## Pure rules of the season festivals in the Port Halden plaza (data/festivals.json): which day, what the show
## table takes, how neighbours' entries are judged against yours, and the treat stall. Saved: GameState.festival.

const QUALITY_BONUS := [0, 14, 28]

static var _cfg: Dictionary = {}

var entered := -1     # the day you last entered the show
var treat_day := -1   # the day you last had a treat
var ribbons := 0      # shows won

static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = DataDB.load_json("festivals")
	return _cfg

## The festival on a calendar day, or {}.
static func on(day: int) -> Dictionary:
	if day < 1 or (day - 1) % GameClock.DAYS_PER_SEASON + 1 != int(cfg()["day_in_season"]):
		return {}
	var season := ((day - 1) / GameClock.DAYS_PER_SEASON) % 4
	for f in cfg()["list"]:
		if int(f["season"]) == season:
			return f
	return {}

static func open_at(minutes: float) -> bool:
	return minutes >= float(cfg()["open_minutes"]) and minutes < float(cfg()["close_minutes"])

static func fireworks_at(minutes: float) -> bool:
	return minutes >= float(cfg()["fireworks_minutes"]) and minutes < float(cfg()["close_minutes"])

## The morning notice: today's festival, else tomorrow's, else "".
static func notice(day: int) -> String:
	var f := on(day)
	if not f.is_empty():
		return "%s today in the Port Halden plaza, 10:00 to 22:00. Bring %s" % [f["name"], f["show"]]
	f = on(day + 1)
	if not f.is_empty():
		return "Tomorrow: %s in the Port Halden plaza. Set aside %s" % [f["name"], f["show"]]
	return ""

## Whether the show table takes an item (quality variants count as their base item).
static func fits(category: String, id: String) -> bool:
	var base := QualityMath.base_id(id)
	match category:
		"crop":
			return DataDB.load_json("crops").has(base)
		"fish":
			return DataDB.load_json("fish").has(base)
		"dish":
			var recipes: Dictionary = DataDB.load_json("recipes")
			for r in recipes:
				if String(recipes[r].get("makes", "")) == base:
					return true
	return false

## Items in the bag the show takes today, best first.
static func entries(bag: Inventory, category: String) -> Array[String]:
	var out: Array[String] = []
	for slot in bag.slots:
		if slot == null or (slot as Dictionary).is_empty():
			continue
		var id := String(slot["id"])
		if not out.has(id) and fits(category, id):
			out.append(id)
	out.sort_custom(func(a: String, b: String) -> bool:
		return score(a) > score(b) if score(a) != score(b) else a < b)
	return out

## Judges' points: worth counts with diminishing returns, quality adds a flat bonus.
static func score(id: String) -> int:
	var items: Dictionary = DataDB.load_json("items")
	var base := QualityMath.base_id(id)
	var price := float(items.get(base, {}).get("price", 0))
	var q := 2 if id.ends_with("_gold") else (1 if id.ends_with("_silver") else 0)
	return roundi(sqrt(price) * 8.0) + int(QUALITY_BONUS[q])

## The neighbours' entries for a festival day: fixed by the date, stronger every year.
static func rivals(day: int) -> Array:
	var year := (day - 1) / (GameClock.DAYS_PER_SEASON * 4)
	var out: Array = []
	for name in cfg()["rivals"]:
		var roll := absi(hash("%s/%d" % [name, day])) % 34
		out.append({"name": String(name), "score": 38 + roll + mini(year, 4) * 7})
	return out

## Standings with your entry in; a tie goes to you. {place 1..4, rows [{name, score, you}], money, friendship}
static func judge(day: int, id: String) -> Dictionary:
	var mine := score(id)
	var rows: Array = [{"name": "You", "score": mine, "you": true}]
	for r in rivals(day):
		rows.append({"name": r["name"], "score": r["score"], "you": false})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["score"] > b["score"] if a["score"] != b["score"] else bool(a["you"]) and not bool(b["you"]))
	var place := 1
	for i in rows.size():
		if rows[i]["you"]:
			place = i + 1
	var last: int = cfg()["prizes"].size() - 1
	return {"place": place, "rows": rows, "money": int(cfg()["prizes"][mini(place - 1, last)]), "friendship": int(cfg()["friendship"][mini(place - 1, last)])}

## "" when you may enter now, else "none", "closed", "entered" or "item".
func why_not(day: int, minutes: float, bag: Inventory, id: String) -> String:
	var f := on(day)
	if f.is_empty():
		return "none"
	if not open_at(minutes):
		return "closed"
	if entered == day:
		return "entered"
	return "" if bag.count(id) > 0 and fits(String(f["category"]), id) else "item"

## Shows an item (you take it home again). Returns judge() plus ok/why. The caller pays out.
func enter(day: int, minutes: float, bag: Inventory, id: String) -> Dictionary:
	var why := why_not(day, minutes, bag, id)
	if why != "":
		return {"ok": false, "why": why}
	entered = day
	var r := judge(day, id)
	if int(r["place"]) == 1:
		ribbons += 1
	r["ok"] = true
	r["why"] = ""
	return r

## One treat per festival. {ok, why, price, energy}
func treat(day: int, minutes: float, money: int) -> Dictionary:
	var f := on(day)
	var why := ""
	if f.is_empty() or not open_at(minutes):
		why = "closed"
	elif treat_day == day:
		why = "had"
	elif money < int(f["treat_price"]):
		why = "money"
	if why != "":
		return {"ok": false, "why": why, "price": 0, "energy": 0}
	treat_day = day
	return {"ok": true, "why": "", "price": int(f["treat_price"]), "energy": int(f["treat_energy"])}

func to_dict() -> Dictionary:
	return {"entered": entered, "treat_day": treat_day, "ribbons": ribbons}

func from_dict(d: Dictionary) -> void:
	entered = int(d.get("entered", -1))
	treat_day = int(d.get("treat_day", -1))
	ribbons = maxi(0, int(d.get("ribbons", 0)))
