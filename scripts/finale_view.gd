class_name FinaleView
extends Node2D
## The Act 2 finale in the world: grandmother's tin glinting at the lighthouse, her mine cache, and the Vance
## night test launch (a short skippable scene with its own camera). Rules: FinaleSpots, physics: LaunchMath.

signal story_event(name: String)
signal said(msg: String)
signal sound(name: String, gain: float, pitch: float)
signal started
signal ended

const HINT_EVERY := 25.0

var player: Player
var busy_cb: Callable        # () -> true while another screen or room is up
var driving_cb: Callable     # () -> bool
var wanted_cb: Callable      # () -> bool
var running := false
var t := 0.0
var state := {"alt": 0.0, "vel": 0.0}
var puffs: Array = []
var _spawn := 0.0
var _beat := 99
var _hint_t := 0.0
var _clock := 0.0
var _released := false
var _rng := RandomNumberGenerator.new()
var _cam: Camera2D
var _from := Vector2.ZERO
var _rocket: Sprite2D
var _tin: Sprite2D
var _glow: PointLight2D
var _fx: Node2D        # flame and smoke, above the rocket's pad
var _ui: Control

func setup(p: Player) -> FinaleView:
	player = p
	z_index = 20
	_rng.seed = 7
	_tin = Sprite2D.new()
	_tin.texture = load("res://assets/sprites/claim_tin.png")
	_tin.position = FinaleSpots.cell_centre(FinaleSpots.LIGHT_CELL)
	_tin.z_index = -19
	_tin.visible = false
	add_child(_tin)
	_rocket = Sprite2D.new()
	_rocket.texture = load("res://assets/sprites/test_rocket.png")
	_rocket.offset = Vector2(0, -52)
	_rocket.visible = false
	add_child(_rocket)
	_fx = Node2D.new()
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_glow = PointLight2D.new()
	_glow.texture = Lantern.light_texture()
	_glow.texture_scale = 5.0
	_glow.color = Color(1.0, 0.62, 0.28)
	_glow.visible = false
	add_child(_glow)
	var layer := CanvasLayer.new()
	layer.layer = 12
	_ui = Control.new()
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.draw.connect(_draw_ui)
	_ui.visible = false
	layer.add_child(_ui)
	add_child(layer)
	return self

static func hour_now() -> float:
	return fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0)

func step_id() -> String:
	var a: Dictionary = GameState.story.active()
	return "" if a.is_empty() else str(a["step"]["id"])

static func rocket_base() -> Vector2:
	return FinaleSpots.cell_centre(FinaleSpots.ROCKET_CELL) + Vector2(0, 12)

## E at the lighthouse tin. True if the press was used.
func try_interact() -> bool:
	if running or step_id() != FinaleSpots.LIGHT_STEP or not FinaleSpots.at_light(player.position):
		return false
	sound.emit("pickup", 0.9, 0.8)
	story_event.emit("claim_light")
	return true

func prompt() -> String:
	if not running and step_id() == FinaleSpots.LIGHT_STEP and FinaleSpots.at_light(player.position):
		return "{interact}: Dig up the rusty tin"
	return ""

func on_cave_floor(n: int) -> void:
	if step_id() == FinaleSpots.MINE_STEP and FinaleSpots.mine_found(n):
		sound.emit("pickup", 0.9, 0.7)
		story_event.emit("claim_mine")

func start() -> void:
	if running:
		return
	running = true
	t = 0.0
	state = {"alt": 0.0, "vel": 0.0}
	puffs.clear()
	_beat = 99
	_released = false
	var cam: Camera2D = player.camera
	_from = cam.get_screen_center_position()
	_cam = Camera2D.new()
	_cam.zoom = cam.zoom
	_cam.position = _from
	add_child(_cam)
	_cam.make_current()
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	_ui.visible = true
	started.emit()

## Ends the scene (also the skip) and lands the story beat.
func finish() -> void:
	if not running:
		return
	running = false
	puffs.clear()
	_rocket.visible = false
	_glow.visible = false
	_ui.visible = false
	if _cam != null:
		_cam.queue_free()
		_cam = null
	player.camera.make_current()
	player.set_physics_process(true)
	_fx.queue_redraw()
	ended.emit()
	story_event.emit("launch_seen")

