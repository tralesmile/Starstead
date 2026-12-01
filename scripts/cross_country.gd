class_name CrossCountry
extends RefCounted
## Pure rules for the Meadow Cross-Country: an open-world loop in the south farmland ridden on your own tamed mount.
## Ride through the flag gates in order, jump the rail fences (or lose time going round them) and beat three riders.

const CENTRE_CELL := Vector2i(52, 87)
const RX := 512.0            # px
const RY := 288.0
const LAPS := 2
const GATES := 8
const GATE_R := 78.0         # px: how close to a flag gate counts as riding through it
const FENCE_AT := [0.1875, 0.4375, 0.6875, 0.9375]   # lap fraction (by angle), midway between two gates
const FENCE_HALF := 74.0     # px either side of the racing line
const CLEAR_CELLS := 3.2     # props are removed this close to the loop
const FEE := 15
const PRIZES := [110, 45, 15, 0]
const STUMBLE_TIME := 0.9
const STUMBLE_MULT := 0.4
const STUMBLE_STAMINA := 0.15
const CLEAN_STAMINA := 0.07  # a well-timed jump lets the mount catch some breath
const COUNTDOWN := 3.0
const MEND_TIME := 4.0        # s a snapped rail stays down
## Rival pace as a share of your own mount's un-sprinted top speed, so a cow and a horse both get a fair race.
const RIVALS := [
	{"name": "Old Bram", "pace": 0.8, "lane": -48.0, "clip": 0.18},
	{"name": "Petra", "pace": 0.91, "lane": 40.0, "clip": 0.10},
	{"name": "Juno", "pace": 1.02, "lane": 80.0, "clip": 0.06},
]

static func centre() -> Vector2:
	return (Vector2(CENTRE_CELL) + Vector2(0.5, 0.5)) * 32.0

## Point on the loop at lap fraction f (0 = the start post at the north side, clockwise on screen).
static func point(f: float, lane: float = 0.0) -> Vector2:
	var a := -PI / 2.0 + TAU * f
	return centre() + Vector2(cos(a) * (RX + lane), sin(a) * (RY + lane))

static func tangent(f: float) -> Vector2:
	var a := -PI / 2.0 + TAU * f
	return Vector2(-sin(a) * RX, cos(a) * RY).normalized()

static func start_pos() -> Vector2:
	return point(0.0)

static func lap_length() -> float:
	var sum := 0.0
	var prev := point(0.0)
	for i in range(1, 97):
		var p := point(i / 96.0)
		sum += prev.distance_to(p)
		prev = p
	return sum

static func gate_pos(i: int) -> Vector2:
	## Gate i (0-based) in riding order; the last gate of each lap is the start/finish post.
	return point(float((i % GATES) + 1) / GATES)

static func total_gates() -> int:
	return GATES * LAPS

static func passes_gate(pos: Vector2, next: int) -> bool:
	return next < total_gates() and pos.distance_to(gate_pos(next)) <= GATE_R

## The two ends of fence k, laid straight across the racing line.
static func fence(k: int) -> Array[Vector2]:
	var f: float = FENCE_AT[k]
	var p := point(f)
	var n := tangent(f).orthogonal()
	var out: Array[Vector2] = [p - n * FENCE_HALF, p + n * FENCE_HALF]
	return out

## The same two ends, northern one first: the order the fence is built in, piece 0 starting at the first.
static func fence_north_first(k: int) -> Array[Vector2]:
	var e := fence(k)
	if e[0].y > e[1].y:
		e.reverse()
	return e

## Broken rails are {Vector2i(fence, piece): {"left": seconds until mended, ...}}.
## Marks a rail as snapped; false if it is already down (it breaks once until it is mended).
static func break_rail(broken: Dictionary, key: Vector2i) -> bool:
	if broken.has(key):
		return false
	broken[key] = {"left": MEND_TIME}
	return true

## Ages every broken rail, each on its own clock. Returns the ones due to be mended (still in `broken`).
static func age_rails(broken: Dictionary, delta: float) -> Array:
	var due: Array = []
	for key in broken:
		broken[key]["left"] = float(broken[key]["left"]) - delta
		if float(broken[key]["left"]) <= 0.0:
			due.append(key)
	return due

