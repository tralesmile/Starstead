class_name GoldenMath
extends RefCounted
## Pure helpers for golden hour: on a dry late afternoon (17:00-20:00) warm pollen motes drift up and across the
## view, glowing gold in the low sun. Peak around 18:30; none in rain.

const COUNT := 16
const SPREAD := 170.0
const LIFE := 5.0   # seconds a mote lives

## 0..1 how much gold light: fades in 17:00-18:30, out 18:30-20:00, none in rain.
static func amount(rain_now: float, minutes: float) -> float:
	if rain_now > 0.05 or minutes < 1020.0 or minutes > 1200.0:
		return 0.0
	return clampf(1.0 - absf(minutes - 1110.0) / 90.0, 0.0, 1.0)

## 0..1 phase of mote i inside its life (offset per mote so they never sync).
static func phase(i: int, t: float) -> float:
	return fposmod(t / LIFE + fposmod(float(i) * 0.6180339, 1.0), 1.0)

## Brightness 0..1: fades in and out over the life so a mote never pops.
static func glow(i: int, t: float) -> float:
	return sin(phase(i, t) * PI)

## Offset from the viewer: a new start spot each life, drifting up and slightly right while it lives.
static func base(i: int, t: float) -> Vector2:
	var p := phase(i, t)
	var cycle := int(floor(t / LIFE + fposmod(float(i) * 0.6180339, 1.0)))
	var h := fposmod(float(i * 7919 + cycle * 104729) * 0.6180339, 1.0)
	var g := fposmod(float(i * 3571 + cycle * 15485) * 0.7548776, 1.0)
	return Vector2((h * 2.0 - 1.0) * SPREAD + p * 14.0, (g * 2.0 - 1.0) * SPREAD * 0.7 - p * 22.0)
