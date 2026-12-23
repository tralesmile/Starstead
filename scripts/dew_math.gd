class_name DewMath
extends RefCounted
## Pure helpers for dawn dew: on a dry morning (05:30-09:00) tiny pale glints sparkle on the grass in the low sun,
## brightest around 06:30 and gone once the sun has dried the blades.

const COUNT := 22
const SPREAD := 180.0   # glints live inside +-SPREAD px of the viewer
const PERIOD := 2.6     # seconds per twinkle

## 0..1 how much dew: none in rain, fades in 05:30-06:30, out 07:30-09:00.
static func amount(rain_now: float, minutes: float) -> float:
	if rain_now > 0.05 or minutes < 330.0 or minutes > 540.0:
		return 0.0
	var fin := clampf((minutes - 330.0) / 60.0, 0.0, 1.0)
	var fout := clampf((540.0 - minutes) / 90.0, 0.0, 1.0)
	return fin * fout

## Twinkle brightness 0..1 of glint i at time t: mostly dark, a short bright flash each period.
static func glint(i: int, t: float) -> float:
	var p := fposmod(t / PERIOD + fposmod(float(i) * 0.6180339, 1.0), 1.0)
	return clampf(1.0 - absf(p - 0.5) / 0.12, 0.0, 1.0)

## Offset from the viewer of glint i; it moves to a new spot after each flash so the lawn never looks fixed.
static func base(i: int, t: float) -> Vector2:
	var cycle := int(floor(t / PERIOD + fposmod(float(i) * 0.6180339, 1.0)))
	var h := fposmod(float(i * 7919 + cycle * 104729) * 0.6180339, 1.0)
	var g := fposmod(float(i * 3571 + cycle * 15485) * 0.7548776, 1.0)
	return Vector2((h * 2.0 - 1.0) * SPREAD, (g * 2.0 - 1.0) * SPREAD * 0.7)
