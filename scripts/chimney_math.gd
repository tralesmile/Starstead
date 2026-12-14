class_name ChimneyMath
extends RefCounted
## One chimney plume: puffs in px relative to the chimney mouth (-y = up). Pure and deterministic: it only ticks in
## fixed STEPs and each tick solves linear drag exactly, so any frame rate draws the same smoke.

const STEP := 1.0 / 60.0
const DRAG := 1.6             # 1/s: how fast a puff takes up the speed of the air round it
const EJECT := 24.0           # px/s out of the pot
const RISE_SLOW := 10.0       # px/s: climb left once the puff has cooled
const RISE_HOT := 24.0        # px/s: climb of fresh warm smoke
const COOL := 1.3             # s
const BREEZE := 14.0          # px/s of the day's wind in fair weather
const STORM_PUSH := 13.0      # px/s per unit of WeatherMath.tree_wind().x
const SHEAR_H := 40.0         # px above the pot where a puff feels the full wind
const MAX_PUFFS := 32
const PREWARM := 5.0          # s: longer than any puff lives

## [pos, vel, age, life, seed 0..1]
var puffs: Array = []
var t := 0.0
var phase := 0.0              # so two chimneys do not puff in step
var _acc := 0.0
var _emit := 0.0
var _count := 0

static func demand(season: int, hour: float, rain: float) -> float:
	## 0..1: how hard the stove is burning. Low on summer days, high on cold mornings, evenings and all winter.
	var base: float = [0.45, 0.2, 0.55, 0.85][posmod(season, 4)]
	var h := fposmod(hour - 4.0, 24.0) + 4.0   # 4..28: the evening fire carries on past midnight, no seam there
	var morning := smoothstep(4.0, 6.0, h) * (1.0 - smoothstep(8.0, 10.5, h))
	var evening := smoothstep(16.5, 19.0, h) * (1.0 - smoothstep(24.0, 27.0, h))
	var noon := smoothstep(10.0, 12.0, h) * (1.0 - smoothstep(15.0, 17.0, h))
	return clampf(base + 0.3 * maxf(morning, evening) - 0.12 * noon + 0.12 * clampf(rain, 0.0, 1.0), 0.0, 1.0)

static func rate(heat: float) -> float:
	return lerpf(3.0, 5.0, heat)          # puffs per second

static func life_for(heat: float) -> float:
	return lerpf(2.8, 4.0, heat)          # s

static func radius(u: float, heat: float) -> float:
	## u = age / life. Swells fast out of the pot, then slower.
	return 2.0 + (lerpf(3.2, 5.0, heat)) * sqrt(clampf(u, 0.0, 1.0))

static func alpha(u: float, heat: float) -> float:
	## Fades in at the pot, then thins all the way up to nothing.
	u = clampf(u, 0.0, 1.0)
	return lerpf(0.42, 0.62, heat) * clampf(u / 0.08, 0.0, 1.0) * pow(1.0 - u, 0.9)

static func gust(time: float) -> float:
	## -1..1, smooth: two slow incommensurate swells.
	return 0.65 * sin(time * 0.83) + 0.35 * sin(time * 2.17 + 1.3)

static func wind_x(day: int, rain: float, time: float) -> float:
	## Air speed to the right (px/s): the day's wind (same one that bends the trees), rising and falling in gusts.
	var angle := PlayerMath.wind_angle(day)
	var tree := WeatherMath.tree_wind(rain, angle)
	var g := gust(time)
	return (cos(angle) * BREEZE + tree.x * STORM_PUSH) * (1.0 + 0.5 * g) + 2.0 * g * (1.0 + 2.0 * tree.y)

static func shear(height: float) -> float:
	## The roof shelters the pot: a puff feels more of the wind the higher it gets.
	return 0.2 + 0.8 * clampf(height / SHEAR_H, 0.0, 1.0)

static func puff_step(p: Vector2, v: Vector2, age: float, h: float, wind: float) -> Array:
	## [pos, vel] after h seconds, the air held still over h: v -> w + (v - w) e^(-k h), position integrated exactly.
	var w := Vector2(wind * shear(-p.y), -(RISE_SLOW + (RISE_HOT - RISE_SLOW) * exp(-age / COOL)))
	var e := exp(-DRAG * h)
	return [p + w * h + (v - w) * (1.0 - e) / DRAG, w + (v - w) * e]

func advance(dt: float, day: int, rain: float, heat: float) -> void:
	_acc += maxf(dt, 0.0)
	while _acc >= STEP - 1e-9:
		_acc -= STEP
		_tick(day, rain, heat)

func prewarm(day: int, rain: float, heat: float) -> void:
	## A fire that has been burning all along: no bare pot when you walk up.
	advance(PREWARM, day, rain, heat)

func _tick(day: int, rain: float, heat: float) -> void:
	t += STEP
	var wind := wind_x(day, rain, t + phase)
	for q in puffs:
		# a slow curl of its own, so the column is lumpy instead of a ruled line
		var r := puff_step(q[0], q[1], q[2], STEP, wind + 3.5 * sin(q[2] * 2.3 + q[4] * TAU))
		q[0] = r[0]
		q[1] = r[1]
		q[2] += STEP
	puffs = puffs.filter(func(q) -> bool: return q[2] < q[3])
	_emit += rate(heat) * (1.0 + 0.3 * sin((t + phase) * 3.1)) * STEP   # the fire breathes
	if _emit >= 1.0:
		_emit -= 1.0
		if puffs.size() < MAX_PUFFS:
			_count += 1
			var s := fposmod(_count * 0.618034 + phase, 1.0)
			puffs.append([Vector2((s - 0.5) * 3.0, 0.0), Vector2(0.0, -EJECT), 0.0, life_for(heat) * (0.85 + 0.3 * s), s])
