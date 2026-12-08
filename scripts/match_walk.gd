class_name MatchWalk
extends RefCounted
## Pure routes for the neighbours walking in on match day: where they come from, the way round walls, fences and
## water to their bench, and where they are after walking some distance. `solid` is Callable(Vector2i) -> bool.

const SPEED := 72.0        # px/s, an eager walk
const RADIUS := 8          # tiles from the venue where people appear
const REGION := 12
const STAGGER := 0.28      # seconds between one setting off and the next

static func cell_px(c: Vector2i) -> Vector2:
	return Vector2(c) * 32.0 + Vector2(16, 22)

## Where a neighbour stands to get on to this bleacher: a free tile beside it, behind it first.
static func seat_cell(bleacher: Vector2i, solid: Callable) -> Vector2i:
	for d in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
		if not bool(solid.call(bleacher + d)):
			return bleacher + d
	return bleacher

## The way from `from` to `to` as pixel points; empty when there is none.
static func path(from: Vector2i, to: Vector2i, solid: Callable) -> PackedVector2Array:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(to - Vector2i(REGION, REGION), Vector2i(REGION * 2 + 1, REGION * 2 + 1))
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	if not grid.is_in_boundsv(from):
		return PackedVector2Array()
	for y in range(grid.region.position.y, grid.region.end.y):
		for x in range(grid.region.position.x, grid.region.end.x):
			var c := Vector2i(x, y)
			if c != to and bool(solid.call(c)):
				grid.set_point_solid(c, true)
	if grid.is_point_solid(from):
		return PackedVector2Array()
	var out := PackedVector2Array()
	for c in grid.get_id_path(from, to):
		out.append(cell_px(c))
	return out

## A route in from the edge, trying directions round the compass from `index` so people arrive from all sides.
static func route(to: Vector2i, index: int, solid: Callable) -> PackedVector2Array:
	for k in 16:
		var a := TAU * float((index * 5 + k) % 16) / 16.0
		var from := to + Vector2i(roundi(cos(a) * RADIUS), roundi(sin(a) * RADIUS))
		var p := path(from, to, solid)
		if p.size() > 1:
			return p
	return PackedVector2Array([cell_px(to)])

static func length(p: PackedVector2Array) -> float:
	var d := 0.0
	for i in range(1, p.size()):
		d += p[i - 1].distance_to(p[i])
	return d

static func point_at(p: PackedVector2Array, dist: float) -> Vector2:
	var left := maxf(0.0, dist)
	for i in range(1, p.size()):
		var seg := p[i - 1].distance_to(p[i])
		if left <= seg:
			return p[i - 1].lerp(p[i], left / maxf(seg, 0.001))
		left -= seg
	return p[p.size() - 1]
