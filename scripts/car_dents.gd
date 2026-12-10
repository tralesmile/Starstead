class_name CarDents
extends Node2D
## Run 111: the knocks your car has taken, drawn on its bodywork: dark creased dents with a lit lip, bright
## paint scrapes along the panel, and a cracked windscreen once it is badly battered. Each knock leaves its mark
## on the side that hit (CarDents.mark_for); a garage or wood repair wipes them. Child of the rotating car body;
## keeps itself upright like CarLamps and follows the sprung body (body_off).
## Marks live in car-local space: x along the nose, y to the right, scaled to -1..1 of the footprint.

const MAX_MARKS := 9
const MERGE := 0.28           # a knock this close (local units) to an old mark deepens it instead
const SQUASH := 0.85
const LIFT := 6.0             # px: panel mid-height above the ground point
const CRACK_HEALTH := 45.0    # % health below which the windscreen cracks
const SHATTER_HEALTH := 20.0  # % health: a second spider of cracks
const MIN_HIT := 3.0          # crash damage below this leaves no mark

var style := VehicleStyles.SEDAN
var marks: Array = []         # [{"at": Vector2 local -1..1, "depth": 0..1, "seed": int}]
var health := 100.0
var body_off := Vector2.ZERO
var bold := false             # run 112: AI traffic cars, seen at 1-1.5x zoom, get longer, thicker marks

static func edge_point(local_dir: Vector2) -> Vector2:
	## The point on the footprint outline (-1..1 box) in a local direction from the centre.
	if local_dir.length() < 0.0001:
		return Vector2(1, 0)
	var d := local_dir.normalized()
	var k := maxf(absf(d.x), absf(d.y))
	return d / k

static func mark_for(local_normal: Vector2, seed_value: int) -> Vector2:
	## Where a knock lands: on the side facing the wall (against the collision normal), nudged along the panel
	## so repeated hits on one side spread out a little.
	var p := edge_point(-local_normal)
	var j := (float(posmod(seed_value * 7919, 1000)) / 1000.0 - 0.5) * 0.5
	if absf(p.x) >= absf(p.y):
		p.y = clampf(p.y + j, -0.85, 0.85)
	else:
		p.x = clampf(p.x + j, -0.85, 0.85)
	return p

static func add(list: Array, at: Vector2, damage: float, seed_value: int) -> Array:
	## A crash of `damage` health points at local `at`. Small taps leave nothing; a hit near an old mark deepens it.
	var out := list.duplicate(true)
	if damage < MIN_HIT:
		return out
	var depth := clampf(damage / 25.0, 0.15, 1.0)
	for m in out:
		if (m["at"] as Vector2).distance_to(at) < MERGE:
			m["depth"] = minf(1.0, float(m["depth"]) + depth * 0.6)
			return out
	out.append({"at": at, "depth": depth, "seed": seed_value})
	if out.size() > MAX_MARKS:
		out.sort_custom(func(a, b): return float(a["depth"]) > float(b["depth"]))
		out.resize(MAX_MARKS)
	return out

static func wanted(health_pct: float) -> int:
	## How many marks a car this battered shows at least (used to dress a loaded car).
	return clampi(int((100.0 - health_pct) / 12.0), 0, MAX_MARKS)

static func seeded(health_pct: float, seed_value: int) -> Array:
	## A deterministic set of marks for a car loaded at this health (no crash history is saved).
	var out: Array = []
	var n := wanted(health_pct)
	var i := 0
	while out.size() < n and i < 40:
		var a := float(posmod((seed_value + i) * 2654435761, 6283)) / 1000.0
		out = add(out, mark_for(-Vector2.from_angle(a), seed_value + i * 13), 6.0 + float(posmod(i * 37, 14)), seed_value + i)
		i += 1
	return out

static func outward(at: Vector2) -> Vector2:
	## The panel's outward normal (local) at a mark: front/back or a side.
	return Vector2(signf(at.x), 0.0) if absf(at.x) >= absf(at.y) else Vector2(0.0, signf(at.y))

static func shows(at: Vector2, heading: float) -> bool:
	## A panel turned away from the viewer (facing up the screen) is hidden behind the roof.
	return outward(at).rotated(heading).y > -0.3

static func screen(style_id: String, heading: float, at: Vector2) -> Vector2:
	var st := VehicleStyles.stats(style_id)
	var local := Vector2(at.x * float(st["half_len"]) * 0.9, at.y * float((st["box"] as Vector2).y) * 0.4)
	var r := local.rotated(heading)
	return Vector2(r.x, r.y * SQUASH - LIFT)

