class_name Player
extends CharacterBody2D
## Top-down 8-way player with 4-direction facing, placeholder walk cycle and follow camera.

var facing: int = PlayerMath.Facing.DOWN
var speed_mult := 1.0  # >1 while riding
var lunar: MoonWalk = null   # set on the Moon (MoonView): low-gravity walking and leaps
var hop_h := 0.0       # px the mount is off the ground (HopMath); AnimalView sets it
var air_lock := Vector2.ZERO   # take-off heading held while airborne
var held_still := false        # a race countdown holds you at the line
var auto_input := Vector2.ZERO # QA (--xc-demo): scripted steering
var sneaking := false  # Ctrl held: slow and quiet (wild animals spook from half the distance)
var sprinting := false
var zoom_step := TargetMath.DEFAULT_STEP     # user zoom step 1..4 (TargetMath.ZOOMS)
var indoors := false   # inside a room or the mine: no shore slowdown, no water reflection
var focus: Variant = null   # Vector2: room centre while indoors (camera leans toward it)
var zoom_bias := 0     # -1 while driving/riding
var rain := 0.0   # current rain 0..1 (set by main): muddy ground
var sprite: Sprite2D
var camera: Camera2D
var _t := 0.0
var tool_t := 0.0
var gen: WorldGen = null      # set by main: terrain speed lookup
var slide_pre_v := Vector2.ZERO    # velocity asked of move_and_slide this frame
var slide_real_v := Vector2.ZERO   # what it actually moved at (less after hitting something)
var face_lock := -1           # BuildView holds this while a drag is on
var move_v := Vector2.ZERO    # input-driven velocity (knockback is added on top)
var knock := Vector2.ZERO
var gust_push := Vector2.ZERO   # storm gust shove, set by main from the shared wind clock
var drift := Vector2.ZERO     # wind carrying the walker (desert gusts)
var _stagger_left := 0.0
var _stagger_total := 0.0
var squash_left := 0.0
var shake_left := 0.0
var shake_total := 0.2
var shake_amp := 1.0
var _last_frame := 0
var held: Sprite2D
var _tool_sheet: Texture2D = load("res://assets/sprites/held_tools.png")
var _spear_tex: Texture2D = load("res://assets/sprites/spear_held.png")
var refl: Sprite2D
var fish_pose := -1   # body pose column while casting / reeling (FishingWorldView)
var bow_drawn := false   # drawn-bow stance while standing still (BowView)
var held_tool := ""   # set by main when a tool is used
var swing_total := 0.18
var pose_hold := -1.0   # QA (--pose-demo): freeze the swing at this 0..1 progress
var cam_focus := Vector2.ZERO  # dead-zone camera focus (world px)
var ext_velocity := Vector2.ZERO  # set by the car while driving so the camera can look ahead
var look := Vector2.ZERO     # eased look-ahead (camera offset), snapped to whole pixels when applied
signal footstep
signal skid(amount: int)
var _sprint := 1.0
var mud_view: MudBootsView
var _mud := 0.0    # mud on the boots (PlayerMath.mud_load)
var chill := 0.0   # seconds still soaked after falling through the ice (IceMath)
var dry_heat := 0   # 0 outdoors, 1 warm room, 2 beside a stove/fire: dries chill faster (IceMath.dry_step)
var aim_slow := 1.0   # bow drawn (BowView, PlayerMath.draw_slow)
var _surf := 1.0   # eased ground speed multiplier (PlayerMath.surface_ease)
var _sprint_lvl := 0.0
var _punch := 0.0
var _base_zoom := 0.0
var _skid_cd := 0.0
var _idle_t := 0.0     # seconds standing still: the dead-zone camera drifts back to centre after a moment

