class_name CrossCountryView
extends Node2D
## The meadow cross-country in the world: gate flags, rail fences, three riders, countdown and result.
## Rules are in CrossCountry and HopMath; the mount and its hop belong to AnimalView.

signal message(msg: String)
signal sound(name: String)

var world: Node2D
var player: Player
var animals: AnimalView
var running := false
var countdown := 0.0
var t := 0.0
var next_gate := 0
var riders: Array = []
var paid := false
var autopilot := false          # --xc-demo
var lap_len := 0.0
var _flags: Array[Sprite2D] = []
var _rails: Array = []          # per fence: its y-sorted pieces
var _rider_nodes: Array = []
var _knocked: Dictionary = {}   # fence -> seconds its top rail stays down
var _prev := Vector2.ZERO
var _anim := 0.0
var _label: Label

func setup(w: Node2D, p: Player, a: AnimalView, hud: Node) -> void:
	world = w
	player = p
	animals = a
	lap_len = CrossCountry.lap_length()
	var flag_tex: Texture2D = load("res://assets/sprites/xc_flags.png")
	for i in CrossCountry.GATES:
		var f := (float(i + 1) / CrossCountry.GATES)
		var across := CrossCountry.tangent(f).orthogonal() * (CrossCountry.GATE_R - 16.0)
		for side in [-1.0, 1.0]:
			var s := Sprite2D.new()
			s.texture = flag_tex
			s.hframes = 6
			s.offset = Vector2(0, -14)
			s.position = CrossCountry.gate_pos(i) + across * side
			s.set_meta("gate", i)
			world.add_child(s)
			_flags.append(s)
	for k in CrossCountry.FENCE_AT.size():
		_rails.append(_build_fence(k))
	_label = Label.new()
	_label.position = Vector2(196, 40)
	_label.size = Vector2(248, 20)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.55))
	_label.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.04))
	_label.add_theme_constant_override("outline_size", 4)
	var layer := CanvasLayer.new()
	layer.layer = 6
	layer.add_child(_label)
	hud.add_child(layer)

## A fence is built post to post so each piece y-sorts against the rider on its own.
func _build_fence(k: int) -> Array:
	var ends := CrossCountry.fence(k)
	if ends[0].y > ends[1].y:
		ends.reverse()
	var n := 5
	var pieces: Array = []
	var post_tex: Texture2D = load("res://assets/sprites/xc_post.png")
	for i in n + 1:
		var a := ends[0].lerp(ends[1], float(i) / n)
		var holder := Node2D.new()
		holder.position = a
		world.add_child(holder)
		if i < n:
			var rail := Node2D.new()
			var d := ends[0].lerp(ends[1], float(i + 1) / n) - a
			holder.position = a + Vector2(0, maxf(d.y * 0.5, 0.0))
			rail.position = a - holder.position
			rail.set_meta("to", d)
			rail.set_meta("down", false)
			rail.draw.connect(_draw_rail.bind(rail))
			holder.add_child(rail)
			holder.set_meta("rail", rail)
		var post := Sprite2D.new()
		post.texture = post_tex
		post.offset = Vector2(0, -9)
		post.position = a - holder.position
		holder.add_child(post)
		pieces.append(holder)
	return pieces

func _draw_rail(rail: Node2D) -> void:
	var d: Vector2 = rail.get_meta("to")
	var down: bool = rail.get_meta("down")
	rail.draw_line(Vector2(0, 2), d + Vector2(0, 2), Color(0, 0, 0, 0.2), 3.0)   # shadow on the grass
	var heights := [-7.0, -13.0]
	for j in 2:
		var h: float = heights[j]
		var a := Vector2(0, h)
		var b := d + Vector2(0, h)
		if down and j == 1:   # the clipped top rail hangs with one end in the grass
			b = d + Vector2(7, 1)
		rail.draw_line(a, b, Color(0.18, 0.12, 0.09), 5.0)
		rail.draw_line(a, b, Color(0.62, 0.43, 0.25), 3.0)
		rail.draw_line(a + Vector2(-0.5, -1), b + Vector2(-0.5, -1), Color(0.85, 0.66, 0.42), 1.0)

