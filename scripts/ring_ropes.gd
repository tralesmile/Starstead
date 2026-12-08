class_name RingRopes
extends Node2D
## The ropes of a built Training Ring: three on each side, padded corner posts, a shadow on the mat.
## Painter nodes go into the y-sorted world (back, front, and the sides in short lengths); physics is RopeMath.

enum { BACK, FRONT, WEST, EAST }
const OUT := [Vector2(0, -1), Vector2(0, 1), Vector2(-1, 0), Vector2(1, 0)]
const HEIGHTS := [7.0, 13.0, 19.0]
const COLOURS := [Color(0.22, 0.42, 0.86), Color(0.94, 0.93, 0.88), Color(0.86, 0.2, 0.16)]
const GIVE := [0.75, 1.0, 0.88]      # the middle rope takes most of the body
const LEAN := [-3.0, 1.0, 5.0]       # side ropes: higher ones sit further out, so all three show
const BODY := [5.0, 5.0, 8.0, 8.0]   # how near the walker's feet get before a rope is touched
const DARK := Color(0.13, 0.08, 0.07)
const SIDE_PIECES := 4

var rect := Rect2()
var _line := Rect2()    # ground line of the ropes
var _sides: Array = []  # {"s": spring, "p": float, "from": int, "slip": bool, "free": float}
var _nodes: Array = [[], [], [], []]   # painter nodes per side
var _shadow: Node2D

func setup(world: Node2D, r: Rect2) -> void:
	rect = r
	_line = r.grow(-3.0)
	for i in 4:
		_sides.append({"s": RopeMath.new_spring(), "p": 0.5, "from": 0, "slip": false, "free": 0.0})
	_shadow = _painter(world, 0.0, _draw_shadow)
	_shadow.z_index = -7
	for side in [BACK, FRONT]:
		_nodes[side].append(_painter(world, _base_y(side), _draw_end.bind(side)))
	for side in [WEST, EAST]:
		for i in SIDE_PIECES:
			var u1 := float(i + 1) / SIDE_PIECES
			_nodes[side].append(_painter(world, _line.position.y + _line.size.y * u1 - 0.5, _draw_piece.bind(side, float(i) / SIDE_PIECES, u1)))

func clear() -> void:
	for list in _nodes:
		for n in list:
			n.queue_free()
		list.clear()
	if _shadow != null:
		_shadow.queue_free()
		_shadow = null

## Moves the ropes against the walker; returns the velocity to bounce away with, or ZERO.
func step(delta: float, walker_pos: Vector2, walker_vel: Vector2, active: bool) -> Vector2:
	var out := Vector2.ZERO
	var moved := false
	for i in 4:
		var d: Dictionary = _sides[i]
		var s: Dictionary = d.s
		var before: float = s.x
		d.free = maxf(0.0, d.free - delta)
		var depth := 0.0
		var u := _along(i, walker_pos)
		if active and u > 0.02 and u < 0.98:
			var c: float = (walker_pos - _line_point(i)).dot(OUT[i])   # + = beyond the rope
			if absf(c) >= BODY[i]:
				d.from = 1 if c > 0.0 else -1
				d.slip = false
			elif d.free <= 0.0 and not d.slip:
				if d.from == 0:
					d.from = 1 if c > 0.0 else -1
				depth = BODY[i] - c * d.from
				var bounce := RopeMath.rebound(walker_vel if out == Vector2.ZERO else out, OUT[i], d.from < 0)
				if bounce != Vector2.ZERO:
					out = bounce
					d.p = u
					d.free = 0.3
					s.x = RopeMath.MAX_BEND
					s.v = 0.0
					depth = 0.0
				elif depth > RopeMath.MAX_BEND:   # walked through: it slips off and twangs back
					d.slip = true
					depth = 0.0
		else:
			d.from = 0
			d.slip = false
		if depth > 0.0:
			d.p = u
			var x: float = -d.from * depth
			s.v = clampf((x - before) / maxf(delta, 0.001), -60.0, 60.0)
			s.x = x
		elif not RopeMath.resting(s):
			RopeMath.step(s, delta)
		if not is_equal_approx(before, s.x):
			moved = true
			_redraw(i)
	if moved and _shadow != null:
		_shadow.queue_redraw()
	return out

## QA: hold one side bent by `bend` px as if the walker were pressing it from inside.
func pose(side: int, walker_pos: Vector2, bend: float) -> void:
	var d: Dictionary = _sides[side]
	d.s.x = bend
	d.p = _along(side, walker_pos)
	d.from = -1
	_redraw(side)
	_shadow.queue_redraw()

func bend_of(side: int) -> float:
	return _sides[side].s.x

func _redraw(side: int) -> void:
	if side < WEST:   # the whole rope is re-sorted with its bulge, so it stays on the right side of the walker
		var n: Node2D = _nodes[side][0]
		n.position.y = _base_y(side) + roundf(OUT[side].y * _sides[side].s.x)
	for n in _nodes[side]:
		n.queue_redraw()

