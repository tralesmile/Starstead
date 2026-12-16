class_name CityTraffic
extends RefCounted
## Pure rules and simulation for moving traffic in the Port Halden street grid.
## The E-W streets are one-way down their middle row (cars park along both kerbs); the avenue has two lanes,
## keeping right. Cars follow fixed routes (straight through, or one right/left turn at a junction), brake along
## a real stopping curve to whatever limits them, take turns at the three junctions (one car in a box at a time)
## and wait at zebras while somebody is on the stripes.

const CELL := 32.0
const AVE_NORTH_X := 193.0 * CELL + 4.0     # northbound lane centre (east side of the avenue)
const AVE_SOUTH_X := 192.0 * CELL - 4.0    # southbound lane centre (west side); about 40 px apart
const AVE_TOP := -21.0 * CELL
const AVE_BOTTOM := 28.0 * CELL            # just north of the main spine road, which has its own traffic
const WEST_X := 166.5 * CELL
const EAST_X := 218.5 * CELL
## middle-row centre line and travel direction (+1 east, -1 west) of each E-W street, matching the parked cars
const STREET_Y := {-13: -11.5 * CELL, -1: 0.5 * CELL, 12: 13.5 * CELL}
const STREET_DIR := {-13: -1, -1: -1, 12: 1}
const TURN_R := 36.0

const BRAKE := 130.0         # px/s^2 a driver plans to stop with
const HARD_BRAKE := 320.0    # px/s^2 the tyres can manage
const ACCEL := 70.0
const TURN_SPEED := 52.0     # px/s through a corner
const CAR_GAP := 82.0        # centre to centre at which a queued car stands (bodies are about 58 long)
const PERSON_GAP := 52.0     # centre to person: a short stop in front of somebody in the road
const LINE_MARGIN := 34.0    # a car's centre waits this far short of a line, so its nose stays behind it
const ASK_DIST := 110.0      # px before the line at which a driver asks for the junction
const EXIT_ROOM := 36.0      # less than the gap between the avenue lanes
const TAIL := 34.0           # the junction is free again once the car's centre is this far past it
const FADE := 72.0           # px at each end of a route over which a car fades in or out
const BAND := 24.0           # half-width of the strip along the route that counts as "in my way"
const LOOK := 260.0          # how far down its route a driver looks
const STEP := 8.0
const SPAWN_CLEAR := 150.0   # no new car this close to another
# going round a vehicle left in the lane (anything in `obstacles`: it is not queueing, so it will not move on its own)
const PARK_GAP := 112.0      # drivers stand further back from it than in a queue, leaving room to pull out
const PASS_PATIENCE := 3.5   # s stood behind it before looking for a way round
const PASS_RAMP := 70.0      # px of travel to swing fully across (and again to swing back)
const PASS_TAIL := 66.0      # stay out until the car's centre is this far past it
const PASS_SPEED := 48.0
const PASS_MIN_GAP := 88.0   # any closer and there is no room to pull out
const PASS_WATCH := 200.0    # road that must also be clear beyond the swing back in (oncoming traffic)
const AVE_PASS := 40.0       # out to the other avenue lane
const STREET_PASS := 32.0    # out into an empty stretch of a parking row
# overtaking a slower car that is moving (run 112): only on the avenue, only on a straight free of junctions
const PASS_BOOST := 1.18     # puts its foot down while out in the other lane
const MIN_REL := 18.0        # px/s faster than the car ahead, or it is not worth going round
const TRAIL_PATIENCE := 0.3  # s stuck behind a slow car before looking (the avenue straights are short)
const MOVING_TAIL := 34.0    # start back in this far ahead of a moving car: the ramp back adds more room as it drops away
const MOVING_RAMP := 95.0    # a gentler swing at speed than round a parked car (about 30 degrees at the steepest)
const MOVING_YAW := 0.6      # share of the lane-change slope the body turns by during a moving pass
const ONCOMING := 110.0      # px/s an oncoming driver is assumed to close at

