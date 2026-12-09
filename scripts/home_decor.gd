class_name HomeDecor
extends RefCounted
## Pure rules of decorating the farmhouse: what fits where, what you own, and how comfortable the home is.
## A comfortable home gives "rested" energy after a night's sleep. Catalogue: data/decor.json.

const WALL_ROW := -1
const WALL_BLOCKED := [2, 4, 6, 8]   # windows, the stovepipe and tall furniture against the back wall
const TIERS := [[0, "Bare", 0], [8, "Homely", 6], [18, "Cosy", 12], [30, "Grand", 20]]  # comfort, name, rested

var placed: Array = []   # {id, cell: Vector2i}; wall pieces use cell.y = WALL_ROW
var owned: Dictionary = {}   # id -> bought and not standing anywhere

static var _catalog: Array = []

static func catalog() -> Array:
	if _catalog.is_empty():
		_catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/decor.json"))
	return _catalog

static func def(id: String) -> Dictionary:
	for d in catalog():
		if d["id"] == id:
			return d
	return {}

static func cells(id: String, at: Vector2i) -> Array[Vector2i]:
	var d := def(id)
	var out: Array[Vector2i] = []
	for y in int(d.get("h", 1)):
		for x in int(d.get("w", 1)):
			out.append(at + Vector2i(x, y))
	return out