func _set_down(k: int, down: bool) -> void:
	for h in _rails[k]:
		if h.has_meta("rail"):
			var r: Node2D = h.get_meta("rail")
			# only the middle piece breaks
			var is_mid: bool = h == _rails[k][2]
			r.set_meta("down", down and is_mid)
			r.queue_redraw()

func near_start() -> bool:
	return player.position.distance_to(CrossCountry.start_pos()) < 96.0

func prompt() -> String:
	if running or not near_start():
		return ""
	if animals.riding == null:
		return "Meadow cross-country: ride one of your tamed mounts here to enter"
	if CrossCountry.purse_open(GameState.xc_purse_day, GameState.clock.day):
		return KeyBinds.fill("{interact}: Enter the cross-country ($%d, win $%d)" % [CrossCountry.FEE, CrossCountry.PRIZES[0]])
	return KeyBinds.fill("{interact}: Practice lap (today's purse is taken)")

## E at the start while mounted. False = not ours, so E dismounts as usual.
func interact() -> bool:
	if running or animals.riding == null or not near_start():
		return false
	return start()

func start() -> bool:
	paid = CrossCountry.purse_open(GameState.xc_purse_day, GameState.clock.day)
	if paid and GameState.money < CrossCountry.FEE:
		message.emit("The entry fee is $%d" % CrossCountry.FEE)
		return true
	if paid:
		GameState.money -= CrossCountry.FEE
		GameState.xc_purse_day = GameState.clock.day
	running = true
	countdown = CrossCountry.COUNTDOWN
	t = 0.0
	next_gate = 0
	player.position = CrossCountry.start_pos() + Vector2(-10, 4)
	_prev = player.position
	player.move_v = Vector2.ZERO
	player.facing = 2
	animals.rest_mount()
	player.held_still = true
	riders = []
	for i in CrossCountry.RIVALS.size():
		riders.append(CrossCountry.rider(i))
		_rider_nodes.append(_make_rider(i))
	_place_riders(0.0)
	message.emit("Two laps. Gold flags next. Space jumps the fences!")
	return true

func _make_rider(i: int) -> Dictionary:
	var node := Node2D.new()
	var shadow := World.make_shadow(16)
	shadow.scale = Vector2(0.55, 0.7)
	node.add_child(shadow)
	var rig := MountRig.new()
	rig.set_rider(player.sprite.texture, [Color(0.75, 0.7, 1.15), Color(1.15, 0.72, 0.7), Color(0.68, 1.05, 0.8)][i])
	rig.set_coat([Color(0.62, 0.52, 0.48), Color(1.3, 1.24, 1.12), Color(0.5, 0.52, 0.66)][i])
	node.add_child(rig)
	var name_tag := Label.new()
	name_tag.text = String(CrossCountry.RIVALS[i]["name"])
	name_tag.add_theme_font_size_override("font_size", 8)
	name_tag.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.03))
	name_tag.add_theme_constant_override("outline_size", 3)
	name_tag.position = Vector2(-20, -62)
	node.add_child(name_tag)
	world.add_child(node)
	return {"node": node, "rig": rig, "face": 3}

func _place_riders(delta: float) -> void:
	for i in riders.size():
		var r: Dictionary = riders[i]
		var rn: Dictionary = _rider_nodes[i]
		var pos := CrossCountry.rider_pos(r, lap_len)
		var dir := CrossCountry.tangent(float(r["dist"]) / lap_len)
		var moving: bool = countdown <= 0.0 and float(r["done"]) < 0.0
		(rn["node"] as Node2D).position = pos
		rn["face"] = PlayerMath.facing_for(dir, int(rn["face"]))
		var spd := PlayerMath.SPEED * 2.0 if moving else 0.0
		(rn["rig"] as MountRig).pose(int(rn["face"]), spd, HopMath.height(float(r["hop"])), delta)

func cancel(why: String) -> void:
	if not running:
		return
	_end()
	if why != "":
		message.emit(why)

