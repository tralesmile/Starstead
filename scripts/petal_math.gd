class_name PetalMath
extends RefCounted
## Pure helpers for spring blossom petals: on dry spring days (08:00-18:00) pink-white petals tumble down
## and sway sideways across the view. Peak at midday; none in other seasons or rain.

const COUNT := 18
const SPREAD := 170.0
const LIFE := 6.0   # seconds a petal takes to fall

## 0..1 how many petals: spring only (season 0), fades over an hour at each end, none in rain.
static func amount(season: int, rain_now: float, minutes: float) -> float:
	if season % 4 != 0 or rain_now > 0.05 or minutes < 480.0 or minutes > 1080.0:
		return 0.0
	return clampf(minf(minutes - 480.0, 1080.0 - minutes) / 60.0, 0.0, 1.0)

static func visible(i: int, amt: float) -> bool:
	return float(i) < amt * float(COUNT) - 0.001

static func phase(i: int, t: float) -> float:
	return fposmod(t / LIFE + fposmod(float(i) * 0.6180339, 1.0), 1.0)

## Alpha 0..1: fades in and out over the fall so a petal never pops.
static func fade(i: int, t: float) -> float:
	return sin(phase(i, t) * PI)

## Offset from the viewer: a fresh start spot each fall, drops down while swaying side to side.
static func base(i: int, t: float) -> Vector2:
	var p := phase(i, t)
	var cycle := int(floor(t / LIFE + fposmod(float(i) * 0.6180339, 1.0)))
	var h := fposmod(float(i * 7919 + cycle * 104729) * 0.6180339, 1.0)
	var g := fposmod(float(i * 3571 + cycle * 15485) * 0.7548776, 1.0)
	var sway := sin(p * TAU * 2.0 + float(i)) * 9.0
	return Vector2((h * 2.0 - 1.0) * SPREAD * 0.9 + sway + p * 16.0, (g * 2.0 - 1.0) * SPREAD * 0.5 - 40.0 + p * 80.0)

## Petal flutter 0..1: wide (1) or edge-on (0) as it tumbles.
static func flip(i: int, t: float) -> float:
	return absf(sin(t * 4.0 + float(i) * 1.7))