static func _furniture_cells(f: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for y in (f["size"] as Vector2i).y:
		for x in (f["size"] as Vector2i).x:
			out.append((f["cell"] as Vector2i) + Vector2i(x, y))
	return out

## Cells taken by the layer `kind` ("solid" or "rug"), from the room's own furniture and your pieces.
func _taken(layout: Dictionary, kind: String) -> Dictionary:
	var out := {}
	for f in layout["furniture"]:
		if bool(f["solid"]) == (kind == "solid"):
			for c in _furniture_cells(f):
				out[c] = true
	for p in placed:
		if String(def(p["id"]).get("kind", "")) == kind:
			for c in cells(p["id"], p["cell"]):
				out[c] = true
	return out

## "" when the piece may stand there, else "wall", "room", "taken", "door" or "blocks".
func why_not(layout: Dictionary, id: String, at: Vector2i) -> String:
	var d := def(id)
	if d.is_empty():
		return "room"
	var w := int(layout["w"])
	var h := int(layout["h"])
	if d["kind"] == "wall":
		if at.y != WALL_ROW or at.x < 0 or at.x >= w or at.x in WALL_BLOCKED:
			return "wall"
		for p in placed:
			if p["cell"] == at:
				return "taken"
		return ""
	var taken := _taken(layout, String(d["kind"]))
	for c in cells(id, at):
		if c.x < 0 or c.y < 0 or c.x >= w or c.y >= h:
			return "room"
		if taken.has(c):
			return "taken"
	if d["kind"] == "solid":
		var door := Vector2i(int(layout["door_x"]), h - 1)
		for c in cells(id, at):
			if c == door or c == door + Vector2i.UP:
				return "door"
		var solid := taken.duplicate()
		for c in cells(id, at):
			solid[c] = true
		if not _reachable_all(layout, solid, door):
			return "blocks"
	return ""

## Every bed, stove, chest and your own pieces can still be walked up to from the door.
func _reachable_all(layout: Dictionary, solid: Dictionary, door: Vector2i) -> bool:
	var seen := {door: true}
	var todo: Array = [door]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		for s in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + s
			if n.x >= 0 and n.y >= 0 and n.x < int(layout["w"]) and n.y < int(layout["h"]) and not solid.has(n) and not seen.has(n):
				seen[n] = true
				todo.append(n)
	for f in layout["furniture"]:
		if String(f["action"]) == "":
			continue
		var ok := false
		for c in _furniture_cells(f):
			for s in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				ok = ok or seen.has(c + s)
		if not ok:
			return false
	return true

## Whether a gift piece (festival trophy shelf) is shown in the piece list: only once you own or have hung it.
func listed(id: String) -> bool:
	if not bool(def(id).get("gift", false)):
		return true
	if int(owned.get(id, 0)) > 0:
		return true
	return placed.any(func(p: Dictionary) -> bool: return p["id"] == id)

## Hands over a gift piece once (the caller remembers it was given). True when it was added.
func give(id: String) -> bool:
	if def(id).is_empty() or listed(id):
		return false
	owned[id] = 1
	return true

## Sprite to draw for a piece: the trophy shelf shows one cup per festival game with a best score.
static func sprite_for(id: String, cups: int) -> String:
	if id == "trophy_shelf":
		return "decor_trophy_%d" % clampi(cups, 0, 4)
	return String(def(id).get("sprite", ""))

## Money and wood still needed: free when you own one.
func cost(id: String) -> Dictionary:
	if int(owned.get(id, 0)) > 0:
		return {"money": 0, "wood": 0}
	var d := def(id)
	return {"money": int(d.get("price", 0)), "wood": int(d.get("wood", 0))}

## {ok, why, money}: takes the wood from the bag; the caller takes the money.
func place(layout: Dictionary, id: String, at: Vector2i, bag: Inventory, money: int) -> Dictionary:
	var why := why_not(layout, id, at)
	if why != "":
		return {"ok": false, "why": why, "money": 0}
	var c := cost(id)
	if money < int(c["money"]):
		return {"ok": false, "why": "money", "money": 0}
	if bag.count("wood") < int(c["wood"]):
		return {"ok": false, "why": "wood", "money": 0}
	if int(owned.get(id, 0)) > 0:
		owned[id] = int(owned[id]) - 1
		if owned[id] <= 0:
			owned.erase(id)
	elif int(c["wood"]) > 0:
		bag.remove("wood", int(c["wood"]))
	placed.append({"id": id, "cell": at})
	return {"ok": true, "why": "", "money": int(c["money"])}

## Index of the piece covering a cell (solid pieces before the rugs under them), or -1.
func at_cell(cell: Vector2i) -> int:
	var found := -1
	for i in placed.size():
		if cell in cells(placed[i]["id"], placed[i]["cell"]):
			if found < 0 or def(placed[i]["id"])["kind"] != "rug":
				found = i
	return found

## Picks a piece up into your stock; "" when there was none.
func pick_up(cell: Vector2i) -> String:
	var i := at_cell(cell)
	if i < 0:
		return ""
	var id: String = placed[i]["id"]
	placed.remove_at(i)
	owned[id] = int(owned.get(id, 0)) + 1
	return id

## The first of each piece counts fully, repeats count half: variety makes a home.
func comfort() -> int:
	var seen := {}
	var total := 0
	for p in placed:
		var c := int(def(p["id"]).get("comfort", 0))
		total += c / 2 if seen.has(p["id"]) else c
		seen[p["id"]] = true
	return total

static func tier_of(points: int) -> int:
	var t := 0
	for i in TIERS.size():
		if points >= int(TIERS[i][0]):
			t = i
	return t

func rested_bonus() -> int:
	return int(TIERS[tier_of(comfort())][2])

func tier_name() -> String:
	return String(TIERS[tier_of(comfort())][1])

## The room layout with your solid pieces added, for collision.
func solid_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for p in placed:
		var d := def(p["id"])
		if d.get("kind", "") == "solid":
			out.append(Rect2(Vector2(p["cell"]) * 32.0, Vector2(int(d["w"]), int(d["h"])) * 32.0))
	return out

func to_dict() -> Dictionary:
	var list: Array = []
	for p in placed:
		list.append({"id": p["id"], "x": p["cell"].x, "y": p["cell"].y})
	return {"placed": list, "owned": owned.duplicate()}

func from_dict(d: Dictionary) -> void:
	placed.clear()
	owned.clear()
	for p in d.get("placed", []):
		if not def(String(p["id"])).is_empty():
			placed.append({"id": String(p["id"]), "cell": Vector2i(int(p["x"]), int(p["y"]))})
	var o: Dictionary = d.get("owned", {})
	for k in o:
		if int(o[k]) > 0:
			owned[String(k)] = int(o[k])
