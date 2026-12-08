class_name WindowLifeView
extends Node2D
## Soft silhouettes of a home's awake residents behind its lit windows at night (math in WindowLife).
## One per home building; TownView feeds it the night level and the hour.

static var demo := false   # QA: everyone who is up stands still in a window

var home := ""
var origin := Vector2.ZERO       # sprite top-left relative to the building
var windows: Array = []          # per window slot (TownView idx): glass pixels in sprite space
var _night := 0.0
var _hour := 12.0
var _t := 0.0
var _plans := {}                 # person -> {cycle, plan}: latched, so the hour turning never makes anyone jump
var _shown: Array = []           # pixels to darken now

func set_state(night: float, hour: float) -> void:
	_night = night
	_hour = hour

func _process(delta: float) -> void:
	_t += delta
	var px := _pixels()
	modulate.a = WindowLife.strength(_night)
	if px != _shown:
		_shown = px
		queue_redraw()

func _pixels() -> Array:
	var out: Array = []
	if WindowLife.strength(_night) <= 0.0:
		return out
	var members := Household.members(home)
	var lit: Array = []
	for i in windows.size():
		if not (windows[i] as Array).is_empty() and Household.window_lit(home, i, windows.size(), _hour):
			lit.append(i)
	if lit.is_empty():
		return out
	var up := 0
	for person in members.size():
		var routine := String(members[person]["routine"])
		if Household.state_at(routine, _hour) != "home":
			continue
		var x := 0.0
		var dip := 0
		var slot := 0
		if demo:
			x = [0.38, 0.62, 0.5][up % 3]
			slot = lit[up % lit.size()]
		else:
			var ph := WindowLife.phase(home, person, _t)
			var held: Dictionary = _plans.get(person, {})
			if held.is_empty() or int(held["cycle"]) != int(ph["cycle"]):
				held = {"cycle": ph["cycle"], "plan": WindowLife.plan(home, person, _hour, int(ph["cycle"]), lit.size())}
				_plans[person] = held
			var plan: Dictionary = held["plan"]
			x = WindowLife.x_at(plan, float(ph["secs"]))
			dip = WindowLife.bob(plan, float(ph["secs"]))
			slot = lit[int(plan["window"]) % lit.size()]
		up += 1
		for p in WindowLife.covered(windows[slot], x, dip, routine == "kid"):
			if not p in out:   # two people crossing must not double the darkness
				out.append(p)
	return out

func _draw() -> void:
	for p: Vector2i in _shown:
		draw_rect(Rect2(origin + Vector2(p), Vector2.ONE), WindowLife.TINT)
