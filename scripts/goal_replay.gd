class_name GoalReplay
extends RefCounted
## Pure slow-motion goal replay: keeps the last SPAN seconds of ball and player poses, stamped with match ticks
## (so the display's frame rate does not matter), and plays them back at SPEED. It only ever reads the match.

const SPAN := 2.5          # seconds of play kept
const SPEED := 0.5         # playback speed
const LEAD := 1.0          # real seconds the goal moment is held (celebration) before the replay rolls
const TAIL := 0.6          # real seconds held on the last frame
const MIN_SPAN := 0.5      # shorter recordings are not worth replaying

var frames: Array = []     # oldest first, see capture()
var playing := false
var lead := 0.0
var tail := 0.0
var head := 0.0            # match time being shown

## A copy of everything needed to draw the match as it stands.
static func capture(m: FootballMatch) -> Dictionary:
	var players: Array = []
	for p in m.players:
		players.append({"team": p["team"], "role": p["role"], "pos": p["pos"], "vel": p["vel"], "face": p["face"],
			"run": p["run"], "slide": p["slide"], "down": p["down"], "kick_anim": p["kick_anim"], "stamina": p["stamina"]})
	return {"t": m.ticks * FootballMatch.TICK, "players": players,
		"ball": {"pos": m.ball.pos, "vel": m.ball.vel, "z": m.ball.z, "roll": m.ball.roll}}

## Call after every FootballMatch.update(). After a goal the match has already lined up for kick-off, so the
## goal moment comes from the frame the match set aside.
func record(m: FootballMatch) -> void:
	if not m.goal_frame.is_empty():
		push(m.goal_frame)
		m.goal_frame = {}
	elif m.pause <= 0.0 and not m.finished:
		push(capture(m))

func push(frame: Dictionary) -> void:
	var t := float(frame["t"])
	if not frames.is_empty() and t <= newest() + 0.0001:
		frames[-1] = frame      # no tick ran since the last one
		return
	frames.append(frame)
	# drop what is older than the window, keeping one frame at or before its start to blend from
	while frames.size() > 2 and float(frames[1]["t"]) <= t - SPAN + 0.0001:
		frames.pop_front()

func clear() -> void:
	frames = []
	playing = false

func newest() -> float:
	return 0.0 if frames.is_empty() else float(frames[-1]["t"])

func start_time() -> float:
	return 0.0 if frames.is_empty() else maxf(float(frames[0]["t"]), newest() - SPAN)

## The poses at match time `t`, blended between the two recorded frames around it.
func sample(t: float) -> Dictionary:
	if frames.is_empty():
		return {}
	var i := frames.size() - 1
	while i > 0 and float(frames[i]["t"]) > t:
		i -= 1
	var a: Dictionary = frames[i]
	var b: Dictionary = frames[mini(i + 1, frames.size() - 1)]
	var gap := float(b["t"]) - float(a["t"])
	var k := clampf((t - float(a["t"])) / gap, 0.0, 1.0) if gap > 0.0 else 0.0
	var players: Array = []
	for n in (a["players"] as Array).size():
		var p: Dictionary = a["players"][n]
		var q: Dictionary = b["players"][n]
		var out: Dictionary = (p if k < 0.5 else q).duplicate()     # facing and poses switch half way
		out["pos"] = (p["pos"] as Vector2).lerp(q["pos"], k)
		out["vel"] = (p["vel"] as Vector2).lerp(q["vel"], k)
		out["run"] = lerpf(p["run"], q["run"], k)
		players.append(out)
	var u: Dictionary = a["ball"]
	var v: Dictionary = b["ball"]
	return {"t": t, "players": players, "ball": {"pos": (u["pos"] as Vector2).lerp(v["pos"], k),
		"vel": (u["vel"] as Vector2).lerp(v["vel"], k), "z": lerpf(u["z"], v["z"], k), "roll": lerpf(u["roll"], v["roll"], k)}}

## Starts the playback; false (nothing happens) if too little was recorded.
func start() -> bool:
	if frames.size() < 2 or newest() - start_time() < MIN_SPAN:
		return false
	playing = true
	lead = LEAD
	tail = TAIL
	head = start_time()
	return true

## True while the goal moment is held, before the slow motion rolls.
func holding() -> bool:
	return playing and lead > 0.0

## What to draw now.
func current() -> Dictionary:
	return sample(newest() if holding() else head)

func advance(dt: float) -> void:
	if not playing:
		return
	var left := dt
	var wait := minf(lead, left)
	lead -= wait
	left -= wait
	var roll := minf(left, (newest() - head) / SPEED)
	head += roll * SPEED
	left -= roll
	tail -= left
	if tail <= 0.0:
		stop()

## Ends (or skips) the replay and forgets the recording.
func stop() -> void:
	clear()
