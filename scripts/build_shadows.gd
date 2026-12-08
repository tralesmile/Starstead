class_name BuildShadows
extends Node2D
## Ground shadows for everything you build: a contact strip that seats each piece and a sun-cast shape on the side
## away from the sun. One node draws them all; shapes() is pure so overlaps and sun side can be tested.

const SOLID_WALL := ["wall", "door"]
const FURNITURE := ["bed", "shop_counter", "shelf", "workbench", "tool_rack", "stove", "table", "anvil", "quench_tub",
	"kennel", "strongbox", "punch_bag", "bleacher", "hoop"]
const INK := Color(0.04, 0.07, 0.14)

var placed: Dictionary = {}
var minutes := 360.0
var _hash := 0

func _init() -> void:
	z_index = -3
	add_to_group("building_shadows")

func set_sun(mins: float) -> void:
	if absf(mins - minutes) < 4.0:
		return
	minutes = mins
	queue_redraw()

func _process(_d: float) -> void:
	var h := placed.hash()
	if h != _hash:
		_hash = h
		queue_redraw()

## Polygons in world pixels for one piece at `cell`.
static func shapes(pieces: Dictionary, cell: Vector2i, mins: float) -> Array:
	var kind := String(pieces.get(cell, ""))
	var o := Vector2(cell) * 32.0
	var out := []
	if kind in SOLID_WALL:
		var d := BuildingShadow.reach(mins, 90.0)
		var s := int(signf(d))
		out.append(PackedVector2Array([o + Vector2(0, 28), o + Vector2(32, 28), o + Vector2(32, 37), o + Vector2(0, 37)]))
		if not (String(pieces.get(cell + Vector2i(s, 0), "")) in SOLID_WALL):
			var edge := 32.0 if s > 0 else 0.0
			out.append(PackedVector2Array([o + Vector2(edge, 4), o + Vector2(edge + d, 16), o + Vector2(edge + d, 32), o + Vector2(edge, 37)]))
	elif kind == "fence":
		var d := BuildingShadow.reach(mins, 44.0)
		out.append(PackedVector2Array([o + Vector2(2, 29), o + Vector2(30, 29), o + Vector2(30 + d * 0.5, 36), o + Vector2(2 + d * 0.5, 36)]))
	elif kind == "lamp":
		var d := BuildingShadow.reach(mins, 130.0)
		var s := signf(d)
		out.append(PackedVector2Array([o + Vector2(16, 28), o + Vector2(16 + d, 31), o + Vector2(16 + d + 5.0 * s, 35), o + Vector2(16 + d, 37), o + Vector2(16, 34)]))
		out.append(PackedVector2Array([o + Vector2(10, 29), o + Vector2(22, 29), o + Vector2(24, 32), o + Vector2(22, 35), o + Vector2(10, 35), o + Vector2(8, 32)]))
	elif kind in FURNITURE:
		var d := BuildingShadow.reach(mins, 50.0) * 0.8
		var l := 3.0 + minf(d, 0.0)
		var r := 29.0 + maxf(d, 0.0)
		out.append(PackedVector2Array([o + Vector2(l + 4, 25), o + Vector2(r - 4, 25), o + Vector2(r, 30), o + Vector2(r - 4, 35), o + Vector2(l + 4, 35), o + Vector2(l, 30)]))
	return out

func _draw() -> void:
	var ink := INK
	ink.a = BuildingShadow.ALPHA * ShadowMath.strength(minutes) * 0.85
	var soft := ink
	soft.a *= 0.45
	for c in placed:
		if String(placed[c]) in SOLID_WALL:   # a second, fainter step below the foot gives the strip a soft edge
			draw_rect(Rect2(Vector2(c) * 32.0 + Vector2(0, 37), Vector2(32, 3)), soft)
		for poly in shapes(placed, c, minutes):
			draw_colored_polygon(poly, ink)
