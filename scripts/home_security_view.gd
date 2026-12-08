class_name HomeSecurityView
extends Node2D
## Home protection in the world: the guard dog on its chain by each kennel you build, the night thief's visit
## (rules in HomeSecurity) and the boot prints they leave for the morning.

const DOG: Texture2D = preload("res://assets/sprites/farm_dog.png")   # sit, run, run, asleep
const GREET := 130.0   # px: the dog bounds over when you come this close
const PRINT_HOURS := 6.0
const BARK_NEAR := 60.0   # px: full volume this close
const BARK_FAR := 360.0

var m   # the Main node
var _dogs: Dictionary = {}   # kennel cell -> {"node", "sprite", "chain", "pos", "vel", "t"}
var _hash := -1
var _prints: Array = []      # [position, direction]
var _prints_node: Node2D
var _prints_day := -1

func setup(main: Node) -> void:
	m = main
	_prints_node = Node2D.new()
	_prints_node.z_index = -7   # on floors, under everything standing
	_prints_node.draw.connect(_draw_prints)
	m.world.add_child(_prints_node)

func _anchor(cell: Vector2i) -> Vector2:
	return Vector2(cell) * 32.0 + Vector2(16, 31)

func _sync() -> void:
	var placed: Dictionary = GameState.build.placed
	var h := placed.hash()
	if h == _hash:
		return
	_hash = h
	for c in _dogs.keys():
		if String(placed.get(c, "")) != "kennel":
			_dogs[c].node.queue_free()
			_dogs[c].chain.queue_free()
			_dogs.erase(c)
	for c in placed:
		if String(placed[c]) == "kennel" and not _dogs.has(c):
			_add_dog(c)

func _add_dog(c: Vector2i) -> void:
	var node := Node2D.new()
	node.position = _anchor(c) + Vector2(30, 6)
	node.add_child(World.make_shadow(18))
	var s := Sprite2D.new()
	s.texture = DOG
	s.hframes = 4
	s.offset = Vector2(0, -11)
	node.add_child(s)
	var chain := Node2D.new()
	chain.position = _anchor(c) + Vector2(0, 1)
	m.world.add_child(chain)
	m.world.add_child(node)
	var d := {"node": node, "sprite": s, "chain": chain, "pos": node.position, "vel": Vector2.ZERO, "t": 0.0}
	chain.draw.connect(func(): _draw_chain(d))
	_dogs[c] = d

func _draw_chain(d: Dictionary) -> void:
	var chain: Node2D = d.chain
	var collar: Vector2 = d.pos + Vector2(0, -8) - chain.position
	var pts := LeashMath.chain(Vector2(0, -6), collar, LeashMath.LENGTH + 8.0)
	for i in range(1, pts.size()):
		chain.draw_line(pts[i - 1], pts[i], Color(0.13, 0.1, 0.1), 2.0)
		if i % 2 == 0:
			chain.draw_rect(Rect2(pts[i].round() - Vector2(1, 1), Vector2(2, 2)), Color(0.7, 0.72, 0.76))

func _night() -> bool:
	var h := fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0)
	return h >= 22.0 or h < 6.0

func _step_dog(c: Vector2i, d: Dictionary, delta: float) -> void:
	var anchor := _anchor(c)
	var rest := anchor + Vector2(30, 6)
	var goal := rest
	var who: Vector2 = m.player.position
	var greet: bool = not _night() and not m._indoors() and not m.car.driving and who.distance_to(anchor) < GREET
	if greet and not d.get("greeted", false):
		d.greeted = true
		m.sfx_director.play("dog_bark", SfxSynth.distance_gain(who.distance_to(d.pos), BARK_NEAR, BARK_FAR))
	elif who.distance_to(anchor) > GREET * 1.4:   # walk well away before it greets you again
		d.greeted = false
	if greet:
		var away: Vector2 = (d.pos - who).normalized()
		goal = who + away * 20.0
	var r := LeashMath.step(d.pos, d.vel, anchor, goal, delta)
	d.pos = r["pos"]
	d.vel = r["vel"]
	d.t += delta
	if r["yank"]:
		m.ambient.puff(d.pos, 3, 80.0)
	var node: Node2D = d.node
	node.position = d.pos.round()
	var speed: float = (d.vel as Vector2).length()
	var s: Sprite2D = d.sprite
	if speed > 14.0:
		s.frame = 1 + int(d.t * 9.0) % 2
		s.flip_h = d.vel.x < 0.0
		s.offset.y = -11.0 - (1.0 if s.frame == 2 else 0.0)
	else:
		s.frame = 3 if _night() else 0
		s.offset.y = -11.0
		if greet:
			s.flip_h = who.x < d.pos.x
	(d.chain as Node2D).queue_redraw()

