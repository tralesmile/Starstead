class_name MoonFaunaView
extends RefCounted
## Draws a site's frost hoppers (MoonFauna) with a bounding arc and a soft shadow, moves them each frame, and
## handles feeding (E with cooked food in the bag, creep with Ctrl) and fleece collection.

var view: MoonView
var model: MoonModel
var layer: Node2D
var _tex: Texture2D
var _pen_tex: Texture2D
var _pen_layer: Node2D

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
	_pen_layer = null
	if model.pen_rect.has_area():
		_pen_tex = load("res://assets/sprites/frost_pen.png")
		_pen_layer = view._layer(-12, _draw_pen)

func _free(p: Vector2) -> bool:
	var c := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
	return not model.solid(c) and not model.rift(c) and p.y > 40.0

func process(delta: float) -> void:
	var f := fauna()
	if f == null or layer == null:
		return
	for at in f.step(delta, view.local(), _free, view.player.sneaking, model.pen_px()):
		view.kick(MoonView.ORIGIN + at + Vector2(0, 2), 3, Vector2.ZERO, 8.0)
	layer.queue_redraw()
	if _pen_layer != null:
		_pen_layer.queue_redraw()

## Straw floor, two-bar rails with corner posts and a heat lamp that glows warm on the ice.
func _draw_pen() -> void:
	var r := model.pen_rect
	var o := MoonView.ORIGIN
	var occupied := fauna() != null and fauna().penned_count() > 0
	for cy in r.size.y:
		for cx in r.size.x:
			_pen_layer.draw_texture_rect_region(_pen_tex, Rect2(o + Vector2(r.position + Vector2i(cx, cy)) * 32.0, Vector2(32, 32)), Rect2(0, 0, 32, 32))
	var warm := Color(1.0, 0.72, 0.38, 0.16 if occupied else 0.09)
	var mid := o + (Vector2(r.position) + Vector2(r.size) * 0.5) * 32.0
	for k in 4:
		_pen_layer.draw_circle(mid, 120.0 - k * 26.0, Color(warm.r, warm.g, warm.b, warm.a * 0.5))
	for cx in r.size.x:
		for edge in [0, r.size.y]:
			if edge == r.size.y and cx == r.size.x / 2:
				continue   # the gate gap on the south side
			var p := o + Vector2(r.position.x + cx, r.position.y + edge) * 32.0
			_pen_layer.draw_texture_rect_region(_pen_tex, Rect2(p + Vector2(0, -16), Vector2(32, 32)), Rect2(32, 0, 32, 32))
	for cy in range(1, r.size.y):
		for edge in [0, r.size.x]:
			var p := o + Vector2(r.position.x + edge, r.position.y + cy) * 32.0
			_pen_layer.draw_texture_rect_region(_pen_tex, Rect2(p + Vector2(-16, -16), Vector2(32, 32)), Rect2(32, 0, 32, 32))
	for corner in [Vector2i(0, 0), Vector2i(r.size.x, 0), Vector2i(0, r.size.y), Vector2i(r.size.x, r.size.y), Vector2i(r.size.x / 2, r.size.y), Vector2i(r.size.x / 2 + 1, r.size.y)]:
		var p := o + Vector2(r.position + corner) * 32.0
		_pen_layer.draw_texture_rect_region(_pen_tex, Rect2(p + Vector2(-16, -26), Vector2(32, 32)), Rect2(64, 0, 32, 32))
	var lamp := o + Vector2(r.position.x + r.size.x - 1, r.position.y + 1) * 32.0 + Vector2(0, 8)
	_pen_layer.draw_texture_rect_region(_pen_tex, Rect2(lamp + Vector2(-16, -26), Vector2(32, 32)), Rect2(96, 0, 32, 32))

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

func _pen_center() -> Vector2:
	return model.pen_px().get_center()

func prompt() -> String:
	var f := fauna()
	if f == null:
		return ""
	var p := view.local()
	var i := f.nearest(p, true)
	if i >= 0 and f.fleece_ready(i, model.day):
		return "{interact}: Collect frost fleece"
	if model.pen_rect.has_area() and p.distance_to(_pen_center()) <= MoonFauna.PEN_REACH + 80.0:
		if f.tamed_count() > f.penned_count():
			return "{interact}: Call tamed hoppers into the pen"
		if f.penned_count() > 0:
			return "{interact}: Let the hoppers out of the pen"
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
	if model.pen_rect.has_area():
		match f.toggle_pen(p, model.pen_px(), model.day):
			"penned":
				view.sound.emit("coin", 0.9, 0.9)
				view.message.emit("%d hopper%s settle in the warm straw: fleece keeps growing up to %d days" % [f.penned_count(), "" if f.penned_count() == 1 else "s", MoonFauna.PEN_STOCK])
				return true
			"released":
				view.message.emit("The hoppers hop out after you")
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
