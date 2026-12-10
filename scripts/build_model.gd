class_name BuildModel
extends RefCounted
## Pure build-mode rules: placement validity, cost, refund. Cells are Vector2i tile coords.

const PIECES := ["floor", "wall", "door", "fence", "roof", "lamp", "bed", "shop_counter", "shelf", "workbench", "tool_rack", "stove", "table", "anvil", "quench_tub",
	"court_floor", "turf", "ring_mat", "hoop", "goal", "punch_bag", "bleacher",
	"door_bolt", "kennel", "strongbox", "campfire"]
var defs: Dictionary
var placed: Dictionary = {}  # Vector2i -> piece id
var under: Dictionary = {}   # Vector2i -> floor or court surface kept beneath a piece of furniture
var bolts: Dictionary = {}   # Vector2i -> true: a bolt fitted on the door at that cell
var doused: Dictionary = {}  # Vector2i -> true: a campfire the rain has put out (saved as "|out", run 108)

func is_furniture(piece: String) -> bool:
	return defs.has(piece) and bool(defs[piece].get("furniture", false))

func is_flat(piece: String) -> bool:
	## Floors and playing surfaces: walked over, and furniture may stand on them.
	return piece == "floor" or (defs.has(piece) and bool(defs[piece].get("flat", false)))

func _init(d: Dictionary = {}) -> void:
	defs = d

func can_afford(piece: String, bag: Inventory) -> bool:
	if not defs.has(piece):
		return false
	for id in defs[piece].cost:
		if bag.count(id) < int(defs[piece].cost[id]):
			return false
	return true

func check(cell: Vector2i, piece: String, sdf: float, blocked: bool, bag: Inventory) -> String:
	## "" when placeable, else the reason (shown in red by the ghost).
	if not defs.has(piece):
		return "Unknown piece"
	if sdf < 0.9:
		return "Too close to water"
	if blocked:
		return "Something is in the way"
	if defs[piece].has("on"):   # a fitting: it goes on a piece that is already there
		if String(placed.get(cell, "")) != String(defs[piece]["on"]):
			return "Fit it on a %s" % String(defs[defs[piece]["on"]].name).to_lower()
		if bolts.has(cell):
			return "Already fitted"
	elif placed.has(cell) and not (is_furniture(piece) and is_flat(placed[cell])):
		return "Occupied"
	if not can_afford(piece, bag):
		return "Need materials"
	return ""

func place(cell: Vector2i, piece: String, sdf: float, blocked: bool, bag: Inventory) -> String:
	var why := check(cell, piece, sdf, blocked, bag)
	if why != "":
		return why
	for id in defs[piece].cost:
		bag.remove(id, int(defs[piece].cost[id]))
	if defs[piece].has("on"):
		bolts[cell] = true
		return ""
	if placed.has(cell):
		under[cell] = placed[cell]
	placed[cell] = piece
	doused.erase(cell)
	return ""

func remove_piece(cell: Vector2i, bag: Inventory) -> bool:
	## Demolish: refund half the cost (rounded down, at least 1 of the first material).
	if not placed.has(cell):
		return false
	var fitted := bolts.has(cell)   # the fitting comes off first, the door stays
	var piece: String = "door_bolt" if fitted else String(placed[cell])
	for id in defs[piece].cost:
		bag.add(id, maxi(1, int(defs[piece].cost[id]) / 2))
	if fitted:
		bolts.erase(cell)
		return true
	placed.erase(cell)
	doused.erase(cell)
	if under.has(cell):   # the floor under the furniture stays
		placed[cell] = under[cell]
		under.erase(cell)
	return true

func is_solid(cell: Vector2i) -> bool:
	return placed.has(cell) and bool(defs[placed[cell]].solid)

func to_dict() -> Dictionary:
	var out := {}
	for c in placed:
		out["%d,%d" % [c.x, c.y]] = String(placed[c]) + ("|" + String(under[c]) if under.has(c) else "") + ("|bolt" if bolts.has(c) else "") + ("|out" if doused.has(c) else "")
	return out

func from_dict(d: Dictionary) -> void:
	placed.clear()
	under.clear()
	bolts.clear()
	doused.clear()
	for k in d:
		var p: PackedStringArray = str(k).split(",")
		var v: PackedStringArray = str(d[k]).split("|")
		if p.size() == 2 and defs.has(v[0]):
			var c := Vector2i(int(p[0]), int(p[1]))
			placed[c] = v[0]
			if v.size() > 1 and is_flat(v[1]):
				under[c] = v[1]
			if v[v.size() - 1] == "bolt" and v[0] == "door":
				bolts[c] = true
			if v[v.size() - 1] == "out" and bool(defs[v[0]].get("fire", false)):
				doused[c] = true

