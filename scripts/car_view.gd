class_name CarView
extends CharacterBody2D
## Drivable car: E near it to get in/out, arrows/WASD to drive, use_tool (Space/F) = handbrake.
## Skid marks + tyre smoke when drifting; fuel from VehicleMath. The player body rides along.

const AXLE := 20.0       # px from the middle of the car to each axle
var player: Player
var world: Node2D
var sprite: CarSprite
var heading := 0.0
var vel := Vector2.ZERO
var driving := false
var fuel := VehicleMath.FUEL_MAX
var health := VehicleMath.HEALTH_MAX
var borrowed := false     # driving a hot-wired car: your own body kits stay on your own car
var hold := false        # race grid: engine revs but the car stays put until green
var launch_mult := 1.0   # RaceStart launch bonus/penalty on top speed
var slip := 1.0          # slipstream factor set by the race (VehicleMath.slipstream)
var _skid_t := 0.0
var _prev_cap := 1.0
var _axle_paved: Array = [null, null]   # was the front / rear axle on paving last frame
signal kerb_thump(strength: float)
var _skid_a := 0.7
var _smoke_tile := 0
var _smoke_sdf := 5.0
var _mud := 0.0
var puddles: PuddleView
var _splash_t := 0.0
var _mud_fx: CPUParticles2D
var night := 0.0       # 0..1 from DayNight.lamp_strength, set by main
var _smoke: CPUParticles2D
var _engine_smoke: CPUParticles2D   # grey-black smoke from a battered engine (GearModel.smoke_rate)
var _head: Array[PointLight2D] = []
var _tail: Array[PointLight2D] = []
var _tail_glow: Array[Sprite2D] = []
var _braking := false
var rev_timer := 0.0         # run 110: VehicleMath.reverse_hold: brake to a stop, hold, then reverse
var dents: CarDents          # run 111: dents, scrapes and a cracked windscreen where it was hit
var bumper: CarBumper        # run 113: a hard-hit nose or tail bumper hangs loose and rattles
var lamps: CarLamps          # run 109: the same drawn tail/brake, head and blinker lamps as the AI cars
static var _cone: Texture2D = null

static func cone_texture() -> Texture2D:
	## Headlight beam: a cone that widens and fades with distance, starting at the left edge of the image.
	if _cone == null:
		var w := 192
		var h := 128
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		for x in w:
			var u := float(x) / w
			var half := 0.22 + 0.78 * u
			for y in h:
				var vv := absf((y - h * 0.5) / (h * 0.5))
				var a := clampf(1.0 - vv / half, 0.0, 1.0) * pow(1.0 - u, 1.3)
				img.set_pixel(x, y, Color(1, 1, 1, a))
		_cone = ImageTexture.create_from_image(img)
	return _cone
signal toast(msg: String)
signal crime(kind: String, pos: Vector2)
signal drift_banked(points: int)
signal impact(pos: Vector2, bits: int)   # wall hit: dust and debris
var drift := DriftScore.new()
var _on_circuit := false

