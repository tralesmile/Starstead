class_name RiderBump
extends RefCounted
## Pure soft-body bumping for the cross-country: the three rivals and your mount.
## A rival stays on its race distance and only slides sideways (r["off"], px added to its home lane) on a damped
## spring: round whoever is in the way, apart on contact, then home again. You are moved by the view through
## Player.knock, so walls and colliders still stop you.

const BODY := 34.0           # px between two bodies' ground points at first touch, measured east-west
const SQUASH := 0.65         # the footprint is shallower north-south
const MARGIN := 5.0          # px of air a rival tries to leave when passing
const LOOK := 110.0           # px ahead a rival starts to steer round someone
const BEHIND := 22.0         # px: someone this far back is still alongside
const OFF_MAX := 46.0        # px a rival strays from its home lane
const LANE_MIN := -96.0      # ... and never off the cleared ground
const LANE_MAX := 100.0
const SPRING := 8.0          # rad/s of the critically damped lane spring
const MAX_STEP := 1.0 / 60.0
const SIDE_SPEED := 110.0    # px/s: fastest sideways slide
const SEPARATE := 5.0        # 1/s: how fast an overlap eases apart
const BLOCK_MIN := 0.35      # slowest a rival held up behind someone goes (share of its pace)
const BUMP_MIN_CLOSE := 25.0 # px/s of closing speed that counts as a real bump, not a brush
const SHOVE_BASE := 220.0    # px/s shared out by weight on a bump ...
const SHOVE_MAX := 400.0     # ... growing with the closing speed up to this
const SOFT_PUSH := 6.0       # 1/s: your steady drift out of an overlap
const COOLDOWN := 0.5        # s before the same rival can bump you again
const SLOW_TIME := 0.35      # s a rival is checked after running into you
const SLOW_MULT := 0.8
const REAR_KEEP := 0.84      # share of your speed kept when you run into one from behind
const REAR_CONE := 0.5       # how far fore-and-aft (share of the distance) a contact must be to be "from behind"
const RIVAL_MASS := 450.0    # they ride horses (data/animals.json "weight")

## Distance between two ground points on the squashed footprint.
static func gap(a: Vector2, b: Vector2) -> float:
	var d := b - a
	return Vector2(d.x, d.y / SQUASH).length()

## How deep two bodies are into each other (px, 0 = apart).
static func overlap(a: Vector2, b: Vector2) -> float:
	return maxf(BODY - gap(a, b), 0.0)

## One passes over the other: mid-hop clear above, so they cannot touch.
static func passes_over(hop_a: float, hop_b: float) -> bool:
	return absf(hop_a - hop_b) >= HopMath.CLEAR

## The share of a shove that moves the one weighing `mine`: the heavier body gives less ground.
static func share(mine: float, theirs: float) -> float:
	return theirs / maxf(mine + theirs, 0.001)

static func clamp_off(i: int, off: float) -> float:
	var home := float(CrossCountry.RIVALS[i]["lane"])
	return clampf(off, maxf(-OFF_MAX, LANE_MIN - home), minf(OFF_MAX, LANE_MAX - home))

## The way rival r is heading, and the unit vector square to it toward the outside of the loop.
static func frame(r: Dictionary, lap_len: float) -> Array[Vector2]:
	var f := float(r["dist"]) / lap_len
	var fwd := CrossCountry.rival_velocity(int(r["i"]), float(r["dist"]), lap_len, 1.0).normalized()
	var out := CrossCountry.point(f, 1.0) - CrossCountry.point(f)
	var side := (out - fwd * out.dot(fwd)).normalized()
	var axes: Array[Vector2] = [fwd, side]
	return axes

static func _body(r: Dictionary, lap_len: float) -> Dictionary:
	var axes := frame(r, lap_len)
	return {"pos": CrossCountry.rider_pos(r, lap_len), "hop": HopMath.height(float(r["hop"])), "fwd": axes[0], "side": axes[1],
		"vel": axes[0] * float(r.get("spd", 0.0))}

