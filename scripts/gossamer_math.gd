class_name GossamerMath
extends RefCounted
## Pure helpers for autumn gossamer: on dry autumn mornings (06:30-10:30, peak 08:30) faint pale silk
## threads drift slowly over the grass.

const COUNT := 7
const SPREAD := 140.0

## 0..1 strength: autumn only (season 2), minutes since midnight, none in rain.
static func amount(season: int, rain_now: float, minutes: float) -> float:
	if season % 4 != 2 or rain_now > 0.05 or minutes <= 390.0 or minutes >= 630.0:
		return 0.0
	return clampf(1.0 - absf(minutes - 510.0) / 120.0, 0.0, 1.0)

static func visible(i: int, amt: float) -> bool:
	return float(i) < amt * float(COUNT) - 0.001

## Thread anchor relative to the viewer: fixed spot per thread that drifts slowly sideways.
static func base(i: int, t: float) -> Vector2:
	var h := fposmod(float(i * 6151 + 5) * 0.6180339, 1.0)
	var g := fposmod(float(i * 2749 + 11) * 0.7548776, 1.0)
	return Vector2((h * 2.0 - 1.0) * SPREAD * 0.8 + sin(t * 0.13 + float(i)) * 12.0,
		(g * 2.0 - 1.0) * SPREAD * 0.6 + cos(t * 0.11 + float(i) * 1.7) * 5.0)

## Second end of the thread: a short curved strand, 3-6 px long each way.
static func tip(i: int, t: float) -> Vector2:
	return Vector2(3.0 + float(i % 4), sin(t * 0.6 + float(i) * 2.3) * 2.0 - 1.0)

## Shimmer 0.35..1 so the threads glint as they turn.
static func glint(i: int, t: float) -> float:
	return 0.675 + 0.325 * sin(t * 0.9 + float(i) * 1.9)
