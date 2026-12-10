class_name SfxDirector
extends Node
## Wires play to sound (Sfx + SfxSynth): footsteps, tool results, money, menus and the weather ambience.
## main.gd only creates it and calls `play` for one-off events. N mutes.

var m   # Main
var sfx := Sfx.new()
var music := MusicPlayer.new()
var _money := 0
var _menu := false
var ticks := 0   # QA count of indicator ticks heard

func _indicator_ticks() -> void:
	## Run 109: the click of a blinker relay, from your own car's dash or a blinking car near you.
	if m._indoors() or _menu_open():
		return
	var heard: Array = []
	if m.car != null and m.car.lamps != null and m.car.driving and m.car.lamps.edge != 0:
		heard.append([m.car.lamps.edge, CarLamps.tick_gain(0.0, true)])
	if m.traffic != null:
		for v in m.traffic.cars:
			var l = v.get("lamps")
			if l != null and is_instance_valid(l) and (l as CarLamps).edge != 0:
				var g := CarLamps.tick_gain((l as CarLamps).global_position.distance_to(m.player.position), false)
				if g > 0.01:
					heard.append([(l as CarLamps).edge, g])
	var best: Array = []
	for h in heard:   # one tick a frame is plenty: the loudest relay wins
		if best.is_empty() or float(h[1]) > float(best[1]):
			best = h
	if not best.is_empty():
		ticks += 1
		play("indicator_tick", float(best[1]), 1.0 if int(best[0]) > 0 else 0.8)
var _rev_t := -1.0   # s the van has been backing up (-1: not reversing)
var beeps := 0       # QA count of reversing beeps

func _reverse_beeper(delta: float) -> void:
	## Run 112: a work van you drive beeps while it backs up.
	var on: bool = m.car != null and m.car.lamps != null and m.car.driving and m.car.lamps.reversing and CarLamps.has_beeper(String(m.car.lamps.style))
	if not on:
		_rev_t = -1.0
		return
	var prev := _rev_t
	_rev_t = maxf(_rev_t, 0.0) + (0.0 if prev < 0.0 else delta)
	if CarLamps.beep_due(prev, _rev_t):
		beeps += 1
		play("reverse_beep", 0.55)

var _near_water := 0.0
var _water_t := 0.0

const TOOL_SOUNDS := {"Tilled": "hoe", "Watered": "water_pour"}

func setup(main) -> void:
	m = main
	add_child(sfx)
	add_child(music)
	_money = GameState.money
	m.player.footstep.connect(_step)
	m.bow.sound.connect(func(n: String): play(n))
	m.bow.impact.connect(func(at: Vector2, kind: String):
		if kind == "water":   # BowView draws the splash (ArrowSplashFx)
			play("plop")
			return
		play("arrow_hit", 1.0 if kind != "ground" else 0.5)
		if kind == "game":   # wood and ground draw their own PuffFx (BowView)
			ImpactFx.spawn(m.world, at, kind))
	m.car.kerb_thump.connect(func(s: float):
		if not Sfx.vehicles_hushed:
			play("step_wood", 0.35 + 0.5 * s, 0.55))
	m.drops_view.picked.connect(func(_id, _n): play("pickup"))
	m.isle_view.found.connect(func(_id, _at): play("pickup"))
	m.forage_view.found.connect(func(_id, _at): play("pickup"))

func play(name: String, gain: float = 1.0, pitch: float = 1.0) -> void:
	sfx.play(name, gain, pitch)

func tool_result(tool: String, msg: String) -> void:
	## Called after a tool use that did something.
	if TOOL_SOUNDS.has(msg):
		play(TOOL_SOUNDS[msg])
	elif tool == "axe" and msg.begins_with("Got"):
		play("tree_fall")
	elif tool == "axe" and msg == "Hit":
		play("chop")
	elif tool == "pickaxe" and (msg == "Hit" or msg.begins_with("Got")):
		play("mine")
	elif tool == "scythe":
		play("swing")
	elif msg.begins_with("Harvested"):
		play("pickup")

static func water_nearness(gen, pos: Vector2) -> float:
	## 0..1 from the closest water within 6 tiles (drives the lapping-waves loop).
	var c := Vector2i(floori(pos.x / 32.0), floori(pos.y / 32.0))
	var best := 99.0
	for dy in range(-6, 7, 2):
		for dx in range(-6, 7, 2):
			if gen.sdf_at(c.x + dx, c.y + dy) < 0.0:
				best = minf(best, Vector2(dx, dy).length())
	return clampf(1.0 - best / 7.0, 0.0, 1.0)

func _step() -> void:
	var c := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))
	var on_wood: bool = c in m.world.gen.dock or IsleModel.is_jetty(c)
	var name := SfxSynth.footstep_name(m.world.gen.tile_at(c.x, c.y), GameState.clock.season(), m._indoors(), m.rain_today, on_wood or m.world.gen.has_bridge(c))
	play(name, 0.8 if m.player.sprinting else 0.5)

func _menu_open() -> bool:
	for v in [m.shop, m.dealer, m.inv_view, m.craft_view, m.chest_view, m.cook_view, m.bus_view, m.forge_view, m.butcher_view, m.smelt_view, m.upgrade_view, m.garage_view, m.journal_view]:
		if v.visible:
			return true
	return m.map_view.is_open() or m.story_view.log_open()

func _update_music(hour: float) -> void:
	var boss: Object = m.cave.boss if m.cave.active else null
	var fight: bool = boss != null and is_instance_valid(boss) and not (boss.model.state in ["sleep", "dead"])
	var on_title: bool = m.welcome != null and m.welcome.active
	var fair := MusicSynth.fair_on(not FestivalModel.on(GameState.clock.day).is_empty(), GameState.clock.minutes, m.fest.ground.near_plaza())
	music.set_mood(MusicSynth.mood_for(GameState.clock.season(), hour, m.cave.active, fight, on_title, fair))
	music.duck = 1.0 - 0.4 * clampf(m.weather.now, 0.0, 1.0)

func _process(delta: float) -> void:
	if m == null:
		return
	_water_t -= delta
	if _water_t <= 0.0:
		_water_t = 0.4
		_near_water = 0.0 if m._indoors() else water_nearness(m.world.gen, m.player.position)
	var hour := fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0)
	sfx.set_ambience(SfxSynth.ambience_levels(m.weather.now, hour, GameState.clock.season(), m.interior.active, _near_water, m.cave.active), delta)
	_update_music(hour)
	if GameState.money != _money:
		play("coin", 0.8, 1.0 if GameState.money > _money else 0.82)
		_money = GameState.money
	_indicator_ticks()
	_reverse_beeper(delta)
	var open := _menu_open()
	Sfx.vehicles_hushed = open or m._indoors()
	if open != _menu:
		_menu = open
		play("ui_open" if open else "ui_close", 0.7)

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_N:
		m._say("Sound off (N)" if sfx.toggle_mute() else "Sound on (N)")
