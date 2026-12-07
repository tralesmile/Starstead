class_name MoonFauna
extends RefCounted
## Pure rules of a site's wildlife (data/moon_sites.json "fauna", Kryos Flats frost hoppers): shy fluffy ice
## creatures that bound away from a walking suit, but a bite of cooked food tames one for good. A tamed hopper
## trots after you, and each Earth day it grows a tuft of fleece you can collect. Positions are site-local px.

const FLEE_R := 120.0          # px: an untamed hopper bolts when you come this close
const CREEP_R := 40.0          # ...but only this close when you creep (Ctrl), so you can get a bite to it
const FLEE_SPEED := 150.0
const WANDER_SPEED := 22.0
const FOLLOW_SPEED := 120.0
const FOLLOW_MIN := 46.0       # a tamed hopper stops this close behind you
const REACH := 54.0            # px: feeding and fleece collection range
const HOP_PERIOD := 0.55       # seconds per bound
const HOP_HEIGHT := 9.0
const FOODS := ["jerky", "grilled_fish", "grilled_meat", "fried_egg", "baked_potato"]
const FLEECE := "frost_fleece"
const PEN_REACH := 110.0       # px: you must stand this close to the pen's middle to gate hoppers in or out
const PEN_CALL := 240.0        # px: tamed hoppers this close to you go into the pen with you
const PEN_STOCK := 3           # a penned hopper keeps growing fleece for up to this many days

## Species of a site (data fauna.species). Speeds are px/s; "ride" animals can be saddled once tamed.
const SPECIES := {
	"hopper": {"name": "hopper", "full": "frost hopper", "foods": FOODS, "product": FLEECE, "flee_r": FLEE_R, "flee_speed": FLEE_SPEED, "follow": FOLLOW_SPEED, "ride": false},
	"strider": {"name": "strider", "full": "crested strider", "foods": ["raw_meat", "jerky", "grilled_meat"], "product": "strider_plume", "flee_r": 150.0, "flee_speed": 175.0, "follow": 150.0, "ride": true},
}
var species := "hopper"
var ridden := -1               # index of the creature under the player's saddle, -1 = on foot

func spec() -> Dictionary:
	return SPECIES.get(species, SPECIES["hopper"])

## Saddles the nearest tamed, free-roaming animal of a riding species. Returns its index or -1.
func mount(player: Vector2) -> int:
	if ridden >= 0 or not bool(spec()["ride"]):
		return -1
	var i := nearest(player, true)
	if i < 0 or bool(creatures[i]["penned"]):
		return -1
	ridden = i
	return i

## Climbs down: the animal stays where the saddle was.
func dismount(at: Vector2) -> bool:
	if ridden < 0:
		return false
	creatures[ridden]["pos"] = at
	creatures[ridden]["home"] = at
	ridden = -1
	return true

const WHISTLE_SPEED := 290.0   # a whistled mount comes at a flat run and clears the gorge

## Whistles for the nearest tamed free animal of a riding species that is not already at your side.
## Returns its index or -1.
func whistle(player: Vector2) -> int:
	if ridden >= 0 or not bool(spec()["ride"]):
		return -1
	var best := -1
	var bd := INF
	for i in creatures.size():
		var c: Dictionary = creatures[i]
		var d := (c["pos"] as Vector2).distance_to(player)
		if c["tamed"] and not c["penned"] and d > FOLLOW_MIN * 1.5 and d < bd:
			bd = d
			best = i
	if best >= 0:
		creatures[best]["called"] = true
	return best

var seed := 1
var creatures: Array = []      # {pos, home, tamed, penned, fleece_day, phase, face}

## Deterministic spawn spots: free cells away from the lander, one hopper per cell.
func setup(count: int, rng_seed: int, w: int, h: int, blocked: Callable) -> void:
	seed = rng_seed
	creatures.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var tries := 0
	while creatures.size() < count and tries < 400:
		tries += 1
		var c := Vector2i(rng.randi_range(2, w - 3), rng.randi_range(2, h - 3))
		if blocked.call(c):
			continue
		var p := Vector2(c) * 32.0 + Vector2(16, 16)
		var near := false
		for o in creatures:
			if (o["pos"] as Vector2).distance_to(p) < 96.0:
				near = true
		if near:
			continue
		creatures.append({"pos": p, "home": p, "tamed": false, "penned": false, "fleece_day": -1, "phase": rng.randf() * 3.0, "face": 1})

static func is_food(id: String) -> bool:
	return FOODS.has(id)

## Direction an untamed creature runs from the player (zero when far or tamed); stronger when closer.
static func flee_radius(creeping: bool) -> float:
	return CREEP_R if creeping else FLEE_R

