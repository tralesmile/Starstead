class_name HangarView
extends CanvasLayer
## Overlay for the Vance hangar break-in (rules in HangarHeist, raid state in HangarRun, foot guard in HangarGuard).
## Move with the move keys, Ctrl sneaks, hold E at a case to crack it or behind the guard to lift his keycard, walk out through the door (bottom) to bank the loot. Cameras sweep red cones; a full meter = alarm.

signal finished(result: Dictionary)   # {alarm, opened: Array, cash, items: Array}

var canvas: Control
var run := HangarRun.new()
var opened: Array:   # screenshot helper writes this
	get:
		return run.opened
	set(v):
		run.opened = v
var alarm_t := 0.0
var done := false
var sneaking := false
var moving := false
var facing := PI * 1.5    # player heading (rad), starts looking into the room
var walked := 0.0
var demo_pos := Vector2(-1, -1)   # screenshot helper
var demo_lift := false            # screenshot helper: shadow the guard and lift the card
const SCALE := 1.0
const GUARD_TEX := preload("res://assets/sprites/hangar_guard.png")
const DOOR_TEX := preload("res://assets/sprites/hangar_door.png")   # frames 32x32: shut, open, partition panel
const PLAYER_TEX := preload("res://assets/sprites/player_hd.png")

func _init() -> void:
	layer = 9
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false
	set_process_input(false)

func open(story_keycard: bool = false) -> void:
	run = HangarRun.new(story_keycard)
	alarm_t = 0.0
	done = false
	moving = false
	facing = PI * 1.5
	walked = 0.0
	demo_lift = false
	visible = true
	set_process_input(true)

func _finish() -> void:
	if done:
		return
	done = true
	visible = false
	set_process_input(false)
	var items: Array = []
	var cash := 0
	if not run.alarm:
		cash = HangarHeist.total_cash(opened)
		for i in opened:
			var c: Dictionary = HangarHeist.CASES[int(i)]
			if String(c["item"]) != "":
				items.append({"item": c["item"], "n": c["n"]})
	finished.emit({"alarm": run.alarm, "opened": opened.duplicate(), "cash": cash, "items": items})

func _input(e: InputEvent) -> void:
	if not visible:
		return
	get_viewport().set_input_as_handled()
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE and not run.alarm:
		_finish()

func _process(d: float) -> void:
	if not visible:
		return
	if run.alarm:
		alarm_t += d
		if alarm_t > 1.6:
			_finish()
		canvas.queue_redraw()
		return
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	sneaking = Input.is_action_pressed("sneak")
	var before := run.pos
	var holding := KeyBinds.down("interact")
	if demo_lift:
		var ahead := run.guard.copy()
		ahead.advance(d)
		var g := ahead.now(run.t + d)
		demo_pos = Vector2(g["pos"]) - Vector2.from_angle(float(g["facing"])) * 22.0
		facing = float(g["facing"])
		holding = not run.has_card
	run.step(d, v, sneaking, holding, demo_pos)
	moving = run.pos.distance_to(before) > 0.01
	if v.length() > 0.1:
		facing = v.angle()
	walked = walked + run.pos.distance_to(before) if moving else 0.0
	if run.left:
		_finish()
	canvas.queue_redraw()

func _origin() -> Vector2:
	var vs := get_viewport().get_visible_rect().size
	return (vs - Vector2(HangarHeist.W * 32.0, HangarHeist.H * 32.0)) * 0.5 + Vector2(0, 8)