func _ready() -> void:
	sprite = Sprite2D.new()
	sprite.texture = load("res://assets/sprites/player_hd.png")
	sprite.hframes = PlayerMath.SHEET_COLS
	sprite.vframes = 4
	sprite.offset = Vector2(0, -22)  # feet (y=46 of the 48px frame) on the body origin
	add_child(sprite)
	mud_view = MudBootsView.new()
	add_child(mud_view)
	var sh := World.make_shadow(20)
	sh.scale = Vector2(0.6, 0.7)
	add_child(sh)
	refl = Sprite2D.new()
	refl.texture = sprite.texture
	refl.hframes = PlayerMath.SHEET_COLS
	refl.vframes = 4
	refl.flip_v = true
	refl.offset = Vector2(0, 22 - 2)
	refl.modulate = Color(0.45, 0.68, 0.74, 0.34)
	refl.z_index = -6
	refl.visible = false
	add_child(refl)
	held = Sprite2D.new()
	held.texture = load("res://assets/sprites/held_tools.png")
	held.hframes = held.texture.get_width() / 16   # one 16px frame per held tool
	held.visible = false
	held.centered = true
	add_child(held)
	var cs := CollisionShape2D.new()
	var r := CapsuleShape2D.new()  # rounded feet collider: slides around tree trunks instead of snagging
	r.radius = 5.0
	r.height = 14.0
	cs.shape = r
	cs.rotation = PI / 2.0
	add_child(cs)
	camera = Camera2D.new()
	camera.zoom = Vector2.ONE * TargetMath.zoom_value(zoom_step)
	for a in OS.get_cmdline_user_args():  # screenshot helper: -- --zoom=1 --at=x,y (tiles)
		if a.begins_with("--zoom="):
			camera.zoom = Vector2.ONE * float(a.substr(7))
			zoom_step = TargetMath.step_for_zoom(float(a.substr(7)))
			zoom_bias = 0
		elif a.begins_with("--at="):
			var xy := a.substr(5).split(",")
			position = Vector2(float(xy[0]), float(xy[1])) * 32.0
	camera.limit_left = int(ChunkGrid.world_rect_px().position.x)
	camera.limit_top = int(ChunkGrid.world_rect_px().position.y)
	camera.limit_right = int(ChunkGrid.world_rect_px().end.x)
	camera.limit_bottom = int(ChunkGrid.world_rect_px().end.y)
	camera.position_smoothing_enabled = false  # integer pixel snap: no sub-pixel camera
	add_child(camera)

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if auto_input != Vector2.ZERO:
		input = auto_input
	if held_still:
		input = Vector2.ZERO
	input = HopMath.air_input(air_lock, input)
	var mult := 1.0
	var grip := 1.0
	if gen != null and not indoors:
		var c := Vector2i(floori(position.x / 32.0), floori(position.y / 32.0))
		var deck := gen.has_bridge(c)
		var on_path := deck or WorldGen.is_road(gen.tile_at(c.x, c.y))
		mult = PlayerMath.terrain_factor(8.0 if deck else gen.sdf_at(c.x, c.y), on_path) * PlayerMath.wet_speed(rain, on_path)
		grip = PlayerMath.wet_grip(rain, on_path) * PlayerMath.snow_grip(GameState.clock.season(), on_path) * PlayerMath.leaf_grip(GameState.clock.season(), rain, on_path) * PlayerMath.dew_grip(GameState.clock.season(), fmod(GameState.clock.minutes + 360.0, 1440.0) / 60.0, rain, on_path) * PlayerMath.frost_grip(GameState.clock.season(), fmod(GameState.clock.minutes + 360.0, 1440.0) / 60.0, rain, on_path)
		mult *= PlayerMath.spring_wet_speed(GameState.clock.season(), rain, on_path)
		mult *= PlayerMath.snow_speed(GameState.clock.season(), on_path)
		mult *= PlayerMath.heat_mult(GameState.clock.season(), fmod(GameState.clock.minutes + 360.0, 1440.0) / 60.0, rain)
		mult *= PlayerMath.cold_mult(GameState.clock.season(), fmod(GameState.clock.minutes + 360.0, 1440.0) / 60.0, rain)
		mult *= PlayerMath.crisp_mult(GameState.clock.season(), fmod(GameState.clock.minutes + 360.0, 1440.0) / 60.0, rain)
		mult *= PlayerMath.chill_mult(GameState.clock.season(), fmod(GameState.clock.minutes + 360.0, 1440.0) / 60.0, rain)
		mult *= PlayerMath.balmy_mult(GameState.clock.season(), fmod(GameState.clock.minutes + 360.0, 1440.0) / 60.0, rain)
		mult *= PlayerMath.fresh_mult(GameState.clock.season(), fmod(GameState.clock.minutes + 360.0, 1440.0) / 60.0, rain)
		mult *= PlayerMath.thaw_mult(GameState.clock.season(), fmod(GameState.clock.minutes + 360.0, 1440.0) / 60.0, rain)
		var isdf := gen.sdf_at(c.x, c.y)
		if PlayerMath.on_ice(GameState.clock.season(), isdf):
			mult = PlayerMath.ice_speed(GameState.clock.season(), isdf) * PlayerMath.wet_speed(rain, false)
			grip = PlayerMath.ice_grip(GameState.clock.season(), isdf)
	_surf = PlayerMath.surface_ease(_surf, mult, delta)
	mult = _surf
	if gen != null and not indoors:
		var mc := Vector2i(floori(position.x / 32.0), floori(position.y / 32.0))
		_mud = PlayerMath.mud_load(_mud, rain, WorldGen.is_road(gen.tile_at(mc.x, mc.y)), input.length() > 0.1, delta)
	else:
		_mud = maxf(_mud - delta / 40.0, 0.0)
	mult *= PlayerMath.mud_speed(_mud)
	if not indoors:
		mult *= PlayerMath.wind_mult(rain, PlayerMath.wind_angle(GameState.clock.day), input)
	mud_view.load = _mud
	grip *= PlayerMath.ride_grip(speed_mult) * PlayerMath.load_grip(GameState.bag.fill_fraction()) * PlayerMath.tired_grip(GameState.energy.value)
	var sp_t := PlayerMath.sprint_mult(Input.is_action_pressed("sprint"), input.length() > 0.1, GameState.energy.value)
	if sp_t > 1.0:
		GameState.energy.value = maxf(GameState.energy.value - PlayerMath.sprint_cost(delta), 0.0)
	_sprint = PlayerMath.sprint_ease(_sprint, sp_t, delta)
	sprinting = sp_t > 1.0
	sneaking = Input.is_action_pressed("sneak") and not sprinting
	var sp := _sprint
	_skid_cd -= delta
	if lunar != null:
		pass   # the Moon throws its own dust (MoonView)
	elif _skid_cd <= 0.0 and PlayerMath.is_skid(move_v, input):
		skid.emit(PlayerMath.skid_dust_amount(move_v.length()))
		_skid_cd = 0.25
	elif _skid_cd <= 0.0 and PlayerMath.slide_dust_amount(move_v.length(), input.length()) > 0:
		skid.emit(PlayerMath.slide_dust_amount(move_v.length(), input.length()))
		_skid_cd = 0.12
	var top_speed := PlayerMath.SPEED * mult * sp * PlayerMath.sneak_mult(sneaking) * PlayerMath.boots_mult(GameState.bag.count("leather_boots")) * PlayerMath.tired_mult(GameState.energy.value) * PlayerMath.load_mult(GameState.bag.fill_fraction()) * speed_mult * PlayerMath.swing_slow(tool_t, PlayerMath.tool_plant(held_tool)) * PlayerMath.stagger_mult(_stagger_left, _stagger_total) * aim_slow * IceMath.chill_mult(chill)
	chill = IceMath.dry_step(chill, delta, dry_heat)
	if lunar != null:
		move_v = lunar.step(move_v, input, delta, top_speed)
		hop_h = lunar.height()
	else:
		move_v = PlayerMath.accelerate(move_v, input, delta, top_speed, grip * PlayerMath.turn_grip(move_v, input) * PlayerMath.sneak_grip(sneaking) * PlayerMath.pushoff_grip(move_v, input) * PlayerMath.boots_grip(GameState.bag.count("leather_boots")))
	knock = HitMath.decay(knock, delta)
	velocity = move_v + knock + drift + (gust_push if not indoors and lunar == null else Vector2.ZERO)
	facing = PlayerMath.facing_for(input, facing)  # face where the stick points, even while braking
	if face_lock >= 0:
		facing = face_lock   # dragging out a line of building: step sideways, keep facing it
	var pre_v := velocity
	move_and_slide()
	slide_pre_v = pre_v
	slide_real_v = get_real_velocity()
	_stagger_left = maxf(_stagger_left - delta, 0.0)
	if _stagger_left <= 0.0 and speed_mult <= 1.0 and lunar == null:
		var imp := PlayerMath.bump_impact(pre_v - knock, get_real_velocity() - knock)
		if imp > 0.0:   # sprinted head-on into a tree, rock or wall: stagger, dust, shake
			var st := PlayerMath.stumble(imp)
			_stagger_total = float(st["stagger"])
			_stagger_left = _stagger_total
			squash_left = 0.18
			shake(float(st["shake"]), 0.18)
			skid.emit(int(st["dust"]))
			move_v *= float(st["slow"])
	var moving := velocity.length() > 8.0
	_t = _t + delta if moving else 0.0
	tool_t -= delta
	if pose_hold >= 0.0:
		tool_t = swing_total * (1.0 - pose_hold)
	if squash_left > 0.0:
		squash_left = maxf(squash_left - delta, 0.0)
	sprite.scale = HitMath.squash(squash_left, 0.22)
	var col := PoseMath.frame(held_tool, PoseMath.progress(tool_t, swing_total)) if tool_t > 0.0 else PlayerMath.walk_frame_hd(_t, moving)
	if bow_drawn and not moving:
		col = PoseMath.BOW_DRAWN
	if fish_pose >= 0 and not moving:
		col = fish_pose
	if lunar != null and lunar.airborne and tool_t <= 0.0:
		col = 2   # legs tucked mid-leap
	sprite.frame = facing * PlayerMath.SHEET_COLS + col
	sprite.offset.y = -22.0 - hop_h
	sprite.offset.x = IceMath.shiver(chill, _anim_clock()) if chill > 0.0 and lunar == null else 0.0
	if moving and tool_t <= 0.0 and (lunar == null or not lunar.airborne):
		if PlayerMath.footstep_due(_last_frame, col):
			footstep.emit()
	_last_frame = col
	_update_held()
	if lunar != null:
		held.position.y -= hop_h
	refl.visible = false if indoors else refl.visible
	if gen != null and not indoors:
		var rc := Vector2i(floori(position.x / 32.0), floori(position.y / 32.0))
		refl.visible = not gen.has_bridge(rc) and (gen.sdf_at(rc.x, rc.y + 1) < -0.2 or (rc in gen.dock) or gen.sdf_at(rc.x, rc.y) < 0.0)
		refl.frame = sprite.frame
		refl.scale = sprite.scale
	var cam_v := move_v + ext_velocity
	look = CameraMath.ease_offset(look, CameraMath.look_vec(cam_v), delta)
	var sh := Vector2.ZERO
	if shake_left > 0.0:
		shake_left -= delta
		sh = HitMath.shake_offset(shake_left, shake_total, shake_amp, _t + shake_left)
	var pull := Vector2.ZERO
	if focus != null:
		pull = ((focus as Vector2) - position) * 0.75
	if cam_focus == Vector2.ZERO or cam_focus.distance_to(position) > 200.0:
		cam_focus = position  # first frame / teleport (doors, car exit)
	cam_focus = CameraMath.deadzone(cam_focus, position, CameraMath.box_for_speed(cam_v.length()))
	_idle_t = 0.0 if cam_v.length() > 8.0 else _idle_t + delta
	cam_focus = CameraMath.recenter(cam_focus, position, _idle_t, delta)
	camera.offset = CameraMath.snap(look + pull + (cam_focus - position)) + sh
	var zt := TargetMath.zoom_value(TargetMath.effective_zoom(zoom_step, zoom_bias))
	if _base_zoom <= 0.0:
		_base_zoom = camera.zoom.x   # start from the zoom set in _ready (or a --zoom= flag)
	if absf(_base_zoom - zt) > 0.01:
		_base_zoom = move_toward(_base_zoom, zt, delta * 8.0)  # quick glide between zoom steps
	# sprint zoom punch: a quick kick out when the sprint starts, then a slight hold while running
	var lvl := CameraMath.sprint_level(_sprint, PlayerMath.SPRINT_MULT)
	if CameraMath.sprint_starts(_sprint_lvl, lvl):
		_punch = 1.0
	_sprint_lvl = lvl
	_punch = CameraMath.punch_decay(_punch, delta)
	camera.zoom = Vector2.ONE * _base_zoom * CameraMath.sprint_zoom(lvl, _punch)
	# rendering is pixel-snapped by the project setting; the body keeps sub-pixel position for smooth accel

