class_name NeighbourRequests
extends RefCounted
## "Help wanted" requests from the Port Halden residents (data/requests.json). One request is offered per day, chosen
## from the day number alone; you may hold a couple at a time and have a few days to bring the goods (no penalty when
## one lapses). Delivering pays cash and friendship. Wanted items are never ones a shop sells. Pure and saved;
## NeighboursPage is the window and GiftView.meet hands the goods over.

var posted: Dictionary = {}   # the offer as first read today (so taming a hen at noon cannot swap it)
var accepted: Array = []   # {day (offered), who, item, n, last (final day to deliver), cash, points}
var taken_day := 0         # the last day whose offer was taken, so it cannot be taken twice

static var _cfg: Dictionary = {}
static var _items: Dictionary = {}
static var _crops: Dictionary = {}
static var _fish: Dictionary = {}

static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = DataDB.load_json("requests")
	return _cfg

static func items() -> Dictionary:
	if _items.is_empty():
		_items = DataDB.load_json("items")
		_crops = DataDB.load_json("crops")
		_fish = DataDB.load_json("fish")
	return _items

static func name_of(id: String) -> String:
	return String(items().get(id, {}).get("name", id))

static func season_of(day: int) -> int:
	return ((day - 1) / GameClock.DAYS_PER_SEASON) % 4

## Is this wanted thing in season? An explicit "seasons" list wins, else the crop's or fish's own seasons.
static func in_season(want: Dictionary, season: int) -> bool:
	items()
	var id := String(want["item"])
	var list: Array = want.get("seasons", _crops.get(id, {}).get("season", _fish.get(id, {}).get("seasons", [0, 1, 2, 3])))
	for s in list:
		if int(s) == season:
			return true
	return false

static func reward_cash(item: String, n: int) -> int:
	return int(round(float(items()[item]["price"]) * n * float(cfg()["cash_mult"])))

static func _scramble(x: int) -> int:
	var h := (x * 2654435761) & 0xffffffff
	h = ((h ^ (h >> 15)) * 2246822519) & 0xffffffff
	return h ^ (h >> 13)

## Can you reach `who` to hand the goods over? Everyone in a household can: out in the street, or at their own door
## (DoorVisit), so a delivery never means picking a lock.
static func can_meet(who: String) -> bool:
	for home in Household.cfg()["homes"]:
		for m in Household.members(home):
			if String(m["name"]) == who:
				return true
	return false

## What you are able to get hold of, for offers that respect progress: the species you keep, plus "mine".
static func progress(animals: Array, mine_visited: bool) -> Array:
	var out: Array = []
	for a in animals:
		out.append(String(a.get("id", "")))
	if mine_visited:
		out.append("mine")
	return out

## A want may list "needs": any one of those lets it be asked. `have` of ["*"] means everything.
static func reachable(want: Dictionary, have: Array) -> bool:
	var needs: Array = want.get("needs", [])
	return needs.is_empty() or "*" in have or needs.any(func(n): return n in have)

## The one request of `day`: {day, who, item, n, cash, points, ask}. The same day and progress always give the same one.
static func offer(day: int, have: Array = ["*"]) -> Dictionary:
	var season := season_of(day)
	var people: Array = []
	var wants: Array = []
	for who in cfg()["residents"]:
		var ok: Array = (cfg()["residents"][who] as Array).filter(func(w): return in_season(w, season) and reachable(w, have))
		if not ok.is_empty() and can_meet(String(who)):
			people.append(String(who))
			wants.append(ok)
	if people.is_empty() or day < 1:
		return {}
	var p := _scramble(day) % people.size()
	var list: Array = wants[p]
	var w: Dictionary = list[_scramble(day * 31 + 7) % list.size()]
	var item := String(w["item"])
	var n := int(w["n"])
	return {"day": day, "who": people[p], "item": item, "n": n, "cash": reward_cash(item, n), "points": int(cfg()["points"]), "ask": String(w["ask"])}

## Today's offer if it has not been taken yet, else {}.
func open_offer(day: int, have: Array = ["*"]) -> Dictionary:
	if taken_day == day:
		return {}
	if int(posted.get("day", -1)) != day:
		posted = offer(day, have)
	return posted.duplicate()

static func days_left(r: Dictionary, day: int) -> int:
	return maxi(int(r["last"]) - day + 1, 0)

## Lapsed requests simply go; nobody minds.
func expire(day: int) -> void:
	accepted = accepted.filter(func(r): return int(r["last"]) >= day)

func accept_refusal(day: int, have: Array = ["*"]) -> String:
	expire(day)
	if open_offer(day, have).is_empty():
		return "Nothing new until tomorrow."
	if accepted.size() >= int(cfg()["max_accepted"]):
		return "Finish a job first: %d at a time." % int(cfg()["max_accepted"])
	return ""

## -> {ok, line}
func accept(day: int, have: Array = ["*"]) -> Dictionary:
	var why := accept_refusal(day, have)
	if why != "":
		return {"ok": false, "line": why}
	var r := open_offer(day, have)
	r.erase("ask")
	r["last"] = day + int(cfg()["days"]) - 1
	accepted.append(r)
	taken_day = day
	return {"ok": true, "line": "You'll bring %s %d x %s." % [r["who"], r["n"], name_of(r["item"])]}

## The plain item and any silver or gold ones, cheapest first.
static func variants(item: String) -> Array[String]:
	var out: Array[String] = [item]
	for q in ["_silver", "_gold"]:
		if items().has(item + q):
			out.append(item + q)
	return out