static func _turn_points(corner: Vector2, from_dir: Vector2, to_dir: Vector2) -> PackedVector2Array:
	## A rounded corner: quadratic curve from TURN_R before the corner to TURN_R after it.
	var a := corner - from_dir * TURN_R
	var b := corner + to_dir * TURN_R
	var out := PackedVector2Array()
	for i in 9:
		var t := float(i) / 8.0
		out.append(a.lerp(corner, t).lerp(corner.lerp(b, t), t))
	return out

static func _turning(start: Vector2, corner: Vector2, end: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array([start])
	out.append_array(_turn_points(corner, (corner - start).normalized(), (end - corner).normalized()))
	out.append(end)
	return out

## [{id, pts}] every way a car may cross town.
static func route_lines() -> Array:
	var out: Array = [
		{"id": "ave_north", "pts": PackedVector2Array([Vector2(AVE_NORTH_X, AVE_BOTTOM), Vector2(AVE_NORTH_X, AVE_TOP)])},
		{"id": "ave_south", "pts": PackedVector2Array([Vector2(AVE_SOUTH_X, AVE_TOP), Vector2(AVE_SOUTH_X, AVE_BOTTOM)])},
	]
	for row in STREET_Y:
		var y: float = STREET_Y[row]
		var east: bool = STREET_DIR[row] > 0
		var from_x := WEST_X if east else EAST_X
		var to_x := EAST_X if east else WEST_X
		out.append({"id": "st%d" % row, "pts": PackedVector2Array([Vector2(from_x, y), Vector2(to_x, y)])})
		# off the avenue into this street, and from this street onto the avenue (both lanes)
		for north in [true, false]:
			var lane_x := AVE_NORTH_X if north else AVE_SOUTH_X
			var ave_in := Vector2(lane_x, AVE_BOTTOM if north else AVE_TOP)
			var ave_out := Vector2(lane_x, AVE_TOP if north else AVE_BOTTOM)
			var corner := Vector2(lane_x, y)
			out.append({"id": "%s_into%d" % ["n" if north else "s", row], "pts": _turning(ave_in, corner, Vector2(to_x, y))})
			out.append({"id": "from%d_%s" % [row, "n" if north else "s"], "pts": _turning(Vector2(from_x, y), corner, ave_out)})
	return out

## The square of asphalt where each street crosses the avenue.
static func junctions() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for s in CityModel.STREETS:
		out.append(Rect2(Vector2(CityModel.AVENUE.position.x, s.position.y) * CELL, Vector2(CityModel.AVENUE.size.x, s.size.y) * CELL))
	return out

## Every zebra as a px rect (whole width of the road it crosses).
static func zebras() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for s in CityModel.STREETS:
		out.append(Rect2(Vector2(CityModel.AVENUE.position.x, s.position.y - 1) * CELL, Vector2(CityModel.AVENUE.size.x, 1) * CELL))
		for x in [188, 195]:
			out.append(Rect2(Vector2(x, s.position.y) * CELL, Vector2(2, s.size.y) * CELL))
	return out

## Stretches of a route inside each rect: [{i, s0, s1}] in route order.
static func spans(pts: PackedVector2Array, rects: Array[Rect2]) -> Array:
	var out: Array = []
	var length := RoadTraffic.length(pts)
	for i in rects.size():
		var s0 := -1.0
		var s1 := -1.0
		var s := 0.0
		while s <= length:
			if rects[i].has_point(RoadTraffic.sample(pts, s)["pos"]):
				if s0 < 0.0:
					s0 = s
				s1 = s
			s += 4.0
		if s0 >= 0.0:
			out.append({"i": i, "s0": s0, "s1": s1})
	out.sort_custom(func(a, b): return float(a["s0"]) < float(b["s0"]))
	return out

# --- physics ---

## The fastest speed from which a car braking at `brake` still stops within `dist` px.
static func stop_speed(dist: float, brake: float = BRAKE) -> float:
	return sqrt(2.0 * brake * maxf(dist, 0.0))

## Distance needed to stop from `speed`.
static func stop_dist(speed: float, brake: float = BRAKE) -> float:
	return speed * speed / (2.0 * brake)

# --- going round ---

static func pass_ease(u: float) -> float:
	var t := clampf(u, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)

## Sideways distance from the route at distance s under a passing plan {s0, s1, off} ({} = none).
## Positive is to the driver's right. Swings out from s0 and back in from s1.
static func lateral(plan: Dictionary, s: float) -> float:
	if plan.is_empty():
		return 0.0
	var ramp := float(plan.get("ramp", PASS_RAMP))
	return float(plan["off"]) * pass_ease((s - float(plan["s0"])) / ramp) * (1.0 - pass_ease((s - float(plan["s1"])) / ramp))

static func pass_signal(plan: Dictionary, s: float) -> int:
	## Blinker for a passing plan: toward the swing while pulling out, back the other way while returning.
	if plan.is_empty():
		return 0
	var toward := -1 if float(plan["off"]) < 0.0 else 1
	var ramp := float(plan.get("ramp", PASS_RAMP))
	if s < float(plan["s0"]) + ramp * 0.6:
		return toward
	if s >= float(plan["s1"]) - 20.0 and s < float(plan["s1"]) + ramp * 0.6:
		return -toward
	return 0

## Road travelled from pulling out until the car is MOVING_TAIL ahead of a slower car `gap` px in front holding
## `v_lead`, when it starts at `v0` and speeds up at ACCEL to `v_pass` (INF when not worth it). Pure kinematics:
## while accelerating the gap closes by (v0 - vl) t + a t^2 / 2, after that by (v_pass - vl) per second.
static func pass_run(gap: float, v_pass: float, v_lead: float, v0: float = -1.0, accel: float = ACCEL) -> float:
	if v_pass - v_lead < MIN_REL:
		return INF
	var u := v_pass if v0 < 0.0 else minf(v0, v_pass)
	var need := gap + MOVING_TAIL
	var t1 := (v_pass - u) / accel
	var won := (u - v_lead) * t1 + 0.5 * accel * t1 * t1
	if won >= need:
		# still speeding up when it gets there: 0.5 a t^2 + (u - vl) t - need = 0
		var b := u - v_lead
		var t := (-b + sqrt(b * b + 2.0 * accel * need)) / accel
		return u * t + 0.5 * accel * t * t
	var t2 := (need - won) / (v_pass - v_lead)
	return u * t1 + 0.5 * accel * t1 * t1 + v_pass * t2

## Road the oncoming lane must be empty for: the whole swing plus how far an oncoming car closes in that time.
static func sight_needed(run: float, v_pass: float) -> float:
	var span := run + MOVING_RAMP
	return span + ONCOMING * span / maxf(v_pass, 1.0)

static func on_road(at: Vector2) -> bool:
	## Is a car centred here fully enough on the asphalt (14 px in from the edge of a street or the avenue)?
	var roads: Array = [CityModel.AVENUE]
	roads.append_array(CityModel.STREETS)
	for r in roads:
		var box := Rect2(Vector2(r.position) * CELL, Vector2(r.size) * CELL)
		var avenue: bool = r == CityModel.AVENUE
		if box.grow_individual(-14.0 if avenue else 0.0, 0.0 if avenue else -14.0, -14.0 if avenue else 0.0, 0.0 if avenue else -14.0).has_point(at):
			return true
	return false

## One step toward `cruise` with `dist` px of road left before the car must be standing (INF = open road).
## Returns {speed, move}: never moves past the stop point unless even HARD_BRAKE cannot hold it.
static func drive(speed: float, cruise: float, dist: float, delta: float) -> Dictionary:
	var target := cruise
	if dist < INF:
		# the speed that still lets this frame's travel plus the stop after it fit in the road left
		var half := BRAKE * delta * 0.5
		target = minf(cruise, maxf(sqrt(maxf(half * half + 2.0 * BRAKE * (dist - speed * delta * 0.5), 0.0)) - half, 0.0))
		if dist > 0.5:
			target = maxf(target, minf(6.0, cruise))   # creep the last pixels instead of stalling short
	var v := speed
	if target >= v:
		v = minf(v + ACCEL * delta, target)
	else:
		v = maxf(v - HARD_BRAKE * delta, target)
	var move := (speed + v) * 0.5 * delta
	if dist < INF and move >= maxf(dist, 0.0) and stop_dist(speed, HARD_BRAKE) <= dist + 1.0:
		move = maxf(dist, 0.0)
		v = 0.0
	if v < 1.5 and dist < 1.5:
		v = 0.0
		move = 0.0
	return {"speed": v, "move": move}

# --- simulation ---

var routes: Array = []       # {id, pts, len, juncs, zebs, turn: Vector2(s0, s1) or (-1, -1)}
var cars: Array = []         # {id, route, s, speed, cruise, pos, heading, blocked, why, hold, style}
var holder: Dictionary = {}  # junction index -> car id
var _zebras: Array[Rect2] = []

func _init() -> void:
	_zebras = zebras()
	var boxes := junctions()
	for r in route_lines():
		var pts: PackedVector2Array = r["pts"]
		var turn := Vector2(-1, -1)
		if pts.size() > 2:
			var s0 := pts[0].distance_to(pts[1])
			var s := s0
			for i in range(1, pts.size() - 2):
				s += pts[i].distance_to(pts[i + 1])
			turn = Vector2(s0, s)
		routes.append({"id": r["id"], "pts": pts, "len": RoadTraffic.length(pts), "juncs": spans(pts, boxes), "zebs": spans(pts, _zebras), "turn": turn})

func route_index(id: String) -> int:
	for i in routes.size():
		if routes[i]["id"] == id:
			return i
	return -1

func pose(route: int, s: float) -> Dictionary:
	var pts: PackedVector2Array = routes[route]["pts"]
	var p := RoadTraffic.sample(pts, s)
	var ahead: Vector2 = RoadTraffic.sample(pts, minf(s + 10.0, float(routes[route]["len"])))["pos"]
	var back: Vector2 = RoadTraffic.sample(pts, maxf(s - 10.0, 0.0))["pos"]
	return {"pos": p["pos"], "heading": (ahead - back).angle()}

## A new car at distance s along a route, or {} when something is too close to put it there.
func spawn(id: int, route: int, s: float, cruise: float, style: String, avoid: Array = []) -> Dictionary:
	var p := pose(route, s)
	var at: Vector2 = p["pos"]
	for c in cars:
		if (c["pos"] as Vector2).distance_to(at) < SPAWN_CLEAR:
			return {}
	for q in avoid:
		if (q as Vector2).distance_to(at) < SPAWN_CLEAR:
			return {}
	for box in junctions():
		if box.grow(60.0).has_point(at):
			return {}
	var car := {"id": id, "route": route, "s": s, "speed": cruise, "cruise": cruise, "pos": at, "heading": p["heading"],
		"blocked": 0.0, "why": "", "stall": 0.0, "style": style, "pass": {}}
	if _limit(car, [], [])["dist"] < stop_dist(cruise):
		car["speed"] = 0.0   # born next to a line: start from rest rather than skid over it
	cars.append(car)
	return car

func remove(car: Dictionary) -> void:
	for j in holder.keys():
		if holder[j] == car["id"]:
			holder.erase(j)
	cars.erase(car)

static func fade(s: float, length: float) -> float:
	return clampf(minf(s, length - s) / FADE, 0.0, 1.0)

static func zebra_busy(rect: Rect2, people: Array) -> bool:
	var area := rect.grow(6.0)
	for q in people:
		if area.has_point(q):
			return true
	return false

## How far this car may still travel before it has to stand, and why ("", "car", "person", "zebra", "junction").
func _limit(car: Dictionary, people: Array, obstacles: Array) -> Dictionary:
	var best := INF
	var why := ""
	var plan: Dictionary = car.get("pass", {})
	var others: Array = []
	for c in cars:
		# while out passing, oncoming drivers give way to us: two cars each waiting for the other never move
		if c["id"] != car["id"] and not (not plan.is_empty() and Vector2.from_angle(float(c["heading"])).dot(Vector2.from_angle(float(car["heading"]))) < -0.5):
			var at: Vector2 = c["pos"]
			var h := float(car["heading"])
			if absf(angle_difference(h, float(c["heading"]))) < 0.3:   # queued behind a tall body: stand further back
				at -= Vector2.from_angle(h) * VehicleStyles.queue_extra(h, car["style"], c["style"], CAR_GAP)
			others.append(at)
	var gap := path_gap(int(car["route"]), float(car["s"]), others, plan)
	if gap - CAR_GAP < best:
		best = gap - CAR_GAP
		why = "car"
	var ogap := path_gap(int(car["route"]), float(car["s"]), _in_the_way(plan, obstacles), plan)
	if ogap - PARK_GAP < best:
		# already inside the standing gap (it appeared close ahead): stop where we are
		best = maxf(ogap - PARK_GAP, minf(ogap - CAR_GAP, 0.0))
		why = "car"
	var pgap := path_gap(int(car["route"]), float(car["s"]), people, plan)
	if pgap - PERSON_GAP < best:
		best = pgap - PERSON_GAP
		why = "person"
	var r: Dictionary = routes[int(car["route"])]
	var s: float = car["s"]
	var speed: float = car["speed"]
	for z in r["zebs"]:
		var d := float(z["s0"]) - LINE_MARGIN - s
		# only a line still ahead that the car can still stop for; one it is already on it drives off
		if d < -3.0 or stop_dist(speed, HARD_BRAKE) > d + 3.0 or d >= best:
			continue
		if zebra_busy(_zebras[int(z["i"])], people):
			best = d
			why = "zebra"
	for k in (r["juncs"] as Array).size():
		var j: Dictionary = r["juncs"][k]
		var ji := int(j["i"])
		if holder.get(ji, -1) == car["id"]:
			continue
		var line := _junction_line(r, j)
		var d := line - s
		if d < -3.0 or d >= best:
			continue
		best = d
		why = "junction"
	return {"dist": best, "why": why}

## The obstacles a driver still has to stop for: not the one the plan is taking it round (while it stays put).
static func _in_the_way(plan: Dictionary, obstacles: Array) -> Array:
	if plan.is_empty():
		return obstacles
	var out: Array = []
	for q in obstacles:
		if (q as Vector2).distance_to(plan["skip"]) > 24.0:
			out.append(q)
	return out

## A way round the obstacle `ogap` px down this car's route, or {}. Tries the left first (they keep right), then the
## right. The whole swing must stay on asphalt, clear of junctions and corners, with nothing in or coming down it.
func pass_plan(car: Dictionary, ogap: float, people: Array, obstacles: Array, parked: Array) -> Dictionary:
	var ri := int(car["route"])
	var r: Dictionary = routes[ri]
	var s: float = car["s"]
	if ogap < PASS_MIN_GAP or ogap > PARK_GAP + 12.0:
		return {}
	var at_s := s + ogap
	var s1 := at_s + PASS_TAIL
	var end := s1 + PASS_RAMP
	if end > float(r["len"]) - 20.0:
		return {}
	for j in r["juncs"]:
		if s < float(j["s1"]) + 20.0 and end > float(j["s0"]) - 20.0:
			return {}
	var turn: Vector2 = r["turn"]
	if turn.x >= 0.0 and s < turn.y and end > turn.x:
		return {}
	var skip := Vector2.INF
	var ahead: Vector2 = RoadTraffic.sample(r["pts"], at_s)["pos"]
	for q in obstacles:
		if (q as Vector2).distance_to(ahead) < skip.distance_to(ahead):
			skip = q
	if skip == Vector2.INF or skip.distance_to(ahead) > BAND + STEP:
		return {}
	var in_ave: bool = CityModel.AVENUE.has_point(Vector2i((ahead / CELL).floor()))
	var side := AVE_PASS if in_ave else STREET_PASS
	var block: Array = _in_the_way({"skip": skip}, obstacles)
	block.append_array(parked)
	block.append_array(people)
	for c in cars:
		if c["id"] != car["id"]:
			block.append(c["pos"])
	for off in [-side, side]:
		var plan := {"s0": s, "s1": s1, "off": off, "skip": skip}
		var ok := true
		var d := STEP
		while ok and d <= end - s:
			var smp := RoadTraffic.sample(r["pts"], s + d)
			var right: Vector2 = Vector2(smp["dir"]).orthogonal() * -1.0
			var at: Vector2 = (smp["pos"] as Vector2) + right * lateral(plan, s + d)
			if not on_road(at):
				ok = false
			elif lateral(plan, s + d) != 0.0 and at.distance_to(skip) < 28.0:
				ok = false   # not far enough over to clear it
			d += STEP
		if not ok or path_gap(ri, s, block, plan, end - s + 60.0) < INF:
			continue
		# anything further down the far lane that could be on its way
		if absf(lateral(plan, at_s)) > 0.0 and path_gap(ri, s, block, {"s0": s, "s1": end + PASS_WATCH, "off": off}, end - s + PASS_WATCH) < INF and in_ave:
			continue
		return plan
	return {}

## The nearest car ahead in this car's path going the same way, as [car, gap] (or [{}, INF]).
func lead_of(car: Dictionary) -> Array:
	var best: Dictionary = {}
	var gap := INF
	for c in cars:
		if c["id"] == car["id"] or Vector2.from_angle(float(c["heading"])).dot(Vector2.from_angle(float(car["heading"]))) < 0.8:
			continue
		var g := path_gap(int(car["route"]), float(car["s"]), [c["pos"]])
		if g < gap:
			gap = g
			best = c
	return [best, gap]

## Out round a slower car that is moving, into the other avenue lane: {s0, s1, off, skip, moving} or {}.
## The swing must stay on the avenue's asphalt, clear of junctions, zebras and the corner, with the oncoming lane
## empty for sight_needed() and nothing else in the way.
func moving_pass_plan(car: Dictionary, lead: Dictionary, gap: float, people: Array, obstacles: Array, parked: Array, weather: float = 1.0) -> Dictionary:
	var ri := int(car["route"])
	var r: Dictionary = routes[ri]
	var s: float = car["s"]
	var v_pass := float(car["cruise"]) * weather * PASS_BOOST
	var run := pass_run(gap, v_pass, float(lead["speed"]), float(car["speed"]))
	if run == INF or gap < PASS_RAMP:
		return {}
	var end := s + run + MOVING_RAMP
	if end > float(r["len"]) - 20.0:
		return {}
	# A crossing inside the swing is taken now (as a driver would wait for a green): only when it is free and its
	# zebras are empty. The crossing after that must not be reached before the car is back in lane.
	var claims: Array = []
	for j in r["juncs"]:
		if s < float(j["s1"]) + 20.0 and end > _junction_line(r, j):
			if s > _junction_line(r, j) - 4.0 or not claims.is_empty() or holder.get(int(j["i"]), car["id"]) != car["id"] or not _can_take(car, j, people, obstacles):
				return {}
			claims.append(int(j["i"]))
	for z in r["zebs"]:
		if s < float(z["s1"]) + 10.0 and end > float(z["s0"]) - LINE_MARGIN and zebra_busy(_zebras[int(z["i"])], people):
			return {}
	var turn: Vector2 = r["turn"]
	if turn.x >= 0.0 and s < turn.y and end > turn.x:
		return {}
	var plan := {"s0": s, "s1": s + run, "off": -AVE_PASS, "skip": Vector2(1e9, 1e9), "moving": true, "ramp": MOVING_RAMP}
	var d := 0.0
	while d <= end - s:
		var smp := RoadTraffic.sample(r["pts"], s + d)
		var at: Vector2 = (smp["pos"] as Vector2) + Vector2(smp["dir"]).orthogonal() * -lateral(plan, s + d)
		if not CityModel.AVENUE.has_point(Vector2i((at / CELL).floor())) or not on_road(at):
			return {}
		d += STEP
	var block: Array = []
	block.append_array(obstacles)
	block.append_array(parked)
	block.append_array(people)
	for c in cars:
		if c["id"] != car["id"] and c["id"] != lead["id"]:
			block.append(c["pos"])
	var watch := sight_needed(run, v_pass)
	if path_gap(ri, s, block, {"s0": s, "s1": s + watch + MOVING_RAMP, "off": -AVE_PASS, "ramp": MOVING_RAMP}, watch) < INF:
		return {}
	for ji in claims:
		holder[ji] = car["id"]
	return plan

## Where a car waits for a junction: behind its edge, or behind the zebra just before it.
func _junction_line(r: Dictionary, j: Dictionary) -> float:
	var edge := float(j["s0"])
	for z in r["zebs"]:
		if float(z["s0"]) < edge and edge - float(z["s1"]) < 40.0:
			edge = float(z["s0"])
	return edge - LINE_MARGIN

## May the box be claimed: nobody holds it, the zebras on the way in and out are empty and the exit has room.
func _can_take(car: Dictionary, j: Dictionary, people: Array, obstacles: Array) -> bool:
	if holder.has(int(j["i"])):
		return false
	var r: Dictionary = routes[int(car["route"])]
	var line := _junction_line(r, j)
	for z in r["zebs"]:
		if float(z["s0"]) >= line and float(z["s0"]) - float(j["s1"]) < 100.0 and zebra_busy(_zebras[int(z["i"])], people):
			return false
	var exit_at: Vector2 = RoadTraffic.sample(r["pts"], float(j["s1"]) + TAIL + 24.0)["pos"]
	for c in cars:
		if c["id"] != car["id"] and (c["pos"] as Vector2).distance_to(exit_at) < EXIT_ROOM and float(c["speed"]) < 20.0:
			return false
	for q in obstacles:
		if (q as Vector2).distance_to(exit_at) < EXIT_ROOM:
			return false
	return true

## Distance along the car's own route to the nearest of `list` standing in its path (INF when clear). Following the
## route rather than the nose means a car in a corner is not stopped by something parked straight ahead of the bonnet.
func path_gap(route: int, s: float, list: Array, plan: Dictionary = {}, look: float = LOOK) -> float:
	var r: Dictionary = routes[route]
	var here: Vector2 = RoadTraffic.sample(r["pts"], s)["pos"]
	var near: Array = []
	for q in list:
		if here.distance_squared_to(q) < (look + STREET_PASS + AVE_PASS) * (look + STREET_PASS + AVE_PASS):
			near.append(q)
	var best := INF
	if near.is_empty():
		return best
	var d := STEP
	while d <= look and s + d <= float(r["len"]):
		var smp := RoadTraffic.sample(r["pts"], s + d)
		var side: Vector2 = Vector2(smp["dir"]).orthogonal() * -lateral(plan, s + d)
		for q in near:
			var rel: Vector2 = (q as Vector2) - ((smp["pos"] as Vector2) + side)
			var along: float = rel.dot(smp["dir"])
			if absf(along) <= STEP * 0.5 + 0.5 and absf(rel.cross(smp["dir"])) < BAND:
				best = minf(best, d + along)
		if best < INF:
			break
		d += STEP
	return best

func _junction_step(car: Dictionary, people: Array, obstacles: Array) -> void:
	var r: Dictionary = routes[int(car["route"])]
	var s: float = car["s"]
	for j in r["juncs"]:
		var ji := int(j["i"])
		var line := _junction_line(r, j)
		if holder.get(ji, -1) == car["id"]:
			if s > float(j["s1"]) + TAIL:
				holder.erase(ji)
			elif s < line - 1.0 and float(car["blocked"]) > 3.0:
				holder.erase(ji)   # still short of the line and stuck: let somebody else use it
		elif s >= line - ASK_DIST and s <= line + 3.0 and _can_take(car, j, people, obstacles):
			holder[ji] = car["id"]

## One frame for every car. people: positions on foot (they have right of way on zebras);
## obstacles: other vehicles not in this list (your car, road traffic). weather scales cruise speed.
## Returns the cars that reached the end of their route (already removed).
func step(delta: float, people: Array, obstacles: Array, weather: float = 1.0, parked: Array = []) -> Array:
	var gone: Array = []
	for car in cars:
		var r: Dictionary = routes[int(car["route"])]
		_junction_step(car, people, obstacles)
		var lim := _limit(car, people, obstacles)
		var cruise: float = float(car["cruise"]) * weather
		var turn: Vector2 = r["turn"]
		if turn.x >= 0.0:
			var s_now: float = car["s"]
			if s_now < turn.y:
				cruise = minf(cruise, sqrt(TURN_SPEED * TURN_SPEED + 2.0 * BRAKE * maxf(turn.x - s_now, 0.0)))
		var plan: Dictionary = car["pass"]
		car["trail"] = float(car.get("trail", 0.0)) + delta if lim["why"] == "car" and float(car["speed"]) > 10.0 else 0.0
		if not plan.is_empty():
			cruise = cruise * PASS_BOOST if plan.get("moving", false) else minf(cruise, PASS_SPEED)
			if float(car["s"]) >= float(plan["s1"]) + float(plan.get("ramp", PASS_RAMP)):
				car["pass"] = {}
		elif float(car["trail"]) > TRAIL_PATIENCE and float(car["stall"]) <= 0.0 and CityModel.AVENUE.has_point(Vector2i((car["pos"] as Vector2 / CELL).floor())):
			var lead: Array = lead_of(car)
			var lc: Dictionary = lead[0]
			if not lc.is_empty() and String(lc["why"]) == "" and float(lc["speed"]) < cruise - MIN_REL * 0.5 and (lc["pass"] as Dictionary).is_empty():
				car["pass"] = moving_pass_plan(car, lc, float(lead[1]), people, obstacles, parked, weather)
				if not (car["pass"] as Dictionary).is_empty():
					car["trail"] = 0.0
		elif lim["why"] == "car" and float(car["blocked"]) > PASS_PATIENCE and float(car["stall"]) <= 0.0:
			var ogap := path_gap(int(car["route"]), float(car["s"]), obstacles)
			if ogap < INF:
				car["pass"] = pass_plan(car, ogap, people, obstacles, parked)
		if float(car["stall"]) > 0.0:
			car["stall"] = float(car["stall"]) - delta
			car["speed"] = 0.0
		var d := drive(float(car["speed"]), cruise, float(lim["dist"]), delta)
		car["speed"] = 0.0 if float(car["stall"]) > 0.0 else float(d["speed"])
		if float(car["stall"]) <= 0.0:
			car["s"] = float(car["s"]) + float(d["move"])
		car["why"] = lim["why"] if float(car["speed"]) < float(car["cruise"]) * weather - 1.0 else ""
		car["blocked"] = float(car["blocked"]) + delta if float(car["speed"]) < 3.0 else 0.0
		var p := pose(int(car["route"]), float(car["s"]))
		var swing: Dictionary = car["pass"]
		var s_at: float = car["s"]
		var along := Vector2.from_angle(float(p["heading"]))
		var slope := (lateral(swing, s_at + 6.0) - lateral(swing, s_at - 6.0)) / 12.0
		car["pos"] = (p["pos"] as Vector2) + along.orthogonal() * -lateral(swing, s_at)
		# at speed the body points only part way along a lane change (the tyres slip a little): softer yaw
		car["heading"] = float(p["heading"]) + atan(slope) * (MOVING_YAW if swing.get("moving", false) else 1.0)
		if float(car["s"]) >= float(r["len"]) - 1.0:
			gone.append(car)
	for car in gone:
		remove(car)
	return gone

## How many cars should be moving in town at this hour.
static func target_count(hour: float) -> int:
	if hour < 5.0 or hour >= 23.0:
		return 1
	if hour < 7.0 or hour >= 20.0:
		return 2
	if (hour >= 7.5 and hour < 9.5) or (hour >= 16.0 and hour < 18.5):
		return 7
	return 5