## Day end: maybe somebody comes. Returns what happened ({} for a quiet night).
func night(day: int, rng: RandomNumberGenerator = null, forced := false) -> Dictionary:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.seed = day * 977 + 131
	var rules := HomeSecurity.rules()
	var census := HomeSecurity.census(GameState.build.placed, GameState.build.bolts)
	var roll := rng.randf()
	if not forced and not HomeSecurity.visits(rules, day, GameState.thief_day, census["pieces"], roll):
		return {}
	GameState.thief_day = day
	var v := HomeSecurity.visit(rules, census, GameState.money, GameState.farm_shop.stock, rng)
	GameState.money += int(v["reward"]) - int(v["cash"])
	var item_name := ""
	if int(v["n"]) > 0:
		var id: String = v["item"]
		item_name = String(GameState.farm_shop_name(id))
		GameState.farm_shop.stock[id] = int(GameState.farm_shop.stock[id]) - int(v["n"])
		if int(GameState.farm_shop.stock[id]) <= 0:
			GameState.farm_shop.stock.erase(id)
	var text := HomeSecurity.report(v, census, item_name)
	m.rooms.show_banner(text[0], text[1], text[2], 8.0)
	if String(v["by"]) == "dog":
		m.sfx_director.play("dog_bark", 1.0, 0.85)   # deeper: the guard bark
	m.sfx_director.play("thief_sting", 0.8, 1.25 if text[2] else 1.0)   # brighter when they left empty-handed
	_leave_prints(day, rng)
	return v

## Where they came to: a bolted door, else any door, else the strongbox, else any piece.
func _target() -> Vector2i:
	var placed: Dictionary = GameState.build.placed
	var cells := placed.keys()
	cells.sort()
	for c in GameState.build.bolts:
		return c
	for want in ["door", "strongbox"]:
		for c in cells:
			if String(placed[c]) == want:
				return c
	return cells[cells.size() / 2] if not cells.is_empty() else Vector2i.MAX

func _leave_prints(day: int, rng: RandomNumberGenerator) -> void:
	var at := _target()
	if at == Vector2i.MAX:
		return
	var solid := func(c: Vector2i) -> bool:
		return GameState.build.is_solid(c) or GameState.nodes.is_solid(c) or m.world.gen.sdf_at(c.x, c.y) < 0.9
	var step := MatchWalk.seat_cell(at, solid)
	_prints = HomeSecurity.prints(MatchWalk.route(step, rng.randi_range(0, 15), solid))
	_prints_day = day
	_prints_node.queue_redraw()

func _draw_prints() -> void:
	for p in _prints:
		var at: Vector2 = p[0]
		var dir: Vector2 = p[1]
		var ink := Color(0.14, 0.08, 0.04, 0.75)
		_prints_node.draw_line(at - dir * 4.0, at + dir * 0.5, ink, 5.0)       # sole
		_prints_node.draw_line(at + dir * 2.0, at + dir * 4.5, ink, 4.0)   # the heel, a step apart

func _process(delta: float) -> void:
	if m == null:
		return
	_sync()
	for c in _dogs:
		_step_dog(c, _dogs[c], delta)
	if not _prints.is_empty() and (GameState.clock.day != _prints_day or GameState.clock.minutes > PRINT_HOURS * 60.0):
		_prints.clear()
		_prints_node.queue_redraw()
