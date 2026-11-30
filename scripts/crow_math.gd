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

static func takeoff(i: int) -> float:
	## Share of the window at which bird i leaves the ground; the outer birds go first, one after another.
	return 0.05 + 0.017 * float(COUNT - 1 - i)

static func airborne(i: int, a: float) -> bool:
	return a > takeoff(i)

static func ground(i: int, a: float) -> Vector2:
	## Ground point under bird i (offset from the anchor): still until take-off, then away to the east, fanning out.
	var u := maxf(a - takeoff(i), 0.0)
	var dist := SPEED * (u - EASE * (1.0 - exp(-u / EASE)))
	var lane := float(i) - float(COUNT - 1) * 0.5
	return STARTS[i] + Vector2(1.0, -0.2 - 0.09 * lane).normalized() * dist

static func altitude(i: int, a: float) -> float:
	## Height above the ground in px: 0 standing, one small hop, then a steady climb to cruise height.
	var u := a - takeoff(i)
	if u <= 0.0:
		var h := (u + HOP) / HOP   # 0..1 through the hop
		return HOP_HEIGHT * sin(h * PI) if h > 0.0 else 0.0
	var k := clampf(u / CLIMB, 0.0, 1.0)
	var cruise := CRUISE + 5.0 * float((i * 3) % COUNT) - 10.0
	return cruise * (1.0 - (1.0 - k) * (1.0 - k))

static func pos(i: int, a: float) -> Vector2:
	## Where the bird itself is (offset from the anchor): its ground point raised by its height, with a slight bob aloft.
	var h := altitude(i, a)
	var bob := sin(a * 70.0 + float(i) * 1.9) * 2.0 * clampf(h / CRUISE, 0.0, 1.0)
	return ground(i, a) + Vector2(0.0, bob - h)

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