## A ground point in the loop's own terms: Vector2(lap fraction 0..1, lane px outside the racing line).
## Steering uses these, so a bend does not make someone further along your lane look off to one side.
static func course_coords(pos: Vector2) -> Vector2:
	var d := pos - CrossCountry.centre()
	var lo := -CrossCountry.RY + 1.0
	var hi := 600.0
	for step_i in 22:
		var mid := (lo + hi) * 0.5
		if Vector2(d.x / (CrossCountry.RX + mid), d.y / (CrossCountry.RY + mid)).length_squared() > 1.0:
			lo = mid
		else:
			hi = mid
	var a := atan2(d.y / (CrossCountry.RY + lo), d.x / (CrossCountry.RX + lo))
	return Vector2(fposmod((a + PI / 2.0) / TAU, 1.0), lo)

## How far short of `off` the room on rival i's lane falls.
static func _short_of_room(i: int, off: float) -> float:
	return absf(clamp_off(i, off) - off)

## Where rival r wants its offset to be: 0 (home) unless someone is in the way. The nearest one decides, and
## the side it passes on is remembered so it does not dither.
static func steer_target(r: Dictionary, mine: Dictionary, others: Array, lap_len: float) -> float:
	var i := int(r["i"])
	var home := float(CrossCountry.RIVALS[i]["lane"])
	var off := float(r["off"])
	var f := fposmod(float(r["dist"]) / lap_len, 1.0)
	var per_f := (CrossCountry.point(f + 0.0005, home + off) - CrossCountry.point(f - 0.0005, home + off)).length() / 0.001
	var clear := (BODY + MARGIN) / gap(Vector2.ZERO, mine["side"])   # footprint px covered by 1 px sideways
	var best := 1e9
	var target := 0.0
	var passing := 0
	for o in others:
		if (o["pos"] as Vector2).distance_to(mine["pos"]) > LOOK * 1.5:
			continue
		var at := course_coords(o["pos"])
		var ahead := wrapf(at.x - f, -0.5, 0.5) * per_f
		if ahead < -BEHIND or ahead > LOOK or absf(ahead) >= best:
			continue
		var there := at.y - home                 # their place, as an offset from this rival's home lane
		if absf(there) >= clear and absf(there - off) >= clear:
			continue                             # the way home is already clear of them
		best = absf(ahead)
		var s := int(r["side"])
		if s == 0:
			if absf(there - off) > 4.0:
				s = -1 if there > off else 1     # away from the side they are on
			else:
				s = -1 if there >= -2.0 else 1   # dead ahead: the side nearer home
		var short := _short_of_room(i, there + s * clear)
		if short > 3.0 and _short_of_room(i, there - s * clear) < short:
			s = -s                               # more room the other way
		passing = s
		target = clamp_off(i, there + s * clear)
	r["side"] = passing
	return target

## One step of the whole field. `me` is {} or {"pos", "vel", "hop" (px off the ground), "mass"}.
## Rivals are moved in place. Returns {"push": Vector2 the least speed you drift out of an overlap at,
## "hits": [{"i", "knock": Vector2 to add to your knock, "at": contact point, "rear": you ran into them,
## "close": px/s}]}.
static func step(riders: Array, me: Dictionary, lap_len: float, dt: float) -> Dictionary:
	var out := {"push": Vector2.ZERO, "hits": []}
	if dt <= 0.0:
		return out
	var bodies: Array = []
	for r in riders:
		bodies.append(_body(r, lap_len))
		r["block"] = 1.0
		r["bump_cd"] = maxf(float(r["bump_cd"]) - dt, 0.0)
	var nudge: Array[float] = []   # sideways easing out of overlaps, applied after all pairs are read
	nudge.resize(riders.size())
	nudge.fill(0.0)
	for a in riders.size():
		for b in range(a + 1, riders.size()):
			var A: Dictionary = bodies[a]
			var B: Dictionary = bodies[b]
			var pen := overlap(A["pos"], B["pos"])
			if pen <= 0.0 or passes_over(A["hop"], B["hop"]):
				continue
			var lat := ((B["pos"] as Vector2) - (A["pos"] as Vector2)).dot(A["side"])
			var s := signf(lat) if absf(lat) > 0.5 else 1.0
			var move := pen * 0.5 * minf(SEPARATE * dt, 1.0)
			nudge[a] -= s * move
			nudge[b] += s * move
			var rear := a if ((B["pos"] as Vector2) - (A["pos"] as Vector2)).dot(A["fwd"]) > 0.0 else b
			_hold(riders[rear], bodies[rear], bodies[a + b - rear], pen)
	if not me.is_empty():
		for i in riders.size():
			_meet(riders[i], bodies[i], me, nudge, i, dt, out)
	for i in riders.size():
		var r: Dictionary = riders[i]
		var others: Array = []
		for j in riders.size():
			if j != i:
				others.append(bodies[j])
		if not me.is_empty():
			others.append(me)
		var target := steer_target(r, bodies[i], others, lap_len)
		var off := float(r["off"]) + nudge[i]
		var v := float(r["off_v"])
		var steps := ceili(dt / MAX_STEP - 0.001)   # the spring stays stable through a slow frame
		for k in steps:
			v += (SPRING * SPRING * (target - off) - 2.0 * SPRING * v) * (dt / steps)
			v = clampf(v, -SIDE_SPEED, SIDE_SPEED)
			off += v * (dt / steps)
		r["off"] = clamp_off(int(r["i"]), off)
		r["off_v"] = v if is_equal_approx(off, float(r["off"])) else 0.0
	return out