func handle(e: InputEvent) -> bool:
	if not running:
		return false
	if t > 1.0 and (e.is_action_pressed("interact") or e.is_action_pressed("pause")):
		finish()
	return true

func _process(delta: float) -> void:
	_clock += delta
	_hint_t = maxf(0.0, _hint_t - delta)
	var id := step_id()
	var away: bool = busy_cb.is_valid() and busy_cb.call()
	_tin.visible = id == FinaleSpots.LIGHT_STEP
	_rocket.visible = running or (id == FinaleSpots.LAUNCH_STEP and FinaleSpots.launch_hour(hour_now()))
	if _rocket.visible and not running:
		_rocket.position = rocket_base()
		_rocket.rotation = 0.0
		_rocket.modulate.a = 1.0
	if _tin.visible:
		_fx.queue_redraw()
	if running:
		_run(delta)
	elif id == FinaleSpots.LAUNCH_STEP and not away:
		var why := FinaleSpots.launch_blocker(player.position, hour_now(), driving_cb.call(), wanted_cb.call())
		if why == "":
			start()
		elif why != "far" and _hint_t <= 0.0:
			_hint_t = HINT_EVERY
			said.emit(FinaleSpots.blocker_hint(why))

func _run(delta: float) -> void:
	LaunchMath.climb(state, t, delta)
	t += delta
	var alt: float = state["alt"]
	if LaunchMath.phase(t) == "count" and LaunchMath.count_number(t) < _beat:
		_beat = LaunchMath.count_number(t)
		sound.emit("reel_click", 0.8, 0.6)
	if t >= LaunchMath.COUNT and _beat > 0:
		_beat = 0
		sound.emit("ship_horn", 0.5, 0.5)
	if not _released and t >= LaunchMath.RELEASE:
		_released = true
		sound.emit("tree_fall", 1.0, 0.45)
	var base := rocket_base()
	var lean := LaunchMath.tilt(alt)
	var shake := LaunchMath.shake(t, alt, base.distance_to(player.position) * 0.5)
	var jitter := Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * shake
	var drift := maxf(0.0, alt - LaunchMath.TURN_ALT) * lean * 0.6
	_rocket.position = base + Vector2(drift + (jitter.x * 0.3 if t < LaunchMath.RELEASE else 0.0), -alt)
	_rocket.rotation = lean
	_rocket.modulate.a = 1.0 - smoothstep(LaunchMath.GONE_ALT - 250.0, LaunchMath.GONE_ALT, alt)
	var power := LaunchMath.throttle(t) * _rocket.modulate.a
	if power > 0.05:
		_spawn += delta * 46.0 * power
		while _spawn >= 1.0:
			_spawn -= 1.0
			var side := (1.0 if _rng.randf() < 0.5 else -1.0) * _rng.randf_range(0.3, 1.0)
			var p := LaunchMath.puff(alt, side, _rng.randf())
			p["pos"] += Vector2(drift, 0)
			puffs.append(p)
	elif t < LaunchMath.COUNT and _rng.randf() < delta * 6.0:   # venting steam in the countdown
		var v := LaunchMath.puff(0.0, 0.18 if _rng.randf() < 0.5 else -0.18, 0.0)
		v["r"] = 2.5
		v["life"] = 1.6
		puffs.append(v)
	puffs = puffs.filter(func(q): return LaunchMath.step_puff(q, 6.0, delta))
	_glow.visible = power > 0.02
	_glow.position = base + Vector2(drift, -minf(alt, 260.0) + 6.0)
	_glow.energy = power * (1.1 + 0.15 * sin(_clock * 31.0)) * exp(-alt / 700.0)
	var look := base + Vector2(0, -50.0 - LaunchMath.camera_rise(alt))
	_cam.position = _from.lerp(look, LaunchMath.camera_blend(t))
	_cam.offset = jitter.round()
	_fx.queue_redraw()
	_ui.size = get_viewport().get_visible_rect().size
	_ui.queue_redraw()
	if t >= LaunchMath.LENGTH:
		finish()

## Colour that stays bright under the night CanvasModulate.
func _glowing(c: Color) -> Color:
	var tint := DayNight.tint(GameState.clock.minutes)
	return Color(c.r / maxf(tint.r, 0.2), c.g / maxf(tint.g, 0.2), c.b / maxf(tint.b, 0.2), c.a)

