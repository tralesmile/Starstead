class_name FestivalGameView
extends CanvasLayer
## Each festival's own game, started at the plaza centrepiece: the egg hunt is played on the plaza itself
## (eggs in the world, a strip on top), the lantern float, tug of war and snowball toss in a painted window.
## Rules: EggHunt, LanternFloat, TugGame, SnowToss; prizes: FestivalModel.finish_game.

signal said(msg: String)
signal closed
signal sound(name: String, gain: float, pitch: float)

const SPOT := Vector2(5736, 246)   # just south of the centrepiece
const REACH := 40.0
const VIEW := Rect2(120, 66, 400, 200)
const CARD := Rect2(170, 96, 300, 168)
const PLAZA := Rect2(5656, 154, 384, 112)   # stops short of the roofs to the south
const CELL := 48.0

var kind := ""
var mode := ""          # "", "intro", "play", "done"
var egg: EggHunt
var tug: TugGame
var snow: SnowToss
var pond: LanternFloat
var result: Dictionary = {}
var world: Node2D
var player: Node2D
var canvas: Control
var strip_layer: CanvasLayer
var strip: Control
var eggs_node: Node2D
var sheet: Texture2D = load("res://assets/sprites/festgame.png")
var me: Texture2D = load("res://assets/sprites/player_hd.png")
var kid_tex: Texture2D = load(KidLook.SHEET)   # Pip and Wren's own child frames (loaded once, not per _draw)
var npc_tex: Texture2D = load(NpcLook.SHEET)
var bg: Dictionary = {}
var t := 0.0
var flash := ""          # short word over the scene: "Great!", "Splash"
var flash_t := 0.0
var _downs := 0
var _surging := false
var _last_over := false
var _popups: Array = []  # {pos, text, t} in world pixels

func _init() -> void:
	layer = 9
	canvas = _control(_draw_window)
	add_child(canvas)
	strip_layer = CanvasLayer.new()   # the egg hunt's strip: shown while you still walk about
	strip_layer.layer = 8
	strip = _control(_draw_strip)
	strip_layer.add_child(strip)
	strip_layer.visible = false
	add_child(strip_layer)
	for id in ["lantern", "tug", "snow"]:
		bg[id] = load("res://assets/sprites/festbg_%s.png" % id)
	visible = false

