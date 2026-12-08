class_name FreighterVisit
extends RefCounted
## Pure rules and motion of the freighter that calls at the home pad on a morning after Starstead Freight earned
## money overnight: when it is due, where it may set down, how it comes down, unloads and leaves.
## Times are seconds since the visit began; heights are pixels above the ground. The drawing is FreighterVisitView.

const UNTIL_MINUTES := 480.0      # clock minutes count from 06:00, so this is 14:00
const NEAR := 220.0               # px from the rocket's foot
const START_H := 300.0
const TOUCH := 4.5                # touchdown
const UNLOAD_AT := TOUCH + 1.0
const CRATE_GAP := 0.6
const LEAVE_AT := TOUCH + 9.0     # engines start to spool
const GONE_AT := LEAVE_AT + 2.8
const CRATE_STAY := 45.0          # after the ship has started to leave
const CRATE_FADE := 2.0

## Once a day, in the morning, when last night's standing orders sold something.
static func due(last_night: int, visit_day: int, day: int, minutes: float) -> bool:
	return last_night > 0 and visit_day != day and minutes >= 0.0 and minutes < UNTIL_MINUTES

static func near(player: Vector2, rocket_foot: Vector2) -> bool:
	return player.distance_to(rocket_foot) <= NEAR

# --- where it sets down ---

## The ground the legs and the unloaded crates need.
static func ground_rect(foot: Vector2) -> Rect2:
	return Rect2(foot + Vector2(-46, -20), Vector2(92, 42))

## Everything the parked ship and its crates cover on screen.
static func art_rect(foot: Vector2) -> Rect2:
	return Rect2(foot + Vector2(-46, -62), Vector2(92, 84))

## Spots round the pad (`pad` in world px): beside it first, then a wider search on a half-cell grid.
static func candidates(pad: Rect2) -> Array[Vector2]:
	var out: Array[Vector2] = [
		Vector2(pad.position.x - 50, pad.end.y - 28), Vector2(pad.end.x + 50, pad.end.y - 28),
		Vector2(pad.position.x - 50, pad.position.y + 40), Vector2(pad.end.x + 50, pad.position.y + 40)]
	var wide := pad.grow(144.0)
	var y := wide.position.y
	while y <= wide.end.y:
		var x := wide.position.x
		while x <= wide.end.x:
			out.append(Vector2(x, y))
			x += 16.0
		y += 16.0
	return out

## The free candidate nearest the player (so the arrival is seen) whose picture clears every `avoid` rect and does
## not land on the player. `free.call(foot)` answers for the world. Vector2.INF when there is no room.
static func pick_spot(spots: Array[Vector2], player: Vector2, avoid: Array, free: Callable) -> Vector2:
	var order := spots.duplicate()
	order.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_squared_to(player) < b.distance_squared_to(player))
	for foot: Vector2 in order:
		var art := art_rect(foot)
		if art.grow(14.0).has_point(player):
			continue
		if avoid.any(func(r: Rect2) -> bool: return r.intersects(art)):
			continue
		if free.call(foot):
			return foot
	return Vector2.INF

# --- motion ---

## Height above the ground: fast at the top, braking to a soft touch; then the spool and climb of any freighter.
static func height(t: float) -> float:
	if t < TOUCH:
		var u := 1.0 - clampf(t / TOUCH, 0.0, 1.0)
		return START_H * u * u
	if t < LEAVE_AT:
		return 0.0
	return FreightModel.lift_height(t - LEAVE_AT)

## Pixels the hull sits below its rest height: the legs squat and rebound after the touch.
static func squat(t: float) -> float:
	return 0.0 if t >= LEAVE_AT else roundf(LandingMath.settle(t - TOUCH, false))

static func shake(t: float) -> float:
	return FreightModel.spool_shake(t - LEAVE_AT)

## freighter.png frame: 0 parked, 1 small thrust (legs down), 2 big thrust (legs folded).
static func frame(t: float) -> int:
	var h := height(t)
	if t < TOUCH:
		return 2 if h > 48.0 else 1
	if t < LEAVE_AT:
		return 0
	return 2 if h > 6.0 else 1

## The ground shadow: small and faint from high up, full under the parked ship.
static func shadow(h: float) -> Dictionary:
	var k := 1.0 - clampf(h / START_H, 0.0, 1.0)
	return {"scale": lerpf(0.3, 1.0, k), "alpha": lerpf(0.1, 0.36, k)}

## The ship fades in out of the sky and fades out as it climbs away.
static func ship_alpha(t: float) -> float:
	if t >= GONE_AT or t < 0.0:
		return 0.0
	return clampf((START_H - height(t)) / 70.0, 0.0, 1.0)

# --- the cargo ---

static func crate_count(earned: int) -> int:
	if earned < 500:
		return 2
	return 3 if earned < 1500 else 4

## Where crate i sits, from the ship's foot: set down either side of the legs.
static func crate_spot(i: int) -> Vector2:
	var spots: Array[Vector2] = [Vector2(-36, 6), Vector2(36, 8), Vector2(-24, 19), Vector2(23, 20)]
	return spots[i % spots.size()]

static func crate_time(i: int) -> float:
	return UNLOAD_AT + i * CRATE_GAP

static func crates_out(t: float, n: int) -> int:
	if t < UNLOAD_AT:
		return 0
	return mini(n, int((t - UNLOAD_AT) / CRATE_GAP) + 1)

const DROP_FALL := 0.22
const DROP_FROM := 22.0

## Height of a crate `dt` seconds after it leaves the hold: it falls under gravity, hops once and lies still.
static func crate_drop(dt: float) -> float:
	if dt < DROP_FALL:
		var u := clampf(dt / DROP_FALL, 0.0, 1.0)
		return DROP_FROM * (1.0 - u * u)
	var v := (dt - DROP_FALL) / 0.18
	return 4.0 * 4.0 * v * (1.0 - v) if v < 1.0 else 0.0

static func crate_alpha(t: float) -> float:
	return clampf((LEAVE_AT + CRATE_STAY + CRATE_FADE - t) / CRATE_FADE, 0.0, 1.0)

static func over(t: float) -> bool:
	return t >= LEAVE_AT + CRATE_STAY + CRATE_FADE

static func message(earned: int) -> String:
	return "Your freighter is in: last night's cargo made $%d (it waits in your freight account)" % earned