static func flee_vec(pos: Vector2, player: Vector2, tamed: bool, radius: float = FLEE_R) -> Vector2:
	if tamed:
		return Vector2.ZERO
	var away := pos - player
	var d := away.length()
	if d >= radius or d < 0.001:
		return Vector2.ZERO if d >= radius else Vector2.RIGHT
	return away / d * (1.0 - d / radius)

## Velocity of a tamed creature: trots to the player, eases off inside FOLLOW_MIN, sprints when far behind.
static func follow_vel(pos: Vector2, player: Vector2) -> Vector2:
	var to := player - pos
	var d := to.length()
	if d <= FOLLOW_MIN:
		return Vector2.ZERO
	var boost := clampf((d - 160.0) / 200.0, 0.0, 1.0)
	return to / d * FOLLOW_SPEED * (1.0 + boost) * clampf((d - FOLLOW_MIN) / 40.0, 0.25, 1.0)

## Slow idle drift around home (a lazy circle), different per creature.
static func idle_vel(home: Vector2, pos: Vector2, t: float, idx: int) -> Vector2:
	var goal := home + Vector2(cos(t * 0.3 + idx), sin(t * 0.27 + idx * 1.7)) * 40.0
	var to := goal - pos
	return to.limit_length(1.0) * WANDER_SPEED

## 0..1..0 bound arc for a phase in seconds.
static func hop_arc(phase: float) -> float:
	var f := fposmod(phase, HOP_PERIOD) / HOP_PERIOD
	return 4.0 * f * (1.0 - f)

## True when a hop finished between two phases (the bound wrapped past its period): a landing puff.
static func landed(before: float, after: float) -> bool:
	return floorf(after / HOP_PERIOD) > floorf(before / HOP_PERIOD)

## Moves everything one frame; `free` tells whether a px point is walkable. Returns indices that landed a hop.
func step(delta: float, player: Vector2, free: Callable, creeping: bool = false, pen: Rect2 = Rect2()) -> Array:
	var puffs: Array = []
	for i in creatures.size():
		var c: Dictionary = creatures[i]
		if i == ridden:   # under the saddle: it goes where you go
			c["pos"] = player
			continue
		var pos: Vector2 = c["pos"]
		if c.get("called", false):   # whistled: straight to you, over anything
			var to := player - pos
			if to.length() <= FOLLOW_MIN or bool(c["penned"]):
				c["called"] = false
			else:
				c["pos"] = pos + to.limit_length(WHISTLE_SPEED * delta)
				c["moving"] = true
				c["face"] = 1 if to.x >= 0.0 else -1
				var was := float(c["phase"])
				c["phase"] = was + delta * 2.0
				if landed(was, float(c["phase"])):
					puffs.append(c["pos"])
				continue
		var v := Vector2.ZERO
		var sp := spec()
		var fl := flee_vec(pos, player, bool(c["tamed"]), flee_radius(creeping) * float(sp["flee_r"]) / FLEE_R)
		if bool(c["penned"]) and pen.has_area():
			v = pen_vel(pos, pen, float(c["phase"]), i)
		elif bool(c["tamed"]):
			v = follow_vel(pos, player) * (float(sp["follow"]) / FOLLOW_SPEED)
		elif fl != Vector2.ZERO:
			v = fl * float(sp["flee_speed"])
		else:
			v = idle_vel(c["home"], pos, float(c["phase"]), i)
		if bool(c["tamed"]):
			var near: Array = []
			for j in creatures.size():
				if j != i and bool(creatures[j]["tamed"]):
					near.append(creatures[j]["pos"])
			v += crowd_push(pos, near)
		c["moving"] = v.length() > 6.0
		if v.length() > 1.0:
			var before := float(c["phase"])
			c["phase"] = before + delta * clampf(v.length() / 60.0, 0.4, 2.0)
			if landed(before, float(c["phase"])):
				puffs.append(pos)
			c["face"] = 1 if v.x >= 0.0 else -1
		var nx := pos + Vector2(v.x, 0) * delta
		if free.call(nx):
			pos = nx
		var ny := pos + Vector2(0, v.y) * delta
		if free.call(ny):
			pos = ny
		if bool(c["penned"]) and pen.has_area():
			pos = clamp_to_pen(pos, pen)
		c["pos"] = pos
	return puffs

## Lazy wander inside the pen (never leaves the rectangle; the pen is in site-local px).
static func pen_vel(pos: Vector2, pen: Rect2, t: float, idx: int) -> Vector2:
	var inner := pen.grow(-14.0)
	var goal := inner.position + inner.size * Vector2(0.5 + 0.4 * cos(t * 0.35 + idx * 2.1), 0.5 + 0.4 * sin(t * 0.31 + idx * 1.3))
	var to := goal - pos
	return to.limit_length(1.0) * WANDER_SPEED

