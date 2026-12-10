class_name WildForageView
extends Node2D
## Today's wild finds on the home meadow (WildForage): a small icon on a soft shadow, a glint so they read from a few
## tiles away, a stalk sway in the wind and a springy lean away from you as you walk up. Walk over one to take it
## (no energy). A child of World; the rules live in WildForage, what is taken today in GameState.forage.

signal found(item: String, at: Vector2)

var player: Node2D
var world: World
var wind := 0.0
var finds: Array = []     # {cell, item, a, v}
var _day := -1
var _t := 0.0
var _tex: Texture2D = load("res://assets/sprites/items.png")
var _icons: Dictionary = DataDB.load_json("item_icons")

func _ready() -> void:
	z_index = -2

func refresh(day: int) -> void:
	_day = day
	if world == null:
		return
	var wet := WeatherMath.rain_for_day(1, day - 1, GameState.clock.season()) >= 0.5
	var spots := WildForage.spots(day, GameState.clock.season(), _open_cells(), world.covered, wet)
	finds = []
	for f in GameState.forage.remaining(day, spots):
		finds.append({"cell": f["cell"], "item": f["item"], "a": 0.0, "v": 0.0})
	queue_redraw()

var _open: Array = []

## Meadow cells with nothing solid on them (the farm stall, the barn, a parked car): checked once against physics.
func _open_cells() -> Array:
	if not _open.is_empty():
		return _open
	var space := get_world_2d().direct_space_state
	var q := PhysicsPointQueryParameters2D.new()
	q.collide_with_areas = false
	var stall := Vector2(world.stall_cell())
	for c in world.forage_cells():
		var clear := true
		for off in [Vector2(16, 20), Vector2(4, 8), Vector2(28, 8), Vector2(4, 30), Vector2(28, 30)]:
			q.position = Vector2(c) * 32.0 + off
			if not space.intersect_point(q, 1).is_empty():
				clear = false
				break
		if clear and stall.distance_to(Vector2(c)) > 2.5:
			_open.append(c)
	return _open

static func spot_px(c: Vector2i) -> Vector2:
	return Vector2(c) * 32.0 + Vector2(16, 20)

func _process(delta: float) -> void:
	_t += delta
	if _day != GameState.clock.day:
		refresh(GameState.clock.day)
	if finds.is_empty() or player == null:
		return
	var walker := player.position
	if walker.distance_to(Vector2(WildForage.CENTER) * 32.0) > (WildForage.RADIUS + 14.0) * 32.0:
		return
	for i in range(finds.size() - 1, -1, -1):
		var f: Dictionary = finds[i]
		var at := spot_px(f["cell"])
		if walker.distance_to(at) < WildForage.REACH:
			var item := String(f["item"])
			if GameState.bag.add(item, 1) == 0:
				GameState.forage.pick(_day, f["cell"])
				finds.remove_at(i)
				found.emit(item, at)
			continue
		var r := WildForage.lean_step(float(f["a"]), float(f["v"]), WildForage.lean_from(at, walker), delta)
		f["a"] = r[0]
		f["v"] = r[1]
	queue_redraw()

func _draw() -> void:
	var frames := maxi(1, _tex.get_width() / 16)
	for f in finds:
		var c: Vector2i = f["cell"]
		var at := spot_px(c)
		draw_set_transform(at, 0.0, Vector2.ONE)
		draw_circle(Vector2(0, 1), 6.0, Color(0.05, 0.08, 0.03, 0.28))   # contact shadow, squashed below
		var rot := float(f["a"]) + WildForage.sway(_t, c, wind)
		draw_set_transform(at, rot, Vector2.ONE)   # pivot at the base: the plant bends at the ground
		var fr := int(_icons.get(String(f["item"]), 0)) % frames
		draw_texture_rect_region(_tex, Rect2(Vector2(-8, -15), Vector2(16, 16)), Rect2(16.0 * fr, 0, 16, 16))
		draw_set_transform(at, 0.0, Vector2.ONE)
		var tw := fposmod(_t * 0.6 + float(c.x * 13 + c.y * 7) * 0.31, 2.4)
		if tw < 0.35:   # a glint so finds read from a few tiles away
			var s := sin(tw / 0.35 * PI) * 3.5
			var g := Vector2(5, -12)
			draw_line(g - Vector2(s, 0), g + Vector2(s, 0), Color(1, 1, 0.9, 0.9), 1.0)
			draw_line(g - Vector2(0, s), g + Vector2(0, s), Color(1, 1, 0.9, 0.9), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
