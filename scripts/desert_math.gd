class_name DesertMath
extends RefCounted
## Pure rules of the desert planet (unit-tested): the heat that drains your water by the hour, the shade that
## spares it, and the gusts that sweep the dunes (calm, then a warning of streaming sand, then a shove you can
## brace against, hide from behind a rock, or get carried by if you leap). Distances px, times seconds.

const GUST_PERIOD := 9.0
const WARN_AT := 5.0            # sand starts streaming: time to find a rock
const BLOW_AT := 6.4
const GUST_PUSH := 52.0         # px/s sideways on a walker at full strength
const BRACED := 0.3             # share of the push felt while crouching (Ctrl)
const AIRBORNE := 1.7           # a leap catches the wind
const LEE_CELLS := 3            # a solid cell this close upwind shelters you
const SHADE := 0.45             # water use in a rock's shadow

## Water drain multiplier by clock hour 0..24: mild at night and dawn, fierce at noon.
static func heat(hour: float) -> float:
	var h := fposmod(hour, 24.0)
	return 0.55 + 1.05 * maxf(0.0, sin((h - 6.0) / 12.0 * PI))

## Gust at time t: {phase: "calm"|"warn"|"blow", k: 0..1 strength, dir: LEFT or RIGHT}.
static func gust(t: float) -> Dictionary:
	var n := int(floorf(t / GUST_PERIOD))
	var at := t - n * GUST_PERIOD
	var dir := Vector2.RIGHT if fposmod(n * 0.618034, 1.0) < 0.5 else Vector2.LEFT
	if at < WARN_AT:
		return {"phase": "calm", "k": 0.0, "dir": dir}
	if at < BLOW_AT:
		return {"phase": "warn", "k": (at - WARN_AT) / (BLOW_AT - WARN_AT), "dir": dir}
	var f := (at - BLOW_AT) / (GUST_PERIOD - BLOW_AT)
	return {"phase": "blow", "k": clampf(minf(f * 4.0, (1.0 - f) * 3.0), 0.0, 1.0), "dir": dir}

## True when something solid stands within LEE_CELLS cells upwind of the site-local spot `at`.
static func sheltered(at: Vector2, dir: Vector2, solid: Callable) -> bool:
	var c := Vector2i(floori(at.x / 32.0), floori(at.y / 32.0))
	var up := Vector2i(-int(signf(dir.x)), 0)
	for i in range(1, LEE_CELLS + 1):
		if solid.call(c + up * i):
			return true
	return false

## Sideways velocity the gust adds to the walker this frame.
static func push(g: Dictionary, lee: bool, braced: bool, airborne: bool) -> Vector2:
	if g["phase"] != "blow" or lee:
		return Vector2.ZERO
	var v: Vector2 = (g["dir"] as Vector2) * GUST_PUSH * float(g["k"])
	if airborne:
		return v * AIRBORNE
	return v * BRACED if braced else v