## Soft push away from crowding neighbours (px/s): tamed hoppers fan out instead of stacking in one spot.
const CROWD_R := 24.0
const CROWD_PUSH := 55.0
static func crowd_push(pos: Vector2, others: Array) -> Vector2:
	var out := Vector2.ZERO
	for o in others:
		var away: Vector2 = pos - o
		var d := away.length()
		if d >= CROWD_R:
			continue
		out += (away / d if d > 0.01 else Vector2.RIGHT.rotated(pos.x * 0.7 + pos.y)) * (1.0 - d / CROWD_R)
	return out.limit_length(1.0) * CROWD_PUSH

static func clamp_to_pen(pos: Vector2, pen: Rect2) -> Vector2:
	var inner := pen.grow(-8.0)
	return Vector2(clampf(pos.x, inner.position.x, inner.end.x), clampf(pos.y, inner.position.y, inner.end.y))

## Fleece waiting on hopper `i` today: 1 for a free-roaming tamed one, up to PEN_STOCK days' worth when penned.
func fleece_stock(i: int, day: int) -> int:
	var c: Dictionary = creatures[i]
	if not bool(c["tamed"]):
		return 0
	var days := maxi(day - int(c["fleece_day"]), 0)
	return mini(days, PEN_STOCK) if bool(c["penned"]) else mini(days, 1)

## Gate: standing at the pen, call nearby tamed hoppers in; with none near, let the penned ones out.
## `day` keeps a hopper that just came in from banking a surprise pile. Returns "penned", "released" or "none".
func toggle_pen(player: Vector2, pen: Rect2, day: int) -> String:
	if player.distance_to(pen.get_center()) > PEN_REACH + maxf(pen.size.x, pen.size.y) * 0.25:
		return "none"
	var n := 0
	for c in creatures:
		if bool(c["tamed"]) and not bool(c["penned"]) and creatures.find(c) != ridden and (c["pos"] as Vector2).distance_to(player) <= PEN_CALL:
			c["penned"] = true
			c["fleece_day"] = maxi(int(c["fleece_day"]), day - 1)
			n += 1
	if n > 0:
		return "penned"
	for c in creatures:
		if bool(c["penned"]):
			c["penned"] = false
			n += 1
	return "released" if n > 0 else "none"

func penned_count() -> int:
	var n := 0
	for c in creatures:
		if c["penned"]:
			n += 1
	return n

func nearest(player: Vector2, tamed_only := false, untamed_only := false) -> int:
	var best := -1
	var bd := REACH
	for i in creatures.size():
		var c: Dictionary = creatures[i]
		if tamed_only and not c["tamed"]:
			continue
		if untamed_only and c["tamed"]:
			continue
		var d := (c["pos"] as Vector2).distance_to(player)
		if d < bd:
			bd = d
			best = i
	return best

## Feeding tames the nearest wild hopper. A shy one must be cornered: it only lets you close when its flee
## push is tiny, so feeding works when you creep (not sprint) up; the view passes `creeping`.
func feed(player: Vector2, food: String, creeping: bool) -> String:
	if not food in spec()["foods"]:
		return "bad_food"
	var i := nearest(player, false, true)
	if i < 0:
		return "none"
	if not creeping:
		return "spooked"
	creatures[i]["tamed"] = true
	return "tamed"

func fleece_ready(i: int, day: int) -> bool:
	return fleece_stock(i, day) > 0

## Collects fleece from the nearest tamed hopper that has grown some. Returns count (0 when none).
func collect(player: Vector2, day: int) -> int:
	var n := 0
	for i in creatures.size():
		if fleece_ready(i, day) and (creatures[i]["pos"] as Vector2).distance_to(player) < REACH:
			n += fleece_stock(i, day)
			creatures[i]["fleece_day"] = day
	return n

func tamed_count() -> int:
	var n := 0
	for c in creatures:
		if c["tamed"]:
			n += 1
	return n

func to_dict() -> Dictionary:
	var t := []
	for i in creatures.size():
		if creatures[i]["tamed"]:
			t.append([i, int(creatures[i]["fleece_day"]), 1 if creatures[i]["penned"] else 0])
	return {"tamed": t}

func from_dict(d: Dictionary) -> void:
	for e in d.get("tamed", []):
		var i := int(e[0])
		if i >= 0 and i < creatures.size():
			creatures[i]["tamed"] = true
			creatures[i]["fleece_day"] = int(e[1])
			creatures[i]["penned"] = e.size() > 2 and int(e[2]) > 0
