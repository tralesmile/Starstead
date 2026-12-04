class_name MoonBuggy
extends MoonWalk
## Pure lunar-rover driving (unit-tested). Same hooks as the walker (Player.lunar), but the wheels grip
## dust even worse than boots: it takes a long time to get going, slides a long way when you lift off,
## and Space pops the whole buggy into a long low-gravity hop that carries its speed.

const TOP_MULT := 2.2       # on the walker's Earth top speed
const GRIP_BUGGY := 0.11    # of Earth grip: long drifts
const AIR_STEER := 14.0     # px/s^2 in the air (no jets on a buggy)
const HOP_V := 50.0         # take-off speed: about 15 px high, 1.25 s
const HOP_PUSH := 130.0
const LAND_KEEP := 0.9
const BRAKE_GRIP := 0.28    # brakes bite a little better than coasting
const SUSPENSION := 1.6     # px of body bounce on rough dust at speed
const WHEEL_FPS := 9.0
const SETTLE_AMP := 3.0     # px of squat for a hop that lands at full take-off speed
const SETTLE_DECAY := 5.0   # 1/s: the springs die out in about 0.8 s
const SETTLE_FREQ := 14.0   # rad/s: squat, then a small rebound

var land_t := 99.0          # seconds since the wheels last touched down
var land_v := 0.0           # downward speed of that touch-down

var top_mult := TOP_MULT   # set from MoonRover (upgrades, load)
var grip := GRIP_BUGGY
var slick := 1.0            # site ground grip (MoonModel.slick)

func leap(ground_v: Vector2, input: Vector2) -> Vector2:
	if not can_leap():
		return ground_v
	airborne = true
	took_off = true
	h = 0.0
	vz = HOP_V
	bob_t = 0.0
	var dir := input if input.length() > 0.1 else (ground_v if ground_v.length() > 25.0 else Vector2.ZERO)
	if dir == Vector2.ZERO:
		return Vector2.ZERO
	return dir.normalized() * maxf(HOP_PUSH, ground_v.length())

## Wheels dig into a crater's loose dust: grip falls to GRIP_CRATER of normal in the middle, and the
## top speed eases off a little (ground_mult 1.0 = firm ground, MoonWalk.DUST_MIN = crater centre).
const GRIP_CRATER := 0.6
static func crater_grip(ground_mult: float) -> float:
	var k := clampf((1.0 - ground_mult) / (1.0 - MoonWalk.DUST_MIN), 0.0, 1.0)
	return lerpf(1.0, GRIP_CRATER, k)

static func crater_top(ground_mult: float) -> float:
	var k := clampf((1.0 - ground_mult) / (1.0 - MoonWalk.DUST_MIN), 0.0, 1.0)
	return lerpf(1.0, 0.88, k)

## Wheels dig crater dust up into a bigger plume: up to 2.5x the grains thrown 1.6x as hard at a crater's middle.
static func slick_grip(base: float, slick_: float) -> float:
	return base * clampf(slick_, 0.5, 1.0)

## How hard the wheels slide on ice (0..1): 0 on firm ground, none below a third of top speed or with no steering,
## growing with the angle between the heading you steer and the way you actually travel, and with how slick the ground is.
static func ice_skid(v: Vector2, input: Vector2, slick_: float, top: float) -> float:
	if slick_ >= 1.0 or input.length() < 0.2 or top <= 0.0:
		return 0.0
	var s := v.length() / top
	if s < 0.33:
		return 0.0
	var turn := (1.0 - v.normalized().dot(input.normalized())) * 0.5   # 0 straight on .. 1 reversing
	return clampf(turn * 2.0 * minf(s, 1.0) * (1.0 - slick_) / 0.18, 0.0, 1.0)

## Loudness of the scrape sound for a given skid (0..1): silent below 0.15, then grows with the slide.
static func skid_gain(skid: float) -> float:
	return 0.0 if skid < 0.15 else clampf(0.25 + 0.55 * skid, 0.0, 0.8)

## Pitch of the scrape sound: higher the faster the rover goes, lower the harder it slides.
static func skid_pitch(skid: float, speed: float, top: float) -> float:
	var f := clampf(speed / maxf(top, 1.0), 0.0, 1.2)
	return clampf(0.85 + 0.3 * f - 0.15 * skid, 0.6, 1.3)

static func crater_plume(ground_mult: float) -> Dictionary:
	var k := clampf((1.0 - ground_mult) / (1.0 - MoonWalk.DUST_MIN), 0.0, 1.0)
	return {"n": lerpf(1.0, 2.5, k), "strength": lerpf(1.0, 1.6, k)}

