class_name Friendship
extends RefCounted
## Friendship with the named Port Halden residents (data/friendship.json): a daily hello, gifts with loved, liked
## and disliked tastes, hearts, thank-you presents at 2, 4 and 6 hearts, and a way to win back an upset neighbour.
## Pure and saved; GiftView is the window, CommuteView and InteriorView are where you meet people.

var points: Dictionary = {}    # name -> 0..max
var greeted: Dictionary = {}   # name -> last day you said hello
var gifts: Dictionary = {}     # name -> {day, week, n}
var known: Dictionary = {}     # name -> {item id -> reaction} (tastes you have found out)
var claimed: Dictionary = {}   # name -> [heart tiers already thanked for]

static var _cfg: Dictionary = {}

static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = DataDB.load_json("friendship")
	return _cfg

static func is_resident(who: String) -> bool:
	return cfg()["residents"].has(who)

static func max_points() -> int:
	return int(cfg()["per_heart"]) * int(cfg()["max_hearts"])

func points_of(who: String) -> int:
	return int(points.get(who, 0))

func hearts(who: String) -> int:
	return points_of(who) / int(cfg()["per_heart"])

func add(who: String, delta: int) -> void:
	if is_resident(who):
		points[who] = clampi(points_of(who) + delta, 0, max_points())

static func week_of(day: int) -> int:
	return (day - 1) / 7

## The first hello of a day counts; later ones change nothing. Returns the points gained.
func greet(who: String, day: int) -> int:
	if not is_resident(who) or int(greeted.get(who, -1)) == day:
		return 0
	greeted[who] = day
	var before := points_of(who)
	add(who, int(cfg()["greet_points"]))
	return points_of(who) - before

func greeted_today(who: String, day: int) -> bool:
	return int(greeted.get(who, -1)) == day

## "" when a gift is welcome today, else why not.
func gift_refusal(who: String, day: int) -> String:
	if not is_resident(who):
		return "They don't take presents from strangers."
	var g: Dictionary = gifts.get(who, {})
	if int(g.get("day", -1)) == day:
		return "One present a day is plenty."
	if int(g.get("week", -1)) == week_of(day) and int(g.get("n", 0)) >= int(cfg()["gifts_per_week"]):
		return "Two presents this week already."
	return ""

static func base_item(id: String) -> String:
	return id.trim_suffix("_silver").trim_suffix("_gold") if id != "silver_bar" and id != "gold_bar" else id

static func quality_mult(id: String) -> float:
	if base_item(id) == id:
		return 1.0
	return float(cfg()["quality_mult"]["gold" if id.ends_with("_gold") else "silver"])

static func reaction(who: String, id: String) -> String:
	var r: Dictionary = cfg()["residents"].get(who, {})
	for kind in ["loved", "liked", "disliked"]:
		if base_item(id) in r.get(kind, []):
			return kind
	return "neutral"

## What a present of `id` is worth. Better crops count for more when welcome; a household you robbed halves it.
static func gift_points(who: String, id: String, grudge: bool) -> int:
	var p := float(cfg()["points"][reaction(who, id)])
	if p > 0.0:
		p *= quality_mult(id) * (0.5 if grudge else 1.0)
	return int(round(p))

## Gives the present (the caller takes it out of the bag when ok). A household with a grudge only takes loved things.
## -> {ok, reaction, delta, line, forgiven (they stop holding your driving or crimes against you)}
func give(who: String, id: String, day: int, grudge: bool = false) -> Dictionary:
	var why := gift_refusal(who, day)
	if why != "":
		return {"ok": false, "line": why}
	var kind := reaction(who, id)
	if grudge and kind != "loved":
		return {"ok": false, "line": "%s: Keep it. I know what you did in my house." % who}
	var g: Dictionary = gifts.get(who, {})
	var n := int(g.get("n", 0)) if int(g.get("week", -1)) == week_of(day) else 0
	gifts[who] = {"day": day, "week": week_of(day), "n": n + 1}
	if not known.has(who):
		known[who] = {}
	known[who][base_item(id)] = kind
	var before := points_of(who)
	add(who, gift_points(who, id, grudge))
	var line: String = {"loved": "Oh! I love this. Thank you!", "liked": "That's kind of you. I like these.",
		"neutral": "Thank you, that's thoughtful.", "disliked": "Er... you shouldn't have. Really."}[kind]
	if grudge:
		line = "...I haven't forgotten. But this is lovely."
	return {"ok": true, "reaction": kind, "delta": points_of(who) - before, "line": "%s: %s" % [who, line],
		"forgiven": kind == "loved" or kind == "liked"}

## The next thank-you present owed ({hearts, items, line}), or {}.
func due_reward(who: String) -> Dictionary:
	for r in cfg()["residents"].get(who, {}).get("rewards", []):
		if hearts(who) >= int(r["hearts"]) and not (int(r["hearts"]) in claimed.get(who, [])):
			return r
	return {}

func claim(who: String, tier: int) -> void:
	if not claimed.has(who):
		claimed[who] = []
	if not (tier in claimed[who]):
		claimed[who].append(tier)

## From one heart on, a resident lets slip what they love.
func hint(who: String) -> String:
	if hearts(who) < 1 or not is_resident(who):
		return ""
	return String(cfg()["residents"][who]["hint"])

static func heart_text(n: int) -> String:
	return "%d/%d" % [n, int(cfg()["max_hearts"])]

func to_dict() -> Dictionary:
	return {"points": points.duplicate(), "greeted": greeted.duplicate(), "gifts": gifts.duplicate(true), "known": known.duplicate(true), "claimed": claimed.duplicate(true)}

func from_dict(d: Dictionary) -> void:
	points = {}
	for k in d.get("points", {}):
		points[String(k)] = clampi(int(d["points"][k]), 0, max_points())
	greeted = {}
	for k in d.get("greeted", {}):
		greeted[String(k)] = int(d["greeted"][k])
	gifts = {}
	for k in d.get("gifts", {}):
		var g: Dictionary = d["gifts"][k]
		gifts[String(k)] = {"day": int(g.get("day", -1)), "week": int(g.get("week", -1)), "n": int(g.get("n", 0))}
	known = (d.get("known", {}) as Dictionary).duplicate(true)
	claimed = {}
	for k in d.get("claimed", {}):
		claimed[String(k)] = []
		for t in d["claimed"][k]:
			claimed[String(k)].append(int(t))

# --- the gift list (pure layout so a test can hold it to the 640x360 screen) ---

const PANEL := Rect2(172, 34, 360, 292)
const ROWS := 9
const ROW_H := 23.0

static func row_rect(i: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(10, 62 + i * ROW_H), Vector2(PANEL.size.x - 20, ROW_H - 2))

static func row_at(p: Vector2, count: int) -> int:
	for i in mini(count, ROWS):
		if row_rect(i).has_point(p):
			return i
	return -1

## First visible entry so that the selected one stays on screen.
static func scroll_for(selected: int, count: int, top: int) -> int:
	var t := clampi(top, maxi(selected - ROWS + 1, 0), selected)
	return clampi(t, 0, maxi(count - ROWS, 0))

## Things that can be wrapped up: everything stackable in the bag (tools and gear stay yours), one line per item.
static func giftable(slots: Array, defs: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for s in slots:
		if s != null and int(defs.get(s.id, {}).get("stack", 99)) > 1 and not (s.id in out):
			out.append(String(s.id))
	return out
