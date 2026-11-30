class_name StreetPropsView
extends Node
## The loose cones, bins and crates of Port Halden (rules in PropPhysics). Each is its own node under the world so
## it sorts with people and cars. Cars send them flying; walking into one shoves it a little.

const FRAME := {"cone": 0, "bin": 2, "crate": 4}
const FEET := Vector2(0, -9)      # the sheet's ground line sits 9 px under its centre
const WAKE := 700.0               # px: further from the player than this nothing is simulated

signal clattered(at: Vector2, kind: String, strength: float)

var player: Node2D
var car: CarView
var states: Array = []
var nodes: Array[Node2D] = []
var _blocked: Dictionary = {}
var hold := false                 # QA (--props-demo): freeze mid-tumble

func setup(world: Node2D, who: Node2D, vehicle: CarView) -> StreetPropsView:
	player = who
	car = vehicle
	_blocked = CityFolk.blocked_cells()
	var tex: Texture2D = load("res://assets/sprites/street_props.png")
	for p in PropPhysics.layout():
		states.append(PropPhysics.rest(p["kind"], p["pos"]))
		var n := Node2D.new()
		var shade := World.make_shadow(16.0) as Node2D
		n.add_child(shade)
		var s := Sprite2D.new()
		s.name = "Body"
		s.texture = tex
		s.hframes = 6
		n.add_child(s)
		n.position = p["pos"]
		world.add_child(n)
		nodes.append(n)
		_show(nodes.size() - 1)
	return self

func is_blocked(at: Vector2) -> bool:
	return _blocked.has(Vector2i((at / 32.0).floor()))

func _physics_process(delta: float) -> void:
	if hold or player == null:
		return
	var half_len := CarBody.HALF_LEN
	var half_wid := CarBody.HALF_WID
	for i in states.size():
		var st: Dictionary = states[i]
		var at: Vector2 = st["pos"]
		var near := player.position.distance_to(at) < WAKE
		if not near and not PropPhysics.moving(st):
			st["idle"] = float(st["idle"]) + delta
			if PropPhysics.may_right(st, player.position):
				states[i] = PropPhysics.rest(st["kind"], st["home"])
				_show(i)
			continue
		var changed := false
		if car != null and car.position.distance_to(at) < 60.0:
			var r := PropPhysics.hit(st, car.position, car.heading, car.vel, half_len, half_wid)
			if r["state"] != st:
				st = r["state"]
				changed = true
			if r["struck"]:
				car.vel *= float(r["car_factor"])
				clattered.emit(st["pos"], st["kind"], float(r["strength"]))
		if car != null and not car.driving and "velocity" in player and (player.velocity as Vector2).length() > 20.0:
			var off: Vector2 = (st["pos"] as Vector2) - player.position
			if off.length() < 11.0 and (player.velocity as Vector2).dot(off) > 0.0:   # a shin against it
				st = st.duplicate()
				st["vel"] = (player.velocity as Vector2) * (0.5 / (0.5 + float(PropPhysics.KINDS[st["kind"]]["mass"])))
				st["idle"] = 0.0
				changed = true
		var was_moving := PropPhysics.moving(st)
		st = PropPhysics.step(st, delta, is_blocked)
		states[i] = st
		if changed or was_moving:
			_show(i)

func _show(i: int) -> void:
	var st: Dictionary = states[i]
	var n := nodes[i]
	n.position = (st["pos"] as Vector2).round()
	var s := n.get_node("Body") as Sprite2D
	var down: bool = st["down"]
	s.frame = int(FRAME[st["kind"]]) + (1 if down else 0)
	s.flip_h = down and cos(float(st["angle"])) < 0.0
	var lift := Vector2(0, -float(st["z"]))
	# tumbling turns the sprite about its own middle; at rest a fallen one lies flat
	s.rotation = float(st["angle"]) if float(st["z"]) > 0.5 else 0.0
	s.position = FEET + lift
