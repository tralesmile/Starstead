class_name ButterflyMath
extends RefCounted
## Pure helpers for meadow butterflies: on dry spring and summer days (08:00-18:00) a few butterflies flutter
## in lazy loops near the viewer, wings opening and closing fast. Peak around midday; none in rain or cold seasons.

const COUNT := 5
const SPREAD := 150.0
const FLAP_HZ := 7.0

## 0..1 how many butterflies are out: spring (0) and summer (1) only, none in rain, fades in/out at the day edges.
static func amount(season: int, rain_now: float, minutes: float) -> float:
	if season % 4 > 1 or rain_now > 0.05 or minutes < 480.0 or minutes > 1080.0:
		return 0.0
	return clampf(minf(minutes - 480.0, 1080.0 - minutes) / 90.0, 0.0, 1.0)

## Whether butterfly i is out at this amount (the first ones appear first).
static func visible(i: int, amt: float) -> bool:
	return float(i) < amt * float(COUNT) - 0.001

## Offset from the viewer: a slow wide loop (own speed and size per butterfly) plus a quick wobble.
static func base(i: int, t: float) -> Vector2:
	var k := float(i)
	var a := t * (0.21 + 0.037 * k) + k * 2.4
	var b := t * (0.17 + 0.029 * k) + k * 1.3
	var wob := Vector2(sin(t * 3.1 + k), cos(t * 4.3 + k * 2.0)) * 5.0
	return Vector2(sin(a) * SPREAD * 0.8, sin(b) * cos(a * 0.5) * SPREAD * 0.55) + wob

## Wing opening 0..1 (1 = wings spread flat, 0 = closed edge-on).
static func wing(i: int, t: float) -> float:
	return absf(sin(t * FLAP_HZ * PI + float(i) * 1.7))

## Wing colour per butterfly.
static func tint(i: int) -> Color:
	var c := [Color(0.98, 0.78, 0.2), Color(0.95, 0.95, 0.9), Color(0.45, 0.65, 0.95), Color(0.95, 0.5, 0.25), Color(0.85, 0.55, 0.9)]
	return c[i % c.size()]
