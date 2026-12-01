class_name HotPlates
extends RefCounted
## Pure fake-plate rules. An officer near the hot car you drive reads its number: after a short look, heat creeps up
## (recognition alone never passes CAP). The dealer's fake plates stop that, and the chop shop pays a bit more.

const ID := "fake_plates"
const RANGE := 150.0
const NOTICE := 1.5          # seconds in range before the number clicks, so cruising past is safe
const RATE := 3.0            # heat per second once recognised
const CAP := 40.0            # two stars
const CHOP_BONUS := 0.2

static func officer_near(officers: Array, car: Vector2, clouds: Array = []) -> bool:
	for p in officers:
		if car.distance_to(p) <= RANGE and not SmokeMath.any_blocks(clouds, p, car):
			return true
	return false

static func tick(look: float, dt: float, hot: bool, plated: bool, near: bool, heat: float) -> Dictionary:
	## One frame. look: seconds of attention so far (0 to start). Returns {look, add (heat), known}.
	## The look builds while an officer is near and fades when not; plates or a clean car reset it.
	if not hot or plated:
		return {"look": 0.0, "add": 0.0, "known": false}
	var t := clampf(look + (dt if near else -dt), 0.0, NOTICE)
	var known := near and t >= NOTICE
	return {"look": t, "add": clampf(CAP - heat, 0.0, RATE * dt) if known else 0.0, "known": known}

static func should_fit(hot_driving: bool, plated: bool, in_bag: int) -> bool:
	return hot_driving and not plated and in_bag > 0

static func chop_price(base: int, plated: bool) -> int:
	return int(round(float(base) * (1.0 + CHOP_BONUS))) if plated else base
