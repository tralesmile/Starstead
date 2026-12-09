class_name MoonWalk
extends RefCounted
## Pure low-gravity movement (unit-tested): a slow-to-start, long-gliding walk with a bounding gait, a floating
## leap (Space) that carries your take-off speed with only a little suit-jet steering, and dust that flies in
## clean parabolas because there is no air to slow or billow it. Distances world px, times seconds.

const GRAVITY := 80.0        # about a sixth of the Earth-side feel
const LEAP_V := 56.0         # take-off speed upwards: 19.6 px high, 1.4 s in the air
const PUSH := 96.0           # a leap while moving is at least this fast along the ground
const WALK_MULT := 0.85
const GRIP := 0.3            # boots on loose dust: slow to start, slow to stop
const AIR_ACCEL := 36.0      # px/s^2 from the suit jets while airborne
const BOB := 3.0             # px of bounce while walking
const BOB_RATE := 2.2        # bounds per second at full pace
const RECOVER := 0.22        # after landing, before the next leap
const LAND_BRAKE := 0.82     # speed kept on touchdown (a flat-footed landing); see land_brake()
const LAND_SOFT := 0.92      # speed kept after a gentle hop
const LAND_HARD := 0.66      # speed kept after a full-speed leap: the boots dig in and the dust drags
const LAND_SLOW := 40.0
const LAND_FAST := 130.0

var h := 0.0                 # height of the leap, px
var vz := 0.0
var airborne := false
var rest := 0.0
var bob_t := 0.0
var land_speed := 0.0         # ground speed at the last touchdown
var landed := false          # true for the one step on which the boots touch down
var took_off := false
var grip_mult := 1.0         # boot grip on this site's ground (MoonWalk.ice_grip(slick), set once on entering)
var ground_mult := 1.0       # 1.0 on firm ground; < 1 in a crater's loose dust (set by MoonView each frame)

## Boots sink into the loose dust on a crater floor: 1.0 on the rim and outside, down to DUST_MIN in the middle.
## `craters` are the model's {pos (px top-left), frame} entries (128x96 sprites); `at` is in the same space.
const DUST_MIN := 0.78
## Boots on a polar ice sheet: slick 1.0 is plain regolith, down to 0.5 on the slickest ice (grip 0.4x, so
## you start slowly and slide a long way after letting go).
static func ice_grip(slick: float) -> float:
	return lerpf(0.4, 1.0, (clampf(slick, 0.5, 1.0) - 0.5) / 0.5)

static func crater_mult(craters: Array, at: Vector2) -> float:
	var best := 1.0
	for c in craters:
		var mid: Vector2 = (c["pos"] as Vector2) + Vector2(64, 48)
		var d := Vector2((at.x - mid.x) / 50.0, (at.y - mid.y) / 34.0).length()   # 1.0 = the rim
		if d < 1.0:
			var k := smoothstep(1.0, 0.45, d)
			best = minf(best, lerpf(1.0, DUST_MIN, k))
	return best

