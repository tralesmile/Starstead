class_name FestKids
extends RefCounted
## Pure rules for Pip and Wren in the festival-day plaza crowd (drawn by FestivalGround): out from the plaza's
## opening until supper (never after dusk, never on other days, never while the festival game is on), chasing
## each other round the centrepiece in a loop: a run of RUN seconds, a breather of REST, again. Deterministic in t.

const ARRIVE := 240.0      # GameClock minutes (from 06:00): 10:00, when the plaza opens
const HOME := 720.0        # 18:00: home for supper before dusk
const CENTRE := Vector2(5745, 229)   # loop centre: round the centrepiece (FestivalGround.CENTRE 5736,234)
const RADII := Vector2(29, 26)
const RUN := 8.0
const SPEED := TAU * 2.0 / RUN   # rad/s: two whole laps per run (~42 px/s), so every breather is at the same spot
const REST_AT := PI * 0.5 + 0.5  # Pip stops here: in front of the centrepiece, where you can see them
const REST := 3.0
const LAG := 0.95          # rad: Wren chases a step behind Pip
const SCALE := 0.9         # kids.png is child-sized already; same as EggHunt.KID_SCALE

## Are the kids out in the plaza on this day at this time?
static func out_at(day: int, minutes: float, game_on: bool) -> bool:
	return not game_on and not FestivalModel.on(day).is_empty() and minutes >= ARRIVE and minutes < HOME

## True while the chase is on (else they stand catching their breath).
static func running(t: float) -> bool:
	return fposmod(t, RUN + REST) < RUN

## Angle round the loop: grows only while running, so the positions never jump.
static func angle(kid: int, t: float) -> float:
	var period := RUN + REST
	var n := floorf(t / period)
	var ran := n * RUN + minf(t - n * period, RUN)
	return REST_AT + ran * SPEED - float(kid) * LAG

## Feet position of kid 0 (Pip) or 1 (Wren) at time t (seconds).
static func pos(kid: int, t: float) -> Vector2:
	var a := angle(kid, t)
	return CENTRE + Vector2(cos(a) * RADII.x, sin(a) * RADII.y)

## Facing (0 down, 1 left, 2 up, 3 right): along the run, else towards the other kid.
static func facing(kid: int, t: float) -> int:
	var d: Vector2
	if running(t):
		var a := angle(kid, t)
		d = Vector2(-sin(a) * RADII.x, cos(a) * RADII.y)
	else:
		d = pos(1 - kid, t) - pos(kid, t)
	if absf(d.x) > absf(d.y):
		return 3 if d.x > 0.0 else 1
	return 0 if d.y > 0.0 else 2

## Sheet column: idle (0) while resting, the six walk frames (1..6) while running.
static func column(kid: int, t: float) -> int:
	return 1 + int(t * 12.0 + float(kid) * 3.0) % 6 if running(t) else 0

## Little hop while running (pixels up).
static func bob(kid: int, t: float) -> float:
	return roundf(absf(sin(t * 12.0 + float(kid))) * 1.5) if running(t) else 0.0
