class_name JailView
extends CanvasLayer
## The cell at Halden police station: pay bail, sleep the sentence off or work the lock while the guard is away.
## Rules in JailModel; art from tools/gen_jail.py. Time stands still in here until you choose.

signal left(how: String)   # "bail" | "served" | "escaped"
signal sound(id: String)

const SIZE := Vector2(640, 360)
const PANEL := Rect2(388, 22, 238, 144)
const ROWS := ["bail", "serve", "pick", "piet"]
const METER := Rect2(404, 114, 206, 12)
const PIET_AT := Vector2(134, 266)   # where his boots rest, in front of the bunk, between two bars

var canvas: Node2D
var back: Texture2D
var bunk: Texture2D
var bars: Texture2D
var stool: Texture2D
var piet_tex: Texture2D
var cop_tex: Texture2D
var me_tex: Texture2D
var picking := false
var t := 0.0
var msg := ""
var flash := 0.0   # red wash after being caught
var shake := 0.0   # the door rattles on a wrong press
var click := 0.0   # a pin just set

func _init() -> void:
	layer = 70
	visible = false
	canvas = Node2D.new()
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_draw_cell)
	add_child(canvas)
	back = load("res://assets/sprites/jail_back.png")
	bunk = load("res://assets/sprites/jail_bunk.png")
	bars = load("res://assets/sprites/jail_bars.png")
	stool = load("res://assets/sprites/jail_stool.png")
	piet_tex = load("res://assets/sprites/jail_piet.png")
	cop_tex = load(NpcLook.SHEET)
	me_tex = load("res://assets/sprites/player_hd.png")

func open() -> void:
	picking = false
	t = 0.0
	flash = 0.0
	msg = "Booked at Halden station. Old Piet nods from the bunk."
	visible = true
	canvas.queue_redraw()

func close() -> void:
	visible = false
	picking = false

static func row_rect(i: int) -> Rect2:
	return Rect2(PANEL.position.x + 6, PANEL.position.y + 60 + i * 20, PANEL.size.x - 12, 18)

func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	flash = maxf(flash - delta, 0.0)
	shake = maxf(shake - delta, 0.0)
	click = maxf(click - delta, 0.0)
	canvas.queue_redraw()

