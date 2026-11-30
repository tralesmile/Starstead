class_name StreetPropsView
extends Node
## The loose cones, bins and crates of Port Halden (rules in PropPhysics). Each is its own node under the world so
## it sorts with people and cars. Cars send them flying; walking into one shoves it a little.

const FRAME := {"cone": 0, "bin": 2, "crate": 4}
const FEET := Vector2(0, -9)      # the sheet's ground line sits 9 px under its centre
const WAKE := 700.0               # px: further from the player than this nothing is simulated

signal clattered(at: Vector2, kind: String, strength: float)
signal clinked(strength: float)   # a spilled can bouncing on the pavement

var player: Node2D
var car: CarView
var states: Array = []
var nodes: Array[Node2D] = []
var _blocked: Dictionary = {}
var hold := false                 # QA (--props-demo): freeze mid-tumble
var litter: Dictionary = {}       # bin index -> Array of {bit: LitterMath state, node}, until the bin is righted
var _world: Node2D
var _litter_tex: Texture2D

func setup(world: Node2D, who: Node2D, vehicle: CarView) -> StreetPropsView:
	player = who
	car = vehicle
	_blocked = CityFolk.blocked_cells()
	_world = world
	_litter_tex = load("res://assets/sprites/litter.png")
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
	_step_litter(delta)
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
				_sweep(i)
				_show(i)
			continue
		var changed := false
		if car != null and car.position.distance_to(at) < 60.0:
			var r := PropPhysics.hit(st, car.position, car.heading, car.vel, half_len, half_wid)
			if r["state"] != st:
				st = r["state"]
				changed = true
			if LitterMath.spills(states[i], st):
				_spill(i, st)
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

func obstacles_near(at: Vector2, reach: float = 80.0) -> Array:
	## What walkers have to step round near a point (PropAvoid obstacles).
	var out: Array = []
	for st in states:
		if at.distance_squared_to(st["pos"]) < reach * reach:
			var o := PropAvoid.obstacle(st)
			if not o.is_empty():
				out.append(o)
	return out

func knock(i: int, push: Vector2) -> void:
	## Send prop i over with velocity `push` (--props-demo kicks a bin with it); a bin spills as it would from a car.
	var st: Dictionary = (states[i] as Dictionary).duplicate()
	st.merge({"vel": push, "vz": 70.0, "spin": 9.0, "down": true, "idle": 0.0}, true)
	if LitterMath.spills(states[i], st):
		_spill(i, st)
	states[i] = st
	_show(i)

func litter_count() -> int:
	var n := 0
	for i in litter:
		n += (litter[i] as Array).size()
	return n

func _spill(i: int, st: Dictionary) -> void:
	_sweep(i)
	var list: Array = []
	for b in LitterMath.burst(st["pos"], st["vel"], i * 131 + Engine.get_physics_frames()):
		var n := Node2D.new()
		var s := Sprite2D.new()
		s.name = "Bit"
		s.texture = _litter_tex
		s.hframes = 6
		n.add_child(s)
		_world.add_child(n)
		var e := {"bit": b, "node": n}
		_show_bit(e)
		list.append(e)
	litter[i] = list

func _sweep(i: int) -> void:
	for e in litter.get(i, []):
		(e["node"] as Node2D).queue_free()
	litter.erase(i)

func _step_litter(delta: float) -> void:
	for i in litter:
		for e in litter[i]:
			if not LitterMath.moving(e["bit"]):
				continue
			e["bit"] = LitterMath.step(e["bit"], delta, is_blocked)
			if int(e["bit"]["kind"]) == LitterMath.CAN and float(e["bit"]["clink"]) > 0.0:
				clinked.emit(clampf(float(e["bit"]["clink"]) / 200.0, 0.1, 0.6))
			_show_bit(e)

func _show_bit(e: Dictionary) -> void:
	var b: Dictionary = e["bit"]
	var n: Node2D = e["node"]
	n.position = (b["pos"] as Vector2).round()
	var s := n.get_node("Bit") as Sprite2D
	s.frame = LitterMath.frame(b)
	s.position = Vector2(0, -3.0 - roundf(float(b["z"])))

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
