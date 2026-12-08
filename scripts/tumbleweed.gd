class_name Tumbleweed
extends RefCounted
## Pure tumbleweed physics (unit-tested): it creeps in the calm, is caught up by DesertMath.gust(), rolls without
## slipping, hops and bounces, knocks against solid cells, settles in their lee and wraps round when it blows off
## the site. Fixed substeps, so any frame rate gives the same path. Site-local px, seconds; z is height off the sand.

const STEP := 1.0 / 120.0
const RADIUS := 8.0
const FRAMES := 8              # rotation frames in tumbleweed.png
const CREEP := 3.0             # px/s of calm-air drift
const BREEZE := 14.0           # wind speed as the warning ends
const WIND := 96.0             # wind speed at full gust
const DRAG := 1.8              # how fast the wind brings it up to speed (1/s)
const FRICTION := 30.0         # px/s2 lost rolling once the wind drops
const GRAVITY := 260.0
const BOUNCE := 0.55
const MIN_BOUNCE := 16.0       # slower landings than this do not bounce
const WALL_BOUNCE := 0.4
const WALL_REST := 10.0        # slower knocks than this just stop
const LEE := 0.06              # share of the wind felt behind a rock
const BUMP_R := 13.0
const EDGE := 20.0             # past this close to the site's side it wraps round

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var z := 0.0
var vz := 0.0
var angle := 0.0
var fade := 1.0                # fades back in after wrapping
var _gain := 1.0               # light ones outrun heavy ones
var _phase := 0.0
var _roll_left := 40.0         # distance to the next hop
var _acc := 0.0
var _bumped := 0.0
var _rng := RandomNumberGenerator.new()

func _init(at: Vector2 = Vector2.ZERO, seed_: int = 1) -> void:
	pos = at
	_rng.seed = seed_
	_gain = _rng.randf_range(0.8, 1.15)
	_phase = _rng.randf_range(0.0, TAU)
	angle = _rng.randf_range(0.0, TAU)
	_roll_left = _rng.randf_range(20.0, 70.0)

## `per` weeds scattered round each anchor cell, then `extra` anywhere; never on a blocked cell.
static func scatter(seed_: int, anchors: Array, per: int, extra: int, cells: Vector2i, blocked: Callable) -> Array[Tumbleweed]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var out: Array[Tumbleweed] = []
	for i in anchors.size() * per + extra:
		for attempt in 40:
			var c: Vector2i
			if i < anchors.size() * per:
				c = (anchors[i / per] as Vector2i) + Vector2i(rng.randi_range(-5, 4), rng.randi_range(-3, 2))
			else:
				c = Vector2i(rng.randi_range(2, cells.x - 3), rng.randi_range(2, cells.y - 3))
			if c.x < 1 or c.y < 1 or c.x >= cells.x - 1 or c.y >= cells.y - 1 or blocked.call(c):
				continue
			out.append(Tumbleweed.new(Vector2(c) * 32.0 + Vector2(rng.randf_range(10.0, 22.0), rng.randf_range(10.0, 22.0)), seed_ * 31 + i))
			break
	return out

## Wind speed along x (signed) for a gust state.
static func wind_x(g: Dictionary) -> float:
	var k := float(g["k"])
	var s := CREEP
	if g["phase"] == "warn":
		s = lerpf(CREEP, BREEZE, k)
	elif g["phase"] == "blow":
		s = lerpf(BREEZE, WIND, k)
	return signf((g["dir"] as Vector2).x) * s

static func frame_of(a: float) -> int:
	return posmod(roundi(a / TAU * FRAMES), FRAMES)

## Advance to gust time `t` (the end of this frame). `size` is the site in px.
func advance(delta: float, t: float, size: Vector2, blocked: Callable) -> void:
	_acc += minf(delta, 0.25)
	while _acc >= STEP - 0.000001:
		_acc -= STEP
		_step(t - _acc, size, blocked)

## A walker brushing past sends it hopping away. It never pushes back.
func bump(at: Vector2, motion: Vector2) -> bool:
	if _bumped > 0.0 or z > 8.0 or motion.length() < 20.0 or pos.distance_to(at) > BUMP_R:
		return false
	vel = motion * 0.8 + (pos - at).normalized() * 18.0
	vz = 55.0
	_bumped = 0.5
	return true

func _step(t: float, size: Vector2, blocked: Callable) -> void:
	var g := DesertMath.gust(t)
	var wind := wind_x(g) * _gain
	if DesertMath.sheltered(pos, g["dir"], blocked):
		wind *= LEE
	var air := z > 0.0 or vz > 0.0
	var blend := 1.0 - exp(-DRAG * STEP)
	if air or (wind * vel.x >= 0.0 and absf(wind) > absf(vel.x)) or wind * vel.x < 0.0:
		vel.x = lerpf(vel.x, wind, blend)
	else:
		vel.x = move_toward(vel.x, wind, FRICTION * STEP)
	vel.y = lerpf(vel.y, sin(t * 0.9 + _phase) * 0.22 * wind, blend)
	_bumped = maxf(0.0, _bumped - STEP)
	fade = minf(1.0, fade + STEP * 2.0)
	if air:
		vz -= GRAVITY * STEP
		z += vz * STEP
		if z <= 0.0:
			z = 0.0
			vz = -vz * BOUNCE if -vz > MIN_BOUNCE else 0.0
	elif absf(vel.x) > 36.0:
		_roll_left -= absf(vel.x) * STEP
		if _roll_left <= 0.0:
			vz = _rng.randf_range(40.0, 85.0) * minf(1.0, absf(vel.x) / WIND)
			_roll_left = _rng.randf_range(30.0, 90.0)
	var old_x := pos.x
	var nx := pos.x + vel.x * STEP
	if blocked.call(_cell(Vector2(nx + signf(vel.x) * RADIUS * 0.6, pos.y))):
		if absf(vel.x) > WALL_REST:
			vz = maxf(vz, absf(vel.x) * 0.35)
			vel.x = -vel.x * WALL_BOUNCE
		else:
			vel.x = 0.0
	else:
		pos.x = nx
	var ny := pos.y + vel.y * STEP
	if ny < 40.0 or ny > size.y - 24.0 or blocked.call(_cell(Vector2(pos.x, ny + signf(vel.y) * RADIUS * 0.5))):
		vel.y = -vel.y * WALL_BOUNCE
	else:
		pos.y = ny
	angle = fposmod(angle + (pos.x - old_x) / RADIUS, TAU)
	if pos.x < EDGE or pos.x > size.x - EDGE:
		_wrap(size, blocked)

func _wrap(size: Vector2, blocked: Callable) -> void:
	var x := size.x - EDGE - 2.0 if pos.x < EDGE else EDGE + 2.0
	for attempt in 12:
		var y := clampf(pos.y + _rng.randf_range(-96.0, 96.0), 40.0, size.y - 24.0)
		if not blocked.call(_cell(Vector2(x, y))):
			pos = Vector2(x, y)
			fade = 0.0
			return
	pos.x = clampf(pos.x, EDGE, size.x - EDGE)
	vel.x = 0.0

static func _cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
