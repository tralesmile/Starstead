class_name ShimmerMath
extends RefCounted
## Pure helpers for summer heat shimmer: on dry summer afternoons (11:00-17:00, peak 14:00) faint pale
## wavering streaks rise off the ground. Visual twin of PlayerMath.heat_mult.

const COUNT := 10
const SPREAD := 150.0
const LIFE := 3.0   # seconds a streak takes to rise and vanish

## 0..1 strength: summer only (season 1), minutes since midnight, none in rain.
static func amount(season: int, rain_now: float, minutes: float) -> float:
	if season % 4 != 1 or rain_now > 0.05 or minutes <= 660.0 or minutes >= 1020.0:
		return 0.0
	return clampf(1.0 - absf(minutes - 840.0) / 180.0, 0.0, 1.0)

static func visible(i: int, amt: float) -> bool:
	return float(i) < amt * float(COUNT) - 0.001

static func phase(i: int, t: float) -> float:
	return fposmod(t / LIFE + fposmod(float(i) * 0.6180339, 1.0), 1.0)

## Alpha 0..1, fading in and out so a streak never pops.
static func fade(i: int, t: float) -> float:
	return sin(phase(i, t) * PI)

## Streak centre relative to the viewer: fresh spot each cycle, rises slowly.
static func base(i: int, t: float) -> Vector2:
	var p := phase(i, t)
	var cycle := int(floor(t / LIFE + fposmod(float(i) * 0.6180339, 1.0)))
	var h := fposmod(float(i * 7919 + cycle * 104729) * 0.6180339, 1.0)
	var g := fposmod(float(i * 3571 + cycle * 15485) * 0.7548776, 1.0)
	return Vector2((h * 2.0 - 1.0) * SPREAD, (g * 2.0 - 1.0) * SPREAD * 0.6 + 10.0 - p * 14.0)

## Sideways wobble in px for row r (0..3) of a streak: slow waver.
static func wobble(i: int, r: int, t: float) -> float:
	return sin(t * 3.0 + float(r) * 1.3 + float(i)) * 1.5
