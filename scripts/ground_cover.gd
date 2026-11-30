class_name GroundCover
extends RefCounted
## Pure rules for loose ground decor (flowers, grass tufts): which cells are covered by tilled soil or a
## player-built piece, and which cells a decor sprite's art sits on. Decor hides while any of them is covered.

const OPEN_PIECES := ["fence", "lamp"]   # thin posts: the meadow keeps growing round them
const INSET := 2.0                       # a spill of 1-2 px over a cell edge does not count
const FLOWER_ART := Rect2(-5, -13, 10, 14)   # opaque pixels relative to the sprite's position
const TUFT_ART := Rect2(-6, -5, 13, 12)

static func covered_cells(soil: Dictionary, placed: Dictionary) -> Dictionary:
	var out := {}
	for c in soil:
		out[c] = true
	for c in placed:
		if not (String(placed[c]) in OPEN_PIECES):
			out[c] = true
	return out

static func cells_under(pos: Vector2, art: Rect2) -> Array[Vector2i]:
	var r := Rect2(pos + art.position, art.size).grow(-INSET)
	var out: Array[Vector2i] = []
	for y in range(floori(r.position.y / 32.0), floori((r.end.y - 0.001) / 32.0) + 1):
		for x in range(floori(r.position.x / 32.0), floori((r.end.x - 0.001) / 32.0) + 1):
			out.append(Vector2i(x, y))
	return out

static func is_hidden(cells: Array, covered: Dictionary) -> bool:
	for c in cells:
		if covered.has(c):
			return true
	return false

static func changed(before: Dictionary, after: Dictionary) -> Array:
	## Cells that became covered or came clear.
	var out: Array = []
	for c in after:
		if not before.has(c):
			out.append(c)
	for c in before:
		if not after.has(c):
			out.append(c)
	return out
