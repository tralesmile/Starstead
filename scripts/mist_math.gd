class_name MistMath
extends RefCounted
## Pure helpers for autumn dawn mist: on dry autumn mornings (05:30-09:30, peak 07:30) pale low wisps
## drift slowly sideways over the ground and thin out as the sun climbs.

const COUNT := 7
const SPREAD := 150.0
const LIFE := 9.0   # seconds a wisp takes to drift across and fade

## 0..1 strength: autumn only (season 2), minutes since midnight, none in rain.
static func amount(season: int, rain_now: float, minutes: float) -> float:
	if season % 4 != 2 or rain_now > 0.05 or minutes <= 330.0 or minutes >= 570.0:
		return 0.0
	return clampf(1.0 - absf(minutes - 450.0) / 120.0, 0.0, 1.0)

static func visible(i: int, amt: float) -> bool:
	return float(i) < amt * float(COUNT) - 0.001

static func phase(i: int, t: float) -> float:
	return fposmod(t / LIFE + fposmod(float(i) * 0.6180339, 1.0), 1.0)

## Alpha 0..1, fading in and out so a wisp never pops.
static func fade(i: int, t: float) -> float:
	return sin(phase(i, t) * PI)

## Wisp centre relative to the viewer: fresh spot each cycle, drifts right.
static func base(i: int, t: float) -> Vector2:
	var p := phase(i, t)
	var cycle := int(floor(t / LIFE + fposmod(float(i) * 0.6180339, 1.0)))
	var h := fposmod(float(i * 7919 + cycle * 104729) * 0.6180339, 1.0)
	var g := fposmod(float(i * 3571 + cycle * 15485) * 0.7548776, 1.0)
	return Vector2((h * 2.0 - 1.0) * SPREAD * 0.8 + (p - 0.5) * 30.0, (g * 2.0 - 1.0) * SPREAD * 0.6 + 12.0)

## Half-width in px of band row r (0..2): widest in the middle row, so the wisp is a soft lozenge.
static func row_half(r: int) -> float:
	return 22.0 if r == 1 else 14.0
