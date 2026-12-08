class_name HomeModuleView
extends CanvasLayer
## Act 5 on screen: grandmother's lantern beside the farmhouse door (lit after dark), the panel where the house is
## refitted as a rocket module (HomeModule), and the module's own menu on other worlds (sleep, chest, kitchen).

signal story_event(name: String)
signal said(msg: String)
signal chest_wanted
signal cook_wanted
signal freight_wanted
signal slept
signal closed
signal sound(name: String, gain: float, pitch: float)

const PANEL := Rect2(150, 84, 340, 184)

var mode := "fit"               # "fit" at the farmhouse, "camp" in the module on another world
var msg := ""
var canvas: Control
var door := Vector2i(-9999, -9999)
var _lamp: Sprite2D
var _light: PointLight2D

func _init() -> void:
	layer = 9
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

## Hangs the lantern on the farmhouse front (hidden until the story brings it home).
func hang(world: Node2D, door_cell: Vector2i) -> void:
	door = door_cell
	_lamp = Sprite2D.new()
	_lamp.texture = load("res://assets/sprites/gran_lantern.png")
	_lamp.position = lantern_base(door_cell)
	_lamp.offset = Vector2(0, -34)
	world.add_child(_lamp)
	_light = PointLight2D.new()
	_light.texture = Lantern.light_texture()
	_light.color = Color(1.0, 0.74, 0.38)
	_light.texture_scale = 1.1
	_light.position = Vector2(2, -30)
	_light.energy = 0.0
	_light.add_to_group("night_lights")
	_lamp.add_child(_light)
	refresh()

## The y-sort base of the lantern: just in front of the wall, right of the door.
static func lantern_base(door_cell: Vector2i) -> Vector2:
	return Vector2(door_cell) * 32.0 + Vector2(38, 3)

func refresh() -> void:
	if _lamp == null:
		return
	_lamp.visible = HomeModule.lantern_hung(GameState.story.done)

## True when the player stands under the lantern (and not in the doorway).
func at_lantern(pos: Vector2) -> bool:
	if _lamp == null or not _lamp.visible:
		return false
	return pos.distance_to(lantern_base(door) + Vector2(6, 14)) < 20.0

func prompt(pos: Vector2) -> String:
	if not at_lantern(pos):
		return ""
	if not GameState.module.fitted:
		return "{interact}: Grandmother's lantern (take the house with you)"
	return "{interact}: Light the lantern for everyone" if ending_ready() else "{interact}: Freight ledger"

## The last step of the story is waiting at the lantern.
func ending_ready() -> bool:
	var a: Dictionary = GameState.story.active()
	return not a.is_empty() and String(a["step"]["id"]) == "starstead_end"

func open(mode_: String) -> void:
	mode = mode_
	msg = ""
	visible = true
	canvas.queue_redraw()

func close() -> void:
	visible = false
	closed.emit()

func fit() -> void:
	var r: Dictionary = GameState.module.fit(GameState.story.done, GameState.bag, GameState.money)
	if r["ok"]:
		GameState.money -= int(r["cost"])
		sound.emit("tree_fall", 0.7, 0.8)
		close()
		said.emit("The farmhouse is fitted into the rocket. It will stand by your lander on every world")
		story_event.emit("module_fit")
		return
	msg = {"materials": "Not enough materials yet", "money": "The shipwrights want $%d" % HomeModule.MONEY, "fitted": "The house already flies with you"}.get(r["why"], "Not yet")
	sound.emit("error", 0.6, 1.0)

func sleep() -> void:
	var got: float = GameState.module.rest(GameState.clock.day)
	if got <= 0.0:
		msg = "You already slept today"
		return
	GameState.energy.value = minf(Energy.MAX, GameState.energy.value + got)
	sound.emit("coin", 0.5, 0.6)
	close()
	GameState.energy.rested = float(GameState.decor.rested_bonus())   # your furniture flies with you
	slept.emit()
	said.emit("You sleep in your own bed under a strange sky (+%d energy, suit refilled)" % int(got))
	story_event.emit("module_rest")

