class_name RaceView
extends Node2D
## Time-trial race against a rival driver: press R while driving to start a lap around a ring
## of checkpoints near the start. Place pays prize money; best time is remembered.

signal message(msg: String)

const N_CP := 6
const RING := 300.0
var car: CarView
var world: World
var gen: WorldGen
var model: RaceModel
var laps := 1                       # L cycles 1-3 before the start
var rivals := {"rival": {"pos": Vector2.ZERO, "speed": 125.0}, "rival2": {"pos": Vector2.ZERO, "speed": 108.0}}
var running := false
var circuit := false                # racing on the Halden circuit (licence needed, prize x3)
var t := 0.0
var label: Label
var split_label: Label               # +/- gap to your best lap, shown for a moment after each checkpoint
var split_t := 0.0
var _split_cp := -1
var start_view: RaceStartView
var grid_t := 0.0                   # seconds since the grid formed
var press_t := -1.0                 # when you first floored it (grid time)
var launch := {}
var launch_pending := false
var markers: Array = []
var gate_nodes: Array[Node2D] = []
var gates: Array = []               # start line centres (px): the circuit line and the homestead track line
var rival_nodes: Dictionary = {}
const RIVAL_TINT := {"rival": Color(0.24, 0.46, 0.86), "rival2": Color(0.97, 0.79, 0.20)}

func setup(c: CarView, w: World, g: WorldGen, hud: Node) -> void:
	car = c
	world = w
	gen = g
	label = Label.new()
	label.position = Vector2(250, 6)
	label.add_theme_color_override("font_color", Color(1.0, 0.9, 0.3))
	label.add_theme_constant_override("outline_size", 4)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	TextPlate.attach(label)
	var layer := CanvasLayer.new()
	layer.layer = 6
	layer.add_child(label)
	split_label = Label.new()
	split_label.position = Vector2(250, 26)
	split_label.add_theme_font_size_override("font_size", 18)
	split_label.add_theme_constant_override("outline_size", 4)
	split_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	TextPlate.attach(split_label)
	layer.add_child(split_label)
	start_view = RaceStartView.new()
	layer.add_child(start_view)
	hud.add_child(layer)

func _drivable(c: Vector2i) -> bool:
	return gen.sdf_at(c.x, c.y) >= 2.0 and not (c in gen.trees) and not (c in gen.rocks) and not (c in gen.bushes)

func add_gate(pos: Vector2, vertical: bool = false, draw: bool = true) -> void:
	gates.append(pos)
	if not draw:
		return
	var g := Node2D.new()
	g.position = pos
	g.z_index = -8
	g.set_script(load("res://scripts/start_gate_view.gd"))
	g.vertical = vertical
	g.visible = false   # shown while driving (a walking new player took it for something to do on foot)
	gate_nodes.append(g)
	world.add_child(g)

## The painted start strips matter only from a driver's seat.
func _show_gates(on: bool) -> void:
	for g in gate_nodes:
		g.visible = on

func at_gate() -> bool:
	return RaceModel.gate_near(car.position, gates) >= 0

func start() -> void:
	if not at_gate():
		message.emit(KeyBinds.fill("Drive to a start line (chequered strip; the circuit is on the {map} map)"))
		return
	_clear_markers()
	var cell := Vector2i(floori(car.position.x / 32.0), floori(car.position.y / 32.0))
	circuit = CircuitModel.on_circuit(cell)
	if circuit and not GameState.licence:
		message.emit("Buy the circuit licence ($%d) at the pit office first" % CircuitModel.LICENCE_PRICE)
		return
	var cps: Array
	if circuit:
		cps = CircuitModel.checkpoints()
		car.position = CircuitModel.grid_slots(0)
		car.heading = PI
		car.vel = Vector2.ZERO
	else:
		cps = RaceModel.ring_checkpoints(car.position, RING, N_CP, _drivable)
	model = RaceModel.new(cps, laps, 34.0)
	model.add_racer("you")
	var k := 0
	for id in rivals:
		model.add_racer(id)
		rivals[id]["pos"] = CircuitModel.grid_slots(k + 1) if circuit else car.position + Vector2(0, 38 + 34 * k)
		var rn := Node2D.new()
		var rs := CarSprite.new()
		rs.set_paint(RIVAL_TINT.get(id, Color.WHITE))
		rn.add_child(rs)
		rn.add_child(_make_brake_lights(rn))
		rivals[id].erase("moved")
		rivals[id]["mult"] = 1.0
		rn.position = rivals[id]["pos"]
		world.add_child(rn)
		rival_nodes[id] = rn
		k += 1
	t = 0.0
	grid_t = 0.0
	press_t = -1.0
	launch = {}
	launch_pending = false
	car.hold = true
	car.launch_mult = 1.0
	running = true
	for p in cps:
		var m := ColorRect.new()
		m.size = Vector2(12, 12)
		m.position = p - Vector2(6, 6)
		m.color = Color(1, 1, 1, 0.5)
		m.z_index = -2
		world.add_child(m)
		markers.append(m)
	message.emit("Race! %d lap%s - hit the checkpoints in order" % [laps, "s" if laps > 1 else ""])

