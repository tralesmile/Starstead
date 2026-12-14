class_name WhirlMath
extends RefCounted
## Pure rules for a small wind whirl (a dust devil a few paces wide) that gathers loose leaves, petals and seed fluff,
## spins them up and lets them go. Its place is worked out from the shared wind clock, so frame rate does not matter.
## Whirl: {"from": where it rose, "born": wind clock, "life": s, "drift": px/s, "spin": +1 or -1}

const RADIUS := 26.0     # px of reach on the ground
const CORE := 9.0        # px: leaves circle about here
const SPIN := 62.0       # px/s of circling
const PULL := 40.0       # px/s drawing in from the rim
const GRIP := 9.0        # 1/s: how hard it takes hold of a leaf
const CEIL := 34.0       # px: as high as it carries them
const LIFT := 34.0       # px/s of climb
const RISE_S := 0.8
const DIE_S := 1.2

static func make(at: Vector2, born: float, life: float, drift: Vector2, spin: float) -> Dictionary:
	return {"from": at, "born": born, "life": life, "drift": drift, "spin": signf(spin) if spin != 0.0 else 1.0}

static func centre(w: Dictionary, clock: float) -> Vector2:
	return (w.from as Vector2) + (w.drift as Vector2) * maxf(clock - float(w.born), 0.0)

static func strength(w: Dictionary, clock: float) -> float:
	## 0..1: it spins up, holds, and falls apart.
	var age := clock - float(w.born)
	if age <= 0.0 or age >= float(w.life):
		return 0.0
	return minf(minf(age / RISE_S, (float(w.life) - age) / DIE_S), 1.0)

static func done(w: Dictionary, clock: float) -> bool:
	return clock - float(w.born) >= float(w.life)

static func apply(f: Dictionary, h: float, w: Dictionary, clock: float) -> bool:
	## One substep on one leaf. True while the whirl has hold of it.
	var s := strength(w, clock)
	if s <= 0.0:
		return false
	var d := (f.pos as Vector2) - centre(w, clock)
	var l := d.length()
	if l >= RADIUS or float(f.h) > CEIL + 12.0:
		return false
	var out := d / l if l > 0.01 else Vector2.from_angle(float(f.seed) * TAU)
	# circling, drawn in from the rim but kept off the very middle, and carried along with the whirl
	var want := out.orthogonal() * float(w.spin) * SPIN - out * PULL * clampf((l - CORE) / CORE, -1.0, 1.0) + (w.drift as Vector2)
	var grip := minf(GRIP * s * h, 1.0)
	f.vel = (f.vel as Vector2).lerp(want, grip)
	var top := CEIL * (0.45 + 0.55 * float(f.seed))
	var climb := LIFT * s if float(f.h) < top else 0.0
	f.vh = lerpf(float(f.vh), climb, grip)
	f.h = maxf(float(f.h), 0.5)
	f.stuck = 0.0
	f.rest = maxf(float(f.rest) - h, 0.0)
	return true