func step(v: Vector2, input: Vector2, delta: float, speed: float) -> Vector2:
	landed = false
	var top := speed * top_mult * crater_top(ground_mult)
	if airborne:
		h += vz * delta - 0.5 * GRAVITY * delta * delta
		var vz_before := vz
		vz -= GRAVITY * delta
		var cap := maxf(v.length(), top * 0.5)
		var out := (v + input.limit_length(1.0) * AIR_STEER * delta).limit_length(cap)
		if h <= 0.0 and vz < 0.0:
			h = 0.0
			vz = 0.0
			airborne = false
			landed = true
			land_v = absf(vz_before)
			land_t = 0.0
			rest = 0.12
			out *= LAND_KEEP
		return out
	rest = maxf(0.0, rest - delta)
	land_t += delta
	var braking := input.length() > 0.1 and v.length() > 20.0 and v.normalized().dot(input.normalized()) < -0.3
	var ground := PlayerMath.accelerate(v, input, delta, top, (BRAKE_GRIP if braking else grip) * slick * crater_grip(ground_mult))
	var pace := clampf(ground.length() / maxf(top, 1.0), 0.0, 1.0)
	bob_t = fposmod(bob_t + delta * 3.0 * pace, 1.0) if pace > 0.3 else 0.0
	return ground

func height() -> float:
	if airborne:
		return h
	if land_t < 1.0:
		return settle(land_t, land_v) + SUSPENSION * 4.0 * bob_t * (1.0 - bob_t)
	return SUSPENSION * 4.0 * bob_t * (1.0 - bob_t)

## 0..3 wheel-turn phase: rolls with distance, stops when parked.
static func wheel_phase(t: float, speed: float, top: float) -> int:
	if speed < 6.0:
		return 0
	return int(t * WHEEL_FPS * clampf(speed / maxf(top, 1.0), 0.2, 1.0)) % 2

## Frame in moon_buggy.png: 0 down, 1 left, 2 right, 3 up (+4 for the alternate treads).
static func frame(facing_dir: Vector2, phase: int) -> int:
	var f := 0
	if absf(facing_dir.x) > absf(facing_dir.y):
		f = 2 if facing_dir.x > 0.0 else 1
	else:
		f = 0 if facing_dir.y >= 0.0 else 3
	return f + 4 * phase

## Distance a coasting buggy covers after you let go at speed v (px).
static func coast_distance(v: float) -> float:
	var v1 := Vector2(v, 0)
	var d := 0.0
	var dt := 1.0 / 60.0
	var n := 0
	while v1.length() > 1.0 and n < 1200:
		v1 = PlayerMath.accelerate(v1, Vector2.ZERO, dt, 100.0, GRIP_BUGGY)
		d += v1.length() * dt
		n += 1
	return d

## Tyre dust: grain count per second grows with speed; none when parked.
static func dust_rate(speed: float, top: float) -> float:
	return clampf((speed - 30.0) / maxf(top - 30.0, 1.0), 0.0, 1.0) * 26.0

## Wheel-spin at a standing start: grains per second thrown back while the driver is on the throttle below a
## third of top speed. Better grip (wide tyres) and loose crater dust (`ground_mult` < 1) change how much spins.
static func spin_rate(speed: float, top: float, throttle: float, grip: float, ground_mult: float = 1.0) -> float:
	if throttle < 0.5 or top <= 0.0:
		return 0.0
	var slow := clampf(1.0 - speed / (top * 0.33), 0.0, 1.0)
	var loose := clampf(1.0 + (1.0 - ground_mult) * 1.5 - (grip - GRIP_BUGGY) * 2.0, 0.4, 1.8)
	return 34.0 * slow * loose

## Body height offset (px, whole pixels) t seconds after touching down at `impact` px/s: the springs squat then
## rebound a little and die out. Zero for a feather touch or after about a second.
static func settle(t: float, impact: float) -> float:
	var amp := SETTLE_AMP * clampf(impact / HOP_V, 0.0, 1.3)
	if t < 0.0 or t > 1.0 or amp < 0.4:
		return 0.0
	return roundf(-amp * exp(-SETTLE_DECAY * t) * cos(SETTLE_FREQ * t))

## Ramming a rock, cliff or dome wall: the walker's speed collapses within one frame. Severity 0 (a scrape or
## ordinary braking) to 1 (flat out into stone) from the speed lost in that frame against top speed.
static func wall_impact(before: float, after: float, top: float) -> float:
	if top <= 0.0 or before < top * 0.3:
		return 0.0
	var lost := before - after
	if lost < top * 0.22:
		return 0.0
	return clampf((lost - top * 0.22) / (top * 0.5), 0.0, 1.0) * 0.7 + 0.3

## What an impact of `severity` does: camera shake (px), grains of dust and how hard they fly, rover speed kept.
static func impact_effects(severity: float) -> Dictionary:
	if severity <= 0.0:
		return {"shake": 0.0, "grains": 0, "strength": 0.0, "keep": 1.0}
	return {"shake": lerpf(1.5, 5.0, severity), "grains": int(round(lerpf(5.0, 16.0, severity))), "strength": lerpf(20.0, 46.0, severity), "keep": lerpf(0.8, 0.45, severity)}
