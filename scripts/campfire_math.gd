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

# --- run 107: smoke, rain, roasting and resting -----------------------------------------------------------------

const SMOKE_RISE := 70.0           # px/s^2 lift of a fresh smoke puff (weaker than an ember: it is mostly cool air)
const SMOKE_DRAG := 1.6            # 1/s
const SMOKE_COOL := 1.6            # s: the plume's lift fades as it mixes with the air
const SHEAR_H := 56.0              # px above the logs where the puff feels the full wind
const ROAST_T := 1.6               # s on the skewer before the food is done
const REST_GAIN := 18.0            # energy per game hour sat by the fire

static func shear(height: float) -> float:
	## 0.25..1: the air right over the logs is sheltered; higher up the plume takes the full breeze.
	return 0.25 + 0.75 * clampf(height / SHEAR_H, 0.0, 1.0)

static func smoke_step(p: Vector2, v: Vector2, age: float, dt: float, wind_x: float, base_y: float) -> Array:
	## [pos, vel] of a smoke puff after dt: exact linear-drag substeps like ember_step, but the wind it settles toward
	## grows with its height above the fire (base_y), so the column leans more and more downwind as it climbs.
	var left := maxf(dt, 0.0)
	var a := age
	while left > 1e-6:
		var h := minf(SUB, left)
		var w := Vector2(wind_x * shear(base_y - p.y), -SMOKE_RISE * exp(-a / SMOKE_COOL) / SMOKE_DRAG)
		var e := exp(-SMOKE_DRAG * h)
		var nv := w + (v - w) * e
		p += w * h + (v - w) * (1.0 - e) / SMOKE_DRAG
		v = nv
		left -= h
		a += h
	return [p, v]

static func smoke_radius(age: float) -> float:
	## A puff swells as it mixes: 2 px off the logs, ~7 px after two seconds, never more than 9.
	return minf(2.0 + 2.6 * sqrt(maxf(age, 0.0)) * 1.4, 9.0)

static func smoke_alpha(age: float, life: float, rain: float) -> float:
	## Fades in fast, thins out with its life; wet wood smokes thicker and greyer.
	var u := clampf(age / life, 0.0, 1.0)
	var fade_in := clampf(age / 0.25, 0.0, 1.0)
	return fade_in * (1.0 - u * u) * (0.46 + 0.18 * clampf(rain, 0.0, 1.0))   # run 113: read by day too

static func smoke_grey(rain: float) -> float:
	## Dry wood smokes pale blue-grey (it must stand out from grass and foliage), wet logs dark grey.
	return lerpf(0.72, 0.36, clampf(rain, 0.0, 1.0))

static func smoke_rate(rain: float) -> float:
	## Puffs per second per fire: a thin trickle when dry, a thick column when the rain soaks the logs.
	return 3.0 + 5.0 * clampf(rain, 0.0, 1.0)

static func fire_strength(rain: float) -> float:
	## 1 when dry; rain beats the flames down to 45% (never out: you built it with dry wood under the logs).
	return 1.0 - 0.55 * clampf(rain, 0.0, 1.0)

static func hiss_rate(rain: float) -> float:
	## Steam puffs per second where raindrops hit the hot stones: none in a drizzle under 0.15.
	return 0.0 if rain < 0.15 else 7.0 * (rain - 0.15) / 0.85 + 1.0

static func roast_pick(inv: Inventory, recipes: Dictionary) -> String:
	## The first recipe a skewer over embers can do (one raw ingredient, a grilled_ or baked_ dish) that the bag has.
	var ids := recipes.keys()
	ids.sort()
	for id in ids:
		var r: Dictionary = recipes[id]
		var id_s := String(id)
		if not (id_s.begins_with("grilled_") or id_s.begins_with("baked_")):
			continue
		if (r["needs"] as Dictionary).size() != 1:
			continue
		if CookModel.can_cook(inv, r):
			return id_s
	return ""

static func roast_tint(t: float) -> Color:
	## The food on the skewer browns as it roasts (0..1 of ROAST_T): raw white -> golden -> well done.
	var u := clampf(t, 0.0, 1.0)
	return Color(1, 1, 1).lerp(Color(0.95, 0.72, 0.42), minf(u * 1.4, 1.0)).lerp(Color(0.62, 0.42, 0.26), maxf(u - 0.7, 0.0) / 0.3)

static func rest_minutes(now: float) -> float:
	## Game minutes one sit by the fire passes: an hour, cut short 10 minutes before the 02:00 bedtime.
	return clampf(GameClock.DAY_LENGTH_MIN - 10.0 - now, 0.0, 60.0)