## Which fence the step from a to b crossed, or -1.
static func crossed_fence(a: Vector2, b: Vector2) -> int:
	if a.distance_squared_to(b) < 0.0001 or a.distance_squared_to(b) > 64.0 * 64.0:   # a teleport is not a jump
		return -1
	for k in FENCE_AT.size():
		var e := fence(k)
		if Geometry2D.segment_intersects_segment(a, b, e[0], e[1]) != null:
			return k
	return -1

static func near_course(cell: Vector2i) -> bool:
	var d := (Vector2(cell) + Vector2(0.5, 0.5)) * 32.0 - centre()
	if absf(d.x) > RX + 200.0 or absf(d.y) > RY + 200.0:
		return false
	var best := 1e12
	for i in 96:
		best = minf(best, ((Vector2(cell) + Vector2(0.5, 0.5)) * 32.0).distance_squared_to(point(i / 96.0)))
	return best <= pow(CLEAR_CELLS * 32.0, 2.0)

## Riding this far from the loop gives the race up.
static func abandoned(pos: Vector2) -> bool:
	var d := pos - centre()
	return Vector2(d.x / RX, d.y / RY).length() > 2.2

## --- rivals ---
static func rider(i: int) -> Dictionary:
	return {"i": i, "dist": -14.0 * i, "stumble": 0.0, "next_fence": 0, "done": -1.0, "hop": -1.0,
		"off": 0.0, "off_v": 0.0, "side": 0, "block": 1.0, "slow": 0.0, "bump_cd": 0.0, "spd": 0.0}   # bumping: RiderBump

## Which fence number (counting up over all laps) sits at what distance along the race.
static func fence_dist(n: int, lap_len: float) -> float:
	return (float(n / FENCE_AT.size()) + float(FENCE_AT[n % FENCE_AT.size()])) * lap_len

## A rival clips a rail on some jumps. Seeded, so one race is repeatable and different days differ.
static func rival_clips(seed_v: int, i: int, n: int) -> bool:
	var r := float(absi(hash(Vector3i(seed_v, i, n))) % 1000) / 1000.0
	return r < float(RIVALS[i]["clip"])

## Advances one rival. Returns the fence (0-based, on the loop) whose rail they clipped in this step, or -1;
## r["clip_speed"] is then the pace along the race at which they hit it.
static func step_rider(r: Dictionary, top: float, t: float, dt: float, seed_v: int, lap_len: float) -> int:
	if float(r["done"]) >= 0.0:
		r["spd"] = 0.0
		return -1
	var clipped := -1
	var i: int = r["i"]
	var spd := top * float(RIVALS[i]["pace"]) * clampf(0.4 + t / 2.0, 0.4, 1.0)   # a standing start
	if float(r["stumble"]) > 0.0:
		r["stumble"] = maxf(float(r["stumble"]) - dt, 0.0)
		spd *= STUMBLE_MULT
	spd *= float(r["block"])   # held up behind someone
	if float(r["slow"]) > 0.0:
		r["slow"] = maxf(float(r["slow"]) - dt, 0.0)
		spd *= RiderBump.SLOW_MULT
	r["spd"] = spd
	var before := float(r["dist"])
	r["dist"] = before + spd * dt
	r["hop"] = HopMath.step(float(r["hop"]), dt)
	var n: int = r["next_fence"]
	if n < FENCE_AT.size() * LAPS:
		var fd := fence_dist(n, lap_len)
		if float(r["hop"]) < 0.0 and fd - float(r["dist"]) <= spd * HopMath.DUR * 0.5 and not rival_clips(seed_v, i, n):
			r["hop"] = 0.0
		if before < fd and float(r["dist"]) >= fd:
			r["next_fence"] = n + 1
			if rival_clips(seed_v, i, n):
				r["stumble"] = STUMBLE_TIME
				r["clip_speed"] = spd
				clipped = n % FENCE_AT.size()
	if float(r["dist"]) >= lap_len * LAPS:
		r["done"] = t
	return clipped

