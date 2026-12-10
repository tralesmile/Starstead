class_name AiDents
extends RefCounted
## Run 112: dents and scrapes on the AI traffic cars (open road and Port Halden streets), drawn by the same
## CarDents node as your own car. Pure rules here: which side a knock lands on, how hard a hit must be to
## leave a mark, and which cars roll out of the depot already a little scuffed (deterministic by serial).

const WORN_PCT := 15          # % of spawned cars with one or two old light scrapes
const OLD_DEPTH := 0.22       # old marks stay faint scrapes, never deep dents

static func local_normal(heading: float, away: Vector2) -> Vector2:
	## `away` points from whatever struck the car to the car's centre (world space). Returned in the car's own
	## frame (x along the nose, y to the right), the same convention CarView passes to CarDents.knock: the mark
	## then lands on the panel that faced the striker.
	if away.length() < 0.0001:
		return Vector2(-1, 0)   # no direction known: call it a nose hit
	return away.normalized().rotated(-heading)

static func damage(impact_speed: float) -> float:
	## Health points a knock at this closing speed (px/s) is worth, as for your own car. Below CarDents.MIN_HIT
	## the knock leaves no mark (a nudge at walking pace).
	return VehicleMath.crash_damage(impact_speed)

static func marks(impact_speed: float) -> bool:
	return damage(impact_speed) >= CarDents.MIN_HIT

static func _hash(serial: int) -> int:
	return posmod(serial * 2654435761 + 40503, 1000003)

static func worn(serial: int) -> bool:
	return posmod(_hash(serial), 100) < WORN_PCT

static func old_marks(serial: int) -> Array:
	## The old light scrapes car `serial` starts with: none for most cars, one or two faint ones for WORN_PCT%.
	if not worn(serial):
		return []
	var hp := 88.0 if posmod(_hash(serial) / 100, 2) == 0 else 76.0   # 1 or 2 marks (CarDents.wanted)
	var out := CarDents.seeded(hp, serial)
	for m in out:
		m["depth"] = minf(float(m["depth"]), OLD_DEPTH)
	return out

static func first_worn(from: int) -> int:
	## The first serial at or after `from` that starts scuffed (for demos).
	var s := from
	while not worn(s):
		s += 1
	return s
