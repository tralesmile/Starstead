class_name BridgeView
extends Node2D
## The homestead plank bridge (cells in WorldGen.bridge): planks across the road, a dark-outlined edge beam and
## railing posts where the deck meets open water, a shadow on the water south-east of it (light from top-left).

const WOOD := [Color(0.62, 0.43, 0.24), Color(0.56, 0.38, 0.21), Color(0.67, 0.48, 0.27)]
const SEAM := Color(0.27, 0.16, 0.09)
const LIT := Color(0.80, 0.62, 0.38)
const OUTLINE := Color(0.14, 0.08, 0.05)

var gen: WorldGen

func setup(g: WorldGen) -> void:
	gen = g
	z_index = -9
	queue_redraw()

static func centre_px(x_px: float) -> float:
	## The smooth line down the middle of the deck (the road's own sine, through the middle of its cells).
	return (32.0 + sin(x_px / 32.0 * 0.2 - 0.1) * 3.0 + 0.5) * 32.0

static func spans(g: WorldGen) -> Array[Vector2i]:
	## Runs of columns where the deck really is over water or its stony edge: Vector2i(first, last).
	var cols: Array = []
	for c in g.bridge:
		if g.sdf_at(c.x, c.y) < 0.3 and not (c.x in cols):
			cols.append(c.x)
	cols.sort()
	var out: Array[Vector2i] = []
	for x in cols:
		if not out.is_empty() and x - out[-1].y <= 2:
			out[-1] = Vector2i(out[-1].x, x)
		else:
			out.append(Vector2i(x, x))
	return out

const HALF := 40.0   # half the deck's width in px

func _draw() -> void:
	for sp in spans(gen):
		var x0 := sp.x * 32 - 12
		var x1 := (sp.y + 1) * 32 + 12
		var x := x0
		while x < x1:   # shadow and the south face first, so the deck sits on top of them
			var y := snappedf(centre_px(x + 4.0), 2.0)
			draw_rect(Rect2(x + 5, y + HALF, 8, 13), Color(0.02, 0.10, 0.14, 0.30))
			draw_rect(Rect2(x, y + HALF, 8, 7), OUTLINE)
			draw_rect(Rect2(x, y + HALF, 8, 5), SEAM)
			x += 8
		x = x0
		var i := 0
		while x < x1:
			var y := snappedf(centre_px(x + 4.0), 2.0)
			var k := posmod(i * 7 + i / 3, 3)
			var jut := float(posmod(i * 5, 3))   # uneven plank ends
			draw_rect(Rect2(x, y - HALF - jut - 1, 8, HALF * 2.0 + jut + 2), OUTLINE)
			draw_rect(Rect2(x, y - HALF - jut, 8, HALF * 2.0 + jut), WOOD[k])
			draw_rect(Rect2(x, y - HALF - jut, 1, HALF * 2.0 + jut), SEAM)
			draw_rect(Rect2(x + 1, y - HALF - jut, 1, HALF * 2.0 + jut), (WOOD[k] as Color).lightened(0.14))
			draw_rect(Rect2(x + 4, y - 24 + posmod(i * 11, 44), 1, 5), (WOOD[k] as Color).darkened(0.18))
			for side in [-HALF + 2.0, HALF - 8.0]:   # edge beams, lit on top
				draw_rect(Rect2(x, y + side - 1, 8, 8), OUTLINE)
				draw_rect(Rect2(x, y + side, 8, 6), (WOOD[1] as Color).darkened(0.1))
				draw_rect(Rect2(x, y + side, 8, 2), LIT)
			x += 8
			i += 1
		x = x0
		while x <= x1 - 8:   # railing posts and a sagging rope along both sides
			var next := mini(x + 48, x1 - 8)
			for side in [-HALF + 4.0, HALF - 6.0]:
				var a := Vector2(x + 4, snappedf(centre_px(x + 4.0), 2.0) + side - 9)
				if next > x:
					var b := Vector2(next + 4, snappedf(centre_px(next + 4.0), 2.0) + side - 9)
					draw_polyline(PackedVector2Array([a, a.lerp(b, 0.5) + Vector2(0, 5), b]), Color(0.78, 0.68, 0.46), 2.0)
				draw_rect(Rect2(a + Vector2(-4, -3), Vector2(8, 15)), OUTLINE)
				draw_rect(Rect2(a + Vector2(-3, -2), Vector2(6, 13)), WOOD[0])
				draw_rect(Rect2(a + Vector2(-3, -2), Vector2(6, 3)), LIT)
			x += 48