static func rider_pos(r: Dictionary, lap_len: float) -> Vector2:
	return point(float(r["dist"]) / lap_len, float(RIVALS[int(r["i"])]["lane"]) + float(r["off"]))

## Ground velocity (px/s) of rival i at this race distance, moving at `speed` px/s of race distance.
## An outer lane covers more ground than the racing line in the same time.
static func rival_velocity(i: int, dist: float, lap_len: float, speed: float) -> Vector2:
	var lane := float(RIVALS[i]["lane"])
	var f := dist / lap_len
	const E := 0.0005
	return (point(f + E, lane) - point(f - E, lane)) / (2.0 * E * lap_len) * speed

## Where rival i's lane meets the line of fence k. A lane that passes just outside an end post gives that end.
## `off` is how far the rival has slid from its home lane.
static func rival_fence_point(i: int, k: int, off: float = 0.0) -> Vector2:
	var lane := float(RIVALS[i]["lane"]) + off
	var fk: float = FENCE_AT[k]
	var on := point(fk)
	var along := tangent(fk)
	var lo := fk - 0.04    # bisect for the lap fraction where the lane is level with the fence line
	var hi := fk + 0.04
	for step in 24:
		var mid := (lo + hi) * 0.5
		if (point(mid, lane) - on).dot(along) < 0.0:
			lo = mid
		else:
			hi = mid
	var e := fence(k)
	return Geometry2D.get_closest_point_to_segment(point(lo, lane), e[0], e[1])

## Which of the fence's n pieces (counted from its northern end) rival i rides through.
static func rival_segment(i: int, k: int, n: int, off: float = 0.0) -> int:
	var e := fence_north_first(k)
	var along := (rival_fence_point(i, k, off) - e[0]).dot(e[1] - e[0]) / e[0].distance_squared_to(e[1])
	return clampi(int(along * n), 0, n - 1)

## How loud a rival's rail crack is this far (px) from you: always under your own, faint across the course.
static func rival_gain(distance: float) -> float:
	return lerpf(0.7, 0.1, clampf((distance - 64.0) / 576.0, 0.0, 1.0))

## Your place (0 = first) when you finish: riders already home are ahead of you.
static func place(riders: Array) -> int:
	var p := 0
	for r in riders:
		if float(r["done"]) >= 0.0:
			p += 1
	return p

## Live standing while racing: how many riders are further along than you.
static func standing(riders: Array, my_dist: float) -> int:
	var p := 0
	for r in riders:
		if float(r["done"]) >= 0.0 or float(r["dist"]) > my_dist:
			p += 1
	return p

## Your distance along the race: whole gates ridden plus how far you are toward the next one.
static func my_dist(pos: Vector2, next: int, lap_len: float) -> float:
	var seg := lap_len / GATES
	if next >= total_gates():
		return lap_len * LAPS
	var left := clampf(pos.distance_to(gate_pos(next)) / seg, 0.0, 1.0)
	return (float(next) + 1.0 - left) * seg

static func prize(place_idx: int) -> int:
	return PRIZES[clampi(place_idx, 0, PRIZES.size() - 1)]

## One purse a day; after that the course is free practice.
static func purse_open(last_purse_day: int, day: int) -> bool:
	return day != last_purse_day

## --- a scripted rider (demo and balance tests) ---
static func autopilot_aim(pos: Vector2, next: int) -> Vector2:
	var a := (pos - centre())
	var f := fposmod((atan2(a.y / RY, a.x / RX) + PI / 2.0) / TAU, 1.0)
	return (point(f + 0.045) - pos).normalized()

static func autopilot_hops(pos: Vector2, vel: Vector2) -> bool:
	if vel.length() < 20.0:
		return false
	var ahead := pos + vel * (HopMath.DUR * 0.5)
	for k in FENCE_AT.size():
		var e := fence(k)
		if Geometry2D.segment_intersects_segment(pos, ahead, e[0], e[1]) != null:
			return true
	return false
