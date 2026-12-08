class_name WindowLife
extends RefCounted
## Pure timing and shapes of the residents you see in their lit windows at night. WindowLifeView draws it.
## Every resident runs their own cycle: sometimes nothing, sometimes a slow walk to a spot in one lit window,
## a pause there, then on across (or back the way they came).

const HIDDEN := -99.0
const OUTSIDE := 0.55          # this far past a pane edge (in pane widths) the whole figure is out of sight
const SHOW_CHANCE := 0.68
const TINT := Color(0.17, 0.08, 0.07, 0.74)
## Half widths in pixels, row by row from the sill up: shoulders, neck, head.
const ADULT := [4, 4, 4, 3, 1, 2, 3, 3, 3, 2]
const KID := [3, 3, 2, 1, 2, 3, 3, 2]

## How dark it has to be before anyone shows against the glass (night 0..1, as TownView.set_night gets it).
static func strength(night: float) -> float:
	return smoothstep(0.25, 0.6, night)

## Seconds of one resident's cycle. It never changes with the hour, so cycle numbers stay put.
static func period(home: String, person: int) -> float:
	return 15.0 + float(posmod(("%s/%d" % [home, person]).hash(), 600)) / 100.0

## {cycle, secs}: where in their own rhythm a resident is at time t (seconds).
static func phase(home: String, person: int, t: float) -> Dictionary:
	var p := period(home, person)
	var u := t + float(posmod(("%d:%s" % [person, home]).hash(), 1000)) / 1000.0 * p
	return {"cycle": int(floor(u / p)), "secs": fposmod(u, p)}

## What a resident does in one cycle, different per house, person, hour of day and cycle.
## {show, window (0..windows-1), from, stop, to (pane widths), delay, walk_in, stand, walk_out}
static func plan(home: String, person: int, hour: float, cycle: int, windows: int) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = ("%s|%d|%d|%d" % [home, person, int(floor(fposmod(hour, 24.0))), cycle]).hash()
	var show := windows > 0 and r.randf() < SHOW_CHANCE
	var from := -OUTSIDE if r.randf() < 0.5 else 1.0 + OUTSIDE
	var back := r.randf() < 0.3
	return {
		"show": show,
		"window": r.randi_range(0, maxi(windows - 1, 0)),
		"from": from,
		"stop": r.randf_range(0.32, 0.68),
		"to": from if back else 1.0 - from,
		"delay": r.randf_range(0.0, 2.0),
		"walk_in": r.randf_range(2.2, 3.4),
		"stand": r.randf_range(2.0, 5.5),
		"walk_out": r.randf_range(2.2, 3.4),
	}

## Centre of the figure across the pane (0 = left edge, 1 = right edge) `secs` into the cycle, or HIDDEN.
static func x_at(p: Dictionary, secs: float) -> float:
	if not bool(p["show"]):
		return HIDDEN
	var s := secs - float(p["delay"])
	if s < 0.0:
		return HIDDEN
	if s < float(p["walk_in"]):
		return lerpf(float(p["from"]), float(p["stop"]), smoothstep(0.0, 1.0, s / float(p["walk_in"])))
	s -= float(p["walk_in"])
	if s < float(p["stand"]):
		return float(p["stop"])
	s -= float(p["stand"])
	if s < float(p["walk_out"]):
		return lerpf(float(p["stop"]), float(p["to"]), smoothstep(0.0, 1.0, s / float(p["walk_out"])))
	return HIDDEN

## 1 px dip of the shoulders with each step, none while standing.
static func bob(p: Dictionary, secs: float) -> int:
	var s := secs - float(p["delay"])
	var walking := (s > 0.0 and s < float(p["walk_in"])) or s > float(p["walk_in"]) + float(p["stand"])
	return 1 if walking and fposmod(s * 2.2, 1.0) < 0.5 else 0

## The glass pixels the figure covers. Only ever a subset of `glass`, so it cannot leave the pane or cross a mullion.
static func covered(glass: Array, x: float, dip: int, kid: bool) -> Array:
	var out: Array = []
	if glass.is_empty() or x == HIDDEN:
		return out
	var r := bounds(glass)
	var cx := r.position.x + roundi(x * r.size.x)
	var rows: Array = KID if kid else ADULT
	for px: Vector2i in glass:
		var row := r.end.y - 1 - px.y + dip
		if row >= 0 and row < rows.size() and absf(px.x + 0.5 - cx) < float(rows[row]) + 0.1:
			out.append(px)
	return out

static func bounds(glass: Array) -> Rect2i:
	var r := Rect2i(glass[0], Vector2i.ONE)
	for p: Vector2i in glass:
		r = r.expand(p).expand(p + Vector2i.ONE)
	return r

static func is_lit_glass(c: Color) -> bool:
	return c.a > 0.5 and c.r > 0.82 and c.g > 0.55 and c.b < 0.65 and c.r - c.b > 0.3

## Pixels of the one baked-lit window nearest `wp` on a building sprite (panes split by thin mullions count as
## one window). Empty when there is no lit window there.
static func glass_at(img: Image, wp: Vector2i) -> Array:
	var area := Rect2i(wp - Vector2i(15, 26), Vector2i(31, 45)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var left := {}
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			if is_lit_glass(img.get_pixel(x, y)):
				left[Vector2i(x, y)] = true
	var best: Array = []
	var best_d := 22.0
	while not left.is_empty():
		var blob: Array = [left.keys()[0]]
		left.erase(blob[0])
		var i := 0
		while i < blob.size():
			for dx in range(-2, 3):
				for dy in range(-2, 3):
					var q: Vector2i = blob[i] + Vector2i(dx, dy)
					if left.has(q):
						left.erase(q)
						blob.append(q)
			i += 1
		var d := Vector2(bounds(blob).get_center()).distance_to(Vector2(wp))
		if blob.size() >= 20 and d < best_d:
			best = blob
			best_d = d
	return best
