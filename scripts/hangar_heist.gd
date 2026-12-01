class_name HangarHeist
extends RefCounted
## Pure rules for the Vance hangar break-in (Act 2 finale heist): a 14x9-cell room guarded by three sweeping
## security cameras. Standing in a camera cone (not hidden behind crates) fills the detection meter; full = the
## alarm trips and you are thrown out empty-handed with heat. Crack the three cases (hold E) and walk out the door
## to bank the loot. One raid per week. A foot guard (HangarGuard) also patrols, and the richest case is behind a
## keycard door; HangarRun is the state of one raid.

const W := 14
const H := 9
const CELL := 32.0
const COOLDOWN_DAYS := 7
const CRACK_TIME := 1.6         # seconds of holding E per case
const DETECT_RATE := 0.9        # meter/s in a cone
const DECAY_RATE := 0.5
const SNEAK_RATE := 0.55        # sneaking halves the build-up
const CASES := [
	{"cell": Vector2i(1, 1), "item": "", "n": 0, "cash": 400, "rep": 2},
	{"cell": Vector2i(12, 1), "item": "iron_bar", "n": 3, "cash": 120, "rep": 2},
	{"cell": Vector2i(6, 0), "item": "copper_bar", "n": 3, "cash": 250, "rep": 3},
]
const CRATES := [Rect2i(3, 3, 2, 1), Rect2i(9, 3, 2, 1), Rect2i(6, 5, 2, 1), Rect2i(1, 5, 1, 2), Rect2i(12, 5, 1, 2)]
## cameras: pivot (px), centre angle (rad), sweep amplitude (rad), period (s), phase, range (px), fov (rad)
const CAMS := [
	{"pos": Vector2(2.0 * CELL, 0.2 * CELL), "mid": 0.9, "amp": 0.6, "period": 6.0, "phase": 0.0, "range": 230.0, "fov": 0.7},
	{"pos": Vector2(12.0 * CELL, 0.2 * CELL), "mid": 2.25, "amp": 0.6, "period": 7.0, "phase": 1.7, "range": 230.0, "fov": 0.7},
	{"pos": Vector2(7.0 * CELL, 0.2 * CELL), "mid": 1.57, "amp": 0.75, "period": 5.0, "phase": 3.1, "range": 250.0, "fov": 0.6},
]
const DOOR_X := 6
const WALK_SPEED := 105.0
const SNEAK_SPEED := 60.0
## The richest case sits in a partitioned corner (top left) behind a keycard door in its lower wall.
const LOCKED_CASE := 0
const CAGE := Rect2(0, 0, 96, 96)                # inside of the partition (px)
const CAGE_WALLS := [Rect2(96, 0, 6, 102), Rect2(0, 96, 32, 6), Rect2(64, 96, 32, 6)]
const CAGE_DOOR := Rect2(32, 96, 32, 6)

static func ready(last_day: int, day: int) -> bool:
	return last_day < 0 or day - last_day >= COOLDOWN_DAYS

static func days_left(last_day: int, day: int) -> int:
	return 0 if ready(last_day, day) else COOLDOWN_DAYS - (day - last_day)

static func cam_angle(i: int, t: float) -> float:
	var c: Dictionary = CAMS[i]
	return float(c["mid"]) + float(c["amp"]) * sin(TAU * t / float(c["period"]) + float(c["phase"]))

static func crate_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r in CRATES:
		out.append(Rect2(Vector2(r.position) * CELL, Vector2(r.size) * CELL))
	for c in CASES:
		out.append(Rect2(Vector2(c["cell"]) * CELL, Vector2(CELL, CELL)))
	return out

static func entrance() -> Vector2:
	return Vector2((DOOR_X + 0.5) * CELL, (H - 1) * CELL + 8.0)

static func at_door(p: Vector2) -> bool:
	return p.y > H * CELL - 6.0 and absf(p.x - (DOOR_X + 0.5) * CELL) < 24.0

static func hidden(from: Vector2, to: Vector2) -> bool:
	## True when a crate (not a case) blocks the straight line from a camera to the player.
	for r in CRATES:
		var rect := Rect2(Vector2(r.position) * CELL, Vector2(r.size) * CELL)
		if _seg_hits(from, to, rect):
			return true
	return false

static func _seg_hits(a: Vector2, b: Vector2, r: Rect2) -> bool:
	var steps := 24
	for i in steps + 1:
		if r.has_point(a.lerp(b, float(i) / steps)):
			return true
	return false

static func seen_by(i: int, t: float, p: Vector2) -> bool:
	var c: Dictionary = CAMS[i]
	var d: Vector2 = p - Vector2(c["pos"])
	if d.length() > float(c["range"]) or d.length() < 1.0:
		return false
	var diff := absf(angle_difference(d.angle(), cam_angle(i, t)))
	if diff > float(c["fov"]) * 0.5:
		return false
	return not hidden(Vector2(c["pos"]), p)

static func seen(t: float, p: Vector2) -> bool:
	for i in CAMS.size():
		if seen_by(i, t, p):
			return true
	return false

static func step_meter(meter: float, in_cone: bool, sneaking: bool, delta: float) -> float:
	if in_cone:
		return clampf(meter + (SNEAK_RATE if sneaking else DETECT_RATE) * delta, 0.0, 1.0)
	return clampf(meter - DECAY_RATE * delta, 0.0, 1.0)

static func walls(door_open: bool) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for r in CAGE_WALLS:
		out.append(r)
	if not door_open:
		out.append(CAGE_DOOR)
	return out

static func solids(door_open: bool) -> Array[Rect2]:
	var out := crate_rects()
	out.append_array(walls(door_open))
	return out

static func guard_blocked(from: Vector2, to: Vector2, door_open: bool) -> bool:
	## The guard is at eye level: crates, the partition and its shut door all block him.
	if hidden(from, to):
		return true
	for r in walls(door_open):
		if _seg_hits(from, to, r):
			return true
	return false

static func in_cage(p: Vector2) -> bool:
	return CAGE.has_point(p)

static func at_partition_door(p: Vector2) -> bool:
	return p.distance_to(CAGE_DOOR.get_center()) < 22.0

static func move(pos: Vector2, v: Vector2, speed: float, delta: float, door_open: bool) -> Vector2:
	var np := pos + v * speed * delta
	var bounds := Rect2(10, 14, W * CELL - 20.0, H * CELL + 6.0 - 14.0)
	np.x = clampf(np.x, bounds.position.x, bounds.end.x)
	np.y = clampf(np.y, bounds.position.y, bounds.end.y + 4.0)
	if np.y > H * CELL - 10.0 and absf(np.x - (DOOR_X + 0.5) * CELL) > 24.0:
		np.y = H * CELL - 10.0
	var feet := Rect2(np - Vector2(6, 4), Vector2(12, 8))
	for r in solids(door_open):
		if r.intersects(feet):
			return pos
	return np

static func case_near(p: Vector2) -> int:
	var best := -1
	var bd := 44.0
	for i in CASES.size():
		if i == LOCKED_CASE and not in_cage(p):
			continue   # no reaching through the partition
		var d := p.distance_to((Vector2(CASES[i]["cell"]) + Vector2(0.5, 1.0)) * CELL)
		if d < bd:
			bd = d
			best = i
	return best

static func total_cash(opened: Array) -> int:
	var s := 0
	for i in opened:
		s += int(CASES[int(i)]["cash"])
	return s
