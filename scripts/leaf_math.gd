class_name LeafMath
extends RefCounted
## Pure flight of an autumn leaf, pine needle pair, acorn, feathery seed, spring petal or tuft of summer fluff on the daily wind: shed from a crown, sinks at its terminal speed while
## it flutters, lies on the ground, skims when the air is strong, and is lifted again by a gust or a passing walker/car.
## Fixed substeps (and the gust worked out inside them) so 30 and 120 fps give the same flight.
## State: {"pos": ground point, "h": height px, "vel": ground px/s, "vh": upward px/s, "t": s alive, "rest": s lain,
##         "stuck": s before it can stir again, "seed": 0..1, "kind": LEAF, SEED, PETAL, FLUFF, NEEDLE or ACORN, "colour": int, acorns add "roll": px rolled}

const STEP := 1.0 / 120.0
const LEAF := 0
const SEED := 1
const PETAL := 2
const FLUFF := 3
const NEEDLE := 4
const ACORN := 5
const ACORN_GRAVITY := 240.0      # px/s^2: a nut falls like a nut, the air hardly slows it
const BOUNCE := 0.45              # share of the fall speed an acorn keeps on a bounce
const BOUNCE_MIN := 22.0          # px/s: slower than this it stays down and rolls
const ROLL_BRAKE := 34.0          # px/s^2 of grass against a rolling nut
const GRAVITY := 70.0
const TERMINAL := [17.0, 8.0, 12.0, 4.5, 24.0]   # px/s of sink: leaf, seed, petal, fluff, needle (acorns: none to speak of)
const DRAG := [1.8, 2.8, 2.4, 3.4, 1.0]     # 1/s: how quickly the ground speed takes up the wind's
const FLUTTER_PX := [18.0, 7.0, 14.0, 4.0, 5.0]  # px/s of side-to-side swing while airborne
const BREEZE := 20.0              # px/s on a calm day
const STORM := 70.0               # extra px/s in a full storm
const SQUASH := 0.7               # the wind's north-south part, seen from above at a slant
const SKIM_WIND := 40.0           # px/s: a loose leaf starts to slide in air this strong
const LIFT_GUST := 1.65           # gust factor that can flick a leaf off the ground (each needs a bit more or less)
const LIE_MIN := 14.0             # s of lying before it is gone (seed adds up to LIE_VAR)
const LIE_VAR := 16.0
const FADE := 2.0
const STIR_MIN_SPEED := 20.0
const STIR_HEIGHT := 12.0         # only leaves at ankle height are kicked

static func base_wind(rain: float, wind_angle: float) -> Vector2:
	var v := Vector2.from_angle(wind_angle) * (BREEZE + STORM * WeatherMath.tree_wind(rain, wind_angle).y)
	return Vector2(v.x, v.y * SQUASH)

static func gust(t: float, pos: Vector2, base: Vector2) -> float:
	## Strength factor of the air at a place and time: a slow swell plus short gusts that travel downwind.
	var u := t - pos.dot(base.normalized()) / 130.0
	var peak := pow(maxf(sin(u * 0.9), 0.0), 8.0)
	return 0.75 + 0.2 * sin(u * 2.1 + 1.0) + 1.35 * peak

static func shed(at: Vector2, height: float, roll: float, kind: int = LEAF, colour: int = 0) -> Dictionary:
	return {"pos": at, "h": height, "vel": Vector2.ZERO, "vh": 0.0, "t": 0.0, "rest": 0.0, "stuck": 0.0, "seed": roll, "kind": kind, "colour": colour}

static func step(f: Dictionary, dt: float, base: Vector2, clock: float, whirls: Array = []) -> void:
	## clock: the shared wind time at the start of this frame.
	var left := minf(dt, 0.1)
	var at := clock
	while left > 0.00001:
		var h := minf(left, STEP)
		left -= h
		at += h
		if int(f.kind) == ACORN:   # too heavy for the wind or a whirl
			_tick_acorn(f, h)
			continue
		for w in whirls:
			WhirlMath.apply(f, h, w, at)
		_tick(f, h, base, at)