func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	sprite = CarSprite.new()   # carries its own contact shadow
	add_child(sprite)
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = Vector2(52, 26)
	cs.shape = rs
	add_child(cs)
	_smoke = CPUParticles2D.new()
	_smoke.emitting = false
	_smoke.amount = 14
	_smoke.lifetime = 0.6
	_smoke.direction = Vector2(0, -1)
	_smoke.spread = 60.0
	_smoke.initial_velocity_min = 6.0
	_smoke.initial_velocity_max = 16.0
	_smoke.scale_amount_min = 1.5
	_smoke.scale_amount_max = 3.0
	_smoke.color = Color(0.85, 0.85, 0.85, 0.5)
	add_child(_smoke)
	_engine_smoke = CPUParticles2D.new()
	_engine_smoke.emitting = false
	_engine_smoke.local_coords = false
	_engine_smoke.lifetime = 1.1
	_engine_smoke.direction = Vector2(0, -1)
	_engine_smoke.spread = 35.0
	_engine_smoke.gravity = Vector2(0, -14)
	_engine_smoke.initial_velocity_min = 8.0
	_engine_smoke.initial_velocity_max = 20.0
	_engine_smoke.scale_amount_min = 2.5
	_engine_smoke.scale_amount_max = 6.0
	_engine_smoke.position = Vector2(24, 0)
	add_child(_engine_smoke)
	_mud_fx = CPUParticles2D.new()   # dark wet-earth flecks flung up by wheels on soaked grass
	_mud_fx.emitting = false
	_mud_fx.local_coords = false
	_mud_fx.amount = 12
	_mud_fx.lifetime = 0.55
	_mud_fx.direction = Vector2(0, -1)
	_mud_fx.spread = 70.0
	_mud_fx.gravity = Vector2(0, 160)
	_mud_fx.initial_velocity_min = 30.0
	_mud_fx.initial_velocity_max = 70.0
	_mud_fx.scale_amount_min = 1.0
	_mud_fx.scale_amount_max = 2.2
	_mud_fx.color = Color(0.25, 0.17, 0.1, 0.9)
	add_child(_mud_fx)
	dents = CarDents.new()
	add_child(dents)
	bumper = CarBumper.new()
	add_child(bumper)
	lamps = CarLamps.new()
	add_child(lamps)
	for sy in [-9.0, 9.0]:
		var hl := PointLight2D.new()
		hl.texture = cone_texture()
		hl.offset = Vector2(96, 0)
		hl.position = Vector2(27, sy)
		hl.color = Color(1.0, 0.94, 0.75)
		hl.energy = 0.0
		hl.texture_scale = 0.6
		add_child(hl)
		_head.append(hl)
		var tl := PointLight2D.new()
		tl.texture = Lantern.light_texture()
		tl.position = Vector2(-28, sy * 1.1)
		tl.color = Color(1.0, 0.15, 0.1)
		tl.energy = 0.0
		tl.texture_scale = 0.35
		add_child(tl)
		_tail.append(tl)

func kits() -> Array:
	return [] if borrowed else CarKits.fitted_list(GameState.car_kits)

func can_enter() -> bool:
	return not driving and player != null and CarBody.in_reach(player.position - position, heading)

func enter() -> void:
	driving = true
	add_collision_exception_with(player)
	player.add_collision_exception_with(self)
	player.velocity = Vector2.ZERO
	player.move_v = Vector2.ZERO
	player.set_physics_process(false)
	player.sprite.visible = false
	toast.emit("Driving: arrows steer, {use_tool} handbrake, {interact} exit. Fuel %d%%" % int(100.0 * fuel / VehicleMath.FUEL_MAX))

func leave() -> bool:
	if vel.length() > 40.0:
		toast.emit("Slow down to get out")
		return false
	driving = false
	remove_collision_exception_with(player)
	player.remove_collision_exception_with(self)
	vel = Vector2.ZERO
	player.position = exit_spot()
	player.sprite.visible = true
	player.set_physics_process(true)
	return true

func exit_spot() -> Vector2:
	## First side of the car with room to stand.
	var spots := CarBody.exit_spots(heading)
	for off in spots:
		var from := Transform2D(0.0, position + off)
		if not player.test_move(from, Vector2(0.5, 0.0), null, 0.08, true):
			return position + off
	return position + spots[0]

