class_name CrowMath
extends RefCounted
## Dawn crow flock: a few crows hop up off the ground in the first minutes of the day and flap away overhead.

const COUNT := 5
const WINDOW := 24.0   # game minutes after 06:00 the flock is in the air

static func age(minutes: float) -> float:
	## 0..1 through the flight, -1 when no flock is up (after the window or at night).
	if minutes < 0.0 or minutes >= WINDOW:
		return -1.0
	return minutes / WINDOW

# The flight is a ground path (where the shadow falls) plus a height above it; the bird is drawn that much higher on screen.
const CRUISE := 58.0    # px above the ground at the top of the climb
const CLIMB := 0.17     # share of the window from leaving the ground to cruise height (about 3 s)
const SPEED := 640.0    # ground px per whole window once under way (about 38 px/s)
const EASE := 0.03      # run-up: the bird gathers speed over roughly this share
const HOP := 0.018      # a short crouch-hop just before leaving (about 0.3 s)
const HOP_HEIGHT := 3.0
const SHEET_FRAMES := 5  # crow.png: four wing frames, then the standing bird
const STAND_FRAME := 4
const CELL := 24         # px per crow.png frame
## Where each bird waits, from the flock anchor (the player when the flock shows up): the open ground beside the
## player, never on him or on the dock to the west of the spawn.
const STARTS := [Vector2(47, 5), Vector2(63, -8), Vector2(31, 17), Vector2(69, 19), Vector2(81, -9)]

## Moves each waiting spot to the nearest clear ground (not on the car, a prop, water or another bird).
## Returns one shift per bird, added to its whole path. `free` takes a world point.
const SETTLE_STEP := 8.0
const SETTLE_REACH := 112.0
const BIRD_GAP := 18.0

static func settle(anchor: Vector2, free: Callable) -> Array[Vector2]:
	var shifts: Array[Vector2] = []
	var taken: Array[Vector2] = []
	for i in COUNT:
		var want: Vector2 = anchor + STARTS[i]
		var found := Vector2.ZERO
		var ok := false
		var r := 0.0
		while r <= SETTLE_REACH and not ok:
			for k in (1 if r == 0.0 else 16):
				var p := want + Vector2.from_angle(PI / 2.0 + TAU * k / 16.0) * r   # south first: in front of props
				if free.call(p) and taken.all(func(q: Vector2) -> bool: return q.distance_to(p) >= BIRD_GAP):
					found = p - want
					taken.append(p)
					ok = true
					break
			r += SETTLE_STEP
		shifts.append(found)
	return shifts

## [move, bias] tried in this order when something is parked in the way. A bias above zero swings the flock's
## heading from east-north-east to south-east, so the climb passes below a car instead of across it.
const PLANS := [[Vector2.ZERO, 0.0], [Vector2(0, 28), 0.0], [Vector2(0, 20), 1.5], [Vector2(-8, 30), 1.5], [Vector2(-16, 40), 1.7], [Vector2(0, 52), 1.5], [Vector2(-24, 96), 0.0]]

## Samples of the take-off and climb (all birds) that are drawn across the parked car.
static func flight_hits(anchor: Vector2, shifts: Array, car_pos: Vector2, bias: float = 0.0) -> int:
	var hits := 0
	for i in shifts.size():
		for k in 26:   # from standing to a fifth of the window after leaving the ground
			if on_car(anchor + shifts[i] + pos(i, takeoff(i) + 0.008 * k, bias), car_pos):
				hits += 1
	return hits

## settle(), with the whole flock moved or turned if its climb would otherwise cross the car.
## Returns {"shift": one per bird, "bias": heading swing}.
static func settle_clear(anchor: Vector2, free: Callable, car_pos: Vector2) -> Dictionary:
	var best := {}
	var best_hits := 1 << 30
	for plan in PLANS:
		var shifts := settle(anchor + plan[0], free)
		for i in shifts.size():
			shifts[i] += plan[0]
		var hits := flight_hits(anchor, shifts, car_pos, plan[1])
		if hits < best_hits:
			best = {"shift": shifts, "bias": plan[1]}
			best_hits = hits
		if hits == 0:
			break
	return best

## Room a standing bird leaves round a prop's base, so the flock waits on open ground and not in the fish stall's clutter.
const PROP_SIDE := 32.0
const PROP_UP := 44.0
const PROP_DOWN := 22.0
const SOUTH_LIMIT := 52.0

static func in_view(p: Vector2, anchor: Vector2) -> bool:
	## Not so far south of the walker that the bird waits behind the prompt and hotbar.
	return p.y <= anchor.y + SOUTH_LIMIT

static func clear_of(p: Vector2, props: Array) -> bool:
	return props.all(func(q: Vector2) -> bool: return absf(p.x - q.x) > PROP_SIDE or p.y < q.y - PROP_UP or p.y > q.y + PROP_DOWN)

