class_name CrossCountryView
extends Node2D
## The meadow cross-country in the world: gate flags, rail fences, three riders, countdown and result.
## Rules are in CrossCountry and HopMath; the mount and its hop belong to AnimalView.

const TOP_RAIL_H := 13.0
const FADE_TIME := 0.5          # the broken pieces fade just before the fence is mended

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
var bumps := 0                  # real bumps you were in (QA prints it)
var lap_len := 0.0
var _flags: Array[Sprite2D] = []
var _rails: Array = []          # per fence: its y-sorted pieces
var _rider_nodes: Array = []
## Vector2i(fence, piece) -> {"left": seconds its top rail stays down, "debris": [{node, p, kind}]}
var _broken: Dictionary = {}
var _hud: Node
var _breaks := 0                # varies the scatter from one break to the next
var _prev := Vector2.ZERO
var _anim := 0.0
var _label: Label

func setup(w: Node2D, p: Player, a: AnimalView, hud: Node) -> void:
	world = w
	player = p
	animals = a
	_hud = hud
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
	var ends := CrossCountry.fence_north_first(k)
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
			rail.set_meta("broken", false)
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
	var broken: bool = rail.get_meta("broken")
	rail.draw_line(Vector2(0, 2), d + Vector2(0, 2), Color(0, 0, 0, 0.2), 3.0)   # shadow on the grass
	var heights := [-7.0, -TOP_RAIL_H]
	for j in 2:
		if broken and j == 1:   # the clipped top rail is now the two halves in _debris
			continue
		var h: float = heights[j]
		_draw_timber(rail, Vector2(0, h), d + Vector2(0, h))

func _draw_timber(on: Node2D, a: Vector2, b: Vector2) -> void:
	on.draw_line(a, b, Color(0.18, 0.12, 0.09), 5.0)
	on.draw_line(a, b, Color(0.62, 0.43, 0.25), 3.0)
	on.draw_line(a + Vector2(-0.5, -1), b + Vector2(-0.5, -1), Color(0.85, 0.66, 0.42), 1.0)

## The piece of fence k that the step from -> to went through.
func _hit_piece(k: int, from: Vector2, to: Vector2) -> int:
	var e := CrossCountry.fence_north_first(k)
	return RailBreak.hit_segment(e[0], e[1], from, to, _rails[k].size() - 1)   # the last holder is only the end post

## Snaps the top rail of one piece: two halves and splinters fly off with whoever hit it.
## False if that rail is already down (it breaks once until it is mended).
func _break_rail(k: int, piece: int, vel: Vector2) -> bool:
	var key := Vector2i(k, piece)
	if not CrossCountry.break_rail(_broken, key):
		return false
	var holder: Node2D = _rails[k][piece]
	var rail: Node2D = holder.get_meta("rail")
	rail.set_meta("broken", true)
	rail.queue_redraw()
	var a: Vector2 = holder.position + rail.position
	var b: Vector2 = a + (rail.get_meta("to") as Vector2)
	_breaks += 1
	var seed_v := hash(Vector2i(k, _breaks))
	var list: Array = []
	var halves := RailBreak.halves(a, b, TOP_RAIL_H, vel, seed_v)
	for i in halves.size():
		list.append(_make_debris(halves[i], i))
	for p in RailBreak.splinters(a.lerp(b, 0.5), TOP_RAIL_H, vel, seed_v):
		list.append(_make_debris(p, 2 + list.size() % 3))
	_broken[key]["debris"] = list
	return true

## kind 0 and 1 are the halves (which end is torn); 2..4 are splinters in three wood shades.
func _make_debris(p: Dictionary, kind: int) -> Dictionary:
	var node := Node2D.new()
	node.position = p["pos"]   # the ground point, so it y-sorts against riders and posts
	var d := {"node": node, "p": p, "kind": kind}
	node.draw.connect(_draw_debris.bind(d))
	world.add_child(node)
	return d