static func held(bag: Inventory, item: String) -> int:
	var n := 0
	for id in variants(item):
		n += bag.count(id)
	return n

## Index of the accepted request of `who` that the bag can fill (the one lapsing first), or -1.
func deliverable(who: String, day: int, bag: Inventory) -> int:
	var best := -1
	for i in accepted.size():
		var r: Dictionary = accepted[i]
		if r["who"] == who and int(r["last"]) >= day and held(bag, r["item"]) >= int(r["n"]):
			if best < 0 or int(r["last"]) < int(accepted[best]["last"]):
				best = i
	return best

## Takes the goods out of the bag and closes the request. The caller pays `cash` and adds `points` of friendship.
## A household you robbed pays up but only half warms to you. -> {} when there is nothing to hand over.
func deliver(who: String, day: int, bag: Inventory, grudge: bool = false) -> Dictionary:
	var i := deliverable(who, day, bag)
	if i < 0:
		return {}
	var r: Dictionary = accepted[i]
	var left := int(r["n"])
	for id in variants(r["item"]):
		var take := mini(left, bag.count(id))
		if take > 0:
			bag.remove(id, take)
			left -= take
	accepted.remove_at(i)
	var pts := int(r["points"]) / (2 if grudge else 1)
	var line := "...Fine. That is what I asked for." if grudge else "Just what I needed. Thank you!"
	return {"item": r["item"], "n": int(r["n"]), "cash": int(r["cash"]), "points": pts, "line": "%s: %s" % [who, line]}

func to_dict() -> Dictionary:
	return {"accepted": accepted.duplicate(true), "taken_day": taken_day, "posted": posted.duplicate()}

func from_dict(d: Dictionary) -> void:
	taken_day = int(d.get("taken_day", 0))
	posted = {}
	var saved: Dictionary = d.get("posted", {})
	if cfg()["residents"].has(saved.get("who", "")) and items().has(saved.get("item", "")):
		posted = saved.duplicate()
		for key in ["day", "n", "cash", "points"]:   # JSON numbers come back as floats
			posted[key] = int(posted.get(key, 0))
	accepted = []
	for r in d.get("accepted", []):
		if cfg()["residents"].has(r.get("who", "")) and items().has(r.get("item", "")):
			accepted.append({"day": int(r.get("day", 0)), "who": String(r["who"]), "item": String(r["item"]), "n": int(r.get("n", 1)),
				"last": int(r.get("last", 0)), "cash": int(r.get("cash", 0)), "points": int(r.get("points", 0))})

# --- the Neighbours page (pure layout so a test can hold it to the 640x360 screen) ---

const PANEL := Rect2(40, 28, 560, 304)
const MAX_SHOWN := 2       # accepted-request lines on the page (max_accepted must not exceed it)
const RESIDENTS := 8
const ROW_H := 20.0

static func offer_rect() -> Rect2:
	return Rect2(PANEL.position + Vector2(10, 29), Vector2(PANEL.size.x - 20, 31))

static func accepted_rect(i: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(10, 63 + i * 17), Vector2(PANEL.size.x - 20, 15))

static func resident_rect(i: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(10, 111 + i * ROW_H), Vector2(PANEL.size.x - 20, ROW_H - 2))

## What is under p: 0 = today's offer, 1..8 = a resident row, -1 = nothing.
static func entry_at(p: Vector2) -> int:
	if offer_rect().has_point(p):
		return 0
	for i in RESIDENTS:
		if resident_rect(i).has_point(p):
			return i + 1
	return -1

## Presents a resident will still take this week (0..gifts_per_week).
static func gifts_left(f: Friendship, who: String, day: int) -> int:
	var cap := int(Friendship.cfg()["gifts_per_week"])
	var g: Dictionary = f.gifts.get(who, {})
	return cap - int(g.get("n", 0)) if int(g.get("week", -1)) == Friendship.week_of(day) else cap

## {loved: [names], liked: [...], disliked: [...]} that you have found out, plus "found" and "total".
static func tastes(f: Friendship, who: String) -> Dictionary:
	var out := {"loved": [], "liked": [], "disliked": [], "found": 0, "total": 0}
	var r: Dictionary = Friendship.cfg()["residents"].get(who, {})
	for kind in ["loved", "liked", "disliked"]:
		for id in r.get(kind, []):
			out["total"] += 1
			if (f.known.get(who, {}) as Dictionary).has(id):
				out["found"] += 1
				out[kind].append(name_of(id))
	return out

## The two footer lines of the neighbours page. Dislikes share the second line (with `said`, the hint), so a
## resident with every taste found out still fits the panel.
static func taste_lines(who: String, t: Dictionary, said: String) -> Array[String]:
	var parts: Array[String] = []
	for pair in [["loved", "Loves"], ["liked", "Likes"]]:
		if not (t[pair[0]] as Array).is_empty():
			parts.append("%s: %s" % [pair[1], ", ".join(t[pair[0]])])
	var dislikes := "" if (t["disliked"] as Array).is_empty() else "Dislikes: %s" % ", ".join(t["disliked"])
	var first := "%s.  %s" % [who, "  ".join(parts)]
	if parts.is_empty():
		first = "%s: give presents to find out what they like." % who if dislikes == "" else "%s." % who
	return [first, said if dislikes == "" else "%s.  %s" % [dislikes, said]]