## True when a bird standing at p would sit on the car (its drawn box reaches higher than its wheels).
static func on_car(p: Vector2, car_pos: Vector2) -> bool:
	return Rect2(car_pos + Vector2(-40, -36), Vector2(80, 58)).has_point(p)

static func takeoff(i: int) -> float:
	## Share of the window at which bird i leaves the ground; the outer birds go first, one after another.
	return 0.05 + 0.017 * float(COUNT - 1 - i)

static func airborne(i: int, a: float) -> bool:
	return a > takeoff(i)

static func ground(i: int, a: float, bias: float = 0.0) -> Vector2:
	## Ground point under bird i (offset from the anchor): still until take-off, then away to the east, fanning out.
	var u := maxf(a - takeoff(i), 0.0)
	var dist := SPEED * (u - EASE * (1.0 - exp(-u / EASE)))
	var lane := float(i) - float(COUNT - 1) * 0.5
	return STARTS[i] + Vector2(1.0, -0.2 - 0.09 * lane + bias).normalized() * dist

static func altitude(i: int, a: float) -> float:
	## Height above the ground in px: 0 standing, one small hop, then a steady climb to cruise height.
	var u := a - takeoff(i)
	if u <= 0.0:
		var h := (u + HOP) / HOP   # 0..1 through the hop
		return HOP_HEIGHT * sin(h * PI) if h > 0.0 else 0.0
	var k := clampf(u / CLIMB, 0.0, 1.0)
	var cruise := CRUISE + 5.0 * float((i * 3) % COUNT) - 10.0
	return cruise * (1.0 - (1.0 - k) * (1.0 - k))

static func pos(i: int, a: float, bias: float = 0.0) -> Vector2:
	## Where the bird itself is (offset from the anchor): its ground point raised by its height, with a slight bob aloft.
	var h := altitude(i, a)
	var bob := sin(a * 70.0 + float(i) * 1.9) * 2.0 * clampf(h / CRUISE, 0.0, 1.0)
	return ground(i, a, bias) + Vector2(0.0, bob - h)

static func shadow_size(h: float) -> Vector2:
	## Ground shadow in px: smaller the higher the bird.
	var k := clampf(h / CRUISE, 0.0, 1.0)
	return Vector2(roundf(lerpf(10.0, 5.0, k)), roundf(lerpf(4.0, 2.0, k)))

static func shadow_alpha(h: float) -> float:
	## And fainter.
	return lerpf(0.34, 0.17, clampf(h / CRUISE, 0.0, 1.0))

static func alpha(a: float) -> float:
	## Fully visible, fading over the last 20% of the flight.
	return clampf((1.0 - a) / 0.2, 0.0, 1.0)

static func frame(i: int, t: float) -> int:
	## Wing frame 0..3 (up, level, down, recovering), each bird out of step.
	return int(fposmod(t * 10.0 + float(i) * 1.3, 4.0))

# ---- crows perched on ripe crops (daytime, uncovered by a scarecrow) ----
const PERCH_START := 60.0    # minutes after 06:00 (07:00)
const PERCH_END := 600.0     # 16:00
const PERCH_MAX := 3
const STARTLE_DIST := 72.0   # px: walk closer and they flap off
const FLEE_TIME := 2.2

static func perch_window(minutes: float) -> bool:
	return minutes >= PERCH_START and minutes < PERCH_END

static func _roll(cell: Vector2i, day: int) -> float:
	return fposmod(float(hash(Vector3i(cell.x, cell.y, day * 13 + 7))) * 0.0001, 1.0)

## Up to PERCH_MAX ripe cells today's crows sit on, deterministic per day.
static func perch_cells(ripe: Array, day: int) -> Array:
	var cells := ripe.duplicate()
	cells.sort_custom(func(a, b): return _roll(a, day) < _roll(b, day))
	return cells.slice(0, PERCH_MAX)

static func startled(player_px: Vector2, crow_px: Vector2) -> bool:
	return player_px.distance_to(crow_px) < STARTLE_DIST

## Offset of a startled crow t seconds after the scare: lifts, flaps away from the player (dir -1/1).
static func flee_offset(i: int, t: float, away: Vector2) -> Vector2:
	var d := away.normalized() if away.length() > 0.01 else Vector2.RIGHT
	var k := minf(t, FLEE_TIME)
	return d * (k * 110.0) + Vector2(0.0, -k * 70.0 - k * k * 10.0) + Vector2(0.0, sin(k * 20.0 + float(i)) * 2.0)

static func flee_alpha(t: float) -> float:
	return clampf((FLEE_TIME - t) / 0.6, 0.0, 1.0)

## Head dip 0..2 px while pecking the crop (a quick peck every ~1.3 s, each bird out of step).
static func peck(i: int, t: float) -> float:
	var p := fposmod(t * 0.77 + float(i) * 0.37, 1.0)
	return 2.0 * maxf(0.0, sin(p * 18.0)) if p < 0.17 else 0.0
