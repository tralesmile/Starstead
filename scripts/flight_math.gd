class_name FlightMath
extends RefCounted
## Pure timing of the flight between the home pad and the Moon: lift off, the coast between the two worlds,
## and the powered descent. `home` flights run the same three parts the other way round.

const LIFT := 3.4
const COAST := 3.6
const DESCENT := 3.6
const LENGTH := LIFT + COAST + DESCENT
const TOUCH := 1.5          # px/s at touchdown

static func phase(t: float) -> String:
	if t < LIFT:
		return "lift"
	if t < LIFT + COAST:
		return "coast"
	return "descent" if t < LENGTH else "done"

## 0..1 through the current part.
static func part(t: float) -> float:
	match phase(t):
		"lift":
			return clampf(t / LIFT, 0.0, 1.0)
		"coast":
			return (t - LIFT) / COAST
		"descent":
			return (t - LIFT - COAST) / DESCENT
	return 1.0

## Height gained in the lift-off, 0..1: slow off the pad, then away.
static func climb(f: float) -> float:
	return f * f * (2.0 - f)

## Height left in the descent, 1..0: a suicide-burn curve that eases in to touch down softly.
static func descent_height(f: float) -> float:
	var k := 1.0 - clampf(f, 0.0, 1.0)
	return k * k

## Radius of the world left behind (shrinking) and of the one ahead (growing) during the coast.
static func radius_behind(f: float) -> float:
	return lerpf(150.0, 14.0, smoothstep(0.0, 1.0, f))

static func radius_ahead(f: float) -> float:
	return lerpf(10.0, 150.0, smoothstep(0.0, 1.0, f) * smoothstep(0.0, 1.0, f))