static func _tick(f: Dictionary, h: float, base: Vector2, clock: float) -> void:
	var k := int(f.kind)
	var sd := float(f.seed)
	var pos: Vector2 = f.pos
	var vel: Vector2 = f.vel
	var g := gust(clock, pos, base)
	var air := base * g
	f.t = float(f.t) + h
	f.stuck = maxf(float(f.stuck) - h, 0.0)
	if float(f.h) <= 0.0:
		f.rest = float(f.rest) + h
		var loose := float(f.stuck) <= 0.0
		var light := 0.45 if k == FLUFF else 0.0    # fluff needs far less of a gust
		if loose and g > LIFT_GUST - light + sd * 0.7 and air.length() > SKIM_WIND and fposmod(sd * 7.3, 1.0) < 0.45:
			f.h = 0.5
			f.vh = 24.0 + 30.0 * fposmod(sd * 3.7, 1.0)
			f.vel = vel + air * 0.5
			f.rest = maxf(float(f.rest) - 3.0, 0.0)
			return
		if loose and air.length() > SKIM_WIND + 24.0 * sd:
			vel += (air * 0.55 - vel) * 1.6 * h    # skating along the grass
		else:
			vel *= maxf(1.0 - 7.0 * h, 0.0)
			if vel.length() < 1.0:
				vel = Vector2.ZERO
		f.vel = vel
		f.pos = pos + vel * h
		return
	var phase := float(f.t) * (4.0 + 2.5 * sd) + sd * TAU
	vel += (air * 0.65 - vel) * float(DRAG[k]) * h
	var sink := float(TERMINAL[k]) * (1.0 + 0.6 * sin(phase * 2.0))   # it stalls at the end of each swing
	var vh := float(f.vh)
	vh = maxf(vh - GRAVITY * h, -sink) if vh > -sink else minf(vh + GRAVITY * h, -sink)
	var across := Vector2(1.0, 0.0) if absf(base.x) <= absf(base.y) else Vector2(0.35, 1.0)
	f.vel = vel
	f.vh = vh
	f.pos = pos + vel * h + across * cos(phase) * float(FLUTTER_PX[k]) * h
	f.h = maxf(float(f.h) + vh * h, 0.0)
	if float(f.h) <= 0.0:   # touch down: it catches in the grass for a while
		f.vh = 0.0
		f.vel = vel * 0.4
		f.stuck = 1.5 + 4.0 * fposmod(sd * 5.1, 1.0)

static func _tick_acorn(f: Dictionary, h: float) -> void:
	var vel: Vector2 = f.vel
	var pos: Vector2 = f.pos
	f.t = float(f.t) + h
	f.stuck = maxf(float(f.stuck) - h, 0.0)
	var high := float(f.h)
	var vh := float(f.vh)
	if high <= 0.0 and vh <= 0.0:   # on the grass: it rolls to a stop
		f.rest = float(f.rest) + h
		var speed := vel.length()
		vel = vel * (maxf(speed - ROLL_BRAKE * h, 0.0) / speed) if speed > 0.0 else Vector2.ZERO
		f.h = 0.0
		f.vh = 0.0
	else:
		vh -= ACORN_GRAVITY * h
		high += vh * h
		if high <= 0.0:
			high = 0.0
			vh = -vh * BOUNCE
			vel *= 0.7
			if vh < BOUNCE_MIN:
				vh = 0.0
		f.h = high
		f.vh = vh
	f.vel = vel
	f.pos = pos + vel * h
	f["roll"] = float(f.get("roll", 0.0)) + vel.length() * h

const PICK_REST := 0.9      # s an acorn must lie still before it can be taken
const PICK_REACH := 11.0    # px from your boots

static func collectable(f: Dictionary, mover: Vector2, reach: float = PICK_REACH) -> bool:
	## A fallen acorn that has stopped rolling and lies at your feet is yours to take.
	if int(f.kind) != ACORN or float(f.h) > 0.0 or float(f.vh) > 0.0:
		return false
	if (f.vel as Vector2).length() > 3.0 or float(f.rest) < PICK_REST:
		return false
	return (f.pos as Vector2).distance_to(mover) <= reach

static func stir(f: Dictionary, mover: Vector2, mover_vel: Vector2, radius: float) -> bool:
	## A walker or car through the litter: flicked forward and aside. True if this leaf was kicked.
	var speed := mover_vel.length()
	if speed < STIR_MIN_SPEED or float(f.h) > STIR_HEIGHT:
		return false
	var d := (f.pos as Vector2) - mover
	var l := d.length()
	if l >= radius:
		return false
	var sd := float(f.seed)
	var out := d / l if l > 0.01 else Vector2.from_angle(sd * TAU)
	var push := minf(speed, 240.0) * (1.0 - 0.5 * l / radius)
	f.vel = mover_vel.limit_length(240.0) * 0.3 + out * push * (0.45 + 0.35 * sd)
	f.vh = clampf(push * (0.25 + 0.3 * fposmod(sd * 9.7, 1.0)), 18.0, 80.0)
	if int(f.kind) == ACORN:   # booted along the ground more than into the air
		f.vh = float(f.vh) * 0.45
	f.h = maxf(float(f.h), 0.5)
	f.stuck = 0.0
	f.rest = maxf(float(f.rest) - 4.0, 0.0)
	return true

static func lie_time(f: Dictionary) -> float:
	var t := LIE_MIN + LIE_VAR * fposmod(float(f.seed) * 11.3, 1.0)
	return t * 2.0 if int(f.kind) == ACORN else t

static func alpha(f: Dictionary) -> float:
	return clampf((lie_time(f) - float(f.rest)) / FADE, 0.0, 1.0)

static func done(f: Dictionary) -> bool:
	return float(f.rest) >= lie_time(f) or float(f.t) > 90.0

static func pose(f: Dictionary) -> int:
	## Which of the four tumbling shapes to draw: turning while it flies, settled when it lies.
	## An acorn turns with the ground it has rolled.
	if int(f.kind) == ACORN:
		return (int(float(f.seed) * 97.0) + int(float(f.get("roll", 0.0)) / 6.0)) % 4
	if float(f.h) <= 0.0:
		return int(float(f.seed) * 97.0) % 4
	return int(float(f.t) * (5.0 + 3.0 * float(f.seed)) + float(f.seed) * 4.0) % 4
