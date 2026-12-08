class_name FolkCars
extends RefCounted
## Pure rules for people on foot and parked cars: a car is a solid footprint, walkers go round its corners (shortest
## way), never pick a place to stand inside it, and somebody a car was just parked on eases out at walking pace.
## Everything moves by a distance (speed * delta), so it is frame-rate independent and never teleports.
## The A* grid is deliberately left alone: sidewalks are one cell wide, so a solid car cell could cut doors off.

const SIZE := Vector2(64, 40)   # drawn car body, long axis along its heading
const BODY := 5.0               # px: half the room a person needs beside the bodywork
const STILL := 20.0             # px/s: slower than this a car is walked round (faster ones are CarDodge's job)
const EJECT := 42.0             # px/s: stepping out from under a car that was just parked on you
const NEAR := 128.0             # px: cars further than this do not matter to a walker
const GRAZE := 10.0             # px: a spot only clipped by this much is still usable (stand just beside)
const EDGE := 1.0               # px: how far outside a corner the way round passes

static func footprint(pos: Vector2, heading: float) -> Rect2:
	## Axis-aligned room the car takes up, widened by a person's half width.
	var c := absf(cos(heading))
	var s := absf(sin(heading))
	var size := Vector2(c * SIZE.x + s * SIZE.y, s * SIZE.x + c * SIZE.y) + Vector2.ONE * BODY * 2.0
	return Rect2(pos - size * 0.5, size)

static func near(rects: Array, pos: Vector2) -> Array:
	var out: Array = []
	for r: Rect2 in rects:
		if r.grow(NEAR).has_point(pos):
			out.append(r)
	return out

static func inside(p: Vector2, rects: Array) -> bool:
	for r: Rect2 in rects:
		if r.grow(-0.05).has_point(p):
			return true
	return false

static func _open(p: Vector2, rects: Array, free: Callable) -> bool:
	return not inside(p, rects) and (not free.is_valid() or bool(free.call(p)))

static func nearest_outside(p: Vector2, rects: Array, free: Callable = Callable()) -> Vector2:
	## p itself when it is clear, else the closest clear point on the edge of a car (p again if walled in).
	if not inside(p, rects):
		return p
	var best := p
	var bd := INF
	for r: Rect2 in rects:
		var o := r.grow(EDGE)
		var cands := [Vector2(p.x, o.position.y), Vector2(p.x, o.end.y), Vector2(o.position.x, p.y), Vector2(o.end.x, p.y),
			o.position, o.end, Vector2(o.end.x, o.position.y), Vector2(o.position.x, o.end.y)]
		for c: Vector2 in cands:
			var d := p.distance_squared_to(c)
			if d < bd and _open(c, rects, free):
				bd = d
				best = c
	return best

static func covered(p: Vector2, rects: Array) -> bool:
	## Is p so far under a car that it is no place to stand or head for?
	return inside(p, rects) and p.distance_to(nearest_outside(p, rects)) > GRAZE

static func clear_goal(goal: Vector2, dir: Vector2, rects: Array, free: Callable = Callable()) -> Vector2:
	## Where to head when the place you are making for is under a car: on past it along your way, else beside it.
	if not inside(goal, rects):
		return goal
	if dir != Vector2.ZERO and covered(goal, rects):   # only clipped: just stand aside, no need to run on
		var step_px := dir.normalized() * 4.0
		var p := goal
		for i in 64:
			p += step_px
			if not inside(p, rects):
				if _open(p, rects, free):
					return p
				break
	return nearest_outside(goal, rects, free)

static func crosses(a: Vector2, b: Vector2, r: Rect2) -> bool:
	## Does the straight walk a -> b pass through the inside of r (touching an edge does not count)?
	var s := r.grow(-0.05)
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	for axis in 2:
		if absf(d[axis]) < 0.00001:
			if a[axis] <= s.position[axis] or a[axis] >= s.end[axis]:
				return false
			continue
		var u := (s.position[axis] - a[axis]) / d[axis]
		var v := (s.end[axis] - a[axis]) / d[axis]
		t0 = maxf(t0, minf(u, v))
		t1 = minf(t1, maxf(u, v))
		if t0 >= t1:
			return false
	return true

static func _clear_line(a: Vector2, b: Vector2, rects: Array) -> bool:
	for r: Rect2 in rects:
		if crosses(a, b, r):
			return false
	return true

static func blocked(from: Vector2, goal: Vector2, rects: Array) -> bool:
	## Is a car in the way (or on top of you)?
	return inside(from, rects) or not _clear_line(from, goal, rects)

static func route(from: Vector2, goal: Vector2, rects: Array, free: Callable = Callable()) -> Array[Vector2]:
	## Shortest way round the cars: the points to walk to in turn, ending at goal. [goal] when nothing is in the way
	## or there is no way at all (walled in: better to squeeze past than to stand there for ever).
	var out: Array[Vector2] = [goal]
	if _clear_line(from, goal, rects):
		return out
	var pts: Array[Vector2] = [from, goal]
	for r: Rect2 in rects:
		var o := r.grow(EDGE)
		for c: Vector2 in [o.position, Vector2(o.end.x, o.position.y), o.end, Vector2(o.position.x, o.end.y)]:
			if _open(c, rects, free):
				pts.append(c)
	var dist: Array[float] = []
	var prev: Array[int] = []
	var done: Array[bool] = []
	for i in pts.size():
		dist.append(INF)
		prev.append(-1)
		done.append(false)
	dist[0] = 0.0
	while true:
		var u := -1
		for i in pts.size():
			if not done[i] and dist[i] < INF and (u < 0 or dist[i] < dist[u]):
				u = i
		if u < 0 or u == 1:
			break
		done[u] = true
		for v in pts.size():
			if done[v]:
				continue
			var d := dist[u] + pts[u].distance_to(pts[v])
			if d < dist[v] and _clear_line(pts[u], pts[v], rects):
				dist[v] = d
				prev[v] = u
	if prev[1] < 0:
		return out
	var i := prev[1]
	while i > 0:
		out.push_front(pts[i])
		i = prev[i]
	return out

static func step(from: Vector2, goal: Vector2, rects: Array, dist: float, free: Callable = Callable()) -> Vector2:
	## Walk up to `dist` px toward goal, round any car. From inside a footprint, first walk straight out of it.
	if inside(from, rects):
		return from.move_toward(nearest_outside(from, rects, free), dist)
	var p := from
	var left := dist
	for q in route(from, goal, rects, free):
		var d := p.distance_to(q)
		if d > left:
			return p.move_toward(q, left)
		p = q
		left -= d
	return p