func _draw_all() -> void:
	var vs := get_viewport().get_visible_rect().size
	var c := canvas
	c.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.03, 0.04, 0.06, 0.96))
	var o := _origin()
	var W := HangarHeist.W * 32.0
	var H := HangarHeist.H * 32.0
	# back wall and floor
	c.draw_rect(Rect2(o + Vector2(-8, -22), Vector2(W + 16, 24)), Color(0.20, 0.23, 0.28))
	c.draw_rect(Rect2(o + Vector2(-8, -22), Vector2(W + 16, 4)), Color(0.32, 0.36, 0.42))
	for y in HangarHeist.H:
		for x in HangarHeist.W:
			var shade := 0.0 if (x + y) % 2 == 0 else 0.025
			c.draw_rect(Rect2(o + Vector2(x, y) * 32.0, Vector2(32, 32)), Color(0.27 + shade, 0.29 + shade, 0.33 + shade))
	c.draw_rect(Rect2(o, Vector2(W, H)), Color(0.1, 0.1, 0.12), false, 2.0)
	# hazard stripes by the door
	var dx := (HangarHeist.DOOR_X) * 32.0
	for i in 8:
		c.draw_rect(Rect2(o + Vector2(dx + i * 8.0, H - 8.0), Vector2(4, 8)), Color(0.9, 0.75, 0.1))
	# crates and cases
	for r in HangarHeist.CRATES:
		var rr := Rect2(o + Vector2(r.position) * 32.0, Vector2(r.size) * 32.0)
		c.draw_rect(rr.grow(-1), Color(0.42, 0.32, 0.2))
		c.draw_rect(Rect2(rr.position + Vector2(1, 1), Vector2(rr.size.x - 2, 4)), Color(0.58, 0.45, 0.28))
		c.draw_rect(rr.grow(-1), Color(0.18, 0.12, 0.07), false, 1.0)
	for i in HangarHeist.CASES.size():
		var cell: Vector2i = HangarHeist.CASES[i]["cell"]
		var rc := Rect2(o + Vector2(cell) * 32.0, Vector2(32, 32))
		var done_c := i in opened
		c.draw_rect(rc.grow(-3), Color(0.25, 0.3, 0.38) if not done_c else Color(0.2, 0.2, 0.22))
		c.draw_rect(rc.grow(-3), Color(0.8, 0.85, 0.95) if not done_c else Color(0.35, 0.35, 0.38), false, 1.0)
		if not done_c:
			c.draw_rect(Rect2(rc.position + Vector2(13, 11), Vector2(6, 8)), Color(0.95, 0.8, 0.2))
	_draw_partition_side(o)
	# camera cones
	for i in HangarHeist.CAMS.size():
		var cam: Dictionary = HangarHeist.CAMS[i]
		var a := HangarHeist.cam_angle(i, run.t)
		var half := float(cam["fov"]) * 0.5
		var pivot: Vector2 = o + Vector2(cam["pos"])
		var pts := PackedVector2Array([pivot])
		var rng := float(cam["range"])
		for k in 9:
			var aa := a - half + float(k) / 8.0 * half * 2.0
			var dir := Vector2.from_angle(aa)
			var len_px := rng
			# stop the cone at the first crate along each ray
			var s := 4.0
			while s < rng:
				var q: Vector2 = Vector2(cam["pos"]) + dir * s
				var blocked := false
				for r in HangarHeist.CRATES:
					if Rect2(Vector2(r.position) * 32.0, Vector2(r.size) * 32.0).has_point(q):
						blocked = true
						break
				if blocked or q.y > H or q.x < 0.0 or q.x > W:
					len_px = s
					break
				s += 4.0
			pts.append(pivot + dir * len_px)
		var tint := Color(1.0, 0.15, 0.1, 0.20 + (0.15 if run.alarm else 0.0))
		c.draw_colored_polygon(pts, tint)
		c.draw_circle(pivot, 5.0, Color(0.15, 0.15, 0.18))
		c.draw_circle(pivot + Vector2.from_angle(a) * 3.0, 2.5, Color(1.0, 0.25, 0.2) if int(run.t * 2.0) % 2 == 0 else Color(0.6, 0.1, 0.1))
	_draw_guard_cone(o)
	# people and the partition front, back to front
	var gs := run.guard_state()
	var order: Array = [[run.pos.y, "player"], [Vector2(gs["pos"]).y, "guard"], [HangarHeist.CAGE_DOOR.end.y, "cage"]]
	order.sort_custom(func(a, b): return a[0] < b[0])
	for item in order:
		match item[1]:
			"player":
				var tint := Color(0.62, 0.66, 0.85) if sneaking else Color.WHITE
				_draw_person(PLAYER_TEX, o + run.pos, HangarGuard.dir_row(facing), moving, walked, tint)
			"guard":
				_draw_person(GUARD_TEX, o + Vector2(gs["pos"]), HangarGuard.dir_row(float(gs["facing"])), bool(gs["walking"]), float(gs["walked"]), Color.WHITE)
				if not run.has_card:   # the card he wears glints so the player knows what to take
					if int(run.t * 3.0) % 3 == 0:
						c.draw_rect(Rect2(o + Vector2(gs["pos"]) + Vector2(5, -13), Vector2(2, 2)), Color(1.0, 0.95, 0.5))
			"cage":
				_draw_partition_front(o)
	if run.guard.investigating():
		_draw_question(o + Vector2(gs["pos"]))
	var pp := o + run.pos
	# HUD
	var font := ThemeDB.fallback_font
	c.draw_string(font, o + Vector2(0, -34), "VANCE HANGAR   cases %d/3   $%d" % [opened.size(), HangarHeist.total_cash(opened)], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.95, 0.85, 0.5))
	c.draw_string(font, o + Vector2(0, H + 20), "Move: walk (%s sneaks)   Hold %s: crack a case   Door: leave and bank the loot   Esc: leave" % [KeyBinds.label("sneak"), KeyBinds.label("interact")], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.8, 0.8, 0.85))
	var card_text := "Keycard: yes" if run.has_card else "Keycard: no"
	c.draw_string(font, o + Vector2(W - 200, -34), card_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.6, 0.95, 0.6) if run.has_card else Color(0.75, 0.75, 0.8))
	var hint := run.hint(sneaking)
	if hint != "":
		var line := KeyBinds.fill(hint)
		var tw := font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var at := o + Vector2((W - tw) * 0.5, H - 14.0)
		c.draw_rect(Rect2(at + Vector2(-5, -11), Vector2(tw + 10, 15)), Color(0.05, 0.05, 0.08, 0.85))
		c.draw_string(font, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.92, 0.6))
	var mb := Rect2(o + Vector2(W - 110, -36), Vector2(110, 8))
	c.draw_rect(mb, Color(0.1, 0.1, 0.12))
	c.draw_rect(Rect2(mb.position, Vector2(mb.size.x * run.meter, 8)), Color(1.0, 0.3 + (1.0 - run.meter) * 0.5, 0.1))
	c.draw_rect(mb, Color(0.9, 0.9, 0.9), false, 1.0)
	if run.lifting():
		var lb := Rect2(pp + Vector2(-16, -44), Vector2(32, 5))
		c.draw_rect(lb, Color(0.1, 0.1, 0.1))
		c.draw_rect(Rect2(lb.position, Vector2(lb.size.x * clampf(run.lift / HangarGuard.LIFT_TIME, 0.0, 1.0), 5)), Color(1.0, 0.85, 0.3))
	if run.crack_idx >= 0:
		var bar := Rect2(pp + Vector2(-16, -44), Vector2(32, 5))
		c.draw_rect(bar, Color(0.1, 0.1, 0.1))
		c.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(run.crack / HangarHeist.CRACK_TIME, 0.0, 1.0), 5)), Color(0.4, 0.9, 0.4))
	if run.alarm:
		c.draw_rect(Rect2(Vector2.ZERO, vs), Color(1, 0.1, 0.05, 0.18 + 0.12 * sin(alarm_t * 14.0)))
		c.draw_string(font, o + Vector2(W * 0.5 - 90, H * 0.5), "ALARM! Guards are coming", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 0.9, 0.9))

