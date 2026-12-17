class_name ClotheslineView
extends Node2D
## The farmhouse washing line: two posts, a sagging cord and four garments that swing with the day's wind
## (ClotheslineMath). The node sits at the foot of the left post so it sorts with the player.

const SHEET := "res://assets/sprites/washing.png"
const LENGTH := 96.0
const HEIGHT := 34.0
const SAG := 4.0
const XS := [15.0, 37.0, 59.0, 81.0]
const LENGTHS := [17.0, 20.0, 16.0, 13.0]
const SIZE := Vector2(18, 22)

var world: World
var cloths: Array = []      # ClotheslineMath garments
var sprites: Array = []
var shadow_x: Array = [0.0, 0.0, 0.0, 0.0]
var leaf: LeafView
var walker: Node2D
var car: CarView

## Cells the line may stand on: dry open grass with nothing on it.
static func free_cell(c: Vector2i, gen: WorldGen, world_: World, taken: Dictionary) -> bool:
	if c.x < 1 or c.y < 1 or c.x >= WorldGen.SIZE - 1 or c.y >= WorldGen.SIZE - 1 or taken.has(c):
		return false
	return gen.sdf_at(c.x, c.y) >= 2.0 and gen.tile_at(c.x, c.y) < WorldGen.PATH and not (c in gen.trees) and not (c in gen.rocks) \
		and not (c in gen.bushes) and world_.interactables.at(c).is_empty()

static func post_offset(i: int) -> Vector2:
	return Vector2(LENGTH * i, 0)

static func peg(x: float) -> Vector2:
	var k := x / LENGTH
	return Vector2(x, roundf(-HEIGHT + SAG * 4.0 * k * (1.0 - k)))

func setup(world_: World, cell: Vector2i) -> ClotheslineView:
	world = world_
	position = Vector2(cell) * 32.0 + Vector2(16, 24)
	var tex: Texture2D = load(SHEET)
	for i in XS.size():
		cloths.append(ClotheslineMath.garment())
		var s := Sprite2D.new()
		s.texture = tex
		s.region_enabled = true
		s.region_rect = Rect2(SIZE.x * i, 0, SIZE.x, SIZE.y)
		s.centered = false
		s.offset = Vector2(-SIZE.x * 0.5, -2)
		s.position = peg(XS[i])
		add_child(s)
		sprites.append(s)
	for i in 2:
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(6, 6)
		shape.shape = rect
		body.add_child(shape)
		body.position = post_offset(i)
		add_child(body)
		world.clutter.append(position + post_offset(i))
	return self

func _process(dt: float) -> void:
	if walker == null or leaf == null or walker.position.distance_to(position) > 600.0:
		return
	advance(dt)

func advance(dt: float) -> void:
	var wind := leaf.wind()
	var wet := leaf.rain >= 0.2
	var driving := car != null and car.driving
	var vel: Vector2 = car.vel if driving else (walker as CharacterBody2D).velocity
	for i in cloths.size():
		var at: Vector2 = position + Vector2(XS[i], 0)
		var g: Dictionary = cloths[i]
		var feet := walker.position - at
		if driving:
			ClotheslineMath.wake(g, feet.length(), vel, dt)
		elif feet.y > -14.0 and feet.y < 14.0:
			ClotheslineMath.brush(g, -feet.x, vel, dt)
		var rest := ClotheslineMath.target(wind.x, LeafMath.gust(leaf.clock, at, wind), wet)
		ClotheslineMath.step(g, dt, rest, wet, LENGTHS[i])
		var a := float(g["a"]) + ClotheslineMath.flutter(leaf.clock, i * 1.9, wind.length(), wet)
		var s: Sprite2D = sprites[i]
		s.skew = -a
		s.modulate = Color(0.72, 0.74, 0.82) if wet else Color.WHITE
		shadow_x[i] = XS[i] + sin(a) * 10.0
	queue_redraw()

func _draw() -> void:
	var wood := Color(0.55, 0.36, 0.2)
	var dark := Color(0.165, 0.1, 0.063)
	for i in cloths.size():
		draw_rect(Rect2(roundf(shadow_x[i]) - 6, -2, 12, 4), Color(0, 0, 0, 0.16))
	for i in 2:
		var x := LENGTH * i
		draw_rect(Rect2(x - 6, -2, 12, 4), Color(0, 0, 0, 0.22))
		draw_rect(Rect2(x - 3, -HEIGHT - 5, 6, HEIGHT + 6), dark)
		draw_rect(Rect2(x - 2, -HEIGHT - 4, 4, HEIGHT + 4), wood)
		draw_rect(Rect2(x - 2, -HEIGHT - 4, 1, HEIGHT + 4), wood.lightened(0.3))
		draw_rect(Rect2(x - 5, -HEIGHT - 2, 10, 3), dark)
		draw_rect(Rect2(x - 4, -HEIGHT - 1, 8, 1), wood.lightened(0.2))
	var prev := peg(0.0)
	for i in range(1, 13):
		var p := peg(LENGTH * i / 12.0)
		draw_line(prev, p, dark, 1.0)
		prev = p