func _physics_process(delta: float) -> void:
	if driving:
		var th := -Input.get_axis("move_up", "move_down")
		var st := Input.get_axis("move_left", "move_right")
		var hb := Input.is_action_pressed("use_tool")
		th = VehicleMath.throttle_with_fuel(th, fuel)
		if hold:
			th = 0.0
			hb = true
		var on := kits()
		fuel = CarKits.fuel_after(fuel, VehicleMath.fuel_after(fuel, th, delta), on)
		var grip_m := 1.0
		var surf := 1.0
		var g = world.gen if world != null and "gen" in world else null
		if g != null:
			var cc := Vector2i(floori(position.x / 32.0), floori(position.y / 32.0))
			var deck: bool = g.has_bridge(cc)   # on the plank bridge the water underneath doesn't count
			var tt: int = WorldGen.PATH if deck else g.tile_at(cc.x, cc.y)
			var sd: float = 8.0 if deck else g.sdf_at(cc.x, cc.y)
			surf = VehicleMath.surface_cap(WorldGen.is_road(tt), sd, player.rain, CityModel.is_sidewalk(cc) or HarbourModel.is_quay(cc))
			grip_m = VehicleMath.surface_grip(tt, sd, player.rain)
			_mud = VehicleMath.mud_drag(tt, sd, player.rain)
			_smoke_tile = tt
			_smoke_sdf = sd
			_skid_a = VehicleMath.skid_alpha(tt, sd, player.rain)
			_on_circuit = CircuitModel.on_circuit(cc)
			if CircuitModel.is_infield(cc):
				surf = minf(surf, DriftScore.pit_cap(true))   # pit lane / infield speed limit
			var kb := VehicleMath.kerb_bump(vel.length(), _prev_cap, surf)
			if float(kb["factor"]) < 1.0:
				vel *= float(kb["factor"])
				player.shake(float(kb["shake"]), 0.15)
			_prev_cap = surf
			var rb := VehicleMath.rumble(vel.length(), CircuitModel.is_kerb(cc))
			if float(rb["shake"]) > 0.0:
				grip_m *= float(rb["grip"])
				player.shake(float(rb["shake"]), 0.1)
		var water := 0.0   # how deep the puddle under the wheels is
		if puddles != null:
			for wp in VehicleMath.wheel_points(position, heading):
				water = maxf(water, puddles.standing_water(wp))
			grip_m *= PuddleMath.aquaplane_grip(vel.length(), water)
			_wheel_spray(water, delta)
		rev_timer = VehicleMath.reverse_hold(rev_timer, th, vel.dot(VehicleMath.forward(heading)), delta)
		var r := VehicleMath.step(vel, heading, th, st, hb, delta, grip_m * GearModel.grip_mult(GameState.bag) * CarKits.grip_mult(on, vel.length()), GearModel.top_speed_mult(GameState.bag) * launch_mult, VehicleMath.reverse_ok(rev_timer))
		vel = (r["vel"] as Vector2).limit_length(VehicleMath.speed_cap(health) * GearModel.top_speed_mult(GameState.bag) * surf * slip)
		heading = r["heading"]
		if _mud > 0.0:
			vel *= exp(-_mud * delta)
		vel *= exp(-PuddleMath.wheel_drag(vel.length(), water) * delta)
	else:
		vel = vel.move_toward(Vector2.ZERO, 200.0 * delta)
	velocity = vel
	move_and_slide()
	if get_slide_collision_count() > 0:
		var dmg := VehicleMath.crash_damage(vel.length()) * GearModel.crash_mult(GameState.bag) * CarKits.crash_mult(kits())
		if dmg > 0.0:
			health = maxf(0.0, health - dmg)
			drift.crash()
			toast.emit("Crash! Car health %d%%" % int(health))
			if dmg >= 8.0 and driving:
				crime.emit("hit_and_run", position)
		var cn := get_slide_collision(0).get_normal()
		var local_n := cn.rotated(-heading)
		sprite.crash(local_n, -vel.dot(cn))   # run 111: the body lurches into the hit and rocks back
		bumper.crash(-vel.dot(cn))
		if dmg > 0.0:
			dents.knock(local_n, dmg)
		var bits := VehicleMath.crash_dust(vel, cn)
		if bits > 0:
			impact.emit(position - cn * 24.0, bits)
		var cr := VehicleMath.crash_response(vel, cn, heading)
		vel = cr["vel"]
		heading += float(cr["spin"])   # nose shoved off the wall, no more dead stop against it
	rotation = heading
	_kerb_axles()
	sprite.set_kits(kits())
	sprite.feed(vel, heading, delta)
	var fwd_speed := vel.dot(VehicleMath.forward(heading))
	_braking = driving and VehicleMath.is_braking(-Input.get_axis("move_up", "move_down"), fwd_speed, Input.is_action_pressed("use_tool"))
	var lv := VehicleMath.light_levels(night if driving or vel.length() > 5.0 else night * 0.0, _braking)
	lamps.style = sprite.style if sprite.style != "" else VehicleStyles.SEDAN
	dents.style = lamps.style
	dents.health = health
	dents.body_off = sprite.body_offset()
	bumper.style = lamps.style
	bumper.body_off = dents.body_off
	bumper.feed(delta, health, dents.marks, vel.length(), BumperMath.roughness(_smoke_tile, _on_circuit and CircuitModel.is_kerb(Vector2i(floori(position.x / 32.0), floori(position.y / 32.0)))))
	lamps.reversing = driving and VehicleMath.is_reversing(-Input.get_axis("move_up", "move_down"), fwd_speed)
	var steer_in := Input.get_axis("move_left", "move_right") if driving else 0.0
	lamps.feed(delta, _braking, float(lv["head"]) if driving else 0.0, CarLamps.player_signal(steer_in, vel.length(), health, driving))
	for hl in _head:
		hl.energy = 1.7 * float(lv["head"])
		hl.visible = hl.energy > 0.01
	for tl in _tail:
		tl.energy = 1.2 * float(lv["tail"])
		tl.visible = tl.energy > 0.01
	if driving:
		player.position = position
		player.ext_velocity = vel
	else:
		player.ext_velocity = Vector2.ZERO
	if driving and _on_circuit:
		var pts := drift.step(VehicleMath.slip(vel, heading), vel.length(), delta)
		if pts > 0:
			drift_banked.emit(pts)
	else:
		drift.crash()
	var skid := driving and VehicleMath.is_skidding(vel, heading)
	_squeal_tick(driving, vel)
	_engine_tick(delta)
	_smoke.emitting = skid
	if skid:
		var ss := VehicleMath.smoke_style(VehicleMath.slip(vel, heading), _smoke_tile, _smoke_sdf, player.rain)
		_smoke.amount = int(ss["amount"])
		_smoke.color = ss["color"]
		_smoke.scale_amount_max = float(ss["size"])
	var puffs := GearModel.smoke_rate(health)
	_engine_smoke.emitting = puffs > 0.0
	if puffs > 0.0:
		var want := maxi(8, int(puffs * 2.0))
		if want != _engine_smoke.amount:   # setting amount restarts the emitter: only on change
			_engine_smoke.amount = want
		_engine_smoke.color = Color(0.28, 0.27, 0.27, GearModel.smoke_alpha(health))
	var splash := VehicleMath.mud_splash(vel.length(), _mud) if driving else 0
	_mud_fx.emitting = splash > 0
	_mud_fx.position = Vector2(-24, 0)
	if splash > 0 and splash != _mud_fx.amount:
		_mud_fx.amount = splash
	_smoke.position = Vector2(-22, 0)
	if skid:
		_skid_t -= delta
		if _skid_t <= 0.0 and world != null:
			_skid_t = 0.05
			for p in VehicleMath.wheel_points(position, heading):
				var m := Sprite2D.new()
				m.texture = load("res://assets/sprites/skid.png")
				m.position = p.round()
				m.z_index = -2
				m.modulate = Color(1, 1, 1, _skid_a)
				world.add_child(m)
				var tw := m.create_tween()
				tw.tween_property(m, "modulate:a", 0.0, VehicleMath.skid_life(_on_circuit, player.rain))
				tw.tween_callback(m.queue_free)

