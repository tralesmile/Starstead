class_name Commute
extends RefCounted
## Pure daily commutes of the named Port Halden residents (data/commutes.json on top of data/households.json).
## Where somebody is depends only on the clock, and every trip fits inside that routine's "away" window,
## so nobody is ever both in their house (Household.present) and out in the street.

const GREET_REACH := 40.0

static var _cfg: Dictionary = {}
static var _legs: Dictionary = {}
static var _grid: AStarGrid2D

static func cfg() -> Dictionary:
	if _cfg.is_empty():
		_cfg = DataDB.load_json("commutes")
	return _cfg

static func hours_per_cell() -> float:
	return 32.0 / float(cfg()["speed_px"]) * GameClock.GAME_MIN_PER_REAL_SEC / 60.0

static func place_cell(id: String) -> Vector2i:
	## The door of a building, or a named open-air spot.
	for b in CityModel.buildings():
		if b["id"] == id:
			return b["door"]
	var p: Array = cfg()["places"][id]["cell"]
	return Vector2i(int(p[0]), int(p[1]))

static func place_name(id: String) -> String:
	if cfg()["places"].has(id):
		return String(cfg()["places"][id]["name"])
	for b in CityModel.buildings():
		if b["id"] == id:
			return String(b["name"])
	return id

static func away_window(routine: String) -> Vector2:
	## (from, to) of the routine's "away" hours; (-1,-1) for people who stay in.
	for e in Household.cfg()["routines"].get(Household.routine_key(routine), []):
		if String(e["state"]) == "away":
			return Vector2(float(e["from"]), float(e["to"]))
	return Vector2(-1, -1)

static func route(from_id: String, to_id: String) -> Array[Vector2i]:
	if _grid == null:
		_grid = CityFolk.build_grid(CityFolk.blocked_cells())
	return CityFolk.route(_grid, place_cell(from_id), place_cell(to_id))

static func _walk(t0: float, from_id: String, to_id: String, purpose: String) -> Dictionary:
	var path := route(from_id, to_id)
	return {"kind": "walk", "t0": t0, "t1": t0 + maxf(path.size() - 1, 1) * hours_per_cell(), "path": path, "from": from_id, "dest": to_id, "purpose": purpose}

static func _stay(t0: float, t1: float, at: String, purpose: String) -> Dictionary:
	## Indoors (unseen) at a building; at an open-air place they stay in sight.
	return {"kind": "play" if cfg()["places"].has(at) else "inside", "t0": t0, "t1": t1, "path": [place_cell(at)] as Array[Vector2i], "dest": at, "purpose": purpose}

static func legs(home: String, member: Dictionary) -> Array:
	## The day's legs in order: {kind: walk|inside|play, t0, t1, path, dest, purpose: work|lunch|back|play|out|home}.
	var who := String(member["name"])
	var weekend := Household.is_weekend(Household.today)
	var key := "%s/%s/%s" % [home, who, "we" if weekend else "wd"]
	if _legs.has(key):
		return _legs[key]
	var out: Array = []
	var routine := String(member["routine"])
	var win := away_window(routine)
	var plan: Dictionary = cfg()["residents"].get(who, {})
	if win.x >= 0.0 and not plan.is_empty():
		var dest := String(plan.get("weekend", plan["to"]) if weekend else plan["to"])
		var delay := float(plan["delay"])
		var purpose := "play" if routine == "kid" else ("out" if routine == "nightowl" else ("dayoff" if weekend else "work"))
		var first := _walk(win.x + delay, home, dest, purpose)
		out.append(first)
		var at: float = first["t1"]
		var lunch: Dictionary = cfg()["lunch"]
		if routine == "worker" and not weekend and dest != String(lunch["place"]):
			var go := _walk(float(lunch["from"]) + delay, dest, String(lunch["place"]), "lunch")
			var back := _walk(float(lunch["to"]) + delay, String(lunch["place"]), dest, "back")
			out.append(_stay(at, go["t0"], dest, purpose))
			out.append(go)
			out.append(_stay(go["t1"], back["t0"], String(lunch["place"]), "lunch"))
			out.append(back)
			at = back["t1"]
		var home_walk := _walk(0.0, dest, home, "home")
		var dur: float = home_walk["t1"]
		var arrive := win.y - 0.02 - delay   # indoors again before the routine says they are in
		home_walk["t0"] = arrive - dur
		home_walk["t1"] = arrive
		out.append(_stay(at, home_walk["t0"], dest, purpose))
		out.append(home_walk)
	_legs[key] = out
	return out