# --- Blueprints and rooms -------------------------------------------------
const BLUEPRINTS := {
	"hut": {
		"name": "Small Hut",
		"cells": [
			[0, 0, "wall"], [1, 0, "wall"], [2, 0, "wall"],
			[0, 1, "wall"], [1, 1, "floor"], [2, 1, "wall"],
			[0, 2, "wall"], [1, 2, "door"], [2, 2, "wall"],
		],
	},
	"house": {
		"name": "Wood House",
		"cells": [
			[0, 0, "wall"], [1, 0, "wall"], [2, 0, "wall"], [3, 0, "wall"],
			[4, 0, "wall"], [0, 1, "wall"], [1, 1, "floor"], [2, 1, "floor"],
			[3, 1, "floor"], [4, 1, "wall"], [0, 2, "wall"], [1, 2, "floor"],
			[2, 2, "floor"], [3, 2, "floor"], [4, 2, "wall"], [0, 3, "wall"],
			[1, 3, "wall"], [2, 3, "door"], [3, 3, "wall"], [4, 3, "wall"],
		],
	},
	"pen": {
		"name": "Animal Pen",
		"cells": [
			[0, 0, "fence"], [1, 0, "fence"], [2, 0, "fence"], [3, 0, "fence"],
			[4, 0, "fence"], [5, 0, "fence"], [0, 1, "fence"], [5, 1, "fence"],
			[0, 2, "fence"], [5, 2, "fence"], [0, 3, "fence"], [5, 3, "fence"],
			[0, 4, "fence"], [1, 4, "fence"], [2, 4, "door"], [3, 4, "fence"],
			[4, 4, "fence"], [5, 4, "fence"],
		],
	},
	"court": {
		"name": "Home Court",
		"cells": [[2, 0, "hoop"], [0, 1, "court_floor"], [1, 1, "court_floor"], [2, 1, "court_floor"], [3, 1, "court_floor"], [0, 2, "court_floor"], [1, 2, "court_floor"], [2, 2, "court_floor"], [3, 2, "court_floor"], [0, 3, "court_floor"], [1, 3, "court_floor"], [2, 3, "court_floor"], [3, 3, "court_floor"], [0, 4, "bleacher"], [1, 4, "bleacher"]],
	},
	"pitch": {
		"name": "Backyard Pitch",
		"cells": [[2, 0, "goal"], [0, 1, "turf"], [1, 1, "turf"], [2, 1, "turf"], [3, 1, "turf"], [0, 2, "turf"], [1, 2, "turf"], [2, 2, "turf"], [3, 2, "turf"], [0, 3, "turf"], [1, 3, "turf"], [2, 3, "turf"], [3, 3, "turf"], [0, 4, "turf"], [1, 4, "turf"], [2, 4, "turf"], [3, 4, "turf"], [0, 5, "bleacher"], [1, 5, "bleacher"]],
	},
	"ring": {
		"name": "Training Ring",
		"cells": [[1, 0, "punch_bag"], [0, 1, "ring_mat"], [1, 1, "ring_mat"], [2, 1, "ring_mat"], [0, 2, "ring_mat"], [1, 2, "ring_mat"], [2, 2, "ring_mat"], [0, 3, "bleacher"], [1, 3, "bleacher"]],
	},
}
const BLUEPRINT_ORDER := ["hut", "house", "pen", "court", "pitch", "ring"]

static func next_blueprint(cur: String) -> String:
	return BLUEPRINT_ORDER[(BLUEPRINT_ORDER.find(cur) + 1) % BLUEPRINT_ORDER.size()]

func blueprint_cost(name: String) -> Dictionary:
	var total := {}
	for e in BLUEPRINTS[name].cells:
		for id in defs[e[2]].cost:
			total[id] = int(total.get(id, 0)) + int(defs[e[2]].cost[id])
	return total

func blueprint_short(name: String, bag: Inventory) -> String:
	## The first material you lack for a blueprint, as "12 wood" (how many it needs in all), or "".
	var cost := blueprint_cost(name)
	for id in cost:
		if bag.count(id) < int(cost[id]):
			return "%d %s" % [int(cost[id]), id]
	return ""

func cost_text(name: String) -> String:
	var parts: PackedStringArray = []
	var cost := blueprint_cost(name)
	for id in cost:
		parts.append("%d %s" % [int(cost[id]), id])
	return ", ".join(parts)

func stamp(name: String, origin: Vector2i, bag: Inventory) -> int:
	## Places every affordable, free piece of the blueprint (no water/blocked data here,
	## the view pre-checks); returns the number of pieces placed.
	var n := 0
	if not BLUEPRINTS.has(name):
		return 0
	for e in BLUEPRINTS[name].cells:
		var c := origin + Vector2i(int(e[0]), int(e[1]))
		if place(c, str(e[2]), 3.0, false, bag) == "":
			n += 1
	return n

func is_enclosed(cell: Vector2i, limit: int = 64) -> bool:
	## True when `cell` (a floor) is sealed by solid pieces/doors: flood fill over
	## non-solid, non-door cells that stays under `limit` tiles. Used to fade roofs/interior.
	var seen := {cell: true}
	var q := [cell]
	while not q.is_empty():
		var c: Vector2i = q.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if seen.has(n):
				continue
			if placed.has(n) and ((is_solid(n) and not is_furniture(placed[n])) or placed[n] == "door"):
				continue
			seen[n] = true
			if seen.size() > limit:
				return false
			q.append(n)
	return true