func _draw_debris(d: Dictionary) -> void:
	var node: Node2D = d["node"]
	var p: Dictionary = d["p"]
	var kind: int = d["kind"]
	var e := RailBreak.ends(p)
	var drop := Vector2(0, float(p["h"]) + 2.0)
	var shade := Color(0, 0, 0, 0.22)
	if kind >= 2:
		node.draw_line(e[0] + drop, e[1] + drop, shade, 1.0)
		node.draw_line(e[0], e[1], [Color(0.94, 0.78, 0.52), Color(0.74, 0.53, 0.31), Color(0.42, 0.28, 0.16)][kind - 2], 1.5)
		return
	node.draw_line(e[0] + drop, e[1] + drop, shade, 3.0)
	_draw_timber(node, e[0], e[1])
	var torn := e[1] if kind == 0 else e[0]
	var out := (torn - (e[0] + e[1]) * 0.5).normalized()
	var side := out.orthogonal()
	var pale := Color(0.97, 0.83, 0.57)
	node.draw_line(torn - out * 2.0, torn + out * 0.5, pale, 3.0)   # fresh wood and two jagged slivers
	node.draw_line(torn + side, torn + side + out * 4.0, pale, 1.0)
	node.draw_line(torn - side, torn - side + out * 2.0, pale, 1.0)

func _step_debris(delta: float) -> void:
	for key in CrossCountry.age_rails(_broken, delta):
		_mend(key)
	for key in _broken:
		var broken: Dictionary = _broken[key]
		var alpha := clampf(float(broken["left"]) / FADE_TIME, 0.0, 1.0)
		for d in broken["debris"]:
			var p: Dictionary = d["p"]
			var node: Node2D = d["node"]
			if not bool(p["rest"]):
				RailBreak.step(p, delta)
				node.position = p["pos"]
				node.queue_redraw()
			node.modulate.a = alpha

func _mend(key: Vector2i) -> void:
	for d in _broken[key]["debris"]:
		(d["node"] as Node).queue_free()
	_broken.erase(key)
	var rail: Node2D = (_rails[key.x][key.y] as Node2D).get_meta("rail")
	rail.set_meta("broken", false)
	rail.queue_redraw()

func _mend_all() -> void:
	for key in _broken.keys():
		_mend(key)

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
	_mend_all()   # a new race starts with whole fences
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
	_step_debris(delta)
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
			_over_fence(k, from, pos)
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
		var k := CrossCountry.step_rider(r, top, t, delta, GameState.clock.day, lap_len)
		if k >= 0:
			_rival_over_fence(r, k)
	_bump(delta)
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

## Soft bodies (RiderBump): rivals slide round and apart; you are shoved through Player.knock, so walls still stop you.
func _bump(delta: float) -> void:
	var mount: Dictionary = animals.model.animals[animals.riding["id"]]
	var me := {"pos": player.position, "vel": player.velocity, "hop": player.hop_h, "mass": float(mount.get("weight", RiderBump.RIVAL_MASS))}
	var res := RiderBump.step(riders, me, lap_len, delta)
	player.knock = RiderBump.soft_knock(player.knock, res["push"])
	for hit in res["hits"]:
		player.knock += hit["knock"] as Vector2
		if bool(hit["rear"]):
			player.move_v *= RiderBump.REAR_KEEP
		bumps += 1
		PuffFx.spawn(world, (hit["at"] as Vector2) + Vector2(0, -3), "skid", -(hit["knock"] as Vector2).normalized())
		var director: Variant = _hud.get("sfx_director") if _hud != null else null
		if director != null:   # the football's dull thump, pitched down and kept soft
			director.play("ball_kick", clampf(0.25 + float(hit["close"]) / 500.0, 0.25, 0.55), 0.6)

func _over_fence(k: int, from: Vector2, to: Vector2) -> void:
	if HopMath.clears(animals.hop_t):
		if HopMath.clean(animals.hop_t):
			animals.clean_jump()
			_pop_text(player.position + Vector2(0, -60), "Clean!")
		return
	var vel := player.velocity if player.velocity.length() > 20.0 else (to - from) * 60.0   # read before the stumble
	animals.stumble_mount()
	_break_rail(k, _hit_piece(k, from, to), vel)
	player.shake(2.5, 0.22)
	player.skid.emit(8)
	sound.emit("rail_crack")

## A rival clipped fence k: the rail in their lane snaps the way they are going, heard fainter the farther off.
func _rival_over_fence(r: Dictionary, k: int) -> void:
	var i: int = r["i"]
	var off := float(r["off"])
	var piece := CrossCountry.rival_segment(i, k, _rails[k].size() - 1, off)
	var vel := CrossCountry.rival_velocity(i, float(r["dist"]), lap_len, float(r["clip_speed"]))
	if not _break_rail(k, piece, vel):
		return
	var director: Variant = _hud.get("sfx_director") if _hud != null else null   # `sound` carries no volume
	if director != null:
		director.play("rail_crack", CrossCountry.rival_gain(player.position.distance_to(CrossCountry.rival_fence_point(i, k, off))))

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
