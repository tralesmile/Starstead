class_name BuildPalette
extends RefCounted
## Pure layout of the build palette window: every piece and blueprint in four rows, cell rects, hit test and
## keyboard movement. Cells are numbered in reading order (the "flat index").

const SECTIONS := [
	["Structure", false, ["floor", "wall", "door", "fence", "roof", "lamp", "door_bolt", "kennel", "strongbox"]],
	["Rooms", false, ["bed", "shop_counter", "shelf", "workbench", "tool_rack", "stove", "table", "anvil", "quench_tub"]],
	["Sports & Yard", false, ["court_floor", "turf", "ring_mat", "hoop", "goal", "punch_bag", "bleacher", "campfire"]],
	["Blueprints", true, ["hut", "house", "pen", "court", "pitch", "ring"]],
]
const SHORT := {"floor": "Floor", "wall": "Wall", "door": "Door", "fence": "Fence", "roof": "Roof", "lamp": "Lamp",
	"bed": "Bed", "shop_counter": "Counter", "shelf": "Shelf", "workbench": "Workbench", "tool_rack": "Tool Rack",
	"stove": "Stove", "table": "Table", "anvil": "Anvil", "quench_tub": "Tub",
	"court_floor": "Court", "turf": "Turf", "ring_mat": "Gym Mat", "hoop": "Hoop", "goal": "Goal",
	"punch_bag": "Punch Bag", "bleacher": "Bleacher",
	"door_bolt": "Door Bolt", "kennel": "Kennel", "strongbox": "Strongbox", "campfire": "Campfire"}
const BP_SHORT := {"hut": "Hut", "house": "House", "pen": "Pen", "court": "Court", "pitch": "Pitch", "ring": "Ring"}

const SCREEN := Vector2(640, 360)
const WINDOW := Rect2(40, 24, 560, 312)
const CELL := Vector2(58, 48)
const GAP := 3.0
const LEFT := 47.0
const FIRST_Y := 50.0      # top of the first section's heading
const HEAD_H := 11.0
const SECTION_H := 62.0
const FOOTER_Y := 300.0    # top of the footer strip
const NAME_SIZE := 8

static func entries() -> Array:
	## [{id, bp, row, col}] in reading order.
	var out := []
	for row in SECTIONS.size():
		var ids: Array = SECTIONS[row][2]
		for col in ids.size():
			out.append({"id": ids[col], "bp": SECTIONS[row][1], "row": row, "col": col})
	return out

static func count() -> int:
	var n := 0
	for s in SECTIONS:
		n += (s[2] as Array).size()
	return n

static func row_start(row: int) -> int:
	var n := 0
	for r in row:
		n += (SECTIONS[r][2] as Array).size()
	return n

static func index_of(id: String, bp: bool) -> int:
	var all := entries()
	for i in all.size():
		if all[i]["id"] == id and all[i]["bp"] == bp:
			return i
	return 0

static func short_name(id: String, bp: bool) -> String:
	return String((BP_SHORT if bp else SHORT).get(id, id.capitalize()))

static func heading_pos(row: int) -> Vector2:
	return Vector2(LEFT, FIRST_Y + row * SECTION_H)

static func cell_rect(i: int) -> Rect2:
	var e: Dictionary = entries()[i]
	return Rect2(heading_pos(e["row"]) + Vector2(e["col"] * (CELL.x + GAP), HEAD_H), CELL)

static func index_at(p: Vector2) -> int:
	for i in count():
		if cell_rect(i).has_point(p):
			return i
	return -1

static func move(i: int, dir: Vector2i, want_col: int = -1) -> int:
	## Left/right walk the reading order (the end of a row leads into the next). Up/down change row and keep the
	## column `want_col` (the one you last chose), stopping at the end of a shorter row. Both wrap around.
	if dir.x != 0:
		return posmod(i + signi(dir.x), count())
	if dir.y == 0:
		return i
	var e: Dictionary = entries()[i]
	var row := posmod(int(e["row"]) + signi(dir.y), SECTIONS.size())
	var col: int = want_col if want_col >= 0 else int(e["col"])
	return row_start(row) + mini(col, (SECTIONS[row][2] as Array).size() - 1)

const RECENT := 3

## The last picks, newest first, without repeats.
static func push_recent(list: Array, id: String, bp: bool) -> Array:
	var out := [{"id": id, "bp": bp}]
	for e in list:
		if out.size() < RECENT and not (e["id"] == id and e["bp"] == bp):
			out.append(e)
	return out

## The "Recent" cells sit at the right end of the blueprint row.
static func recent_rect(i: int) -> Rect2:
	var row := SECTIONS.size() - 1
	var col := (SECTIONS[row][2] as Array).size() + i
	return Rect2(heading_pos(row) + Vector2(col * (CELL.x + GAP) + 6.0, HEAD_H), CELL)

static func recent_at(p: Vector2, n: int) -> int:
	for i in n:
		if recent_rect(i).has_point(p):
			return i
	return -1

static func fit(size: Vector2, box: Rect2) -> Rect2:
	## A sprite of `size` centred in `box`, shrunk to fit but never enlarged, on whole pixels.
	var k := minf(1.0, minf(box.size.x / maxf(size.x, 1.0), box.size.y / maxf(size.y, 1.0)))
	var s := (size * k).round()
	return Rect2((box.position + (box.size - s) * 0.5).round(), s)
