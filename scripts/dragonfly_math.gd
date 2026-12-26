class_name DragonflyMath
extends RefCounted
## Pure helpers for summer dragonflies: on dry summer days (09:00-19:00) they hover above ponds, lakes and the
## sea, then dart to a new spot every second or two. Anchors sit on a sparse grid; the caller keeps only the
## ones over water, so none appear on land.

const CELL := 64.0
const HOVER := 16.0
const SEG := 1.7      # seconds per hover spot
const DART := 0.22    # seconds a dart takes
const BEAT_HZ := 28.0 # wing blur

## 0..1 how many are out: summer (1) only, none in rain, fades at the day edges.
static func amount(season: int, rain_now: float, minutes: float) -> float:
	if season % 4 != 1 or rain_now > 0.05 or minutes < 540.0 or minutes > 1140.0:
		return 0.0
	return clampf(minf(minutes - 540.0, 1140.0 - minutes) / 90.0, 0.0, 1.0)

static func hash01(cx: int, cy: int, salt: int = 0) -> float:
	var h := (cx * 73856093) ^ (cy * 19349663) ^ (salt * 83492791)
	h = (h ^ (h >> 13)) * 1274126177
	return float(absi(h) % 10007) / 10007.0

## Grid cell holds a dragonfly (about one cell in three) and amt lets the first ones in.
static func present(cx: int, cy: int, amt: float) -> bool:
	return hash01(cx, cy, 1) < 0.34 * amt

## Anchor point in world pixels inside the cell.
static func anchor(cx: int, cy: int) -> Vector2:
	return Vector2((float(cx) + 0.15 + 0.7 * hash01(cx, cy, 2)) * CELL, (float(cy) + 0.15 + 0.7 * hash01(cx, cy, 3)) * CELL)

## Hover spot for segment n (stays within HOVER of the anchor).
static func spot(cx: int, cy: int, n: int) -> Vector2:
	var a := hash01(cx, cy, 10 + n) * TAU
	var r := (0.35 + 0.65 * hash01(cx, cy, 40 + n)) * HOVER
	return Vector2(cos(a), sin(a) * 0.6) * r

## Position offset from the anchor at time t: hold with a tiny wobble, then dart to the next spot.
static func offset(cx: int, cy: int, t: float) -> Vector2:
	var ts := t + hash01(cx, cy, 5) * 50.0
	var n := floori(ts / SEG)
	var f := fmod(ts, SEG)
	var from := spot(cx, cy, n)
	var to := spot(cx, cy, n + 1)
	var k := clampf((f - (SEG - DART)) / DART, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	var wob := Vector2(sin(ts * 5.1), cos(ts * 6.3)) * 0.8
	return from.lerp(to, k) + wob

static func darting(cx: int, cy: int, t: float) -> bool:
	var f := fmod(t + hash01(cx, cy, 5) * 50.0, SEG)
	return f > SEG - DART

## Wing blur phase 0..1 (two pairs alternate).
static func wing(t: float, cx: int, cy: int) -> float:
	return absf(sin(t * BEAT_HZ + hash01(cx, cy, 6) * 6.0))

static func tint(cx: int, cy: int) -> Color:
	var c := [Color(0.2, 0.75, 0.85), Color(0.25, 0.45, 0.9), Color(0.85, 0.3, 0.25), Color(0.3, 0.8, 0.45)]
	return c[int(hash01(cx, cy, 7) * 4.0) % 4]
