class_name HomeUpgrades
extends RefCounted
## Pure money sink: the Town Hall builder sells farmhouse upgrades in tiers (data/home_upgrades.json).
## Effects: bag slots, kitchen energy multiplier, cellar sell multiplier. Later tiers also take metal bars
## from the bag (data "bars", one dictionary per tier), so the mine and forge feed the house.

var defs: Dictionary
var levels: Dictionary = {}   # id -> tier owned (0..costs.size())

func _init(d: Dictionary = {}) -> void:
	defs = d if not d.is_empty() else DataDB.load_json("home_upgrades")

func ids() -> Array:
	return defs.keys()

func max_level(id: String) -> int:
	return Array(defs[id]["costs"]).size()

func level(id: String) -> int:
	return int(levels.get(id, 0))

func next_cost(id: String) -> int:
	var l := level(id)
	return -1 if l >= max_level(id) else int(defs[id]["costs"][l])

func next_bars(id: String) -> Dictionary:
	## {item: count} the next tier needs besides cash ({} when none).
	var l := level(id)
	var list: Array = defs[id].get("bars", [])
	return {} if l >= max_level(id) or l >= list.size() else list[l]

func bars_text(id: String, bag: Inventory) -> String:
	## "4 copper bar (you have 1)", or "" when the tier takes no bars.
	var parts: Array[String] = []
	var need := next_bars(id)
	for item in need:
		parts.append("%d %s (you have %d)" % [int(need[item]), String(item).replace("_", " "), bag.count(item)])
	return ", ".join(parts)

func value(id: String) -> float:
	var l := level(id)
	return float(defs[id]["base"]) if l == 0 else float(defs[id]["values"][l - 1])

func can_buy(id: String, cash: int, bag: Inventory = null) -> String:
	## "" when buyable, else "maxed", "cash", "bars" or "unknown". Without a bag only cash is checked.
	if not defs.has(id):
		return "unknown"
	if level(id) >= max_level(id):
		return "maxed"
	if cash < next_cost(id):
		return "cash"
	if bag != null:
		var need := next_bars(id)
		for item in need:
			if bag.count(item) < int(need[item]):
				return "bars"
	return ""

func buy(id: String, cash: int, bag: Inventory = null) -> Dictionary:
	var why := can_buy(id, cash, bag)
	if why != "":
		return {"ok": false, "why": why, "cash": cash}
	var cost := next_cost(id)
	if bag != null:
		var need := next_bars(id)
		for item in need:
			bag.remove(item, int(need[item]))
	levels[id] = level(id) + 1
	return {"ok": true, "why": "", "cash": cash - cost, "level": level(id)}

const DECOR := {   # id -> [sheet column, centre of the sprite in room px, lies on the floor]
	"bag": [0, Vector2(112, -22), false],
	"kitchen": [1, Vector2(176, -24), false],
	"cellar": [2, Vector2(240, 144), true],
}

func decor() -> Array:
	## What the farmhouse shows for the tiers built: [{id, frame, pos, floor}] (frame into int_upgrades.png, 3x2).
	var out: Array = []
	for id in DECOR:
		if level(id) > 0:
			var d: Array = DECOR[id]
			out.append({"id": id, "frame": (mini(level(id), 2) - 1) * 3 + int(d[0]), "pos": d[1], "floor": d[2]})
	return out

func bag_slots() -> int:
	return int(value("bag"))

func eat_mult() -> float:
	return value("kitchen")

func sell_mult() -> float:
	return value("cellar")

func total_spent() -> int:
	var t := 0
	for id in defs:
		for i in level(id):
			t += int(defs[id]["costs"][i])
	return t

func label(id: String) -> String:
	## "Pack straps  2/2  (50 slots)"
	var d: Dictionary = defs[id]
	return "%s  %d/%d  (%s)" % [d["name"], level(id), max_level(id), String(d["fmt"]) % (int(value(id)) if String(d["fmt"]).contains("%d") else value(id))]

func to_dict() -> Dictionary:
	return levels.duplicate()

func from_dict(d: Dictionary) -> void:
	levels = {}
	for k in d:
		if defs.has(str(k)):
			levels[str(k)] = clampi(int(d[k]), 0, max_level(str(k)))