## Two tail-light pixels at the rear of a rival (the node faces +x); they glow with a small additive bloom while braking.
func _make_brake_lights(rn: Node2D) -> Node2D:
	var bl := Node2D.new()
	bl.z_index = 1
	var glow := {"v": 0.0}
	bl.draw.connect(func():
		var g: float = glow["v"]
		if g <= 0.02:
			return   # lamps only show while braking
		for y in [-7.0, 7.0]:
			bl.draw_rect(Rect2(-27, y - 1.0, 2, 2), Color(0.55, 0.05, 0.05).lerp(Color(1.0, 0.18, 0.12), g))
			bl.draw_circle(Vector2(-26, y), 3.0, Color(1.0, 0.1, 0.05, 0.35 * g))
			bl.draw_circle(Vector2(-26, y), 1.5, Color(1.0, 0.35, 0.2, 0.5 * g)))
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	bl.material = mat
	bl.set_meta("glow", glow)
	rn.set_meta("lights", bl)
	return bl

func _update_brake_lights(rn: Node2D, delta: float) -> void:
	var bl: Node2D = rn.get_meta("lights")
	var glow: Dictionary = bl.get_meta("glow")
	var target := 1.0 if rn.get_meta("brake", false) else 0.0
	var nv := move_toward(float(glow["v"]), target, delta * 8.0)
	if nv != glow["v"]:
		glow["v"] = nv
		bl.queue_redraw()

func _clear_markers() -> void:
	for id in rival_nodes:
		(rival_nodes[id] as Node).queue_free()
	rival_nodes.clear()
	for m in markers:
		m.queue_free()
	markers.clear()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and car.driving and not running:
		if e.keycode == KEY_R:
			start()
		elif e.keycode == KEY_L:
			laps = laps % 3 + 1
			message.emit("Race length: %d lap%s" % [laps, "s" if laps > 1 else ""])

