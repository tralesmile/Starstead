class_name PollenMath
extends RefCounted
## Pure helpers for spring pollen: on dry spring middays (10:00-16:00, peak 13:00) tiny pale-yellow motes
## drift slowly up and sideways through the air.

const COUNT := 14
const SPREAD := 150.0
const LIFE := 7.0   # seconds a mote takes to drift and fade

## 0..1 strength: spring only (season 0), minutes since midnight, none in rain.
static func amount(season: int, rain_now: float, minutes: float) -> float:
	if season % 4 != 0 or rain_now > 0.05 or minutes <= 600.0 or minutes >= 960.0:
		return 0.0
	return clampf(1.0 - absf(minutes - 780.0) / 180.0, 0.0, 1.0)

static func visible(i: int, amt: float) -> bool:
	return float(i) < amt * float(COUNT) - 0.001

static func phase(i: int, t: float) -> float:
	return fposmod(t / LIFE + fposmod(float(i) * 0.6180339, 1.0), 1.0)

## Alpha 0..1, fading in and out so a mote never pops.
static func fade(i: int, t: float) -> float:
	return sin(phase(i, t) * PI)

## Mote position relative to the viewer: fresh spot each cycle, drifts right and a little up, with a lazy wobble.
static func base(i: int, t: float) -> Vector2:
	var p := phase(i, t)
	var cycle := int(floor(t / LIFE + fposmod(float(i) * 0.6180339, 1.0)))
	var h := fposmod(float(i * 7919 + cycle * 104729) * 0.6180339, 1.0)
	var g := fposmod(float(i * 3571 + cycle * 15485) * 0.7548776, 1.0)
	return Vector2((h * 2.0 - 1.0) * SPREAD * 0.8 + (p - 0.5) * 24.0 + sin(t * 1.7 + float(i)) * 3.0,
		(g * 2.0 - 1.0) * SPREAD * 0.6 - p * 10.0 + cos(t * 1.3 + float(i) * 2.0) * 2.0)
