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

var _sprites: Array = []       # one y-sorted Sprite2D per creature
var _shadows: Node2D
var _back: Sprite2D            # saddle rig: the whole animal behind the rider...
var _front: Sprite2D           # ...and its flank and legs over the rider's
var _ride: StriderRide

func build() -> void:
	layer = null
	_sprites.clear()
	_ride = null
	_back = null
	_front = null
	var f := fauna()
	if f == null:
		return
	var strider := f.species == "strider"
	_tex = load("res://assets/sprites/%s.png" % ("strider" if strider else "frost_hopper"))
	_shadows = view._layer(-11, _draw_shadows)   # above the pen straw (-12)
	for c in f.creatures:
		var s := Sprite2D.new()
		s.texture = _tex
		s.region_enabled = true
		s.offset = Vector2(0, -18) if strider else Vector2(0, -10)
		view._add(s)
		_sprites.append(s)
	layer = view._layer(26, _draw_badges)
	_pen_layer = null
	if model.pen_rect.has_area():
		_pen_tex = load("res://assets/sprites/frost_pen.png")
		_pen_layer = view._layer(-12, _draw_pen)
	_sync()

func riding() -> bool:
	return _ride != null

## Swaps the walker's physics for the animal's and puts the saddle rig on the player.
func mount() -> bool:
	var f := fauna()
	if f == null or riding() or view.buggy.driving or f.mount(view.local()) < 0:
		return false
	var p := view.player
	_ride = StriderRide.new()
	_ride.heading = Vector2.LEFT if int(f.creatures[f.ridden]["face"]) < 0 else Vector2.RIGHT
	view.walk = _ride
	p.lunar = _ride
	p.move_v = Vector2.ZERO
	_back = _rig_part(Rect2(0, 0, 48, 40), -18.0)
	p.add_child(_back)
	p.move_child(_back, p.sprite.get_index())
	_front = _rig_part(Rect2(0, 20, 48, 20), -8.0)
	p.add_child(_front)
	p.move_child(_front, p.sprite.get_index() + 1)
	_sync()
	view.sound.emit("step_wood", 0.9, 0.8)
	return true