func _process(delta: float) -> void:
	_show_gates(car.driving or running)
	if not running:
		if not car.driving:
			label.text = ""
		elif at_gate():
			label.text = "R: start race (%d lap%s, L: change)" % [laps, "s" if laps > 1 else ""]
		else:
			label.text = KeyBinds.fill("Race: drive to a start line ({map} map)")
		return
	if car.hold:
		grid_t += delta
		start_view.t = grid_t
		if press_t < 0.0 and -Input.get_axis("move_up", "move_down") > 0.5:
			press_t = grid_t
		if RaceStart.is_go(grid_t):
			car.hold = false
			if press_t >= 0.0:   # floored it before green
				_set_launch(RaceStart.reaction(press_t))
			else:
				launch = {"mult": 1.0, "secs": 0.0, "label": ""}
				launch_pending = true
		else:
			label.text = "Get ready..."
			return
	else:
		start_view.t = grid_t
		grid_t += delta
		if launch_pending and -Input.get_axis("move_up", "move_down") > 0.5:
			launch_pending = false
			_set_launch(RaceStart.reaction(grid_t))
		car.launch_mult = RaceStart.mult_at(launch, grid_t - RaceStart.GO_T)
	t += delta
	model.update("you", car.position, t)
	var ycp := int(model.racers["you"]["cp"]) + int(model.racers["you"]["lap"]) * model.checkpoints.size()
	if ycp != _split_cp:
		_split_cp = ycp
		var dtxt := RaceModel.delta_text(model.split_delta("you"))
		if dtxt != "":
			split_label.text = dtxt
			split_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.5) if model.split_delta("you") <= 0.0 else Color(1.0, 0.4, 0.35))
			split_t = 2.5
	split_t = maxf(0.0, split_t - delta)
	split_label.modulate.a = clampf(split_t / 0.8, 0.0, 1.0)
	for id in rivals:
		if t < RaceStart.rival_delay(rival_nodes.keys().find(id)):
			continue
		var rcp: int = model.racers[id]["cp"]
		var rn2: Node2D = rival_nodes[id]
		var to_cp: Vector2 = model.checkpoints[rcp] - rivals[id]["pos"]
		var want_mult := RaceModel.corner_mult(Vector2.from_angle(rn2.rotation), to_cp) if rivals[id].has("moved") else 1.0
		var cur_mult: float = lerpf(float(rivals[id].get("mult", 1.0)), want_mult, clampf(6.0 * delta, 0.0, 1.0))   # eased, never snaps
		rivals[id]["mult"] = cur_mult
		rivals[id]["moved"] = true
		rn2.set_meta("brake", RaceModel.braking(cur_mult))
		rivals[id]["pos"] = RaceModel.ai_step(rivals[id]["pos"], model.checkpoints[rcp], float(rivals[id]["speed"]) * cur_mult, delta)
		model.update(id, rivals[id]["pos"], t)
		var dv: Vector2 = rivals[id]["pos"] - rn2.position
		if dv.length() > 0.1:
			rn2.rotation = dv.angle()
		rn2.position = rivals[id]["pos"]
		_update_brake_lights(rn2, delta)
	var best_slip := 1.0
	for id2 in rivals:
		var rn3: Node2D = rival_nodes[id2]
		best_slip = maxf(best_slip, VehicleMath.slipstream(car.position, car.heading, rn3.position, rn3.rotation))
	car.slip = best_slip
	for i in markers.size():
		var next: int = model.racers["you"]["cp"]
		(markers[i] as ColorRect).color = Color(1, 0.9, 0.2, 0.9) if i == next else Color(1, 1, 1, 0.4)
	label.text = "RACE lap %d/%d cp %d/%d  %.1fs  place %d/%d" % [mini(int(model.racers["you"]["lap"]) + 1, laps), laps, int(model.racers["you"]["cp"]) + 1, model.checkpoints.size(), t, model.place("you"), model.racers.size()]
	if model.is_finished("you") or t > 60.0 + 60.0 * laps:
		_finish()

func _set_launch(react: float) -> void:
	launch = RaceStart.launch(react)
	if str(launch["label"]) != "":
		start_view.show_banner(str(launch["label"]))

func _finish() -> void:
	running = false
	split_t = 0.0
	split_label.modulate.a = 0.0
	_split_cp = -1
	car.hold = false
	car.launch_mult = 1.0
	start_view.t = -1.0
	car.slip = 1.0
	var place := model.place("you") if model.is_finished("you") else 0
	var prize := model.payout_for_place(place) * laps * (CircuitModel.PRIZE_MULT if circuit else 1)
	GameState.money += prize
	var key := ("c" if circuit else "") + str(laps)
	var best_prev := float(GameState.race_best.get(key, -1.0))
	var best := model.is_finished("you") and (best_prev < 0.0 or t < best_prev)
	if best:
		GameState.race_best[key] = t
	start_view.show_banner(RaceStart.finish_banner(place))
	var nconf := RaceStart.confetti_count(place)
	if nconf > 0:
		var cf := CPUParticles2D.new()
		cf.position = car.position + Vector2(0, -14)
		cf.amount = nconf
		cf.one_shot = true
		cf.explosiveness = 0.95
		cf.lifetime = 1.6
		cf.direction = Vector2(0, -1)
		cf.spread = 70.0
		cf.initial_velocity_min = 70.0
		cf.initial_velocity_max = 130.0
		cf.gravity = Vector2(0, 160)
		cf.scale_amount_min = 1.5
		cf.scale_amount_max = 2.5
		cf.angular_velocity_min = -300.0
		cf.angular_velocity_max = 300.0
		var grad := Gradient.new()
		grad.colors = PackedColorArray([Color(1, 0.85, 0.2), Color(0.3, 0.8, 1), Color(1, 0.4, 0.5), Color(0.5, 1, 0.5)])
		grad.offsets = PackedFloat32Array([0.0, 0.33, 0.66, 1.0])
		grad.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		cf.color_initial_ramp = grad
		cf.z_index = 20
		world.add_child(cf)
		cf.emitting = true
		get_tree().create_timer(2.5).timeout.connect(cf.queue_free)
	if place == 1:
		GameState.bump("race_wins")
	if place == 0:
		message.emit("Race lost - out of time")
	else:
		message.emit("Place %d of %d! +$%d  %.1fs%s" % [place, model.racers.size(), prize, t, "  NEW BEST (%d lap)" % laps if best else ""])
	_clear_markers()