func rows() -> Array:
	return ["Sleep (once a day)", "Home chest", "Kitchen", "Freight ledger"]

func pick(i: int) -> void:
	if mode == "fit":
		if i == 0 and not GameState.module.fitted:
			fit()
		return
	match i:
		0:
			sleep()
		1:
			visible = false
			chest_wanted.emit()
		2:
			visible = false
			cook_wanted.emit()
		3:
			visible = false
			freight_wanted.emit()

static func row_rect(i: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(16, 40 + i * 28), Vector2(PANEL.size.x - 32, 24))

func row_at(p: Vector2) -> int:
	var n := 1 if mode == "fit" else rows().size()
	for i in n:
		var r := row_rect(i) if mode == "camp" else fit_button()
		if r.has_point(p):
			return i
	return -1

static func fit_button() -> Rect2:
	return Rect2(PANEL.position + Vector2(90, 112), Vector2(160, 24))

func handle(e: InputEvent) -> bool:
	if not visible:
		return false
	if e.is_action_pressed("pause") or e.is_action_pressed("inventory") or e.is_action_pressed("interact"):
		close()
		return true
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		var i := row_at(canvas.get_local_mouse_position())
		if i >= 0:
			pick(i)
	elif e is InputEventKey and e.pressed and not e.echo:
		var k := TargetMath.key_slot(e.keycode)
		if k >= 0:
			pick(k)
	canvas.queue_redraw()
	return true

func _process(_d: float) -> void:
	refresh()
	if visible:
		canvas.size = get_viewport().get_visible_rect().size
		canvas.queue_redraw()

func _draw_all() -> void:
	WoodUI.panel(canvas, PANEL, "Take the house with you" if mode == "fit" else "Home, far from home", WoodUI.Trim.NIGHT)
	var x := PANEL.position.x
	var y := PANEL.position.y
	if mode == "fit":
		WoodUI.text(canvas, Vector2(x, y + 44), "Refit the farmhouse as a rocket module: bed, chest and stove.", 10, WoodUI.INK, PANEL.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		var i := 0
		for id in HomeModule.COST:
			var have: int = GameState.bag.count(id)
			var need := int(HomeModule.COST[id])
			var cx := x + 20 + (i % 2) * 156
			var cy := y + 66 + (i / 2) * 18
			WoodUI.text(canvas, Vector2(cx, cy), "%s %d/%d" % [String(id).replace("_", " ").capitalize(), mini(have, need), need], 11, WoodUI.INK if have >= need else WoodUI.BAD, 150)
			i += 1
		var ok: bool = GameState.module.why_not(GameState.story.done, GameState.bag, GameState.money) == ""
		var b := fit_button()
		WoodUI.row(canvas, b, b.has_point(canvas.get_local_mouse_position()), ok)
		WoodUI.text(canvas, b.position + Vector2(0, 16), "1  Fit it ($%d)" % HomeModule.MONEY, 12, WoodUI.INK if ok else WoodUI.INK_SOFT, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	else:
		var names := rows()
		for i in names.size():
			var r := row_rect(i)
			var ok: bool = i != 0 or GameState.module.can_rest(GameState.clock.day)
			WoodUI.row(canvas, r, r.has_point(canvas.get_local_mouse_position()), ok)
			WoodUI.text(canvas, r.position + Vector2(10, 16), "%d  %s" % [i + 1, names[i]], 12, WoodUI.INK if ok else WoodUI.INK_SOFT, r.size.x - 20)
	WoodUI.text(canvas, Vector2(x, y + PANEL.size.y - 18), msg if msg != "" else KeyBinds.fill("{interact} / Esc: back"), 10, WoodUI.BAD if msg != "" else WoodUI.INK_SOFT, PANEL.size.x, HORIZONTAL_ALIGNMENT_CENTER)
