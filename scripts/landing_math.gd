class_name LandingMath
extends RefCounted
## Pure touchdown feel for the flight screens: the landing legs squat under the weight and rebound (a damped spring,
## slower and floatier on the Moon's sixth gravity), and the dust ring thrown out at the touch.

const AMPLITUDE := 6.0      # px the hull sinks on the legs at first contact

## Pixels the ship sits lower than its rest height `dt` seconds after touchdown (+ = down; goes slightly negative on the rebound).
static func settle(dt: float, moon: bool) -> float:
	if dt <= 0.0:
		return 0.0
	var w := 5.8 if moon else 14.0       # spring rate; low gravity unloads the legs slowly
	var c := 2.1 if moon else 4.6        # damping, lighter on the Moon so it bobs longer
	return AMPLITUDE * exp(-c * dt) * sin(w * dt) * (1.25 if moon else 1.0)

## {radius, alpha} of the dust ring: Earth air holds it close and soft; vacuum throws it far and it hangs.
static func dust_ring(dt: float, moon: bool) -> Dictionary:
	var d := maxf(dt, 0.0)
	if moon:
		return {"radius": 190.0 * (1.0 - exp(-3.2 * d)), "alpha": exp(-1.2 * d)}
	return {"radius": 130.0 * (1.0 - exp(-5.0 * d)), "alpha": exp(-1.8 * d)}
