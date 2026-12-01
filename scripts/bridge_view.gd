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

const HALF := 34.0   # half the deck's width in px

const PLANK := 8
const PILE_STEP := 64
const DUST := Color(0.80, 0.55, 0.30)   # the road's orange earth
const DECK_GREY := Color(0.64, 0.57, 0.47)

## Deck middle for the plank starting at x, snapped to 2 px so the curve steps cleanly.
static func plank_y(x: int) -> float:
	return snappedf(centre_px(x + PLANK * 0.5), 2.0)

func _draw() -> void:
	for sp in spans(gen):
		var x0 := sp.x * 32 - 12
		var x1 := (sp.y + 1) * 32 + 12
		_draw_under(x0, x1)
		_draw_deck(x0, x1)
		for side in [-HALF + 3.0, HALF - 3.0]:   # north rail first, the south one stands in front
			_draw_rail(x0, x1, side)
		for end in [x0, x1 - 6]:   # heavy gate posts where the bridge meets the road
			for side in [-HALF + 3.0, HALF - 3.0]:
				_draw_post(Vector2(end, plank_y(end) + side), Vector2(8, 17))

## Shadow on the water, round piles standing in it, and the deck's south face: what makes it stand above the river.
func _draw_under(x0: int, x1: int) -> void:
	var x := x0
	while x < x1:
		var y := plank_y(x)
		draw_rect(Rect2(x + 6, y + HALF + 7, PLANK, 12), Color(0.02, 0.10, 0.14, 0.34))
		x += PLANK
	x = x0 + 20
	while x < x1 - 20:
		var y := plank_y(x) + HALF
		draw_rect(Rect2(x - 1, y + 3, 12, 20), OUTLINE)
		draw_rect(Rect2(x, y + 3, 10, 19), (WOOD[1] as Color).darkened(0.38))
		draw_rect(Rect2(x + 1, y + 3, 3, 19), (WOOD[1] as Color).darkened(0.12))
		draw_rect(Rect2(x - 4, y + 22, 18, 2), Color(0.78, 0.94, 0.94, 0.55))   # water lapping the pile
		x += PILE_STEP
	x = x0
	while x < x1:
		var y := plank_y(x) + HALF
		draw_rect(Rect2(x, y - 1, PLANK, 12), OUTLINE)
		draw_rect(Rect2(x, y, PLANK, 3), WOOD[0])
		draw_rect(Rect2(x, y + 3, PLANK, 6), SEAM)
		draw_rect(Rect2(x, y + 3, PLANK, 3), (WOOD[1] as Color).darkened(0.28))
		x += PLANK

## Weathered boards across the way: even ends, hair-thin seams, and the road's own tan dust trodden along the
## middle, so the eye reads a path carrying on over the water.
func _draw_deck(x0: int, x1: int) -> void:
	var x := x0
	var i := 0
	while x < x1:
		var y := plank_y(x)
		var base: Color = (WOOD[posmod(i * 7 + i / 3, 3)] as Color).lerp(DECK_GREY, 0.45)
		draw_rect(Rect2(x, y - HALF - 1, PLANK, HALF * 2.0 + 2), OUTLINE)
		draw_rect(Rect2(x, y - HALF, PLANK, HALF * 2.0), base)
		draw_rect(Rect2(x, y - HALF, 1, HALF * 2.0), base.darkened(0.16))
		draw_rect(Rect2(x, y - 13 + posmod(i, 2) * 2, PLANK, 24), base.lerp(DUST, 0.5))
		draw_rect(Rect2(x + posmod(i * 3, 5), y - 17 + posmod(i * 11, 31), 3, 2), base.lerp(DUST, 0.65))
		for ny in [-HALF + 9.0, HALF - 11.0]:
			draw_rect(Rect2(x + 3, y + ny, 2, 2), base.darkened(0.35))
		x += PLANK
		i += 1

## A level handrail on square posts: it follows the deck, with the deck seen between the posts.
func _draw_rail(x0: int, x1: int, side: float) -> void:
	var x := x0
	while x < x1:
		var y := plank_y(x) + side
		draw_rect(Rect2(x, y + 2, PLANK, 3), Color(0.12, 0.06, 0.03, 0.28))   # the rail's shadow on the boards
		x += PLANK
	x = x0 + 32
	while x < x1 - 16:
		_draw_post(Vector2(x, plank_y(x) + side), Vector2(4, 11))
		x += 32
	x = x0
	while x < x1:
		var y := plank_y(x) + side - 11
		draw_rect(Rect2(x, y - 1, PLANK, 5), OUTLINE)
		draw_rect(Rect2(x, y, PLANK, 3), (WOOD[1] as Color).darkened(0.06))
		draw_rect(Rect2(x, y, PLANK, 1), LIT)
		x += PLANK

func _draw_post(foot: Vector2, size: Vector2) -> void:
	var r := Rect2(foot - Vector2(0, size.y), size)
	draw_rect(r.grow(1), OUTLINE)
	draw_rect(r, (WOOD[1] as Color).darkened(0.12))
	draw_rect(Rect2(r.position, Vector2(2, size.y)), WOOD[0])
	draw_rect(Rect2(r.position, Vector2(size.x, 3)), LIT)