static func rest_gain(mins: float, energy_now: float) -> float:
	## Energy back for resting `mins` by the fire, never above the bar's top.
	return clampf(REST_GAIN * mins / 60.0, 0.0, maxf(float(Energy.MAX) - energy_now, 0.0))

# --- run 108: rain puts an unroofed fire out after hours --------------------------------------------------------

const SOAK_RAIN := 0.3             # rain must beat this before the logs start to soak
const SOAK_FULL_MIN := 180.0       # game minutes of steady full rain to put a fire out
const DRY_MIN := 120.0             # game minutes for soaked logs to dry right out again
const RELIGHT_RAIN := 0.5          # you can strike a new fire only under this much rain
const RELIGHT_SOAK := 0.4          # a relit fire starts on damp logs

static func soak_rate(rain: float) -> float:
	## Soak change per game minute: rises with the rain above SOAK_RAIN (full rain = out in 3 h), else dries in 2 h.
	if rain > SOAK_RAIN:
		return clampf((rain - SOAK_RAIN) / (1.0 - SOAK_RAIN), 0.0, 1.0) / SOAK_FULL_MIN
	return -1.0 / DRY_MIN

static func soak_step(soak: float, rain: float, game_minutes: float) -> float:
	## 0..1 after `game_minutes` at a steady `rain`: linear in time per regime and clamped, so one big step lands
	## exactly where many small ones do (the rate never depends on the soak itself).
	return clampf(soak + soak_rate(rain) * maxf(game_minutes, 0.0), 0.0, 1.0)

static func is_out(soak: float) -> bool:
	return soak >= 1.0

static func relight_ok(rain: float) -> bool:
	return rain < RELIGHT_RAIN

static func clock_step(prev: float, now: float) -> float:
	## Game minutes to advance the soak by: a new day (the clock wraps back) counts as nothing, a huge jump is capped.
	return clampf(now - prev, 0.0, 120.0)

# --- run 109: sitting down by the fire on a damped spring ------------------------------------------------------

const SIT_W := 17.0                # rad/s: how quickly you drop onto the ground
const SIT_ZETA := 0.42             # under-damped: a small settle bounce at the bottom
const SIT_DROP := 9.0              # px the body drops from standing to sitting (player_hd sit column is drawn seated)

static func sit_step(h: float, v: float, target: float, dt: float) -> Array:
	## Seated amount h (0 standing .. 1 sat) and its speed after dt, eased toward `target` by a damped spring.
	## Fixed 1/60 s substeps (last one partial), so any frame rate lands on the same curve.
	var left := maxf(dt, 0.0)
	while left > 0.0:
		var s := minf(SUB, left)
		var acc := SIT_W * SIT_W * (target - h) - 2.0 * SIT_ZETA * SIT_W * v
		v += acc * s
		h += v * s
		left -= s
	return [h, v]

static func sit_offset(h: float) -> float:
	## Extra sprite lift (px, negative = up) for the sit frame: at h=0 it stands as high as the idle frame,
	## at h=1 it rests on the ground, an overshoot past 1 dips a pixel or two (the settle bump).
	return -(1.0 - h) * SIT_DROP

static func sit_settled(h: float, v: float, target: float) -> bool:
	return absf(h - target) < 0.04 and absf(v) < 0.4

static func facing_to(from: Vector2, to: Vector2) -> int:
	## Player facing row (down, left, up, right) toward the fire.
	var d := to - from
	if absf(d.x) >= absf(d.y):
		return 3 if d.x > 0.0 else 1
	return 0 if d.y > 0.0 else 2

# --- run 110: a seated idle by the fire: slow breathing and a lean toward the warmth ----------------------------

const BREATH_PERIOD := 3.6         # s per breath while sitting still (calm, a little slower than walking breath)
const BREATH_AMP := 0.028          # share of the sprite height the chest rises (about 1 px on the 44 px body)
const WARM_LEAN := 0.07            # rad of skew toward the fire for a side-on seat, deepening on each exhale

static func idle_pose(t: float, h: float, face: int) -> Dictionary:
	## Breathing and leaning for the seated sprite. `h` is the seated amount (sit_step), so it fades in as you
	## settle and is off while standing; `face` is the facing row (1 left, 3 right lean sideways, 0/2 do not).
	var w := clampf(h, 0.0, 1.0)
	var ph := sin(TAU * t / BREATH_PERIOD)
	var sy := 1.0 + BREATH_AMP * w * ph
	var side := 0.0
	if face == 1:
		side = -1.0
	elif face == 3:
		side = 1.0
	var skew := side * WARM_LEAN * w * (0.75 - 0.25 * ph)   # a touch further toward the flames as you breathe out
	return {"scale_y": sy, "skew": skew}
