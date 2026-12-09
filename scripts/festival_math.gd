class_name FestivalMath
extends RefCounted
## Pure motion of the festival: firework shells and sparks (gravity with air drag, closed form so any frame rate
## gives the same arc) and the bunting rope that sags between poles and swings in the wind.

const G := 90.0           # px/s^2 on screen: sparks hang a moment, then fall
const SHELL_DRAG := 0.6
const SPARK_DRAG := 2.2
const RISE := 1.1         # seconds from the ground to the burst
const SPARK_LIFE := 1.5
const SPARKS := 46
const EVERY := 1.7        # seconds between shells

## Offset from the launch point after t seconds with starting velocity v0 and linear drag k.
static func fly(v0: Vector2, t: float, k: float) -> Vector2:
	var e := (1.0 - exp(-k * t)) / k
	return v0 * e + Vector2(0.0, G / k) * (t - e)

## Shell n of the night: where it starts (offset from the mortar), how fast, and its colour index.
static func shell(n: int) -> Dictionary:
	var h := absi(hash(n * 7919 + 13))
	return {"from": Vector2(float(h % 160) - 80.0, 0.0), "vel": Vector2(float(h / 160 % 41) - 20.0, -240.0 - float(h / 6560 % 70)), "color": h / 459200 % 5}

## Where shell n bursts.
static func burst_at(n: int) -> Vector2:
	var s := shell(n)
	return (s["from"] as Vector2) + fly(s["vel"], RISE, SHELL_DRAG)

## Spark i of a burst, `t` seconds after it: offset from the burst point.
static func spark(n: int, i: int, t: float) -> Vector2:
	var h := absi(hash(Vector2i(n, i)))
	var angle := TAU * (float(i) + float(h % 100) / 100.0) / SPARKS
	var speed := 240.0 if i % 3 != 0 else 135.0    # a ring with a smaller heart
	return fly(Vector2.from_angle(angle) * (speed + float(h / 100 % 30)), t, SPARK_DRAG)

static func spark_alpha(t: float) -> float:
	return clampf((SPARK_LIFE - t) / 0.7, 0.0, 1.0)

## Point u (0..1) along a rope from a to b: a parabola sag, blown sideways and bobbing in the middle.
static func rope(a: Vector2, b: Vector2, u: float, sag: float, time: float, wind: float) -> Vector2:
	var belly := 4.0 * u * (1.0 - u)
	var swing := sin(time * 2.1 + a.x * 0.05) * (0.6 + 2.4 * wind)
	return a.lerp(b, u) + Vector2(wind * 5.0 * belly + swing * 0.5 * belly, sag * belly + swing * belly)