static func along(path: Array[Vector2i], k: float, lane: float = 0.0) -> Dictionary:
	## Pixel position and heading a fraction k (0..1) of the way along a cell path.
	var n := path.size()
	if n == 1:
		return {"pos": CityFolk.cell_px(path[0], lane), "dir": Vector2.ZERO}
	var f := clampf(k, 0.0, 1.0) * (n - 1)
	var i := mini(int(f), n - 2)
	var a := CityFolk.cell_px(path[i], lane)
	var b := CityFolk.cell_px(path[i + 1], lane)
	return {"pos": a.lerp(b, f - i), "dir": b - a}

static func lane_of(who: String) -> float:
	return float(absi(hash(who)) % 5 - 2) * 0.4

static func where(home: String, member: Dictionary, hour: float) -> Dictionary:
	## {state: home|walk|play|inside|away, pos, dir, dest, purpose}. Only walk and play are visible outside.
	var h := fposmod(hour, 24.0)
	var none := {"state": "home", "pos": Vector2.ZERO, "dir": Vector2.ZERO, "dest": "", "purpose": ""}
	if Household.state_at(String(member["routine"]), h) != "away":
		return none
	for l in legs(home, member):
		if h >= float(l["t0"]) and h < float(l["t1"]):
			var k := (h - float(l["t0"])) / (float(l["t1"]) - float(l["t0"]))
			var p := along(l["path"], k, lane_of(String(member["name"])))
			var at: Vector2 = p["pos"]
			at += play_offset(String(member["name"])) * spread(l, k)
			return {"state": l["kind"], "pos": at, "dir": p["dir"], "dest": l["dest"], "purpose": l["purpose"]}
	none["state"] = "away"   # on the doorstep: just about to leave, or just gone in
	return none

## Where each person stands at an open-air place, so a crowd (and its name tags) never piles up on one spot.
const PLAY_SLOTS := [Vector2(0, 0), Vector2(-44, -24), Vector2(52, -44), Vector2(-48, -70), Vector2(40, -80), Vector2(0, -46), Vector2(-60, -48)]

static func play_offset(who: String) -> Vector2:
	var i: int = cfg()["residents"].keys().find(who)
	return PLAY_SLOTS[maxi(i, 0) % PLAY_SLOTS.size()]

static func spread(leg: Dictionary, k: float) -> float:
	## 0..1 of the standing offset: full while at an open-air place, eased in and out over the walk's end next to it.
	if leg["kind"] == "play":
		return 1.0
	if leg["kind"] != "walk":
		return 0.0
	var span := clampf(8.0 / maxf((leg["path"] as Array).size() - 1, 1), 0.05, 1.0)   # the last eight cells
	var s := 0.0
	if cfg()["places"].has(leg["dest"]):
		s = clampf((k - (1.0 - span)) / span, 0.0, 1.0)
	if cfg()["places"].has(leg.get("from", "")):
		s = maxf(s, clampf((span - k) / span, 0.0, 1.0))
	return s

static func outside(hour: float) -> Array:
	## Everyone visible in the street now: where() plus {name, home, outfit}.
	var out: Array = []
	for home in Household.cfg()["homes"]:
		for m in Household.members(home):
			var w := where(home, m, hour)
			if w["state"] == "walk" or w["state"] == "play":
				w["name"] = String(m["name"])
				w["home"] = String(home)
				w["outfit"] = String(m["outfit"])
				out.append(w)
	return out

static func nearest(people: Array, from: Vector2, reach: float = GREET_REACH) -> Dictionary:
	var best: Dictionary = {}
	var d := reach
	for p in people:
		var l := from.distance_to(p["pos"])
		if l <= d:
			d = l
			best = p
	return best

static func title(who: String) -> String:
	return who.substr(0, 1).to_upper() + who.substr(1)

static func tag(w: Dictionary) -> String:
	if w["state"] == "play":
		return "%s (%s)" % [title(w["name"]), "day off" if w["purpose"] == "dayoff" else "playing"]
	return "%s > %s" % [title(w["name"]), "home" if w["purpose"] == "home" else place_name(w["dest"])]

static func going(w: Dictionary) -> String:
	if w["state"] == "play":
		return "Nothing beats a free afternoon." if w["purpose"] == "dayoff" else "I'm playing here until home time!"
	var to := place_name(w["dest"])
	if not to.begins_with("the "):
		to = "the " + to.to_lower()
	match String(w["purpose"]):
		"home": return "Long day. I'm heading home."
		"lunch": return "Lunch at %s!" % to
		"back": return "Lunch is over, back to %s." % to
		"play": return "I'm off to %s to play!" % to
		"out": return "Late one tonight, off to %s." % to
		"dayoff": return "No work today, I'm off to %s." % to
	return "Off to work at %s." % to

static func greeting(w: Dictionary, grudge: bool) -> String:
	if grudge:
		return "%s: You! I know it was you in my house. Stay away." % title(w["name"])
	return "%s: Hi! %s" % [title(w["name"]), going(w)]