## The one behind eases off while it is into someone: the deeper, the slower (never a dead stop).
static func _hold(r: Dictionary, mine: Dictionary, front: Dictionary, pen: float) -> void:
	var ahead := ((front["pos"] as Vector2) - (mine["pos"] as Vector2)).dot(mine["fwd"])
	if ahead <= 2.0:
		return
	r["block"] = minf(float(r["block"]), lerpf(1.0, BLOCK_MIN, clampf(pen / (BODY * 0.4), 0.0, 1.0)))

static func _meet(r: Dictionary, body: Dictionary, me: Dictionary, nudge: Array[float], i: int, dt: float, out: Dictionary) -> void:
	var pen := overlap(body["pos"], me["pos"])
	if pen <= 0.0 or passes_over(body["hop"], me["hop"]):
		return
	var rel: Vector2 = (me["pos"] as Vector2) - (body["pos"] as Vector2)
	var n := rel.normalized() if rel.length() > 0.5 else -(body["side"] as Vector2)   # from them to you
	var mass := float(me["mass"])
	var mine := share(mass, RIVAL_MASS)    # your part of the give
	var lat := rel.dot(body["side"])
	var s := signf(lat) if absf(lat) > 0.5 else 1.0
	nudge[i] -= s * pen * (1.0 - mine) * minf(SEPARATE * dt, 1.0)
	_hold(r, body, me, pen)
	out["push"] = (out["push"] as Vector2) + n * pen * SOFT_PUSH * mine
	var close := ((body["vel"] as Vector2) - (me["vel"] as Vector2)).dot(n)
	if close < BUMP_MIN_CLOSE or float(r["bump_cd"]) > 0.0:
		return
	r["bump_cd"] = COOLDOWN
	var shove := minf(SHOVE_BASE + close, SHOVE_MAX)
	r["off_v"] = clampf(float(r["off_v"]) - s * shove * (1.0 - mine) * absf(n.dot(body["side"])), -SIDE_SPEED, SIDE_SPEED)
	var along := rel.dot(body["fwd"]) / maxf(rel.length(), 0.001)   # + you are in front, - you are behind
	var my_speed: float = (me["vel"] as Vector2).dot(body["fwd"])
	var you_rear := along < -REAR_CONE and my_speed > float(r.get("spd", 0.0))
	if along > REAR_CONE and float(r.get("spd", 0.0)) > my_speed:
		r["slow"] = SLOW_TIME
	(out["hits"] as Array).append({"i": i, "knock": n * shove * mine, "at": (body["pos"] as Vector2).lerp(me["pos"], 0.5), "rear": you_rear, "close": close})

## Your knock velocity with at least the soft push along its direction: a steady drift that never piles up.
static func soft_knock(knock: Vector2, push: Vector2) -> Vector2:
	if push.length() < 0.001:
		return knock
	var n := push.normalized()
	return knock + n * maxf(push.length() - knock.dot(n), 0.0)
