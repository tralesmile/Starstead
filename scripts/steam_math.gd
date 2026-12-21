class_name SteamMath
extends RefCounted
## Pure helpers for ground steam: after a rainy day clears (18:00), the warm wet meadow breathes thin pale wisps for
## about two hours of evening light, strongest where the ground is wettest and gone by full dark.

const COUNT := 14
const RISE := 22.0      # px a wisp climbs in its life
const LIFE := 4.5       # seconds per wisp
const SPREAD := 170.0   # wisps live inside +-SPREAD px of the viewer

## 0..1 how much steam: needs wet ground and no rain falling now; fades in over 10 min after the rain, out by 20:00.
static func amount(ground_wet: float, rain_now: float, minutes: float) -> float:
	if ground_wet <= 0.0 or rain_now > 0.05 or minutes < 720.0:
		return 0.0
	var fin := clampf((minutes - 720.0) / 10.0, 0.0, 1.0)
	var fout := clampf((840.0 - minutes) / 40.0, 0.0, 1.0)
	return clampf(ground_wet, 0.0, 1.0) * fin * fout

## Phase 0..1 of wisp i at time t (each wisp has its own offset and a slightly different life).
static func phase(i: int, t: float) -> float:
	var life := LIFE * (0.85 + 0.3 * fposmod(float(i) * 0.6180339, 1.0))
	return fposmod(t / life + fposmod(float(i) * 0.3819660, 1.0), 1.0)

## Offset from the viewer where wisp i starts its climb: a stable scatter that wraps with each new life.
static func base(i: int, t: float) -> Vector2:
	var cycle := int(floor(t / LIFE + float(i) * 0.382))
	var h := fposmod(float(i * 7919 + cycle * 104729) * 0.6180339, 1.0)
	var g := fposmod(float(i * 3571 + cycle * 15485) * 0.7548776, 1.0)
	return Vector2((h * 2.0 - 1.0) * SPREAD, (g * 2.0 - 1.0) * SPREAD * 0.7)

## Alpha envelope: fades in, lingers, fades out so a wisp never pops.
static func alpha(p: float) -> float:
	return clampf(minf(p / 0.25, (1.0 - p) / 0.5), 0.0, 1.0)

## Height climbed (px) at phase p, easing out so the wisp slows as it thins.
static func lift(p: float) -> float:
	return RISE * (1.0 - (1.0 - p) * (1.0 - p))

## Sideways meander (px) with the breeze.
static func drift(i: int, p: float, wind: float) -> float:
	return sin(p * 5.0 + float(i)) * 2.0 + p * 10.0 * clampf(wind, 0.0, 1.0)