## Takes the event when it is one of the cell's; Esc outside picking is left for the pause menu.
func handle(e: InputEvent) -> bool:
	if not visible:
		return false
	if picking:
		if e.is_action_pressed("pause"):
			picking = false
			GameState.jail.pins = 0
			msg = "You slide the spoon back up your sleeve."
		elif e.is_action_pressed("interact") or e.is_action_pressed("use_tool") or (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
			press()
		canvas.queue_redraw()
		return true
	if e.is_action_pressed("pause"):
		return false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode >= KEY_1 and e.keycode <= KEY_4:
			choose(ROWS[e.keycode - KEY_1])
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		for i in ROWS.size():
			if row_rect(i).has_point(e.position):
				choose(ROWS[i])
	canvas.queue_redraw()
	return true

func choose(what: String) -> void:
	var j: JailModel = GameState.jail
	match what:
		"bail":
			var cost := j.bail_cost(GameState.rep_honest)
			var r := JailModel.pay(GameState.money, GameState.bank_balance, cost)
			if not r["ok"]:
				msg = "Bail is $%d. Cash and bank together fall short." % cost
				return
			GameState.money = r["cash"]
			GameState.bank_balance = r["bank"]
			left.emit("bail")
		"serve":
			left.emit("served")
		"pick":
			if not j.can_pick():
				msg = "The guard took your spoon. Bail or wait."
				return
			picking = true
			t = 0.0
			msg = "Set 3 pins. Stop when you hear boots."
		"piet":
			var told := j.ask_piet()
			msg = JailModel.TIP_SPENT if told == "" else String(JailModel.TIP_LINES[told])

func press() -> void:
	var j: JailModel = GameState.jail
	match j.press(t, GameState.rep_street / 5):
		"pin":
			click = 0.25
			sound.emit("reel_click")
			msg = "Click. Pin %d of %d." % [j.pins, JailModel.PINS]
		"slip":
			shake = 0.25
			sound.emit("rail_crack")
			msg = "Scrape. A pin drops."
		"caught":
			picking = false
			flash = 0.7
			sound.emit("whistle")
			msg = "\"Oi!\" %d more hours on your sheet." % int(JailModel.EXTRA_HOURS)
		"out":
			picking = false
			sound.emit("door_open")
			left.emit("escaped")

func _draw_cell() -> void:
	var f := ThemeDB.fallback_font
	var h := fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0)
	var day_k := clampf(1.0 - absf(h - 13.0) / 7.5, 0.0, 1.0)
	var sky := Color(0.05, 0.07, 0.17).lerp(Color(0.55, 0.76, 0.93), day_k)
	canvas.draw_rect(Rect2(196, 44, 100, 72), sky)
	if day_k < 0.2:
		for s in [Vector2(210, 58), Vector2(232, 90), Vector2(262, 52), Vector2(284, 74)]:
			canvas.draw_rect(Rect2(s, Vector2(2, 2)), Color(1, 1, 0.9, 0.5 + 0.4 * sin(t * 2.0 + s.x)))
	canvas.draw_texture(back, Vector2.ZERO)
	# light from the window falls across the floor, sloping with the hour
	var lean := (h - 13.0) * 12.0
	var beam := Color(1.0, 0.9, 0.65, 0.16 * day_k) if day_k > 0.2 else Color(0.55, 0.65, 1.0, 0.10)
	canvas.draw_colored_polygon(PackedVector2Array([Vector2(200, 116), Vector2(292, 116), Vector2(340 + lean, 290), Vector2(200 + lean, 290)]), beam)
	canvas.draw_texture(bunk, Vector2(40, 196))
	canvas.draw_texture(stool, Vector2(318, 230))
	_draw_piet()
	# you, pacing a little; hunched at the door while picking
	var at := Vector2(424, 268) if picking else Vector2(250 + sin(t * 0.5) * 18.0, 266)
	var face := PlayerMath.Facing.RIGHT if picking else PlayerMath.Facing.DOWN
	_shadow(at, 22)
	_person(me_tex, PlayerMath.SHEET_COLS, 4, int(face) * PlayerMath.SHEET_COLS, at, 2.0)
	var rattle := Vector2(sin(shake * 90.0) * shake * 10.0, 0)
	canvas.draw_texture(bars, rattle)
	if click > 0.0:
		canvas.draw_circle(Vector2(448, 190), 6.0 + (0.25 - click) * 40.0, Color(1.0, 0.9, 0.4, click * 2.0))
	# the guard walks in from the right along the corridor
	var away: float = GameState.jail.away_time()
	var state := JailModel.guard_state(t, away) if picking else "away"
	var near := JailModel.guard_near(t, away) if picking else 0.0
	if near > 0.0:
		var gx := lerpf(700.0, 520.0, near)
		var step := int(t * 8.0) % 4 if near < 1.0 else 0
		var gface := 0 if state == "watching" else 1
		var cop_frame := NpcLook.frame(NpcLook.POLICE, gface, step)
		_shadow(Vector2(gx, 340), 26)
		_person(cop_tex, 8, 4 * NpcLook.OUTFITS.size(), cop_frame, Vector2(gx, 340), 2.5)
		if state != "away":
			var mark := "!" if state == "coming" else "! !"
			canvas.draw_string_outline(f, Vector2(gx - 14, 214), mark, HORIZONTAL_ALIGNMENT_CENTER, 28, 22, 6, WoodUI.OUTLINE)
			canvas.draw_string(f, Vector2(gx - 14, 214), mark, HORIZONTAL_ALIGNMENT_CENTER, 28, 22, Color(1.0, 0.82, 0.2) if state == "coming" else Color(1.0, 0.3, 0.2))
	if flash > 0.0:
		canvas.draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.8, 0.1, 0.05, flash * 0.5))
	_draw_panel(f, state)
	if msg != "":
		var w := f.get_string_size(msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x
		canvas.draw_rect(Rect2((SIZE.x - w) * 0.5 - 8, 338, w + 16, 18), Color(0.08, 0.05, 0.03, 0.85))
		canvas.draw_string(f, Vector2((SIZE.x - w) * 0.5, 351), msg, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, WoodUI.CREAM)

func _draw_panel(f: Font, state: String) -> void:
	var j: JailModel = GameState.jail
	if not j.held():
		return
	WoodUI.panel(canvas, PANEL, "Halden Police: the cells", WoodUI.Trim.IRON)
	canvas.draw_string(f, PANEL.position + Vector2(10, 40), "Wanted %d   Sentence %d hours" % [j.stars, int(j.hours)], HORIZONTAL_ALIGNMENT_LEFT, -1, 11, WoodUI.INK)
	var sheet := "No priors: a first booking"
	if j.priors > 0:
		sheet = "Priors: %d, court surcharge +%d%%" % [j.priors, roundi((JailModel.surcharge(j.priors) - 1.0) * 100.0)]
	canvas.draw_string(f, PANEL.position + Vector2(10, 54), sheet, HORIZONTAL_ALIGNMENT_LEFT, PANEL.size.x - 16, 11, WoodUI.INK_SOFT if j.priors == 0 else Color(0.62, 0.16, 0.1))
	if picking:
		var m := METER
		canvas.draw_rect(m.grow(2), WoodUI.OUTLINE)
		canvas.draw_rect(m, Color(0.3, 0.26, 0.22))
		var half := j.sweet(GameState.rep_street / 5)
		var c := float(JailModel.PIN_AT[mini(j.pins, JailModel.PINS - 1)])
		canvas.draw_rect(Rect2(m.position.x + (c - half) * m.size.x, m.position.y, half * 2.0 * m.size.x, m.size.y), Color(0.35, 0.8, 0.3) if state != "watching" else Color(0.7, 0.25, 0.2))
		canvas.draw_rect(Rect2(m.position.x + JailModel.marker(t) * m.size.x - 2, m.position.y - 3, 4, m.size.y + 6), WoodUI.CREAM)
		for i in JailModel.PINS:
			var p := m.position + Vector2(10 + i * 18, -12)
			canvas.draw_circle(p, 6.0, WoodUI.OUTLINE)
			canvas.draw_circle(p, 4.5, Color(1.0, 0.82, 0.25) if i < j.pins else Color(0.5, 0.47, 0.42))
		canvas.draw_string(f, Vector2(m.position.x, m.end.y + 20), KeyBinds.fill("{interact}: set pin   Esc: stop"), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, WoodUI.INK_SOFT)
		return
	var labels := ["1  Pay bail: $%d" % j.bail_cost(GameState.rep_honest),
		"2  Sit it out (%s)" % ("out next morning" if j.serve(GameState.clock.minutes)["next_day"] else "%d hours pass" % int(j.hours)),
		"3  Work the lock (+street)" if j.can_pick() else "3  No spoon left",
		"4  Ask Piet" if j.tip == "" else "4  Piet's tip: %s" % JailModel.TIP_SHORT[j.tip]]
	for i in ROWS.size():
		var r := row_rect(i)
		canvas.draw_rect(r, Color(0.35, 0.22, 0.1, 0.18))
		canvas.draw_string(f, r.position + Vector2(6, 13), labels[i], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 10, 11, WoodUI.INK)

## Old Piet, sat on the edge of the bunk, breathing slowly.
func _draw_piet() -> void:
	_shadow(PIET_AT + Vector2(0, -1), 19)
	canvas.draw_rect(Rect2(PIET_AT.x - 28, PIET_AT.y - 24, 56, 6), Color(0, 0, 0, 0.28))   # his weight on the mattress
	var frame := 1 if fposmod(Time.get_ticks_msec() / 1000.0, 3.2) > 1.9 else 0
	canvas.draw_texture_rect_region(piet_tex, Rect2(PIET_AT - Vector2(32, 96), Vector2(64, 96)), Rect2(frame * 32, 0, 32, 48))

func _shadow(at: Vector2, w: float) -> void:
	canvas.draw_set_transform(at, 0.0, Vector2(1.0, 0.35))
	canvas.draw_circle(Vector2.ZERO, w, Color(0, 0, 0, 0.35))
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## One sheet frame standing with its feet at `at`.
func _person(tex: Texture2D, cols: int, rows: int, frame: int, at: Vector2, k: float) -> void:
	var size := Vector2(tex.get_width() / cols, tex.get_height() / rows)
	var src := Rect2(Vector2(frame % cols, frame / cols) * size, size)
	canvas.draw_texture_rect_region(tex, Rect2(at - Vector2(size.x * k * 0.5, size.y * k - 4.0), size * k), src)