func _control(draw_cb: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.draw.connect(draw_cb)
	return c

func attach(parent: Node, world_node: Node2D, player_node: Node2D) -> void:
	world = world_node
	player = player_node
	eggs_node = Node2D.new()
	eggs_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	eggs_node.z_index = 5
	eggs_node.draw.connect(_draw_eggs)
	world.add_child(eggs_node)
	parent.add_child(self)

static func game_of(day: int) -> Dictionary:
	return FestivalModel.on(day).get("game", {})

func hunting() -> bool:
	return mode == "play" and kind == "egg_hunt"

func at_spot(pos: Vector2) -> bool:
	return not game_of(GameState.clock.day).is_empty() and pos.distance_to(SPOT) < REACH

func prompt(pos: Vector2) -> String:
	if hunting() or not at_spot(pos) or not FestivalModel.open_at(GameState.clock.minutes):
		return ""
	var g := game_of(GameState.clock.day)
	var paid := GameState.festival.game_day == GameState.clock.day
	return "{interact}: Play the %s%s" % [g["name"], " again (for the record)" if paid else ""]

func interact(pos: Vector2) -> bool:
	if hunting() or not at_spot(pos) or not FestivalModel.open_at(GameState.clock.minutes):
		return false
	open()
	return true

func open() -> void:
	kind = String(game_of(GameState.clock.day)["id"])
	mode = "intro"
	result = {}
	visible = true
	canvas.queue_redraw()

func start() -> void:
	var day := GameState.clock.day
	var tries := int(GameState.festival.best.get(String(FestivalModel.on(day)["id"]), 0))
	var rng_seed := day * 31 + tries
	egg = null
	tug = null
	snow = null
	pond = null
	mode = "play"
	t = 0.0
	flash = ""
	_downs = 0
	_surging = false
	match kind:
		"egg_hunt":
			egg = EggHunt.new(rng_seed, hiding_spots())
			_popups.clear()
			visible = false
			strip_layer.visible = true
			closed.emit()   # hands the player back: this one is played on foot
		"tug":
			tug = TugGame.new(rng_seed, TugGame.team_size(GameState.friendship.hearts))
		"snowballs":
			snow = SnowToss.new(rng_seed)
		"lanterns":
			pond = LanternFloat.new(rng_seed)
	canvas.queue_redraw()

## Open ground in the plaza where an egg can lie and a person can reach it.
func hiding_spots() -> Array:
	var out: Array = []
	var space := world.get_world_2d().direct_space_state
	var shape := CircleShape2D.new()
	shape.radius = 9.0
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = shape
	q.exclude = [(player as CollisionObject2D).get_rid()]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4711
	var y := PLAZA.position.y
	while y <= PLAZA.end.y:
		var x := PLAZA.position.x
		while x <= PLAZA.end.x:
			var p := Vector2(x + rng.randf_range(-10, 10), y + rng.randf_range(-8, 8)).round()
			q.transform = Transform2D(0.0, p)
			if space.intersect_shape(q, 1).is_empty() and p.distance_to(SPOT) > 30.0:
				out.append(p)
			x += 34.0
		y += 26.0
	return out

func quit() -> void:
	mode = ""
	kind = ""
	egg = null
	visible = false
	strip_layer.visible = false
	if eggs_node != null:
		eggs_node.queue_redraw()
	closed.emit()

func _model() -> RefCounted:
	match kind:
		"tug":
			return tug
		"snowballs":
			return snow
		"lanterns":
			return pond
	return egg

func _process(delta: float) -> void:
	if mode == "":
		return
	t += delta
	flash_t = maxf(0.0, flash_t - delta)
	var size := get_viewport().get_visible_rect().size
	canvas.size = size
	strip.size = size
	if mode == "play":
		_play(delta)
	if hunting():
		strip.queue_redraw()
		eggs_node.queue_redraw()
	canvas.queue_redraw()

func _play(delta: float) -> void:
	match kind:
		"egg_hunt":
			if FestivalModel.on(GameState.clock.day).is_empty() or player.position.distance_to(SPOT) > 700.0 or bool(player.get("indoors")):
				said.emit("You wandered off from the egg hunt")
				quit()
				return
			var before := egg.rival_counts()
			var kbefore := egg.kid_counts()
			var held: Array = egg.eggs.map(func(e: Dictionary): return e["taken"])
			egg.step_at(delta, player.position)
			for i in egg.picked:
				_popups.append({"pos": egg.eggs[i]["pos"], "text": "+1", "t": 0.0})
				sound.emit("pickup", 0.8, 1.0 + 0.04 * egg.score())
			if egg.rival_counts() != before or egg.kid_counts() != kbefore:
				for i in egg.eggs.size():
					if held[i] == "" and egg.eggs[i]["taken"] != "you" and egg.eggs[i]["taken"] != "":
						_popups.append({"pos": egg.eggs[i]["pos"], "text": egg.eggs[i]["taken"], "t": 0.0})
			for p in _popups:
				p["t"] += delta
			_popups = _popups.filter(func(p: Dictionary): return p["t"] < 1.4)
		"tug":
			tug.step(delta)
			if tug.surge > 0.35 and not _surging:
				sound.emit("swing", 0.5, 0.6)
			_surging = tug.surge > 0.35
		"snowballs":
			var puffs := snow.puffs.size()
			snow.step(delta)
			var down := snow.targets.filter(func(x: Dictionary): return x["down"]).size()
			if down > _downs:
				_downs = down
				_flash("Hit!")
				sound.emit("build_thud", 0.8, 1.5)
			elif snow.puffs.size() > puffs:
				sound.emit("drop", 0.5, 0.7)
		"lanterns":
			var resting := pond.lanterns.filter(func(l: Dictionary): return l["resting"]).size()
			pond.step(delta)
			if pond.lanterns.filter(func(l: Dictionary): return l["resting"]).size() > resting:
				var last: Dictionary = pond.lanterns[-1]
				var near := pond.target.distance_to(last["pos"])
				_flash("On the moon!" if near < 18.0 else ("Close" if near < 50.0 else "Drifted wide"))
				sound.emit("coin" if near < 30.0 else "splash", 0.5, 1.3)
	if _model().over:
		_finish()

func _finish() -> void:
	var m := _model()
	var day := GameState.clock.day
	result = GameState.festival.finish_game(day, m.place(), m.score())
	result["place"] = m.place()
	result["score"] = m.score()
	if result["paid"]:
		GameState.money += int(result["money"])
		for who in Friendship.cfg()["residents"]:
			GameState.friendship.add(who, int(result["friendship"]))
		if m.place() == 1:
			GameState.bump("festival_wins")
	if GameState.festival.shelf_due(m.place()):
		GameState.decor.give("trophy_shelf")
		result["shelf"] = true
	sound.emit("coin" if m.place() < 4 else "drop", 0.8, 1.0)
	var walking := hunting()
	mode = "done"
	visible = true
	strip_layer.visible = false
	eggs_node.queue_redraw()
	if walking:
		closed.emit()
		player.set_physics_process(false)
		player.set("velocity", Vector2.ZERO)
		player.set("move_v", Vector2.ZERO)

func _flash(word: String) -> void:
	flash = word
	flash_t = 1.0

## Keys while the window is up (Main sends them here whenever it is visible).
func handle(e: InputEvent) -> bool:
	if not visible:
		return false
	var confirm: bool = e.is_action_pressed("interact") or (e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ENTER)
	if e.is_action_pressed("pause") or e.is_action_pressed("inventory"):
		quit()
	elif mode == "intro":
		if confirm:
			start()
	elif mode == "done":
		if confirm:
			quit()
	elif kind == "tug":
		if e.is_action_pressed("interact") and not e.is_echo():
			var grade := tug.heave()
			_flash({"great": "Great heave!", "good": "Good", "miss": "Slipped!"}[grade])
			sound.emit("swing" if grade == "miss" else "build_thud", 0.6, 1.2 if grade == "great" else 0.9)
	else:
		var m := _model()
		if e.is_action_pressed("interact") and not e.is_echo():
			m.start_charge()
		elif e.is_action_released("interact") and m.charging:
			m.release()
			sound.emit("swing" if kind == "snowballs" else "splash", 0.5, 1.2)
		elif kind == "snowballs" and e.is_action_pressed("move_up", true):
			snow.aim(0.04)
		elif kind == "snowballs" and e.is_action_pressed("move_down", true):
			snow.aim(-0.04)
		elif kind == "lanterns" and e.is_action_pressed("move_left", true):
			pond.turn(-0.05)
		elif kind == "lanterns" and e.is_action_pressed("move_right", true):
			pond.turn(0.05)
	canvas.queue_redraw()
	return true

# --- drawing ---------------------------------------------------------------

func _cell(c: CanvasItem, frame: int, base: Vector2, scale_by: float = 1.0, tint: Color = Color.WHITE) -> void:
	var s := Vector2(CELL, CELL) * scale_by
	c.draw_texture_rect_region(sheet, Rect2((base - Vector2(24, 44) * scale_by).round(), s), Rect2(frame * CELL, 0, CELL, CELL), tint)

func _draw_eggs() -> void:
	if not hunting():
		return
	for e in egg.eggs:
		if e["taken"] != "":
			continue
		var at: Vector2 = e["pos"]
		var wob: float = e["wobble"]
		var lean := sin(t * 22.0) * 0.22 * wob if fmod(t + at.x * 0.01, 1.3) < 0.45 else 0.0
		eggs_node.draw_circle(at + Vector2(0, 1), 5.0, Color(0, 0, 0, 0.22))
		eggs_node.draw_set_transform(at + Vector2(0, 2), lean)
		_cell(eggs_node, int(e["colour"]), Vector2.ZERO)
		eggs_node.draw_set_transform(Vector2.ZERO)
		if wob > 0.35 and fmod(t * 1.7 + at.y, 1.0) < 0.35:   # a glint gives a near one away
			var g := at + Vector2(4, -12)
			eggs_node.draw_rect(Rect2(g - Vector2(0, 2), Vector2(1, 5)), Color(1, 1, 0.85))
			eggs_node.draw_rect(Rect2(g - Vector2(2, 0), Vector2(5, 1)), Color(1, 1, 0.85))
	_draw_runners()
	var font := ThemeDB.fallback_font
	for p in _popups:
		var at: Vector2 = p["pos"] + Vector2(-40, -14.0 - 16.0 * p["t"])
		var a := clampf((1.4 - p["t"]) * 2.0, 0.0, 1.0)
		eggs_node.draw_string_outline(font, at, p["text"], HORIZONTAL_ALIGNMENT_CENTER, 80, 9, 3, Color(0.1, 0.06, 0.04, a))
		eggs_node.draw_string(font, at, p["text"], HORIZONTAL_ALIGNMENT_CENTER, 80, 9, Color(1.0, 0.94, 0.6, a) if p["text"] == "+1" else Color(0.92, 0.9, 0.86, a))

## Neighbours dashing for an egg: their own villager frames, a puff of dust at the feet, a shrug when beaten.
func _draw_runners() -> void:
	for r in egg.runners:
		var pos := egg.runner_pos(r)
		var target: Vector2 = egg.eggs[r["egg"]]["pos"]
		var moving: bool = float(r["t"]) < float(r["dur"])
		var dir := target - pos
		var col := 0
		if moving:
			col = 1 + int(t * 12.0 + float(r["from"].x)) % 6
		var facing := EggHunt.facing_of(dir if dir.length() > 1.0 else Vector2.DOWN)
		var kid: bool = r.get("kid", false)
		var sheet_tex: Texture2D = kid_tex if kid else npc_tex
		var frame := KidLook.frame(KidLook.index_of(String(r["who"])), facing, col) if kid else NpcLook.frame(NpcLook.outfit_of(String(r["who"])), facing, col)
		var fw := sheet_tex.get_width() / 8
		var fh := sheet_tex.get_height() / (4 * (KidLook.KIDS.size() if kid else NpcLook.OUTFITS.size()))
		var src := Rect2((frame % 8) * fw, (frame / 8) * fh, fw, fh)
		var bob := -absf(sin(t * 18.0)) * 1.5 if moving else 0.0
		var sc: float = EggHunt.KID_SCALE if kid else 1.0
		eggs_node.draw_circle(pos + Vector2(0, 1), 6.0 * sc, Color(0, 0, 0, 0.22))
		eggs_node.draw_texture_rect_region(sheet_tex, Rect2(pos + Vector2(-fw * 0.5 * sc, (-22.0 - fh * 0.5) * sc + 22.0 * (1.0 - sc) + bob), Vector2(fw, fh) * sc), src)
		if moving and fmod(t * 9.0 + float(r["from"].y), 1.0) < 0.5:
			eggs_node.draw_circle(pos - dir.normalized() * 6.0 + Vector2(0, -1), 2.0, Color(0.9, 0.85, 0.7, 0.35))

func _draw_strip() -> void:
	if not hunting():
		return
	var r := Rect2(196, 44, 248, 22)
	WoodUI.row(strip, r.grow(2), false, true)
	var rivals := 0
	for n in egg.rival_counts().values():
		rivals = maxi(rivals, n)
	WoodUI.text(strip, r.position + Vector2(8, 15), "Eggs %d" % egg.score(), 12, WoodUI.INK, 80)
	WoodUI.text(strip, r.position + Vector2(0, 15), "%d s" % ceili(egg.time_left), 12, WoodUI.BAD if egg.time_left < 10.0 else WoodUI.INK, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	WoodUI.text(strip, r.position + Vector2(0, 15), "Best rival %d" % rivals, 10, WoodUI.INK_SOFT, r.size.x - 8, HORIZONTAL_ALIGNMENT_RIGHT)

func _draw_window() -> void:
	if not visible or mode == "":
		return
	var g := game_of(GameState.clock.day)
	if g.is_empty():
		return
	var title := String(g["name"]).capitalize()
	if mode == "intro":
		WoodUI.panel(canvas, CARD, title, WoodUI.Trim.SAWDUST)
		canvas.draw_multiline_string(ThemeDB.fallback_font, CARD.position + Vector2(16, 46), String(g["rules"]), HORIZONTAL_ALIGNMENT_CENTER, CARD.size.x - 32, 12, 5, WoodUI.INK)
		WoodUI.text(canvas, CARD.position + Vector2(0, 112), KeyBinds.fill(String(g["keys"])), 10, WoodUI.INK_SOFT, CARD.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var note := "Prize already won today" if GameState.festival.game_day == GameState.clock.day else "First prize $%d, once a fair" % FestivalModel.cfg()["game_prizes"][0]
		WoodUI.text(canvas, CARD.position + Vector2(0, 132), note, 10, WoodUI.PRICE, CARD.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		WoodUI.text(canvas, CARD.position + Vector2(0, CARD.size.y - 10), KeyBinds.fill("{interact}: start   Esc: not now"), 10, WoodUI.INK_SOFT, CARD.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	if mode == "done":
		WoodUI.panel(canvas, CARD, title, WoodUI.Trim.SAWDUST)
		var place := int(result["place"])
		WoodUI.text(canvas, CARD.position + Vector2(0, 54), ["First prize!", "Second place", "Third place", "No ribbon this time"][place - 1], 16, WoodUI.INK, CARD.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var points := "%d eggs" % result["score"] if kind == "egg_hunt" else "%d points" % result["score"]
		if result.get("shelf", false):
			WoodUI.text(canvas, CARD.position + Vector2(0, 132), "You are given a trophy shelf for the farmhouse.", 10, WoodUI.INK_SOFT, CARD.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		WoodUI.text(canvas, CARD.position + Vector2(0, 80), points + ("  (your best)" if result["record"] else ""), 12, WoodUI.INK, CARD.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var pay := "A round for fun: the prize was already won"
		if result["paid"]:
			pay = ("$%d, and " % result["money"] if int(result["money"]) > 0 else "") + "the neighbours like you more (+%d)" % result["friendship"]
		WoodUI.text(canvas, CARD.position + Vector2(0, 110), pay, 10, WoodUI.INK_SOFT, CARD.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		WoodUI.text(canvas, CARD.position + Vector2(0, CARD.size.y - 10), KeyBinds.fill("{interact}: back to the fair"), 10, WoodUI.INK_SOFT, CARD.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		return
	if kind == "egg_hunt":
		return
	WoodUI.panel(canvas, Rect2(VIEW.position - Vector2(0, 24), VIEW.size + Vector2(0, 42)), title, WoodUI.Trim.SAWDUST)
	canvas.draw_set_transform(VIEW.position)
	match kind:
		"tug":
			_draw_tug()
		"snowballs":
			_draw_snow()
		"lanterns":
			_draw_pond()
	if flash_t > 0.0:
		_outlined(Vector2(0, 52), flash, 16, Color(1.0, 0.94, 0.65))
	canvas.draw_set_transform(Vector2.ZERO)
	WoodUI.text(canvas, Vector2(VIEW.position.x, VIEW.end.y + 13), KeyBinds.fill(String(g["keys"]) + "   Esc: give up"), 10, WoodUI.INK_SOFT, VIEW.size.x, HORIZONTAL_ALIGNMENT_CENTER)

func _outlined(at: Vector2, text: String, size: int, col: Color, width: float = VIEW.size.x, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> void:
	canvas.draw_string_outline(ThemeDB.fallback_font, at, text, align, width, size, 4, Color(0.12, 0.07, 0.04, 0.9))
	canvas.draw_string(ThemeDB.fallback_font, at, text, align, width, size, col)

func _meter(r: Rect2, fill: float, col: Color) -> void:
	canvas.draw_rect(r.grow(1), WoodUI.OUTLINE)
	canvas.draw_rect(r, Color(0.2, 0.14, 0.1))
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(fill, 0.0, 1.0), r.size.y)), col)
	canvas.draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(fill, 0.0, 1.0), 2)), col.lightened(0.35))

func _draw_tug() -> void:
	canvas.draw_texture(bg["tug"], Vector2.ZERO)
	var shift := -tug.pos * 62.0
	var mine := Vector2(108 + shift, 160)
	var theirs := Vector2(324 + shift, 160)
	for x in [154.0, 278.0]:   # the two chalk lines the red rag must cross
		canvas.draw_line(Vector2(x, 154), Vector2(x - 6, 180), Color(0.96, 0.95, 0.9, 0.85), 2.0)
	var pull := 1 if flash_t > 0.65 and tug.last_grade != "miss" else 0
	var strain := 1 if tug.surge > 0.35 else 0
	var a := mine + Vector2(20, -32)
	var b := theirs + Vector2(-20, -32)
	var slack := 7.0 * maxf(0.0, 1.0 - absf(tug.vel) * 4.0 - tug.surge - pull)
	var line := PackedVector2Array()
	for i in 17:
		var u := i / 16.0
		line.append(a.lerp(b, u) + Vector2(0, slack * 4.0 * u * (1.0 - u) + sin(t * 34.0 + u * 11.0) * tug.surge))
	canvas.draw_polyline(line, Color(0.25, 0.15, 0.07), 4.0)
	canvas.draw_polyline(line, Color(0.82, 0.66, 0.38), 2.0)
	var mid := line[8]
	canvas.draw_colored_polygon(PackedVector2Array([mid + Vector2(-5, 0), mid + Vector2(5, 0), mid + Vector2(sin(t * 5.0) * 2.0, 14)]), Color(0.85, 0.18, 0.15))
	for i in tug.mates.size():   # neighbours lean on the rope behind you, in step with your heave
		var at := Vector2(maxf(mine.x - 44.0 * (i + 1), 22.0 + 22.0 * (2 - i)), mine.y + 9.0 * (i + 1))
		var lean := sin(t * 9.0 + i * 2.0) * 1.2 + (2.0 if pull == 1 else 0.0)
		_mate(at + Vector2(lean, 0), String(tug.mates[i]["who"]), strain == 1)
		canvas.draw_line(at + Vector2(10, -22), a + Vector2(2, 9.0 * (i + 1)), Color(0.82, 0.66, 0.38), 1.5)
	_cell(canvas, 10 + pull, mine, 2.0)
	_cell(canvas, 12 + strain, theirs, 2.0)
	if tug.surge > 0.35:
		_outlined(theirs + Vector2(-60, -88), "HNNG!", 12, Color(1.0, 0.7, 0.6), 120)
	# The caller's ring closes onto the drum: heave as they meet.
	var drum := Vector2(200, 30)
	var phase := tug.beat()
	var left := 1.0 - phase if phase > 0.5 else -phase
	var on_call := absf(left) * TugGame.PERIOD <= TugGame.GOOD
	canvas.draw_circle(drum, 12.0, WoodUI.OUTLINE)
	canvas.draw_circle(drum, 10.0, Color(1.0, 0.86, 0.35) if on_call else Color(0.86, 0.78, 0.62))
	canvas.draw_arc(drum, 11.0 + maxf(0.0, left) * 36.0, 0.0, TAU, 32, Color(1.0, 0.95, 0.75, 0.95), 2.0)
	_outlined(Vector2(14, 20), "Breath", 10, Color(0.97, 0.95, 0.88), 80, HORIZONTAL_ALIGNMENT_LEFT)
	_meter(Rect2(14, 24, 84, 7), tug.stamina, Color(0.45, 0.75, 0.3) if tug.stamina > 0.35 else Color(0.85, 0.35, 0.2))
	_outlined(Vector2(286, 20), "%d s" % ceili(TugGame.LIMIT - tug.time), 10, Color(0.97, 0.95, 0.88), 100, HORIZONTAL_ALIGNMENT_RIGHT)

func _mate(at: Vector2, who: String, slipping: bool) -> void:
	var sheet_tex := npc_tex
	var frame := NpcLook.frame(NpcLook.outfit_of(who), EggHunt.facing_of(Vector2.RIGHT), 0)
	var fw := sheet_tex.get_width() / 8
	var fh := sheet_tex.get_height() / (4 * NpcLook.OUTFITS.size())
	var src := Rect2((frame % 8) * fw, (frame / 8) * fh, fw, fh)
	canvas.draw_circle(at + Vector2(0, 2), 9.0, Color(0, 0, 0, 0.22))
	canvas.draw_texture_rect_region(sheet_tex, Rect2(at + Vector2(-fw * 1.2, -fh * 2.4 + 2.0 + (1.5 if slipping else 0.0)), Vector2(fw, fh) * 2.4), src)

## A child (Pip, Wren) in the window: their own child frames (kids.png), with a shadow at the feet.
func _child(feet: Vector2, who: String, facing: int, col: int, sc: float) -> void:
	var sheet_tex := kid_tex
	var frame := KidLook.frame(KidLook.index_of(who), facing, col)
	var fw := sheet_tex.get_width() / 8
	var fh := sheet_tex.get_height() / (4 * KidLook.KIDS.size())
	var src := Rect2((frame % 8) * fw, (frame / 8) * fh, fw, fh)
	var bob := roundf(sin(t * 2.5 + feet.x) * 0.6) if col == 0 else 0.0
	canvas.draw_set_transform(VIEW.position + feet + Vector2(0, 1), 0.0, Vector2(1.0, 0.45))
	canvas.draw_circle(Vector2.ZERO, 9.0 * sc, Color(0, 0, 0, 0.25))
	canvas.draw_set_transform(VIEW.position)
	canvas.draw_texture_rect_region(sheet_tex, Rect2((feet + Vector2(-fw * 0.5, -fh + 2.0) * sc + Vector2(0, bob)).round(), Vector2(fw, fh) * sc), src)

func _draw_snow() -> void:
	canvas.draw_texture(bg["snow"], Vector2.ZERO)
	for tg in snow.targets:
		var at: Vector2 = tg["pos"]
		if at.y < SnowToss.GROUND - 4.0:   # raised targets stand on a snowed-over post
			canvas.draw_rect(Rect2(at.x - 5, at.y, 10, SnowToss.GROUND - at.y), Color(0.2, 0.12, 0.08))
			canvas.draw_rect(Rect2(at.x - 4, at.y, 8, SnowToss.GROUND - at.y), Color(0.45, 0.29, 0.17))
			canvas.draw_rect(Rect2(at.x - 16, at.y, 32, 5), Color(0.2, 0.12, 0.08))
			canvas.draw_rect(Rect2(at.x - 15, at.y, 30, 3), Color(0.93, 0.96, 1.0))
		var frame := (5 if tg["kind"] == "snowman" else 7) + (1 if tg["down"] else 0)
		_cell(canvas, frame, at + Vector2(0, 1))
		if not tg["down"]:
			_outlined(at + Vector2(-20, -40), str(tg["points"]), 9, Color(1.0, 0.92, 0.6), 40)
	var feet := SnowToss.THROWER
	canvas.draw_texture_rect_region(me, Rect2(feet + Vector2(-16, -45), Vector2(32, 48)), Rect2(0, 144, 32, 48))
	for i in SnowToss.KIDS.size():   # Pip and Wren lob their own little snowballs; a short wind-up pose after each
		var thrown: float = snow.kid_throw[i]
		_child(SnowToss.KID_SPOTS[i], String(SnowToss.KIDS[i]), 3, 7 if thrown < 0.3 else 0, SnowToss.KID_SCALE)
		if thrown > 0.6 and not snow.over:
			_cell(canvas, 9, snow.kid_hand(i) + Vector2(0, 20) * 0.55, 0.55)
	for b in snow.kid_balls:
		var bp: Vector2 = b["pos"]
		var lift := clampf((SnowToss.GROUND - bp.y) / 120.0, 0.0, 1.0)
		canvas.draw_set_transform(VIEW.position + Vector2(bp.x, SnowToss.GROUND + 1), 0.0, Vector2(1.0, 0.4))
		canvas.draw_circle(Vector2.ZERO, 4.0 - 2.0 * lift, Color(0.2, 0.25, 0.45, 0.28 - 0.15 * lift))
		canvas.draw_set_transform(VIEW.position)
		_cell(canvas, 9, bp + Vector2(0, 20) * 0.6, 0.6)
	for p in snow.kid_puffs:
		var age: float = p["t"]
		for i in 6:
			var dir := Vector2.from_angle(TAU * i / 6.0 + 0.5)
			var at: Vector2 = p["pos"] + dir * (16.0 * age * (1.0 - age)) * 2.0 + Vector2(0, 40.0 * age * age)
			canvas.draw_rect(Rect2(at.round(), Vector2(2, 2)), Color(0.95, 0.97, 1.0, 1.0 - age * 2.0))
	if snow.ball.is_empty() and snow.balls_left > 0 and not snow.over:
		_cell(canvas, 9, SnowToss.HAND + Vector2(0, 20))
		for p in snow.preview(5 if snow.charging else 3):
			canvas.draw_rect(Rect2(p.round() - Vector2.ONE, Vector2(2, 2)), Color(1, 1, 1, 0.8))
	if not snow.ball.is_empty():
		_cell(canvas, 9, (snow.ball["pos"] as Vector2) + Vector2(0, 20))
	for p in snow.puffs:
		var age: float = p["t"]
		for i in 10:
			var dir := Vector2.from_angle(TAU * i / 10.0 + 0.3)
			var at: Vector2 = p["pos"] + dir * (30.0 * age * (1.0 - age)) * 2.0 + Vector2(0, 50.0 * age * age)
			canvas.draw_rect(Rect2(at.round(), Vector2(3, 3) if i % 3 == 0 else Vector2(2, 2)), Color(0.95, 0.97, 1.0, 1.0 - age * 2.0))
	for i in snow.balls_left:
		_cell(canvas, 9, Vector2(14 + i * 10, 206))
	_meter(Rect2(12, 12, 84, 7), snow.charge if snow.charging else 0.0, Color(0.95, 0.7, 0.2))
	var gust := snow.wind / SnowToss.WIND_MAX
	var centre := Vector2(200, 15)
	_outlined(Vector2(150, 12), "wind", 9, Color(0.9, 0.94, 1.0), 100)
	var tip := centre + Vector2(gust * 34.0, 6)
	canvas.draw_line(centre + Vector2(0, 6), tip, Color(0.9, 0.95, 1.0), 2.0)
	var head := signf(gust) * -5.0
	canvas.draw_colored_polygon(PackedVector2Array([tip + Vector2(-head * 0.6, 0), tip + Vector2(head, -4), tip + Vector2(head, 4)]), Color(0.9, 0.95, 1.0))

func _draw_pond() -> void:
	canvas.draw_texture(bg["lantern"], Vector2.ZERO)
	var moon := pond.target
	for i in 7:   # the moon lying on the water, broken into wavering rows
		var half := sqrt(maxf(0.0, 1.0 - pow((i - 3) / 3.5, 2.0))) * 15.0
		var wave := roundf(sin(t * 2.4 + i * 1.1) * 2.0)
		canvas.draw_rect(Rect2(moon.x - half + wave, moon.y - 10 + i * 3, half * 2.0, 2), Color(0.93, 0.95, 0.82, 0.8))
	var pulse := 17.0 + sin(t * 3.0) * 1.5
	canvas.draw_set_transform(VIEW.position + moon, 0.0, Vector2(1.25, 0.8))
	canvas.draw_arc(Vector2.ZERO, pulse, 0.0, TAU, 32, Color(0.9, 0.95, 1.0, 0.35), 1.0)
	canvas.draw_set_transform(VIEW.position)
	var order: Array = pond.lanterns + pond.kid_lanterns
	order.sort_custom(func(a: Dictionary, b: Dictionary): return a["pos"].y < b["pos"].y)
	for l in order:
		_lantern(l["pos"], l["vel"], 0.65 if l.has("who") else 1.0)
	for i in LanternFloat.KIDS.size():   # Pip and Wren on the bank, each with a small lantern of their own
		var since := pond.kid_since(i)
		var spot: Vector2 = LanternFloat.KID_SPOTS[i]
		_child(spot, String(LanternFloat.KIDS[i]), 3 if i == 0 else 1, 7 if since >= 0.0 and since < 0.5 else 0, LanternFloat.KID_SCALE)
		if since < 0.0:
			_lantern(spot + Vector2(0, LanternFloat.KID_LAUNCH), Vector2.ZERO, 0.65)
	if pond.lanterns.size() < LanternFloat.COUNT and (pond.lanterns.is_empty() or pond.lanterns[-1]["resting"]):
		var dir := Vector2(sin(pond.aim), -cos(pond.aim))
		for i in range(1, 7):
			var p := LanternFloat.START + dir * (10.0 + i * 8.0 * (1.0 + (pond.charge if pond.charging else 0.0)))
			canvas.draw_rect(Rect2(p.round() - Vector2.ONE, Vector2(2, 2)), Color(1.0, 0.92, 0.65, 0.9 - i * 0.1))
		_lantern(LanternFloat.START, Vector2.ZERO)
	_meter(Rect2(12, 12, 84, 7), pond.charge if pond.charging else 0.0, Color(0.95, 0.7, 0.2))
	_outlined(Vector2(286, 20), "Lanterns %d   %d pts" % [LanternFloat.COUNT - pond.lanterns.size(), pond.score()], 10, Color(0.97, 0.95, 0.88), 100, HORIZONTAL_ALIGNMENT_RIGHT)

func _lantern(at: Vector2, vel: Vector2, sc: float = 1.0) -> void:
	var flicker := 1.0 + 0.1 * sin(t * 9.0 + at.x)
	canvas.draw_circle(at + Vector2(0, -6) * sc, 18.0 * flicker * sc, Color(1.0, 0.65, 0.25, 0.10))
	canvas.draw_circle(at + Vector2(0, -6) * sc, 10.0 * flicker * sc, Color(1.0, 0.72, 0.30, 0.16))
	for i in roundi(5 * sc):   # its broken reflection
		canvas.draw_rect(Rect2(at.x - 5 * sc + i % 2 * 2 + roundf(sin(t * 3.0 + i * 1.7) * 2.0), at.y + 4 * sc + i * 3, roundf((9 - i) * sc), 2), Color(1.0, 0.70, 0.30, 0.55 - i * 0.09))
	var speed := vel.length()
	if speed > 12.0:   # a wake while it still has way on
		var back := -vel / speed
		for side in [-0.5, 0.5]:
			canvas.draw_line(at + back.rotated(side) * 9.0, at + back.rotated(side) * (9.0 + minf(18.0, speed * 0.2)), Color(0.7, 0.85, 0.95, 0.45), 1.0)
	_cell(canvas, 3 if fmod(t * 3.0 + at.y, 1.0) < 0.5 else 4, at + Vector2(0, 7) * sc, sc)