static func cracks(health_pct: float) -> int:
	## 0 clean glass, 1 one crack spider, 2 shattered.
	return 0 if health_pct >= CRACK_HEALTH else (1 if health_pct >= SHATTER_HEALTH else 2)

static func glass_spot(style_id: String, heading: float, n: int) -> Vector2:
	## Where the n-th crack centre sits on the windscreen (front of the cabin, high on the body).
	var st := VehicleStyles.stats(style_id)
	var local := Vector2(float(st["half_len"]) * 0.32, -4.0 + 8.0 * n)
	var r := local.rotated(heading)
	return Vector2(r.x, r.y * SQUASH - 15.0)

func knock(local_normal: Vector2, damage: float) -> void:
	var sd := marks.size() * 31 + int(damage * 10.0)
	marks = add(marks, mark_for(local_normal, sd), damage, sd)
	queue_redraw()

func clear() -> void:
	marks = []
	queue_redraw()

func _process(_delta: float) -> void:
	var p := get_parent() as Node2D
	if p != null:
		rotation = -p.global_rotation
		queue_redraw()

func _draw() -> void:
	var p := get_parent() as Node2D
	if p == null:
		return
	var h := p.global_rotation
	for m in marks:
		var at: Vector2 = m["at"]
		if not shows(at, h):
			continue
		var c := (screen(style, h, at) + body_off).round()
		var dep: float = m["depth"]
		var sd: int = m["seed"]
		var tan := outward(at).orthogonal().rotated(h)
		tan = Vector2(tan.x, tan.y * SQUASH).normalized()
		if dep >= 0.35:   # a dent: a dark crease under its upper rim (light from above), a lit lower lip, bare metal at one end
			var w := 3 + int(roundf(dep * (6.0 if bold else 4.0)))
			var th := 3 if bold else 2
			for k in range(-w, w + 1):
				var q := (c + tan * float(k)).round()
				var mid := 1.0 - absf(float(k)) / float(w + 1)
				draw_rect(Rect2(q, Vector2(1, th)), Color(0.08, 0.05, 0.05, (0.45 + 0.45 * dep) * (0.5 + 0.5 * mid)))
				if posmod(k + sd, 4) != 0:
					draw_rect(Rect2(q + Vector2(0, th), Vector2(1, 1)), Color(1, 0.92, 0.88, 0.45 * mid + 0.15))
			for k in 3:
				draw_rect(Rect2((c + tan * float(w + 1 + k) + Vector2(0, 1)).round(), Vector2(1, 1)), Color(0.78, 0.78, 0.76, 0.95 - 0.25 * k))
			if bold:   # far-off cars: a jagged bare-metal gash over the crease so the hit reads at 1-1.5x zoom
				for k in range(-w + 1, w):
					if posmod(k + sd, 3) != 0:
						var g := (c + tan * float(k) + Vector2(0, -1.0 - float(posmod(k / 2 + sd, 2)))).round()
						draw_rect(Rect2(g, Vector2(1, 1)), Color(0.86, 0.85, 0.82, 0.9))
		else:   # a scrape: a bright bare-metal streak through the paint, a dark scuff under it
			var n := 5 + posmod(sd, 4) + (4 if bold else 0)
			for k in n:
				var q := (c + tan * float(k - n / 2) + Vector2(0, float(posmod(k / 2 + sd, 2)))).round()
				draw_rect(Rect2(q, Vector2(1, 1)), Color(0.88, 0.86, 0.82, 0.95))
				draw_rect(Rect2(q + Vector2(0, 1), Vector2(1, 2 if bold else 1)), Color(0.2, 0.16, 0.15, 0.55 if not bold else 0.7))
	var cr := cracks(health)
	if cr > 0 and Vector2.from_angle(h).y > -0.6:   # the windscreen faces the camera unless the car points up-screen
		for i in cr:
			_spider(glass_spot(style, h, i) + body_off, 3 + i * 2, i * 5 + 1)

func _spider(c: Vector2, arms: int, sd: int) -> void:
	c = c.round()
	draw_rect(Rect2(c, Vector2(1, 1)), Color(1, 1, 1, 0.95))
	for a in arms:
		var ang := TAU * float(a) / float(arms) + float(sd) * 0.7
		var len := 3.0 + float(posmod(sd + a * 5, 4))
		var q := c
		for s in int(len):
			ang += (0.35 if posmod(s + a + sd, 2) == 0 else -0.3)
			q += Vector2.from_angle(ang)
			draw_rect(Rect2(q.round(), Vector2(1, 1)), Color(0.95, 0.97, 1.0, 0.85 - 0.12 * s))
