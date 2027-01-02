class_name SnowGlintMath
extends RefCounted
## Pure helpers for winter snow glitter: on dry winter middays (11:00-15:00, peak 13:00) the low sun
## makes single snow crystals flash white for a moment, scattered over the ground around the viewer.

const COUNT := 12
const SPREAD := 150.0

## 0..1 strength: winter only (season 3), minutes since midnight, none in rain.
static func amount(season: int, rain_now: float, minutes: float) -> float:
	if season % 4 != 3 or rain_now > 0.05 or minutes <= 660.0 or minutes >= 900.0:
		return 0.0
	return clampf(1.0 - absf(minutes - 780.0) / 120.0, 0.0, 1.0)

static func visible(i: int, amt: float) -> bool:
	return float(i) < amt * float(COUNT) - 0.001

## Fixed spot per crystal relative to the viewer (it slides past as you walk only through the viewer offset).
static func spot(i: int) -> Vector2:
	var h := fposmod(float(i * 4703 + 3) * 0.6180339, 1.0)
	var g := fposmod(float(i * 3359 + 7) * 0.7548776, 1.0)
	return Vector2((h * 2.0 - 1.0) * SPREAD, (g * 2.0 - 1.0) * SPREAD * 0.7)

## Flash 0..1: a brief sharp twinkle, each crystal on its own period and phase, dark most of the time.
static func flash(i: int, t: float) -> float:
	var period := 2.2 + float(i % 5) * 0.5
	var ph := fposmod(t / period + float(i) * 0.37, 1.0)
	return clampf(1.0 - absf(ph - 0.5) * 9.0, 0.0, 1.0)
