class_name BobberMath
extends RefCounted
## Pure fishing-line visuals: bobber bob/dip, droop of the line, splash ring size.

## Vertical bobber offset in whole pixels: gentle bob while waiting, a hard dip when a fish bites.
static func bob(t: float, biting: bool) -> float:
	if biting:
		return roundf(2.0 + sin(t * 30.0) * 1.5)
	return roundf(sin(t * 2.2) * 1.0)

## Point on the fishing line: quadratic curve from rod tip a to bobber b, sagging by `sag` px at the middle.
static func line_point(a: Vector2, b: Vector2, k: float, sag: float) -> Vector2:
	var mid := (a + b) * 0.5 + Vector2(0, sag)
	var u := 1.0 - k
	return u * u * a + 2.0 * u * k * mid + k * k * b

## Splash ring: radius px and alpha at age seconds (0 after it ends).
static func splash(age: float, life: float = 0.6) -> Vector2:
	if age < 0.0 or age >= life:
		return Vector2.ZERO
	var k := age / life
	return Vector2(3.0 + 12.0 * k, 1.0 - k)

## Whole-pixel sideways shove of a waiting bobber: the surface wind leans it downwind, more in a gust, never while a fish is on.
## `base` is the day's wind vector (LeafMath.base_wind), `peak` 0..1 the gust at the bobber (GustMath.peak).
const DRIFT_MAX := 3.0
static func drift(base: Vector2, peak: float, hooked: bool) -> Vector2:
	if hooked or base.length() < 1.0:
		return Vector2.ZERO
	var lean := clampf((base.length() - 12.0) / 60.0, 0.0, 1.0) * (0.35 + 0.65 * clampf(peak, 0.0, 1.0))
	var d := base.normalized() * lean * DRIFT_MAX
	return Vector2(roundf(d.x), roundf(d.y * 0.5))