func _kerb_axles() -> void:
	## Each axle thumps as it climbs onto or drops off the city paving (CarBody.bump).
	for i in 2:
		var at := position + VehicleMath.forward(heading) * (AXLE if i == 0 else -AXLE)
		var cc := Vector2i(floori(at.x / 32.0), floori(at.y / 32.0))
		var paved := CityModel.is_sidewalk(cc) or HarbourModel.is_quay(cc)
		if _axle_paved[i] != null and paved != _axle_paved[i]:
			var s := CarBody.kerb_kick(vel.length())
			if s > 0.0:
				sprite.bump(s, i == 0)
				bumper.kerb(s)
				kerb_thump.emit(s)
		_axle_paved[i] = paved

func _wheel_spray(water: float, delta: float) -> void:
	_splash_t -= delta
	var n := PuddleMath.spray_amount(vel.length(), water)
	if n == 0 or _splash_t > 0.0:
		return
	_splash_t = 0.09
	for wp in VehicleMath.wheel_points(position, heading):
		if puddles.standing_water(wp) >= PuddleMath.SEEN:
			puddles.splash(wp, maxi(3, n / 3))
	puddles.splashed.emit(clampf(vel.length() / 300.0, 0.25, 0.8), 0.8)

func restore(at: Vector2, h: float, f: float, hp: float) -> void:
	## Put a saved car back where it was left.
	position = at
	heading = h
	rotation = h
	fuel = f
	health = hp
	dents.marks = CarDents.seeded(hp, int(at.x) * 31 + int(at.y))
	bumper.load_code(BumperMath.update_code(0, hp, dents.marks))
	vel = Vector2.ZERO
	_axle_paved = [null, null]
	sprite.settle()

