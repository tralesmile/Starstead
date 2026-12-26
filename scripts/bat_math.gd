class_name BatMath
extends RefCounted
## Pure helpers for dusk bats: on dry evenings (19:30-21:30, not in winter) a few small dark bats flit in
## quick darting arcs above the viewer, wings beating fast. Peak at 20:30.

const COUNT := 4
const SPREAD := 170.0
const FLAP_HZ := 11.0

## 0..1 how many bats are out: none in winter or rain, fades in and out over 30 minutes.
static func amount(season: int, rain_now: float, minutes: float) -> float:
	if season % 4 == 3 or rain_now > 0.05 or minutes < 1170.0 or minutes > 1290.0:
		return 0.0
	return clampf(minf(minutes - 1170.0, 1290.0 - minutes) / 30.0, 0.0, 1.0)

static func visible(i: int, amt: float) -> bool:
	return float(i) < amt * float(COUNT) - 0.001

## Offset from the viewer: a wide quick loop with a darting wobble.
static func base(i: int, t: float) -> Vector2:
	var k := float(i)
	var a := t * (0.55 + 0.09 * k) + k * 1.9
	var b := t * (0.43 + 0.07 * k) + k * 3.1
	var dart := Vector2(sin(t * 5.3 + k * 2.0), cos(t * 6.1 + k)) * 9.0
	return Vector2(sin(a) * SPREAD * 0.85, sin(b) * cos(a * 0.6) * SPREAD * 0.6) + dart

## Wing raise 0..1 (1 = wings up/spread, 0 = tucked).
static func wing(i: int, t: float) -> float:
	return absf(sin(t * FLAP_HZ * PI + float(i) * 2.3))
