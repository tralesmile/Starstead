class_name PoliceModel
extends RefCounted
## Pure police logic: chase steering, arrest check, spawn ring, witness test. Heat itself lives in WantedMath.

const CHASE_SPEED := 70.0       # below walking speed (90) at 1 star; 4+ stars outrun walking, so sprint (130, costs energy) is needed
const STAR_SPEED := 8.0         # extra speed per star
const ARREST_RADIUS := 14.0
const SIGHT := 220.0
const SPAWN_RING := 260.0
const SPOT_AGAIN := 150.0       # an officer who lost you in smoke has to get this close (clear line) to pick you up again

static func speed(star_n: int) -> float:
	return CHASE_SPEED + STAR_SPEED * star_n

static func step(pos: Vector2, target: Vector2, star_n: int, dt: float) -> Vector2:
	return pos.move_toward(target, speed(star_n) * dt)

## step(), but going round parked cars (FolkCars footprints). A car you are sitting in is not in the way, and a
## goal pressed against the bodywork is reached from just beside it.
static func step_round(pos: Vector2, target: Vector2, star_n: int, dt: float, cars: Array) -> Vector2:
	var rects: Array = []
	for r: Rect2 in FolkCars.near(cars, pos):
		if not r.grow(-FolkCars.BODY).has_point(target):
			rects.append(r)
	var goal := FolkCars.nearest_outside(target, rects)
	if not FolkCars.blocked(pos, goal, rects):
		return step(pos, target, star_n, dt)
	return FolkCars.step(pos, goal, rects, speed(star_n) * dt)

static func arrests(pos: Vector2, target: Vector2) -> bool:
	return pos.distance_to(target) <= ARREST_RADIUS

static func arrest_tick(state: Dictionary, pos: Vector2, target: Vector2, dt: float) -> int:
	## Telegraphed grab (TelegraphMath event): the arrest happens only on HIT. state: TelegraphMath.new_state().
	state["cd"] = maxf(0.0, float(state["cd"]) - dt)
	var ev := TelegraphMath.step(state, dt, pos.distance_to(target), ARREST_RADIUS, ARREST_RADIUS + TelegraphMath.GRACE,
		TelegraphMath.COP_WINDUP, float(state["cd"]) <= 0.0)
	if ev == TelegraphMath.MISS:
		state["cd"] = TelegraphMath.MISS_COOLDOWN
	return ev

static func sees(pos: Vector2, target: Vector2) -> bool:
	return pos.distance_to(target) <= SIGHT

static func any_sees(cops: Array, target: Vector2) -> bool:
	for c in cops:
		if sees(c, target):
			return true
	return false

static func track(memo: Dictionary, pos: Vector2, target: Vector2, clouds: Array) -> Dictionary:
	## One officer's knowledge. memo: {} to start, then {last, lost}; clouds: [{pos, r}] (SmokeMath).
	## A cloud across the sight line blinds them: they make for the spot where they last saw you, and stay lost
	## until they really see you again (within SPOT_AGAIN, line clear). Returns {goal, blind}; no arrest while blind.
	if not memo.has("last"):
		memo["last"] = target
		memo["lost"] = false
	var covered := SmokeMath.any_blocks(clouds, pos, target)
	if covered:
		memo["lost"] = true
	elif bool(memo["lost"]) and pos.distance_to(target) <= SPOT_AGAIN:
		memo["lost"] = false
	if not bool(memo["lost"]):
		memo["last"] = target
	return {"goal": memo["last"], "blind": bool(memo["lost"])}

static func any_sees_clear(cops: Array, memos: Array, target: Vector2, clouds: Array) -> bool:
	## any_sees, but an officer whose sight line crosses smoke sees nothing, and one who lost you (memos, same
	## order as cops, from track) counts only once close enough to pick you up again.
	for i in cops.size():
		var reach := SPOT_AGAIN if bool(memos[i].get("lost", false)) else SIGHT
		if (cops[i] as Vector2).distance_to(target) <= reach and not SmokeMath.any_blocks(clouds, cops[i], target):
			return true
	return false

static func chase_tick(memo: Dictionary, grab: Dictionary, pos: Vector2, target: Vector2, star_n: int, dt: float, clouds: Array, cars: Array = []) -> Dictionary:
	## One officer's whole frame, used by PoliceView and the chase tests: look, run, reach.
	## Returns {pos, event (TelegraphMath), blind}. An officer keeps running while reaching: planting here would
	## let any walker slip a 5-star arrest. A blind one drops any grab already winding up.
	var look := track(memo, pos, target, clouds)
	var to := step_round(pos, look["goal"], star_n, dt, cars)
	if bool(look["blind"]):
		grab["wind"] = -1.0
		return {"pos": to, "event": TelegraphMath.IDLE, "blind": true}
	return {"pos": to, "event": arrest_tick(grab, to, target, dt), "blind": false}

static func spawn_positions(center: Vector2, n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * float(i) / float(maxi(n, 1)) + 0.7
		out.append(center + Vector2.from_angle(a) * SPAWN_RING)
	return out

static func witnessed(cops: Array, crime_pos: Vector2) -> bool:
	return any_sees(cops, crime_pos)
