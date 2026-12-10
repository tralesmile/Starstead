class_name CampfireMath
extends RefCounted
## Pure rules for the outdoor campfire (run 106): its heat dries you like a stove, its light flickers, and its
## embers rise on the hot air, slow under drag, cool, and drift downwind.

const HEAT_RANGE := 2.2 * 32.0     # same reach as a stove indoors (InteriorView.heat_level)
const BUOY := 140.0                # px/s^2 upward push while an ember is fully hot
const DRAG := 2.4                  # 1/s linear drag toward the air's own motion
const COOL_T := 0.9                # s: buoyancy halves roughly every 0.6 s as the ember cools
const SUB := 1.0 / 60.0            # fixed substep: the same path at any frame rate

static func fire_pos(cell: Vector2i) -> Vector2:
	## World point of the embers in a campfire placed on `cell` (BuildView draws the sprite bottom-centred).
	return Vector2(cell.x * 32 + 16, cell.y * 32 + 23)

static func heat_at(pos: Vector2, fires: Array) -> int:
	## 2 within reach of any burning campfire (dries 6x, IceMath.dry_step), else 0 (the open air).
	for f in fires:
		if (f as Vector2).distance_to(pos) < HEAT_RANGE:
			return 2
	return 0

static func breeze(wind_angle: float, storm: float) -> float:
	## Sideways air speed (px/s, + = right): a light breeze along the day's wind, strong in a storm.
	return cos(wind_angle) * (8.0 + 40.0 * clampf(storm, 0.0, 1.0))

static func ember_step(p: Vector2, v: Vector2, age: float, dt: float, wind_x: float) -> Array:
	## [pos, vel] after dt. Each fixed substep is solved exactly for constant force with linear drag:
	## v -> w + (v - w) e^(-k h), where w = (wind_x, -BUOY*heat/k) is the speed the air would settle it at.
	var left := maxf(dt, 0.0)
	var a := age
	while left > 1e-6:
		var h := minf(SUB, left)
		var heat := exp(-a / COOL_T)
		var w := Vector2(wind_x, -BUOY * heat / DRAG)
		var e := exp(-DRAG * h)
		var nv := w + (v - w) * e
		p += w * h + (v - w) * (1.0 - e) / DRAG   # exact integral of the velocity over the substep
		v = nv
		left -= h
		a += h
	return [p, v]

static func ember_glow(age: float, life: float) -> float:
	## 0..1 brightness: hot at birth, cooling to nothing at the end of its life.
	var u := clampf(age / life, 0.0, 1.0)
	return (1.0 - u) * (1.0 - u)

static func ember_color(glow: float) -> Color:
	## Yellow-white when hot, through orange, to a dull red as it dies.
	var hot := Color(1.0, 0.93, 0.55)
	var mid := Color(1.0, 0.55, 0.15)
	var cold := Color(0.7, 0.15, 0.08)
	return cold.lerp(mid, clampf(glow * 2.0, 0.0, 1.0)) if glow < 0.5 else mid.lerp(hot, (glow - 0.5) * 2.0)

static func flicker(t: float, seed_v: float) -> float:
	## Light energy multiplier 0.78..1.18: three incommensurate sines, smooth (no strobing).
	var f := 0.55 * sin(t * 7.3 + seed_v) + 0.3 * sin(t * 13.1 + seed_v * 2.7) + 0.15 * sin(t * 23.7 + seed_v * 0.6)
	return 0.98 + 0.2 * f

static func spawn_rate(storm: float) -> float:
	## Embers per second: a steady trickle, gusts in a storm fan more off the logs.
	return 9.0 + 8.0 * clampf(storm, 0.0, 1.0)