## Ice glints: n deterministic sparkle spots {pos (px inside w x h cells), phase 0..1} for a polar ice sheet.
static func glint_points(seed_: int, n: int, w: int, h: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out := []
	for i in n:
		out.append({"pos": Vector2(rng.randf_range(8.0, w * 32.0 - 8.0), rng.randf_range(10.0, h * 32.0 - 8.0)), "phase": rng.randf()})
	return out

## One column of an aurora curtain (px, sky space: 0 = the north rim, negative = up). x01 = 0..1 across the sky, t in s.
## Returns {"base": lower edge, "height": curtain length, "alpha": peak brightness}: the folds drift slowly sideways and the glow breathes.
static func aurora_column(band: int, x01: float, t: float) -> Dictionary:
	var ph := float(band) * 2.1
	var fold := sin(x01 * 9.0 + t * 0.21 + ph) * 0.5 + sin(x01 * 23.0 - t * 0.37 + ph * 1.7) * 0.25   # -0.75..0.75
	var breathe := 0.65 + 0.35 * sin(t * 0.5 + ph)
	var shape := clampf(0.5 + fold, 0.0, 1.0)
	return {"base": -22.0 - 30.0 * band - 14.0 * fold, "height": 34.0 + 40.0 * shape, "alpha": clampf(0.85 * shape * breathe, 0.0, 0.8)}

## Brightness 0..1 of one glint at time t (s): dark most of the cycle, a short sharp flash (about 12%), period 2.6 s.
static func glint_alpha(t: float, phase: float) -> float:
	var k := fposmod(t / 2.6 + phase, 1.0)
	if k > 0.12:
		return 0.0
	return sin(k / 0.12 * PI)

## Which way the i-th glint's ice facet faces (radians, golden-angle spread so neighbours differ).
static func glint_face(i: int) -> float:
	return fposmod(float(i) * 2.399963, 1.0) * TAU

## Direction of the sun (radians) at a clock hour 0..24: one slow turn per day.
static func sun_angle(hour: float) -> float:
	return fposmod(hour, 24.0) / 24.0 * TAU

## Flash strength 0.3..1 of a facet for the sun's direction: facets turned towards the sun burn brightest.
static func sun_gain(face: float, sun: float) -> float:
	return 0.3 + 0.7 * maxf(0.0, cos(face - sun))

## Dust grains take the site's ground tint (cool at Shackleton, warm at Tycho), lightened a little.
static func grain_color(tint: Color) -> Color:
	var base := Color(0.82, 0.83, 0.87, 0.95)
	return Color(clampf(base.r * tint.r, 0, 1), clampf(base.g * tint.g, 0, 1), clampf(base.b * tint.b, 0, 1), base.a)

## Drifting glow-spore i of the jungle at time t: a slow wandering loop around a fixed home spot inside a
## w x h cell site. Returns {pos (px), alpha 0..1}.
static func spore(i: int, t: float, w: int, h: int) -> Dictionary:
	var home := Vector2(fposmod(i * 0.754877, 1.0) * w * 32.0, fposmod(i * 0.569840, 1.0) * h * 32.0)
	var ph := fposmod(i * 0.618034, 1.0) * TAU
	var pos := home + Vector2(sin(t * 0.23 + ph) * 22.0 + sin(t * 0.71 + ph * 3.0) * 6.0, cos(t * 0.19 + ph) * 14.0 + sin(t * 0.53 + ph) * 5.0)
	return {"pos": pos, "alpha": 0.25 + 0.75 * pow(0.5 + 0.5 * sin(t * 1.3 + ph * 2.0), 2.0)}

## Take-off dust: a leap off loose crater dust throws a bigger plume. ground_mult 1.0 = firm ground.
## Returns {n: particle count, strength: throw}. Pure so it can be tested.
static func leap_dust(ground_mult: float) -> Dictionary:
	var k := clampf((1.0 - ground_mult) / (1.0 - DUST_MIN), 0.0, 1.0)
	return {"n": 12 + roundi(10.0 * k), "strength": 26.0 * (1.0 + 0.7 * k)}

## Share of ground speed kept on touchdown: a gentle hop barely slows you, a full-speed leap digs the boots in.
static func land_brake(speed: float) -> float:
	var k := clampf((speed - LAND_SLOW) / (LAND_FAST - LAND_SLOW), 0.0, 1.0)
	return lerpf(LAND_SOFT, LAND_HARD, k * k * (3.0 - 2.0 * k))

## Sprite squash (seconds of recovery) for a touchdown at `speed`: harder landings crouch longer.
static func land_squash(speed: float) -> float:
	return lerpf(0.14, 0.3, clampf((speed - LAND_SLOW) / (LAND_FAST - LAND_SLOW), 0.0, 1.0))

static func air_time(v0: float = LEAP_V, g: float = GRAVITY) -> float:
	return 2.0 * v0 / g

static func apex(v0: float = LEAP_V, g: float = GRAVITY) -> float:
	return v0 * v0 / (2.0 * g)

func can_leap() -> bool:
	return not airborne and rest <= 0.0

## Takes off. Returns the ground velocity to carry: standing still goes straight up, moving gets a push.
func leap(ground_v: Vector2, input: Vector2) -> Vector2:
	if not can_leap():
		return ground_v
	airborne = true
	took_off = true
	h = 0.0
	vz = LEAP_V
	bob_t = 0.0
	var dir := input if input.length() > 0.1 else (ground_v if ground_v.length() > 25.0 else Vector2.ZERO)
	if dir == Vector2.ZERO:
		return Vector2.ZERO
	return dir.normalized() * maxf(PUSH, ground_v.length())

## One step. `speed` is the walker's Earth top speed after every other multiplier. Returns the ground velocity.
func step(v: Vector2, input: Vector2, delta: float, speed: float) -> Vector2:
	landed = false
	if airborne:
		# exact for constant gravity, so the arc does not depend on the frame rate
		h += vz * delta - 0.5 * GRAVITY * delta * delta
		vz -= GRAVITY * delta
		var top := maxf(v.length(), speed * WALK_MULT)
		var out := (v + input.limit_length(1.0) * AIR_ACCEL * delta).limit_length(top)
		if h <= 0.0 and vz < 0.0:
			h = 0.0
			vz = 0.0
			airborne = false
			landed = true
			rest = RECOVER
			land_speed = v.length()
			out *= land_brake(land_speed)
		return out
	rest = maxf(0.0, rest - delta)
	var top := speed * WALK_MULT * ground_mult
	var ground := PlayerMath.accelerate(v, input, delta, top, GRIP * grip_mult)
	var pace := clampf(ground.length() / maxf(top, 1.0), 0.0, 1.0)
	if pace > 0.2:
		bob_t = fposmod(bob_t + delta * BOB_RATE * pace, 1.0)
	else:
		bob_t = 0.0
	return ground

## What the sprite is lifted by: the leap arc, or the walking bound.
func height() -> float:
	if airborne:
		return h
	return BOB * 4.0 * bob_t * (1.0 - bob_t)

## Dust in a vacuum: a plain parabola from the boot, no drag and no lift.
static func dust_pos(from: Vector2, v: Vector2, t: float) -> Vector2:
	return from + v * t + Vector2(0, 0.5 * GRAVITY * t * t)

## How long a grain thrown with upward speed -v.y takes to fall back to the height it left.
static func dust_life(v: Vector2) -> float:
	return maxf(0.0, -2.0 * v.y / GRAVITY)

## Launch velocity of grain i of n: a low fan to both sides, a little along the walker's own motion.
static func dust_vel(i: int, n: int, motion: Vector2, strength: float) -> Vector2:
	var a := TAU * (float(i) + 0.5) / float(maxi(n, 1))
	var k := 0.65 + 0.35 * fposmod(float(i) * 0.618, 1.0)
	var flat := Vector2(cos(a), sin(a) * 0.3) * strength * k
	return Vector2(flat.x + motion.x * 0.35, -absf(sin(a * 1.5)) * strength * 0.7 * k - 8.0 + minf(0.0, motion.y * 0.2))