func shake(amp: float = 1.0, secs: float = 0.15) -> void:
	shake_amp = amp
	shake_total = secs
	shake_left = secs

func push(from: Vector2, force: float = 1.0) -> void:
	knock = HitMath.knockback(from, position, force)

## The forward step of a club blow; runs through `knock`, so walls still stop it.
func lunge(chain: int) -> void:
	knock += CombatModel.lunge_velocity(CombatModel.facing_vec(facing), chain, HitMath.KNOCK_DECAY)

func swing() -> void:
	## Show the tool pose briefly (called by main when a tool is used).
	swing_total = PoseMath.swing_time(held_tool)
	tool_t = swing_total
	squash_left = 0.22

func _hold_sheet(tex: Texture2D, frames: int) -> void:
	if held.texture != tex:
		held.frame = 0
		held.texture = tex
		held.hframes = frames

func _update_held() -> void:
	var f := ToolUse.held_frame(held_tool)
	if tool_t <= 0.0 or f < 0 or fish_pose >= 0:
		held.visible = false
		return
	held.visible = true
	var k := PoseMath.progress(tool_t, swing_total)
	var col := PoseMath.frame(held_tool, k)
	if held_tool == "spear":   # its own long sprite, laid along the way you face and pushed through the fists
		_hold_sheet(_spear_tex, 1)
		held.flip_h = false
		held.offset = Vector2(6, 0)
		held.position = PoseMath.grip(col, facing) * sprite.scale + PoseMath.reach_offset(held_tool, k, facing).round()
		held.z_index = -1 if PoseMath.behind(col, facing) else 1
		held.rotation = CombatModel.facing_vec(facing).angle()
		return
	_hold_sheet(_tool_sheet, _tool_sheet.get_width() / 16)
	held.frame = f
	held.flip_h = facing == PlayerMath.Facing.LEFT
	if PoseMath.has_grip(col):   # posed tools: the handle sits in the drawn fists
		held.offset = PoseMath.grip_offset(held_tool, held.flip_h)
		held.position = PoseMath.grip(col, facing) * sprite.scale
		held.z_index = -1 if PoseMath.behind(col, facing) else 1
		held.rotation = PoseMath.rotation_for(PoseMath.tool_deg(held_tool, k, facing), -1.0 if held.flip_h else 1.0)
		return
	held.offset = Vector2.ZERO
	var dir := {PlayerMath.Facing.DOWN: Vector2(7, -12), PlayerMath.Facing.UP: Vector2(-7, -26), PlayerMath.Facing.LEFT: Vector2(-10, -17), PlayerMath.Facing.RIGHT: Vector2(10, -17)}
	held.position = dir[facing]
	held.z_index = -1 if facing == PlayerMath.Facing.UP else 1
	var a := 0.0 if held_tool == "bow" else HitMath.swing_angle(tool_t, swing_total)
	held.rotation = -a if held.flip_h else a

func _anim_clock() -> float:
	return float(Time.get_ticks_msec()) / 1000.0
