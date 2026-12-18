class_name GustMath
extends RefCounted
## Pure look of a gust: faint streaks of moving air that run downwind across the view while a short gust passes.
## Uses the same travelling peak as LeafMath.gust, so the streaks show exactly where the leaves are being thrown.
## Everything is worked out from the shared wind clock (no per-frame state), so frame rate does not matter.

const SPACING := 14.0      # px between lanes
const SPEED_MULT := 3.2    # a streak slides along faster than the leaves it is blowing
const MIN_PEAK := 0.12     # the gust must be at least this strong where the streak is
const MAX_ALPHA := 1.0

## The peak part of LeafMath.gust (0..1): 0 between gusts, 1 in the heart of one.
static func peak(t: float, pos: Vector2, base: Vector2) -> float:
	var u := t - pos.dot(base.normalized()) / 130.0
	return pow(maxf(sin(u * 0.9), 0.0), 8.0)

## 0..1 how windy the day reads: a calm breeze barely shows, a storm shows plainly.
static func windiness(base: Vector2) -> float:
	return clampf((base.length() - 12.0) / 60.0, 0.15, 1.0)

static func _hash(i: int) -> float:
	return fposmod(sin(float(i) * 127.1 + 311.7) * 43758.5453, 1.0)

## Streaks to draw now: [{"from": tail, "to": head, "alpha": 0..MAX_ALPHA}]. `focus` is the view centre, `reach` how far from it (px) the view extends.
static func streaks(t: float, focus: Vector2, base: Vector2, reach: float = 220.0) -> Array:
	var out: Array = []
	if base.length() < 1.0:
		return out
	var axis := base.normalized()
	var side := axis.orthogonal()
	var k := windiness(base)
	var length := reach * 2.2
	var lanes := int(reach * 2.0 / SPACING)
	for i in lanes:
		var h := _hash(i)
		var along := fposmod(t * base.length() * SPEED_MULT * (0.8 + 0.4 * h) + h * length, length) - length * 0.5
		var across := (i - lanes * 0.5 + h * 0.8) * SPACING
		var mid := focus + axis * along + side * across
		var p := peak(t, mid, base)
		if p < MIN_PEAK:
			continue
		var edge := 1.0 - absf(along) / (length * 0.5)      # fade in and out at the ends of the run
		var len := (16.0 + 34.0 * p) * (0.7 + 0.6 * h)
		out.append({"from": mid - axis * len, "to": mid, "alpha": MAX_ALPHA * p * k * clampf(edge * 2.0, 0.0, 1.0)})
	return out

const RUFFLE_GRID := 22.0     # px between possible ruffle patches on the water
const RUFFLE_MIN := 0.2

## Cat's-paws: dark ruffled patches that darken the water where a gust passes. Fixed in the world on a jittered grid, they fade in
## and out with the gust peak above them, so the band of ruffles travels downwind with the gust. [{"pos", "len", "alpha"}]
static func ruffles(t: float, focus: Vector2, base: Vector2, reach: float = 220.0) -> Array:
	var out: Array = []
	if base.length() < 1.0:
		return out
	var k := windiness(base)
	var x0 := floori((focus.x - reach) / RUFFLE_GRID)
	var x1 := floori((focus.x + reach) / RUFFLE_GRID)
	var y0 := floori((focus.y - reach) / RUFFLE_GRID)
	var y1 := floori((focus.y + reach) / RUFFLE_GRID)
	for gx in range(x0, x1 + 1):
		for gy in range(y0, y1 + 1):
			var id := gx * 7919 + gy * 104729
			var pos := Vector2((gx + _hash(id)) * RUFFLE_GRID, (gy + _hash(id + 17)) * RUFFLE_GRID)
			var p := peak(t, pos, base)
			if p < RUFFLE_MIN:
				continue
			out.append({"pos": pos, "len": 8.0 + 12.0 * _hash(id + 31), "alpha": clampf(p * k, 0.0, 1.0)})
	return out
