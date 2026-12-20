extends RefCounted
class_name TugGame
## Festival tug of war: heave on the call against a rival who pulls steadily and surges.

const DT := 1.0 / 120.0
const PERIOD := 1.1
const GREAT := 0.07 # seconds either side of the call
const GOOD := 0.17
const LIMIT := 40.0
const RIVAL := 0.13
const SURGE_FORCE := 0.2
const STATIC := 0.14
const KINETIC := 0.08
const DAMP := 2.0
const TEAM := ["Mr. Okafor", "Mrs. Lindqvist"]   # neighbours who grab the rope behind you
const MATE_PULL := 0.04     # steady pull per neighbour
const MATE_RIVAL := 0.15    # the rival side brings more weight for every neighbour on yours
const MATE_BRACE := 0.18    # share of a rival surge a neighbour soaks up

var pos := 0.0
var vel := 0.0
var stamina := 1.0
var surge := 0.0
var time := 0.0
var over := false
var won := false
var last_grade := ""
var mates: Array = []   # neighbours on your rope: {who, grit}

var _rng := RandomNumberGenerator.new()
var _acc := 0.0
var _phase := 0.5
var _period := PERIOD
var _beat_n := 0
var _used_beat := -1
var _surge_at := 0.0
var _surge_len := 1.4
var _surge_peak := 1.0

func _init(seed: int, team: int = 0) -> void:
	_rng.seed = seed
	for i in clampi(team, 0, TEAM.size()):
		mates.append({"who": TEAM[i], "grit": _rng.randf_range(0.8, 1.2)})
	_period = PERIOD + _rng.randf_range(-0.08, 0.08)
	_plan_surge(1.5)

func beat() -> float:
	return _phase

func heave() -> String:
	if over:
		return "miss"
	var off := minf(_phase, 1.0 - _phase) * _period
	var n := _beat_n if _phase < 0.5 else _beat_n + 1
	var grade := "miss"
	if n != _used_beat and off <= GOOD:
		grade = "great" if off <= GREAT else "good"
		_used_beat = n
	var power := 0.35 + 0.65 * stamina
	if grade == "great":
		vel += 0.34 * power
		stamina -= 0.05
	elif grade == "good":
		vel += 0.24 * power
		stamina -= 0.07
	else:
		vel -= 0.04
		pos -= 0.02
		stamina -= 0.14
	stamina = clampf(stamina, 0.0, 1.0)
	last_grade = grade
	_check_end()
	return grade

func step(delta: float) -> void:
	_acc += delta
	while _acc >= DT - 1e-9:
		_acc -= DT
		if not over:
			_tick()

func score() -> int:
	if won:
		return 100 + roundi(maxf(0.0, LIMIT - time) * 3.0)
	return roundi(clampf(pos + 1.0, 0.0, 2.0) * 50.0)

func place() -> int:
	if won:
		return 1 if time <= 22.0 else 2
	return 3 if over and pos > -0.5 else 4

func _plan_surge(from: float) -> void:
	_surge_at = from + _rng.randf_range(0.6, 2.0)
	_surge_len = _rng.randf_range(1.0, 1.8)
	_surge_peak = _rng.randf_range(0.7, 1.0)

func _tick() -> void:
	time += DT
	_phase += DT / _period
	if _phase >= 1.0:
		_phase -= 1.0
		_beat_n += 1
		_period = PERIOD + _rng.randf_range(-0.08, 0.08)
	var u := (time - _surge_at) / _surge_len
	surge = sin(u * PI) * _surge_peak if u > 0.0 and u < 1.0 else 0.0
	if u >= 1.0:
		_plan_surge(time)
	var force := team_force(surge)
	# A resting rope holds until the pull beats static friction.
	if absf(vel) > 0.001 or absf(force) > STATIC:
		var dir := signf(vel) if absf(vel) > 0.001 else signf(force)
		var next := (vel + (force - dir * KINETIC) * DT) * exp(-DAMP * DT)
		if next * vel < 0.0 and absf(force) <= STATIC:
			next = 0.0
		vel = next
	else:
		vel = 0.0
	pos += vel * DT
	stamina = minf(1.0, stamina + 0.06 * DT)
	_check_end()

func _check_end() -> void:
	if over:
		return
	if absf(pos) >= 1.0 or time >= LIMIT:
		over = true
		won = pos > 0.0
		pos = clampf(pos, -1.0, 1.0)

## Net rope force on the red rag (negative = towards the rival) for a given rival surge 0..1.
func team_force(surge_now: float) -> float:
	var n := mates.size()
	var pull := 0.0
	for m in mates:
		pull += MATE_PULL * float(m["grit"]) * (1.0 - 0.6 * surge_now)   # they slip a little when the rival heaves
	var brace := 1.0 - MATE_BRACE * n
	return pull - RIVAL * (1.0 + MATE_RIVAL * n) - SURGE_FORCE * surge_now * brace

## How many neighbours join your rope: one per neighbour who already likes you (a heart or more).
static func team_size(hearts_of: Callable) -> int:
	var n := 0
	for who in TEAM:
		if int(hearts_of.call(who)) >= 1:
			n += 1
	return n


static func mate_x(mine_x: float, i: int) -> float:
	## Run 132: neighbour i stands 44 px behind the one before, never nearer than 30 px to each other at the screen edge.
	return maxf(mine_x - 44.0 * (i + 1), 22.0 + 30.0 * (2 - i))