func repair(bag: Inventory) -> String:
	## Spend wood to restore health (all-or-nothing). Returns a message or "".
	var cost := VehicleMath.repair_cost(health)
	if cost == 0:
		return ""
	if not bag.remove("wood", cost):
		return "Car needs %d wood to repair" % cost
	health = VehicleMath.HEALTH_MAX
	dents.clear()
	bumper.load_code(0)
	return "Car repaired (-%d wood)" % cost

var _squeal: AudioStreamPlayer

func _squeal_tick(driving: bool, vel: Vector2) -> void:
	## Looping procedural tyre noise (SquealMath): louder on asphalt, near silent on grass, muffled in rain.
	if _squeal == null:
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = SquealMath.RATE
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = 4410
		w.data = SquealMath.loop_samples()
		_squeal = AudioStreamPlayer.new()
		_squeal.stream = w
		_squeal.volume_db = SquealMath.SILENT_DB
		add_child(_squeal)
	var lv := 0.0
	if driving and not _hushed():
		lv = SquealMath.level(VehicleMath.slip(vel, heading), vel.length(), _smoke_tile, _smoke_sdf, player.rain)
	_squeal.volume_db = SquealMath.volume_db(lv)
	_squeal.pitch_scale = SquealMath.pitch(vel.length())
	if lv > 0.01 and not _squeal.playing:
		_squeal.play()
	elif lv <= 0.01 and _squeal.playing:
		_squeal.stop()

static func _hushed() -> bool:
	## Vehicle sounds follow the N mute and fall quiet under menus and indoors (flags kept by Sfx / SfxDirector).
	return Sfx.all_muted or Sfx.vehicles_hushed

var _engine: AudioStreamPlayer
var _gear := 1
var _shift_t := 0.0
var _engine_t := 0.0

func _engine_tick(delta: float) -> void:
	## Looping procedural engine note (EngineMath): 4-gear automatic, louder under load, misfires when battered.
	if _engine == null:
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = EngineMath.RATE
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = EngineMath.LOOP_SAMPLES
		w.data = EngineMath.loop_samples()
		_engine = AudioStreamPlayer.new()
		_engine.stream = w
		_engine.volume_db = EngineMath.SILENT_DB
		add_child(_engine)
	var fwd_speed := vel.dot(VehicleMath.forward(heading))
	var speed := absf(fwd_speed)
	var next := EngineMath.gear_for(_gear, speed) if driving and fwd_speed > -1.0 else 1
	if driving and next > _gear:
		_shift_t = EngineMath.SHIFT_CUT
	else:
		_shift_t = maxf(0.0, _shift_t - delta)
	_gear = next
	_engine_t += delta
	var throttle := -Input.get_axis("move_up", "move_down") if driving else 0.0
	var load_amt := EngineMath.engine_load(throttle, fwd_speed)
	var r := EngineMath.rpm(_gear, speed, load_amt)
	var lv := 0.0 if _hushed() else EngineMath.level(driving, fuel, r, load_amt)
	var mf := EngineMath.misfire(health, _engine_t)
	lv *= float(mf["gain"]) * (EngineMath.SHIFT_GAIN if _shift_t > 0.0 else 1.0)
	_engine.volume_db = EngineMath.volume_db(lv)
	_engine.pitch_scale = EngineMath.pitch_scale(r, _gear) * float(mf["pitch"])
	if lv > 0.01 and not _engine.playing:
		_engine.play()
	elif lv <= 0.01 and _engine.playing:
		_engine.stop()
