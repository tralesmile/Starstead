class_name VenueLeague
extends RefCounted
## Pure neighbour league for the venues you build (data/venue_league.json). Each venue type has its own table:
## you and three named neighbours, three rounds, one fixture per match day. Your game score (0..1) is set against
## the rival's skill; the other two neighbours' match is simulated from a seed (type, season, round).

const YOU := "You"

static var _cache: Dictionary = {}

var state: Dictionary = {}   # type -> {"season", "round", "titles", "table": 4 rows of [P, W, D, L, Pts, margin]}

static func data() -> Dictionary:
	if _cache.is_empty():
		_cache = DataDB.load_json("venue_league")
	return _cache

static func _blank() -> Array:
	var t := []
	for i in 4:
		t.append([0, 0, 0, 0, 0, 0])
	return t

func _of(type: String) -> Dictionary:
	if not state.has(type):
		state[type] = {"season": 1, "round": 0, "titles": 0, "table": _blank()}
	return state[type]

func titles(type: String) -> int:
	return int(state.get(type, {}).get("titles", 0))

## 0 is you, 1..3 are the neighbours.
func name_of(type: String, i: int) -> String:
	return YOU if i == 0 else String(data()["types"][type]["rivals"][i - 1]["name"])

## Rivals sharpen after each title you take (capped, so a perfect game can always win).
func skill(type: String, i: int) -> float:
	var base := float(data()["types"][type]["rivals"][i - 1]["skill"])
	return minf(float(data()["max_skill"]), base + float(data()["sharpen"]) * titles(type))

func next_opponent(type: String) -> String:
	return name_of(type, int(state.get(type, {}).get("round", 0)) + 1)

## "win", "draw" or "loss" for the first side.
static func judge(a: float, b: float) -> String:
	var m := float(data()["margin"])
	if a - b > m + 0.0001:
		return "win"
	return "loss" if b - a > m + 0.0001 else "draw"

func _book(table: Array, a: int, b: int, pa: float, pb: float) -> String:
	var res := judge(pa, pb)
	for side in [[a, res, pa - pb], [b, {"win": "loss", "loss": "win", "draw": "draw"}[res], pb - pa]]:
		var row: Array = table[side[0]]
		row[0] += 1
		row[{"win": 1, "draw": 2, "loss": 3}[side[1]]] += 1
		row[4] += int(data()["win_points"]) if side[1] == "win" else (int(data()["draw_points"]) if side[1] == "draw" else 0)
		row[5] += roundi(float(side[2]) * 100.0)
	return res

## Table rows, best first: points, then winning margin, then you before the neighbours.
func standings(type: String) -> Array:
	var table: Array = _of(type)["table"]
	var order := [0, 1, 2, 3]
	order.sort_custom(func(a, b):
		if table[a][4] != table[b][4]:
			return table[a][4] > table[b][4]
		if table[a][5] != table[b][5]:
			return table[a][5] > table[b][5]
		return a < b)
	var out := []
	for i in order:
		var r: Array = table[i]
		out.append({"name": name_of(type, i), "you": i == 0, "p": r[0], "w": r[1], "d": r[2], "l": r[3], "pts": r[4]})
	return out

## Plays today's fixture with your score and returns everything the results card shows. After the last round the
## champion is named (and `prize` is yours if it is you), then a fresh season starts.
func play(type: String, score: float) -> Dictionary:
	var s := _of(type)
	var r := int(s["round"])
	var rival := r + 1
	var others := [1, 2, 3].filter(func(i): return i != rival)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s/%d/%d" % [type, int(s["season"]), r])
	var noise := float(data()["noise"])
	var theirs := skill(type, rival)
	var result := _book(s["table"], 0, rival, clampf(score, 0.0, 1.0), theirs)
	var pa := skill(type, others[0]) + rng.randf_range(-noise, noise) * 2.0
	var pb := skill(type, others[1]) + rng.randf_range(-noise, noise) * 2.0
	var other := _book(s["table"], others[0], others[1], pa, pb)
	var out := {"type": type, "season": int(s["season"]), "round": r + 1, "rival": name_of(type, rival), "result": result,
		"other": [name_of(type, others[0]), name_of(type, others[1]), other], "table": standings(type), "champion": "", "prize": 0}
	s["round"] = r + 1
	if s["round"] >= int(data()["rounds"]):
		out["champion"] = out["table"][0]["name"]
		if out["table"][0]["you"]:
			out["prize"] = int(data()["types"][type]["prize"])
			s["titles"] = int(s["titles"]) + 1
		s["season"] = int(s["season"]) + 1
		s["round"] = 0
		s["table"] = _blank()
	out["next"] = next_opponent(type)
	return out

func to_dict() -> Dictionary:
	return state.duplicate(true)

func from_dict(d: Dictionary) -> void:
	state = {}
	for type in d:
		if not data()["types"].has(type):
			continue
		var s := _of(String(type))
		s["season"] = maxi(1, int(d[type].get("season", 1)))
		s["round"] = clampi(int(d[type].get("round", 0)), 0, int(data()["rounds"]) - 1)
		s["titles"] = maxi(0, int(d[type].get("titles", 0)))
		var t: Array = d[type].get("table", [])
		for i in mini(4, t.size()):
			for k in mini(6, (t[i] as Array).size()):
				s["table"][i][k] = int(t[i][k])