func _base_y(side: int) -> float:
	return (_line.position.y if side == BACK else _line.end.y) + 1.0

func _line_point(side: int) -> Vector2:
	return _line.position if side == BACK or side == WEST else _line.end

func _along(side: int, p: Vector2) -> float:
	if side < WEST:
		return (p.x - _line.position.x) / _line.size.x
	return (p.y - _line.position.y) / _line.size.y

func _painter(world: Node2D, y: float, draw_fn: Callable) -> Node2D:
	var n := Node2D.new()
	n.position = Vector2(0, y)
	n.draw.connect(func(): draw_fn.call(n))
	world.add_child(n)
	return n

## A point of rope k on a side, in world pixels (u 0..1 from the back / left post).
func _rope_point(side: int, k: int, u: float, h: float) -> Vector2:
	var d: Dictionary = _sides[side]
	var bulge: Vector2 = OUT[side] * (float(d.s.x) * RopeMath.shape(u, d.p) * (GIVE[k] if k >= 0 else 1.0))
	var lean: float = LEAN[k] if k >= 0 else 0.0
	var sag := sin(u * PI) * (1.4 if h > 0.0 else 0.0)
	var base: Vector2
	if side < WEST:
		base = Vector2(lerpf(_line.position.x - lean, _line.end.x + lean, u), _line_point(side).y)
	else:
		base = Vector2(_line_point(side).x + OUT[side].x * (lean + sag * 0.7), lerpf(_line.position.y, _line.end.y, u))
		sag = 0.0
	return base + bulge + Vector2(0, sag - h)

func _span(side: int, k: int, u0: float, u1: float, h: float, off: Vector2) -> PackedVector2Array:
	var us := [u0, u1]
	var count := maxi(2, int((u1 - u0) * (_line.size.x if side < WEST else _line.size.y) / 6.0))
	for i in range(1, count):
		us.append(lerpf(u0, u1, float(i) / count))
	var p: float = clampf(_sides[side].p, 0.08, 0.92)
	if p > u0 and p < u1:
		us.append(p)
	us.sort()
	var pts := PackedVector2Array()
	for u in us:
		pts.append(_rope_point(side, k, u, h) + off)
	return pts

func _rope(n: Node2D, side: int, k: int, u0: float, u1: float) -> void:
	var off := -n.position
	var pts := _span(side, k, u0, u1, HEIGHTS[k], off)
	var col: Color = COLOURS[k]
	n.draw_polyline(pts, DARK, 3.0)
	n.draw_polyline(pts, col, 2.0)
	var shine := Transform2D(0.0, Vector2(0, -0.5) if side < WEST else Vector2(-0.5, 0)) * pts
	n.draw_polyline(shine, col.lightened(0.35), 1.0)

func _draw_end(n: Node2D, side: int) -> void:
	for k in 3:
		_rope(n, side, k, 0.0, 1.0)
	var y := _line_point(side).y
	var back := side == BACK
	# red and blue corners face each other, the other two are neutral
	_post(n, Vector2(_line.position.x, y) - n.position, -1.0, COLOURS[2] if back else COLOURS[1])
	_post(n, Vector2(_line.end.x, y) - n.position, 1.0, COLOURS[1] if back else COLOURS[0])

func _draw_piece(n: Node2D, side: int, u0: float, u1: float) -> void:
	for k in 3:
		_rope(n, side, k, u0, u1)

func _post(n: Node2D, foot: Vector2, out: float, pad: Color) -> void:
	var c := (foot + Vector2(out * 2.0, 0)).round()
	n.draw_rect(Rect2(c + Vector2(-4, -24), Vector2(8, 26)), DARK)
	n.draw_rect(Rect2(c + Vector2(-3, -2), Vector2(6, 3)), Color(0.42, 0.45, 0.52))   # steel foot
	n.draw_rect(Rect2(c + Vector2(-3, -21), Vector2(6, 19)), pad)
	n.draw_rect(Rect2(c + Vector2(-3, -21), Vector2(2, 19)), pad.lightened(0.3))
	n.draw_rect(Rect2(c + Vector2(1, -21), Vector2(2, 19)), pad.darkened(0.28))
	for y in [-15.0, -9.0]:   # seams of the padding, between the rope ties
		n.draw_rect(Rect2(c + Vector2(-3, y), Vector2(6, 1)), pad.darkened(0.45))
	n.draw_rect(Rect2(c + Vector2(-3, -23), Vector2(6, 2)), Color(0.95, 0.8, 0.32))

func _draw_shadow(n: Node2D) -> void:
	var tint := Color(0.02, 0.03, 0.1, 0.28)
	for side in 4:
		n.draw_polyline(_span(side, -1, 0.0, 1.0, 0.0, Vector2(2, 2)), tint, 3.0)
	for x in [_line.position.x, _line.end.x]:
		for y in [_line.position.y, _line.end.y]:
			n.draw_rect(Rect2(x - 1, y - 1, 11, 5), tint)