func _end() -> void:
	running = false
	countdown = 0.0
	player.held_still = false
	for rn in _rider_nodes:
		(rn["node"] as Node).queue_free()
	_rider_nodes.clear()
	riders = []
	_label.text = ""

func _finish() -> void:
	var p := CrossCountry.place(riders)
	var won := CrossCountry.prize(p) if paid else 0
	var secs := t
	GameState.money += won
	var best: float = GameState.xc_best
	var is_best := best <= 0.0 or secs < best
	if is_best:
		GameState.xc_best = secs
	if p == 0:
		GameState.add_stat("xc_wins", 1)
	_end()
	sound.emit("crowd_cheer" if p == 0 else "pickup")
	message.emit("%s in %.1f s%s%s" % [["1st", "2nd", "3rd", "4th"][p], secs, ", best yet!" if is_best else "", ("  +$%d" % won) if won > 0 else ""])

func _process(delta: float) -> void:
	_anim += delta
	for k in _knocked.keys():
		_knocked[k] = float(_knocked[k]) - delta
		if float(_knocked[k]) <= 0.0:
			_knocked.erase(k)
			_set_down(k, false)
	for s in _flags:
		var g: int = s.get_meta("gate")
		var base := 2
		if running and g == next_gate % CrossCountry.GATES:
			base = 0
		elif g == CrossCountry.GATES - 1:
			base = 4
		s.frame = base + int(_anim * 4.0 + g) % 2
		s.scale = Vector2.ONE * (1.15 if base == 0 else 1.0)
	var pos := player.position
	var from := _prev
	_prev = pos
	if animals.riding != null:   # fences count whether or not a race is on
		var k := CrossCountry.crossed_fence(from, pos)
		if k >= 0:
			_over_fence(k)
	if not running:
		return
	if animals.riding == null or player.indoors:
		cancel("You left the saddle: race over")
		return
	if CrossCountry.abandoned(pos):
		cancel("You left the course: race over")
		return
	if countdown > 0.0:
		countdown -= delta
		_label.text = str(ceili(countdown)) if countdown > 0.0 else ""
		if countdown <= 0.0:
			player.held_still = false
			sound.emit("whistle")
		_place_riders(delta)
		return
	if autopilot:
		_drive()
	t += delta
	var top: float = PlayerMath.SPEED * animals.full_ride_mult()
	for r in riders:
		CrossCountry.step_rider(r, top, t, delta, GameState.clock.day, lap_len)
	_place_riders(delta)
	if CrossCountry.passes_gate(pos, next_gate):
		next_gate += 1
		sound.emit("pickup")
		if next_gate >= CrossCountry.total_gates():
			_finish()
			return
	var mine := CrossCountry.my_dist(pos, next_gate, lap_len)
	_label.text = "Lap %d/%d   %s of 4   %.1f s" % [mini(next_gate / CrossCountry.GATES + 1, CrossCountry.LAPS), CrossCountry.LAPS,
		["1st", "2nd", "3rd", "4th"][CrossCountry.standing(riders, mine)], t]

func _over_fence(k: int) -> void:
	if HopMath.clears(animals.hop_t):
		if HopMath.clean(animals.hop_t):
			animals.clean_jump()
			_pop_text(player.position + Vector2(0, -60), "Clean!")
		return
	animals.stumble_mount()
	_knocked[k] = 4.0
	_set_down(k, true)
	player.shake(2.5, 0.22)
	player.skid.emit(8)
	sound.emit("knock")

func _pop_text(at: Vector2, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(1.0, 0.9, 0.4))
	l.add_theme_color_override("font_outline_color", Color(0.15, 0.1, 0.05))
	l.add_theme_constant_override("outline_size", 3)
	l.position = at + Vector2(-14, 0)
	l.z_index = 20
	world.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 16.0, 0.6).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.6).set_ease(Tween.EASE_IN)
	tw.tween_callback(l.queue_free)

var no_hops := false          # --xc-demo=crash rides into the rails

func _drive() -> void:
	var aim := CrossCountry.autopilot_aim(player.position, next_gate)
	if not no_hops and CrossCountry.autopilot_hops(player.position, player.velocity):
		animals.hop()
	player.auto_input = aim