func _rig_part(region: Rect2, y: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = _tex
	s.region_enabled = true
	s.region_rect = region
	s.position.y = y
	return s

func dismount() -> bool:
	if not riding():
		return false
	var f := fauna()
	var p := view.player
	if f != null:
		var at := view.local() + Vector2(-26 if _ride.heading.x >= 0.0 else 26, 0)
		f.dismount(at if _free(at) else view.local())
	_ride = null
	for s in [_back, _front]:
		if is_instance_valid(s):
			s.queue_free()
	_back = null
	_front = null
	view.walk = MoonWalk.new()
	p.lunar = view.walk
	p.hop_h = 0.0
	p.move_v = Vector2.ZERO
	_sync()
	return true

## Leaving the site: climb down first so the player gets their own legs back.
func leave() -> void:
	dismount()
	_sprites.clear()
	layer = null

func _free(p: Vector2) -> bool:
	var c := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
	return not model.solid(c) and not model.rift(c) and p.y > 40.0

func process(delta: float) -> void:
	var f := fauna()
	if f == null or layer == null:
		return
	for at in f.step(delta, view.local(), _free, view.player.sneaking, model.pen_px()):
		view.kick(MoonView.ORIGIN + at + Vector2(0, 2), 3, Vector2.ZERO, 8.0)
	if riding():
		var p := view.player
		if _ride.footfall:
			view.kick(p.position + Vector2(0, 2), 5, p.move_v, 18.0)
			view.sound.emit("step_wood", 0.45, 0.7)
		if _ride.skidding:
			view.kick(p.position + _ride.heading * 14.0, 4, p.move_v, 30.0)
	_sync()
	_shadows.queue_redraw()
	layer.queue_redraw()
	if _pen_layer != null:
		_pen_layer.queue_redraw()

## Frame of a creature in its sheet (strider: stand, stride A, stride B; +3 once saddled).
static func strider_frame(tamed: bool, moving: bool, cycle: float) -> int:
	var base := 3 if tamed else 0
	return base + (1 + int(fposmod(cycle, 1.0) * 2.0) if moving else 0)

func _sync() -> void:
	var f := fauna()
	if f == null:
		return
	var strider := f.species == "strider"
	for i in mini(_sprites.size(), f.creatures.size()):
		var c: Dictionary = f.creatures[i]
		var s: Sprite2D = _sprites[i]
		s.visible = i != f.ridden
		s.position = (MoonView.ORIGIN + c["pos"]).round()
		s.flip_h = int(c["face"]) < 0
		var moving: bool = c.get("moving", false)
		if strider:
			s.region_rect = Rect2(48 * strider_frame(c["tamed"], moving, float(c["phase"]) / MoonFauna.HOP_PERIOD * 0.5), 0, 48, 40)
		else:
			var arc := MoonFauna.hop_arc(float(c["phase"])) if moving else 0.0
			s.offset.y = -10.0 - arc * MoonFauna.HOP_HEIGHT
			s.region_rect = Rect2(24 * ((2 if c["tamed"] else 0) + (1 if arc > 0.35 else 0)), 0, 24, 20)
	if riding() and is_instance_valid(_back):
		var p := view.player
		if absf(_ride.heading.x) > 0.25:
			f.creatures[f.ridden]["face"] = 1 if _ride.heading.x > 0.0 else -1
		var view_dir := StriderRide.ride_view(_ride.heading)
		var left := view_dir == 0 and int(f.creatures[f.ridden]["face"]) < 0
		var fr := strider_frame(true, p.move_v.length() > 10.0 or _ride.airborne, _ride.stride) + 3 * view_dir
		var lift := _ride.height() - StriderRide.SEAT
		var x := 0.0
		if view_dir == 0:
			x = -2.0 if left else 2.0   # the saddle dip sits over the rider
		_back.region_rect.position.x = 48.0 * fr
		_front.region_rect.position.x = 48.0 * fr
		_back.position = Vector2(x, -18.0 - lift).round()
		_front.position = Vector2(x, -8.0 - lift).round()
		_back.flip_h = left
		_front.flip_h = left
		if p.tool_t <= 0.0:   # sitting still in the saddle, not walking
			if view_dir != 0:   # sit facing the way the animal does
				p.facing = PlayerMath.Facing.DOWN if view_dir == 1 else PlayerMath.Facing.UP
			p.sprite.frame = p.facing * PlayerMath.SHEET_COLS
			p.held.visible = false

func _draw_shadows() -> void:
	var f := fauna()
	if f == null:
		return
	var rx := 14.0 if f.species == "strider" else 8.0
	for i in f.creatures.size():
		var at: Vector2 = view.player.position if i == f.ridden else MoonView.ORIGIN + f.creatures[i]["pos"]
		_shadows.draw_set_transform(at.round() + Vector2(0, 1), 0.0, Vector2(1.0, 0.4))
		_shadows.draw_circle(Vector2.ZERO, rx, Color(0, 0, 0, 0.3))
	_shadows.draw_set_transform(Vector2.ZERO)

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

## A small badge over a tamed animal that has fleece or a plume to give.
func _draw_badges() -> void:
	var f := fauna()
	if f == null:
		return
	var up := -46.0 if f.species == "strider" else -30.0
	for i in f.creatures.size():
		if i != f.ridden and f.fleece_ready(i, view.model.day):
			var p: Vector2 = MoonView.ORIGIN + f.creatures[i]["pos"] + Vector2(0, up)
			layer.draw_circle(p, 4.0, Color(0.9, 0.97, 1.0, 0.9))
			layer.draw_circle(p, 2.0, Color(1.0, 0.55, 0.35) if f.species == "strider" else Color(0.5, 0.8, 1.0))

func _food() -> String:
	for id in fauna().spec()["foods"]:
		if GameState.bag.count(id) > 0:
			return id
	return ""

func _pen_center() -> Vector2:
	return model.pen_px().get_center()

## A tamed riding animal within reach, closer than any wild one.
func _saddle_near() -> bool:
	var f := fauna()
	if not bool(f.spec()["ride"]):
		return false
	var p := view.local()
	var i := f.nearest(p, true)
	if i < 0:
		return false
	var w := f.nearest(p, false, true)
	return w < 0 or _food() == "" or (f.creatures[i]["pos"] as Vector2).distance_to(p) <= (f.creatures[w]["pos"] as Vector2).distance_to(p)

## Pen gate in reach. A riding animal beside you takes the E key unless you stand at the gate itself.
func _at_pen(p: Vector2) -> bool:
	if not model.pen_rect.has_area():
		return false
	if not bool(fauna().spec()["ride"]) or fauna().nearest(p, true) < 0:
		return true
	var gate := Vector2(_pen_center().x, model.pen_px().end.y)
	return p.distance_to(gate) < 40.0

## Last resort for E: call a mount that has been left behind.
func whistle() -> bool:
	var f := fauna()
	if f == null or f.whistle(view.local()) < 0:
		return false
	view.sound.emit("reel_click", 0.9, 2.2)
	view.message.emit("You whistle: a strider comes at a run")
	return true

func can_whistle() -> bool:
	var f := fauna()
	if f == null or f.ridden >= 0 or not bool(f.spec()["ride"]):
		return false
	var p := view.local()
	return f.creatures.any(func(c): return c["tamed"] and not c["penned"] and (c["pos"] as Vector2).distance_to(p) > 200.0)

func prompt() -> String:
	var f := fauna()
	if f == null:
		return ""
	if riding():
		return "{interact}: Climb down    Shift: Gallop    Space: Spring"
	var p := view.local()
	var sp := f.spec()
	var i := f.nearest(p, true)
	if i >= 0 and f.fleece_ready(i, model.day):
		return "{interact}: Collect %s" % ("a strider plume" if f.species == "strider" else "frost fleece")
	if _at_pen(p) and p.distance_to(_pen_center()) <= MoonFauna.PEN_REACH + 80.0:
		if f.tamed_count() > f.penned_count():
			return "{interact}: Call tamed %ss into the pen" % sp["name"]
		if f.penned_count() > 0:
			return "{interact}: Let the %ss out of the pen" % sp["name"]
	if _saddle_near():
		return "{interact}: Ride the strider"
	if f.nearest(p, false, true) >= 0:
		if _food() != "":
			return "{interact}: Feed the %s (hold Ctrl and creep up)" % sp["name"]
		return "A wary %s: bring %s to tame it" % [sp["full"], "meat" if f.species == "strider" else "cooked food"]
	return ""

func interact() -> bool:
	var f := fauna()
	if f == null:
		return false
	if riding():
		return dismount()
	var p := view.local()
	var n := f.collect(p, model.day)
	if n > 0:
		var product: String = f.spec()["product"]
		GameState.bag.add(product, n)
		view.sound.emit("coin", 0.8, 1.2)
		view.message.emit("%s x%d" % [product.replace("_", " ").capitalize(), n])
		return true
	if _at_pen(p):
		match f.toggle_pen(p, model.pen_px(), model.day):
			"penned":
				view.sound.emit("coin", 0.9, 0.9)
				view.message.emit("%d %s%s settle in the warm straw: %ss keep growing up to %d days" % [f.penned_count(), f.spec()["name"], "" if f.penned_count() == 1 else "s", "plume" if f.species == "strider" else "fleece", MoonFauna.PEN_STOCK])
				return true
			"released":
				view.message.emit("The %ss file out after you" % f.spec()["name"])
				return true
	if _saddle_near():
		return mount()
	var food := _food()
	if food == "":
		return false
	match f.feed(p, food, view.player.sneaking):
		"tamed":
			GameState.bag.remove(food, 1)
			view.sound.emit("coin", 0.9, 0.7)
			view.message.emit("The %s takes it and trots to your side (%d tamed)" % [f.spec()["name"], f.tamed_count()])
			return true
		"spooked":
			view.message.emit("It flinches: creep up slowly (hold Ctrl)")
			return true
	return false
