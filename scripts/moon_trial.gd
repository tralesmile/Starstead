class_name MoonTrial
extends RefCounted
## Pure rules of the Crater Marius buggy time trial: drive through seven beacon gates in order and back
## through the first one. The clock starts when you roll through the start gate. Medals are by the
## average speed over the lap, one purse per day, best time kept (saved).

const GATES: Array[Vector2i] = [Vector2i(30, 24), Vector2i(38, 26), Vector2i(39, 18), Vector2i(31, 17), Vector2i(20, 17), Vector2i(7, 19), Vector2i(20, 20)]
const BUGGY_PAD := Vector2i(27, 25)       # where the rover waits (cell)
const RADIUS := 34.0
const GOLD_SPEED := 150.0                  # px/s average over the lap
const SILVER_SPEED := 115.0
const BRONZE_SPEED := 85.0
const PURSE := {"gold": 260, "silver": 140, "bronze": 60}
const LIMIT := 120.0                       # s: the trial is called off

var running := false
var next := 0                              # index of the gate to hit; GATES.size() = the finish (gate 0 again)
var time := 0.0
var best := 0.0                            # best lap, 0 = none
var paid_day := -1                         # the day a purse was last paid
var last_medal := ""
var gates: Array[Vector2i] = GATES         # this site's beacon gates (data "trial")
var speed_scale := 1.0                     # medal speeds scale with the course
var purse_scale := 1.0
var armed := true                          # false after a lap until you roll away from the start gate

static func gate_px(i: int) -> Vector2:
	return MoonModel.cell_px(GATES[i % GATES.size()])

static func lap_length() -> float:
	var d := 0.0
	for i in GATES.size():
		d += gate_px(i).distance_to(gate_px(i + 1))
	return d

static func medal_for(t: float) -> String:
	var v := lap_length() / maxf(t, 0.01)
	if v >= GOLD_SPEED:
		return "gold"
	if v >= SILVER_SPEED:
		return "silver"
	if v >= BRONZE_SPEED:
		return "bronze"
	return ""

static func medal_time(m: String) -> float:
	return lap_length() / {"gold": GOLD_SPEED, "silver": SILVER_SPEED, "bronze": BRONZE_SPEED}[m]

## Fits the course to a site (data/moon_sites.json "trial": gates, speed, purse). No data = Crater Marius.
func configure(d: Dictionary) -> void:
	var g: Array[Vector2i] = []
	for a in d.get("gates", []):
		g.append(Vector2i(int(a[0]), int(a[1])))
	gates = g if g.size() >= 3 else GATES
	speed_scale = float(d.get("speed", 1.0))
	purse_scale = float(d.get("purse", 1.0))

func gpx(i: int) -> Vector2:
	return MoonModel.cell_px(gates[i % gates.size()])

func length() -> float:
	var d := 0.0
	for i in gates.size():
		d += gpx(i).distance_to(gpx(i + 1))
	return d

func medal_of(t: float) -> String:
	var v := length() / maxf(t, 0.01)
	if v >= GOLD_SPEED * speed_scale:
		return "gold"
	if v >= SILVER_SPEED * speed_scale:
		return "silver"
	if v >= BRONZE_SPEED * speed_scale:
		return "bronze"
	return ""

func medal_t(m: String) -> float:
	return length() / ({"gold": GOLD_SPEED, "silver": SILVER_SPEED, "bronze": BRONZE_SPEED}[m] * speed_scale)

func near_gate(c: Vector2i) -> bool:
	for g in gates:
		if absi(c.x - g.x) <= 1 and absi(c.y - g.y) <= 1:
			return true
	return false

static func near_gate_cell(c: Vector2i) -> bool:
	for g in GATES:
		if absi(c.x - g.x) <= 1 and absi(c.y - g.y) <= 1:
			return true
	return Rect2i(BUGGY_PAD - Vector2i(1, 1), Vector2i(4, 3)).has_point(c)

## One frame of driving. `at` is relative to the site's top-left. Returns "" or an event:
## "start", "gate", "finish", "timeout".
func update(at: Vector2, delta: float) -> String:
	if not running:
		if not armed:
			armed = at.distance_to(gpx(0)) > RADIUS * 2.0
			return ""
		if at.distance_to(gpx(0)) < RADIUS:
			running = true
			next = 1
			time = 0.0
			return "start"
		return ""
	time += delta
	if time > LIMIT:
		running = false
		armed = false
		return "timeout"
	if at.distance_to(gpx(next)) < RADIUS:
		next += 1
		if next > gates.size():
			running = false
			armed = false
			return "finish"
		return "gate"
	return ""

## Call after "finish". Returns {medal, purse, record}; purse only once a day.
func settle(day: int) -> Dictionary:
	var rec := best <= 0.0 or time < best
	if rec:
		best = time
	var medal := medal_of(time)
	var purse := 0
	if medal != "" and paid_day != day:
		purse = int(round(float(PURSE[medal]) * purse_scale))
		paid_day = day
	last_medal = medal
	return {"medal": medal, "purse": purse, "record": rec}

func cancel() -> void:
	running = false
	next = 0

func to_dict() -> Dictionary:
	return {"best": best, "paid": paid_day}

func from_dict(d: Dictionary) -> void:
	best = float(d.get("best", 0.0))
	paid_day = int(d.get("paid", -1))
