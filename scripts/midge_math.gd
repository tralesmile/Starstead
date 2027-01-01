class_name MidgeMath
extends RefCounted
## Pure helpers for summer dusk midges: on dry summer evenings (18:00-21:30, peak 19:45) a few loose
## swarms of tiny dark specks circle lazily above the grass.

const SWARMS := 3
const PER := 6
const SPREAD := 130.0

## 0..1 strength: summer only (season 1), minutes since midnight, none in rain.
static func amount(season: int, rain_now: float, minutes: float) -> float:
	if season % 4 != 1 or rain_now > 0.05 or minutes <= 1080.0 or minutes >= 1290.0:
		return 0.0
	return clampf(1.0 - absf(minutes - 1185.0) / 105.0, 0.0, 1.0)

static func visible(s: int, amt: float) -> bool:
	return float(s) < amt * float(SWARMS) - 0.001

## Swarm centre relative to the viewer: fixed spot per swarm that drifts slowly.
static func centre(s: int, t: float) -> Vector2:
	var h := fposmod(float(s * 7919 + 13) * 0.6180339, 1.0)
	var g := fposmod(float(s * 3571 + 7) * 0.7548776, 1.0)
	return Vector2((h * 2.0 - 1.0) * SPREAD * 0.8 + sin(t * 0.21 + float(s)) * 10.0,
		(g * 2.0 - 1.0) * SPREAD * 0.6 + cos(t * 0.17 + float(s) * 2.0) * 6.0)

## Speck k of a swarm, offset from the swarm centre: a lopsided loop, always within 12 px.
static func speck(s: int, k: int, t: float) -> Vector2:
	var a := t * (1.3 + 0.27 * float(k)) + float(k * 2 + s)
	return Vector2(cos(a) * (6.0 + float(k % 3) * 2.0), sin(a * 1.31) * (4.0 + float(k % 2) * 3.0))
