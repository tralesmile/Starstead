class_name FrostMath
extends RefCounted
## Pure helpers for winter frost: on dry winter mornings (05:00-11:00) pale blue-white ice crystals glint on the
## grass, strongest at dawn and melting away as the sun climbs. Slower and cooler than the autumn dew glints.

const COUNT := 26
const SPREAD := 190.0
const PERIOD := 3.4

## 0..1 how much frost: winter only (season 3), none in rain, full to 07:00, gone by 11:00.
static func amount(season: int, rain_now: float, minutes: float) -> float:
	if season % 4 != 3 or rain_now > 0.05 or minutes < 300.0 or minutes > 660.0:
		return 0.0
	var fin := clampf((minutes - 300.0) / 45.0, 0.0, 1.0)
	var fout := clampf((660.0 - minutes) / 240.0, 0.0, 1.0)
	return fin * fout

## Slow shimmer 0..1 of crystal i: a long soft glow, not a quick flash.
static func glint(i: int, t: float) -> float:
	var p := fposmod(t / PERIOD + fposmod(float(i) * 0.6180339, 1.0), 1.0)
	return clampf(1.0 - absf(p - 0.5) / 0.3, 0.0, 1.0)

## Offset from the viewer; the crystal relocates after each shimmer.
static func base(i: int, t: float) -> Vector2:
	var cycle := int(floor(t / PERIOD + fposmod(float(i) * 0.6180339, 1.0)))
	var h := fposmod(float(i * 6007 + cycle * 92821) * 0.6180339, 1.0)
	var g := fposmod(float(i * 2909 + cycle * 17389) * 0.7548776, 1.0)
	return Vector2((h * 2.0 - 1.0) * SPREAD, (g * 2.0 - 1.0) * SPREAD * 0.7)
