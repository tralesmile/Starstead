class_name DecorWobble
extends RefCounted
## Pure damped spring for light furniture you brush past: it leans away, rocks back and settles.

const STIFF := 190.0
const DAMP := 6.5
const MAX_LEAN := 0.2     # radians of skew
const STEP := 1.0 / 120.0
const MIN_SPEED := 25.0   # creeping past (sneaking) disturbs nothing
# heaviness: 1 = a fern in a pot; heavier pieces barely stir; pieces not listed never move
const MASS := {"plant": 1.0, "flowers": 0.8, "lamp": 1.2, "catbed": 2.5, "armchair": 4.0, "bookcase": 5.0, "aquarium": 6.0,
	"crate": 5.0, "crate1": 5.0, "crate2": 5.0, "sack": 4.0, "sack1": 4.0, "sack2": 4.0, "toolrack": 4.0}

var lean := 0.0
var vel := 0.0

## `side` is where the walker is relative to the piece (negative = left of it); it leans away.
func kick(speed: float, side: float, mass: float) -> bool:
	if speed < MIN_SPEED or mass <= 0.0:
		return false
	vel += (-1.0 if side > 0.0 else 1.0) * clampf(speed / 90.0, 0.0, 1.8) * 2.4 / mass
	return true

func step(delta: float) -> float:
	var left := minf(delta, 0.25)
	while left > 0.000001:
		var h := minf(left, STEP)
		vel += (-STIFF * lean - DAMP * vel) * h
		lean = clampf(lean + vel * h, -MAX_LEAN, MAX_LEAN)
		left -= h
	if absf(lean) < 0.002 and absf(vel) < 0.02:
		lean = 0.0
		vel = 0.0
	return lean

func resting() -> bool:
	return lean == 0.0 and vel == 0.0
