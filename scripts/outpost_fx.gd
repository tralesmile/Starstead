class_name OutpostFx
extends Node2D
## What your outpost looks like on its world (FreightModel): the add-ons of each upgrade, the storm shield's shimmer,
## and after a hit the wreckage, smoke and a blinking red lamp. Art from tools/gen_outpost.py.

const SHEET := "res://assets/sprites/outpost_extras.png"
const FRAME := Vector2(96, 96)
const RIG := Vector2(-62, -4)      # offsets from the works' base
const PYLON := Vector2(54, -20)
const DEEP := Vector2(-76, 40)
const PUFFS := 7
const PUFF_LIFE := 2.4

var shielded := false
var broken := false
var t := 0.0
var _lamp: PointLight2D

## One smoke puff i of PUFFS at time t: {pos (from the vent), r, a}. Rises, drifts, swells and fades; loops.
static func puff(i: int, time: float) -> Dictionary:
	var age := fposmod(time + PUFF_LIFE * float(i) / PUFFS, PUFF_LIFE) / PUFF_LIFE
	var sway := sin(time * 1.7 + i * 2.1) * 4.0 * age
	return {"pos": Vector2(age * 14.0 + sway, -age * 46.0), "r": 4.0 + 7.0 * age, "a": 0.62 * (1.0 - age) * minf(1.0, age * 6.0)}

## The morning news about last night's weather.
static func news(sites: Array) -> String:
	var o := FreightModel.outpost(String(sites[0]))
	var more := "" if sites.size() == 1 else " (and %d more)" % (sites.size() - 1)
	return "%s stopped your %s%s. Repair on site, or send a crew from the ledger" % [o["hazard"], o["name"], more]

const WARN_HOUR := 18.0

## The evening warning: the toast to show now, or "" (before 18:00, already said today, or a quiet night).
static func evening_warning(f: FreightModel, day: int, hour: float) -> String:
	if hour < WARN_HOUR or f.warned_day == day:
		return ""
	var due := f.forecast()
	if due.is_empty():
		return ""
	f.warned_day = day
	var o := FreightModel.outpost(String(due[0]))
	var more := "" if due.size() == 1 else " (and %d more)" % (due.size() - 1)
	return "%s is due at your %s tonight%s. Brace it from the freight ledger: free on that world, $%d from elsewhere" % [o["hazard"], o["name"], more, FreightModel.brace_cost(false)]

func build(view: Object, base: Vector2, lvl: int, is_down: bool) -> void:
	shielded = lvl >= FreightModel.SHIELD_LEVEL
	broken = is_down
	var tex: Texture2D = load(SHEET)
	var parts: Array = []   # [frame, offset, shadow width, solid width]
	if lvl >= 2:
		parts.append([0, RIG, 36.0, 26.0])
	if shielded:
		parts.append([1, PYLON, 18.0, 12.0])
	if lvl >= 4:
		parts.append([2, DEEP, 52.0, 44.0])
	for p in parts:
		var at: Vector2 = base + p[1]
		view._shadow(at, p[2])
		view._prop(tex, at, FRAME, p[0])
		view._body(Rect2(at - view.ORIGIN - Vector2(p[3] * 0.5, 12), Vector2(p[3], 10)))
	if broken:
		view._prop(tex, base + Vector2(0, 1), FRAME, 3)
		_lamp = PointLight2D.new()
		_lamp.texture = Lantern.light_texture()
		_lamp.position = base + Vector2(0, -52)
		_lamp.color = Color(1.0, 0.22, 0.14)
		_lamp.texture_scale = 1.0
		view._add(_lamp)
	position = base
	z_index = 8
	view._add(self)

func _process(delta: float) -> void:
	t += delta
	if broken and _lamp != null and is_instance_valid(_lamp):
		_lamp.energy = 1.1 if fmod(t, 1.2) < 0.45 else 0.1
	if broken or shielded:
		queue_redraw()

func _draw() -> void:
	if shielded and not broken:   # a faint breathing dome over the works
		var a := 0.34 + 0.10 * sin(t * 1.6)
		for k in 2:
			draw_set_transform(Vector2(0, -4), 0.0, Vector2(1.0, 0.82 - k * 0.04))
			draw_arc(Vector2.ZERO, 66.0 - k * 3.0, PI, TAU, 40, Color(0.45, 0.88, 1.0, a * (1.0 - k * 0.5)), 1.0)
		var sweep := PI + fposmod(t * 0.5, 1.0) * PI
		draw_set_transform(Vector2(0, -4), 0.0, Vector2(1.0, 0.82))
		draw_arc(Vector2.ZERO, 66.0, sweep, minf(sweep + 0.35, TAU), 10, Color(0.85, 1.0, 1.0, 0.55), 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if broken:
		for i in PUFFS:
			var p := puff(i, t)
			var at: Vector2 = (p["pos"] as Vector2).round() + Vector2(12, -50)
			draw_circle(at, p["r"], Color(0.16, 0.14, 0.15, p["a"]))
			draw_circle(at + Vector2(-1, -2), p["r"] * 0.6, Color(0.42, 0.39, 0.4, p["a"] * 0.7))
		if fmod(t, 1.2) < 0.45:
			draw_rect(Rect2(-2, -66, 5, 5), Color(1.0, 0.3, 0.2))
