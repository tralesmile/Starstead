class_name MoonFaunaView
extends RefCounted
## Draws a site's frost hoppers (MoonFauna) with a bounding arc and a soft shadow, moves them each frame, and
## handles feeding (E with cooked food in the bag, creep with Ctrl) and fleece collection.

var view: MoonView
var model: MoonModel
var layer: Node2D
var _tex: Texture2D

func _init(v: MoonView, m: MoonModel) -> void:
	view = v
	model = m

func fauna() -> MoonFauna:
	return model.fauna_here()

func build() -> void:
	layer = null
	if fauna() == null:
		return
	_tex = load("res://assets/sprites/frost_hopper.png")
	layer = view._layer(4, _draw)

func _free(p: Vector2) -> bool:
	var c := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
	return not model.solid(c) and not model.rift(c) and p.y > 40.0

func process(delta: float) -> void:
	var f := fauna()
	if f == null or layer == null:
		return
	for at in f.step(delta, view.local(), _free, view.player.sneaking):
		view.kick(MoonView.ORIGIN + at + Vector2(0, 2), 3, Vector2.ZERO, 8.0)
	layer.queue_redraw()

func _draw() -> void:
	var f := fauna()
	if f == null:
		return
	var order: Array = f.creatures.duplicate()
	order.sort_custom(func(a, b): return a["pos"].y < b["pos"].y)
	for c in order:
		var pos: Vector2 = MoonView.ORIGIN + c["pos"]
		var moving: bool = c["tamed"] and MoonFauna.follow_vel(c["pos"], view.local()) != Vector2.ZERO
		var wild_run: bool = not c["tamed"] and MoonFauna.flee_vec(c["pos"], view.local(), false, MoonFauna.flee_radius(view.player.sneaking)) != Vector2.ZERO
		var hopping: bool = moving or wild_run or (not c["tamed"] and fmod(float(c["phase"]), 3.0) < 1.0)
		var arc := MoonFauna.hop_arc(float(c["phase"])) if hopping else 0.0
		layer.draw_circle(pos + Vector2(0, 2), 8.0 - arc * 2.0, Color(0, 0, 0, 0.28 - arc * 0.1))
		var frame := (2 if c["tamed"] else 0) + (1 if arc > 0.35 else 0)
		var sz := Vector2(24, 20)
		var flip := -1.0 if int(c["face"]) < 0 else 1.0
		layer.draw_texture_rect_region(_tex, Rect2(pos + Vector2(-12, -20.0 - arc * MoonFauna.HOP_HEIGHT), Vector2(sz.x * flip, sz.y)), Rect2(sz.x * frame, 0, sz.x, sz.y))
	# a small fleece badge over a tamed hopper that has grown some
	var day: int = view.model.day
	for i in f.creatures.size():
		if f.fleece_ready(i, day):
			var p: Vector2 = MoonView.ORIGIN + f.creatures[i]["pos"] + Vector2(0, -36)
			layer.draw_circle(p, 4.0, Color(0.9, 0.97, 1.0, 0.9))
			layer.draw_circle(p, 2.0, Color(0.5, 0.8, 1.0))

func _food() -> String:
	for id in MoonFauna.FOODS:
		if GameState.bag.count(id) > 0:
			return id
	return ""

func prompt() -> String:
	var f := fauna()
	if f == null:
		return ""
	var p := view.local()
	var i := f.nearest(p, true)
	if i >= 0 and f.fleece_ready(i, model.day):
		return "{interact}: Collect frost fleece"
	if f.nearest(p, false, true) >= 0:
		return "{interact}: Feed the hopper (hold Ctrl and creep up)" if _food() != "" else "A shy frost hopper: bring cooked food to tame it"
	return ""

func interact() -> bool:
	var f := fauna()
	if f == null:
		return false
	var p := view.local()
	var n := f.collect(p, model.day)
	if n > 0:
		GameState.bag.add(MoonFauna.FLEECE, n)
		view.sound.emit("coin", 0.8, 1.2)
		view.message.emit("Frost fleece x%d" % n)
		return true
	var food := _food()
	if food == "":
		return false
	match f.feed(p, food, view.player.sneaking):
		"tamed":
			GameState.bag.remove(food, 1)
			view.sound.emit("coin", 0.9, 0.7)
			view.message.emit("The hopper nibbles it and trots to your side (%d tamed)" % f.tamed_count())
			return true
		"spooked":
			view.message.emit("It flinches: creep up slowly (hold Ctrl)")
			return true
	return false
