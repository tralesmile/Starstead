class_name GroundBlock
extends RefCounted
## Pure rule (run 115): the hoe, sprinkler and scarecrow cannot work ground something is standing on (the parked
## car, quay clutter, a tree or rock).

const CAR_BOX := Rect2(-42, -28, 84, 56)   # around the car's position: where its wheels and body cover the grass

static func covered(cell: Vector2i, car_pos: Vector2, clutter: Array, solid: Dictionary) -> bool:
	if CAR_BOX.has_point(TargetMath.center_of(cell) - car_pos):
		return true
	if solid.has(cell):
		return true
	return clutter.any(func(q: Vector2) -> bool: return Vector2i((q / 32.0).floor()) == cell)