func _draw_fx() -> void:
	if _tin.visible:   # a four-point glint over the tin
		var k := maxf(0.0, sin(_clock * 3.0))
		var at := _tin.position + Vector2(4, -6)
		var col := _glowing(Color(1.0, 0.95, 0.6, k))
		_fx.draw_line(at - Vector2(4.0 * k, 0), at + Vector2(4.0 * k, 0), col, 1.0)
		_fx.draw_line(at - Vector2(0, 4.0 * k), at + Vector2(0, 4.0 * k), col, 1.0)
	if not running:
		return
	var base := rocket_base()
	var power := LaunchMath.throttle(t) * _rocket.modulate.a
	var heat := clampf(1.0 - float(state["alt"]) / 220.0, 0.0, 1.0) * power
	for p in puffs:   # smoke, lit orange from below while the flame is near the ground
		var pos: Vector2 = base + p["pos"]
		var r := LaunchMath.puff_radius(p)
		var a := LaunchMath.puff_alpha(p)
		var near := heat * clampf(1.0 - pos.distance_to(base) / 130.0, 0.0, 1.0)
		var body := Color(0.62, 0.62, 0.68).lerp(Color(1.0, 0.66, 0.34), near)
		_fx.draw_circle(pos.round(), r, Color(body.darkened(0.28), a * 0.9))
		_fx.draw_circle((pos + Vector2(-r * 0.18, -r * 0.22)).round(), r * 0.72, Color(body, a))
		_fx.draw_circle((pos + Vector2(-r * 0.3, -r * 0.36)).round(), r * 0.34, Color(body.lightened(0.25), a * 0.8))
	if power > 0.02:
		var nozzle := _rocket.position + Vector2(0, -3).rotated(_rocket.rotation)
		var down := Vector2(0, 1).rotated(_rocket.rotation)
		var right := down.orthogonal()
		var lick := 1.0 + 0.18 * sin(_clock * 47.0) + 0.1 * sin(_clock * 29.0)
		var length := (20.0 + 38.0 * smoothstep(0.0, 120.0, float(state["alt"]))) * power * lick
		if float(state["alt"]) < length:   # the pad turns the flame aside
			length = maxf(float(state["alt"]) + 8.0, 10.0)
			_fx.draw_circle(base + Vector2(0, -3), 9.0 * power * lick, _glowing(Color(1.0, 0.55, 0.15, 0.75)))
		for layer in [[7.0, 1.0, Color(0.98, 0.45, 0.12, 0.9)], [4.5, 0.72, Color(1.0, 0.75, 0.2, 0.95)], [2.2, 0.45, Color(1.0, 0.98, 0.82, 1.0)]]:
			var w: float = layer[0] * power
			_fx.draw_colored_polygon(PackedVector2Array([nozzle - right * w * 0.6, nozzle + down * length * layer[1] * 0.35 - right * w,
				nozzle + down * length * layer[1], nozzle + down * length * layer[1] * 0.35 + right * w, nozzle + right * w * 0.6]), _glowing(layer[2]))

func _draw_ui() -> void:
	var size := _ui.size
	var bars := 26.0 * smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(LaunchMath.LENGTH - 0.6, LaunchMath.LENGTH, t))
	_ui.draw_rect(Rect2(0, 0, size.x, bars), Color(0.02, 0.02, 0.04))
	_ui.draw_rect(Rect2(0, size.y - bars, size.x, bars), Color(0.02, 0.02, 0.04))
	var font := ThemeDB.fallback_font
	var line := ""
	if LaunchMath.phase(t) == "count":
		line = "Loudspeaker: \"Test flight in %d...\"" % LaunchMath.count_number(t)
	elif t < LaunchMath.RELEASE + 1.5:
		line = "Loudspeaker: \"Ignition.\""
	elif t > 11.5:
		line = "Vance's rocket works."
	if line != "" and bars > 20.0:
		_ui.draw_string(font, Vector2(0, size.y - 9), line, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color(1.0, 0.9, 0.7))
	if t > 1.0:
		_ui.draw_string(font, Vector2(0, 17), KeyBinds.fill("{interact} / Esc: skip"), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 9, Color(0.75, 0.75, 0.8))