func _draw_person(tex: Texture2D, feet: Vector2, row: int, walking: bool, dist: float, tint: Color) -> void:
	## 32x48 frames, columns 0 idle and 1..6 walk; feet sit 2 px above the frame's bottom.
	var col := 1 + int(dist / 7.0) % 6 if walking else 0
	var at := (feet + Vector2(-16, -42)).round()
	canvas.draw_rect(Rect2(feet + Vector2(-8, 2), Vector2(16, 4)), Color(0, 0, 0, 0.35))
	canvas.draw_texture_rect_region(tex, Rect2(at, Vector2(32, 48)), Rect2(col * 32, row * 48, 32, 48), tint)

func _draw_question(feet: Vector2) -> void:
	## Bobbing "?" over the guard while he checks out what he glimpsed (same look as the police one).
	var font := ThemeDB.fallback_font
	var at := (feet + Vector2(-5, -46.0 - 2.0 * absf(sin(run.t * 5.0)))).round()
	canvas.draw_string_outline(font, at, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 5, Color(0.15, 0.08, 0.05))
	canvas.draw_string(font, at, "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1.0, 0.85, 0.2))

func _draw_guard_cone(o: Vector2) -> void:
	var gs := run.guard_state()
	var from: Vector2 = gs["pos"]
	var a := float(gs["facing"])
	var pts := PackedVector2Array([o + from])
	for k in 13:
		var dir := Vector2.from_angle(a - HangarGuard.FOV * 0.5 + HangarGuard.FOV * float(k) / 12.0)
		var s := 4.0
		while s < HangarGuard.RANGE:
			var q := from + dir * (s + 3.0)
			if HangarHeist.guard_blocked(from, q, run.door_open) or q.x < 0.0 or q.x > HangarHeist.W * 32.0 or q.y < 0.0 or q.y > HangarHeist.H * 32.0:
				break
			s += 3.0
		pts.append(o + from + dir * s)
	canvas.draw_colored_polygon(pts, Color(1.0, 0.75, 0.15, 0.25 + (0.15 if run.alarm else 0.0)))

func _draw_partition_side(o: Vector2) -> void:
	var r: Rect2 = HangarHeist.CAGE_WALLS[0]
	var rr := Rect2(o + r.position + Vector2(0, -12), r.size + Vector2(0, 6))
	canvas.draw_rect(rr, Color(0.36, 0.41, 0.49))
	canvas.draw_rect(Rect2(rr.position, Vector2(2, rr.size.y)), Color(0.58, 0.65, 0.74))
	canvas.draw_rect(rr, Color(0.07, 0.08, 0.11), false, 1.0)
	for k in 6:   # posts, so it reads as a partition seen edge-on
		canvas.draw_rect(Rect2(rr.position + Vector2(-1, k * 20.0), Vector2(r.size.x + 2, 3)), Color(0.07, 0.08, 0.11))

func _draw_partition_front(o: Vector2) -> void:
	var top := HangarHeist.CAGE_DOOR.end.y - 32.0
	for x in [0.0, 64.0]:
		canvas.draw_texture_rect_region(DOOR_TEX, Rect2(o + Vector2(x, top), Vector2(32, 32)), Rect2(64, 0, 32, 32))
	canvas.draw_texture_rect_region(DOOR_TEX, Rect2(o + Vector2(32, top), Vector2(32, 32)), Rect2(32 if run.door_open else 0, 0, 32, 32))
