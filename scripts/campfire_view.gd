class_name CampfireView
extends Node2D
## Burning campfires you built (run 106): looping flames, a warm flickering light pool that is strongest at night,
## embers that rise on the heat and drift downwind (CampfireMath), and the heat that dries you off.

const FLAME: Texture2D = preload("res://assets/sprites/campfire_flame.png")

var weather: WeatherView
var hidden_cb: Callable        # () -> true while indoors / underground / off-world
var force_lamp := -1.0         # demo/screens: pin the light strength
var _embers: Array = []        # [pos, vel, age, life]
var _acc := 0.0
var _t := 0.0
var _fires: Array = []         # Vector2 ember points of the placed campfires
var _sig := -1
var rain := 0.0                # set by Main from the weather: dims the flames, thickens the smoke, hisses (run 107)
var player: Node2D             # set by Main: who roasts and rests
var float_fx: FloatFx
var say_cb: Callable           # Main._say
var _smoke: Array = []         # [pos, vel, age, life, base_y]
var _hiss: Array = []          # [pos, age]
var _sacc := 0.0
var _hacc := 0.0
var _roast_id := ""            # recipe on the skewer while roasting
var _roast_t := 0.0
var _roast_fire := Vector2.ZERO
var _rest_t := -1.0            # >= 0 while the rest fade runs
var _rest_done := false
var _recipes: Dictionary = DataDB.load_json("recipes")
var _icons: Dictionary = DataDB.load_json("item_icons")
var _items_tex: Texture2D = load("res://assets/sprites/items.png")
var _fade: ColorRect

static func dress(body: Node2D) -> void:
	## Called by BuildView for a fire piece: a flame strip over the logs and its own light.
	var f := Sprite2D.new()
	f.texture = FLAME
	f.hframes = 4
	f.centered = false
	f.offset = Vector2(-8, -9 - 24)   # flame base on the embers, 9 px above the tile bottom
	f.frame = randi() % 4
	f.add_to_group("campfire_flames")
	f.set_meta("ph", randf() * 10.0)
	body.add_child(f)
	var l := PointLight2D.new()
	l.texture = Lantern.light_texture()
	l.texture_scale = 2.2
	l.color = Color(1.0, 0.7, 0.42)
	l.position = Vector2(0, -12)
	l.energy = 0.0
	l.visible = false
	l.add_to_group("campfire_lights")
	l.set_meta("ph", randf() * 10.0)
	body.add_child(l)

func _ready() -> void:
	z_index = 3   # embers over the y-sorted props
	var layer := CanvasLayer.new()
	layer.layer = 4
	_fade = ColorRect.new()
	_fade.color = Color(0.16, 0.08, 0.03, 0.0)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_fade)
	add_child(layer)

func near(pos: Vector2) -> Vector2:
	## The ember point of a campfire within reach of `pos`, else Vector2.INF.
	for f in fires():
		if (f as Vector2).distance_to(pos) < 44.0:
			return f
	return Vector2.INF

func busy() -> bool:
	return _roast_id != "" or _rest_t >= 0.0

func prompt_or(current: String, pos: Vector2) -> String:
	if busy():
		return "Roasting..." if _roast_id != "" else ""
	if near(pos) == Vector2.INF:
		return current
	var r := CampfireMath.roast_pick(GameState.bag, _recipes)
	var cook := "{interact}: Roast %s" % String(_recipes[r]["name"]) if r != "" else "Nothing to roast"
	return KeyBinds.fill(cook + "   Shift+{interact}: Rest by the fire")

func interact(pos: Vector2, shift: bool) -> bool:
	## E roasts one raw item on a skewer, Shift+E sits you down for an hour. True when a fire was in reach.
	if busy():
		return true
	var f := near(pos)
	if f == Vector2.INF:
		return false
	if shift:
		if CampfireMath.rest_minutes(GameState.clock.minutes) <= 0.0:
			_tell("Too late to sit out here: go to bed")
			return true
		_halt(true)
		_rest_t = 0.0
		_rest_done = false
		return true
	var r := CampfireMath.roast_pick(GameState.bag, _recipes)
	if r == "":
		_tell("Nothing to roast: bring raw meat, a perch or a potato")
		return true
	_halt(true)
	_roast_id = r
	_roast_t = 0.0
	_roast_fire = f
	return true

func _tell(t: String) -> void:
	if say_cb.is_valid():
		say_cb.call(t)

func _halt(on: bool) -> void:
	if player == null:
		return
	if on:
		player.velocity = Vector2.ZERO
		player.move_v = Vector2.ZERO
	player.set_physics_process(not on)

func _finish_roast() -> void:
	var r: Dictionary = _recipes[_roast_id]
	if CookModel.cook(GameState.bag, r):
		if float_fx != null and player != null:
			float_fx.pickup(player.position, String(r["makes"]), 1)
		_tell("Roasted " + String(r["name"]) + " over the fire")
	else:
		_tell("Your bag is full")
	_roast_id = ""
	_halt(false)

func _rest_step(delta: float) -> void:
	## A warm fade: dim in (0.6 s), the hour passes, dim out (0.6 s).
	_rest_t += delta
	var u := _rest_t / 0.6
	_fade.color.a = 0.75 * (u if u < 1.0 else maxf(2.0 - u, 0.0))
	if u >= 1.0 and not _rest_done:
		_rest_done = true
		var mins := CampfireMath.rest_minutes(GameState.clock.minutes)
		var gain := CampfireMath.rest_gain(mins, GameState.energy.value)
		GameState.clock.minutes += mins
		GameState.energy.value += gain
		if player != null:
			player.chill = 0.0
		_tell("You rest by the fire for %d minutes: +%d energy" % [int(mins), int(round(gain))])
	if u >= 2.0:
		_rest_t = -1.0
		_fade.color.a = 0.0
		_halt(false)

func fires() -> Array:
	var sig := GameState.build.placed.size()
	if sig != _sig:
		_sig = sig
		_fires.clear()
		for c in GameState.build.placed:
			if bool(GameState.build.defs.get(String(GameState.build.placed[c]), {}).get("fire", false)):
				_fires.append(CampfireMath.fire_pos(c))
	return _fires

func heat(pos: Vector2) -> int:
	return CampfireMath.heat_at(pos, fires())

func _storm() -> float:
	return clampf(((weather.now if weather != null else 0.0) - 0.6) / 0.4, 0.0, 1.0)

func _process(delta: float) -> void:
	_t += delta
	var hide: bool = hidden_cb.is_valid() and bool(hidden_cb.call())
	visible = not hide
	var lamp := force_lamp if force_lamp >= 0.0 else DayNight.lamp_strength(GameState.clock.minutes)
	for f in get_tree().get_nodes_in_group("campfire_flames"):
		var ph: float = f.get_meta("ph", 0.0)
		(f as Sprite2D).frame = int((_t + ph) * 9.0) % 4
	var strength := CampfireMath.fire_strength(rain)
	for f in get_tree().get_nodes_in_group("campfire_flames"):
		var sy := 0.55 + 0.45 * strength
		(f as Sprite2D).scale = Vector2(0.75 + 0.25 * strength, sy)   # beaten down, squat flames
		(f as Sprite2D).position.y = -9.0 * (1.0 - sy)                 # keep the flame base on the embers
		(f as Sprite2D).modulate = Color(1, 0.72 + 0.28 * strength, 0.55 + 0.45 * strength)   # redder, not see-through
	for l in get_tree().get_nodes_in_group("campfire_lights"):
		var pl := l as PointLight2D
		pl.visible = not hide
		pl.energy = (0.1 + 0.75 * lamp) * strength * CampfireMath.flicker(_t, float(l.get_meta("ph", 0.0)))
		pl.texture_scale = 2.2 * (0.97 + 0.03 * CampfireMath.flicker(_t * 0.5, 2.0))
	var list := fires()
	var wind := CampfireMath.breeze(PlayerMath.wind_angle(GameState.clock.day), _storm())
	if not hide and not list.is_empty():
		_acc += CampfireMath.spawn_rate(_storm()) * delta * list.size()
		while _acc >= 1.0 and _embers.size() < 60 * list.size():
			_acc -= 1.0
			var at: Vector2 = list[randi() % list.size()] + Vector2(randf_range(-4, 4), randf_range(-16, -8))   # off the flame tips
			_embers.append([at, Vector2(randf_range(-10, 10), randf_range(-30, -12)), 0.0, randf_range(0.9, 1.8)])
		_acc = minf(_acc, 1.0)
	for e in _embers:
		var r: Array = CampfireMath.ember_step(e[0], e[1], e[2], delta, wind)
		e[0] = r[0]
		e[1] = r[1]
		e[2] += delta
	_embers = _embers.filter(func(e) -> bool: return e[2] < e[3])
	if not hide and not list.is_empty():
		_sacc += CampfireMath.smoke_rate(rain) * delta * list.size()
		while _sacc >= 1.0 and _smoke.size() < 40 * list.size():
			_sacc -= 1.0
			var at: Vector2 = list[randi() % list.size()] + Vector2(randf_range(-3, 3), -18)
			_smoke.append([at, Vector2(randf_range(-4, 4), -6), 0.0, randf_range(2.4, 3.6), at.y])
		_sacc = minf(_sacc, 1.0)
		_hacc += CampfireMath.hiss_rate(rain) * delta * list.size()
		while _hacc >= 1.0:
			_hacc -= 1.0
			_hiss.append([list[randi() % list.size()] + Vector2(randf_range(-11, 11), randf_range(-4, 3)), 0.0])
		_hacc = minf(_hacc, 1.0)
	for sm in _smoke:
		var r2: Array = CampfireMath.smoke_step(sm[0], sm[1], sm[2], delta, wind, sm[4])
		sm[0] = r2[0]
		sm[1] = r2[1]
		sm[2] += delta
	_smoke = _smoke.filter(func(e) -> bool: return e[2] < e[3])
	for h in _hiss:
		h[1] += delta
	_hiss = _hiss.filter(func(e) -> bool: return e[1] < 0.5)
	if _roast_id != "":
		_roast_t += delta
		if _roast_t >= CampfireMath.ROAST_T:
			_finish_roast()
	if _rest_t >= 0.0:
		_rest_step(delta)
	queue_redraw()

func _draw() -> void:
	for sm in _smoke:   # soft grey puffs behind the sparks: a dark core and a pale lit rim
		var a := CampfireMath.smoke_alpha(sm[2], sm[3], rain)
		var rad := CampfireMath.smoke_radius(sm[2])
		var g := 0.42 - 0.08 * rain
		var c0 := (sm[0] as Vector2).round()
		draw_circle(c0, rad, Color(g, g * 0.98, g * 0.96, a))
		draw_circle(c0 + Vector2(-rad * 0.3, -rad * 0.3).round(), rad * 0.55, Color(g + 0.2, g + 0.19, g + 0.18, a * 0.6))
	for h in _hiss:   # white steam where raindrops hit the hot stones
		var u: float = h[1] / 0.5
		var hp: Vector2 = ((h[0] as Vector2) + Vector2(0, -12.0 * u)).round()
		var ha := 0.6 * (1.0 - u)
		draw_rect(Rect2(hp - Vector2(1, 1), Vector2(2, 2)), Color(0.95, 0.96, 1.0, ha))
		draw_rect(Rect2(hp + Vector2(-2, -3 - 2.0 * u), Vector2(1 + 2.0 * u, 1)), Color(0.9, 0.92, 0.96, ha * 0.6))
	if _roast_id != "" and player != null:
		_draw_skewer()
	for e in _embers:
		var g := CampfireMath.ember_glow(e[2], e[3])
		var p: Vector2 = (e[0] as Vector2).round()
		var c := CampfireMath.ember_color(g)
		if g > 0.55:   # a soft halo round the hottest sparks
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(4, 4)), Color(c.r, c.g * 0.6, c.b * 0.3, 0.3 * g))
		draw_rect(Rect2(p, Vector2(2, 2) if g > 0.45 else Vector2.ONE), Color(c.r, c.g, c.b, 0.5 + 0.5 * g))

func _draw_skewer() -> void:
	## A stick from your hands out over the flames with the food browning at its tip (CampfireMath.roast_tint).
	var hand: Vector2 = player.position + Vector2(signf(_roast_fire.x - player.position.x) * 6.0, -10)
	var tip: Vector2 = _roast_fire + Vector2(0, -14 + 1.5 * sin(_roast_t * 9.0))
	draw_line(hand.round(), tip.round(), Color(0.36, 0.22, 0.12), 2.0)
	draw_line(hand.round() + Vector2(0, -1), tip.round() + Vector2(0, -1), Color(0.6, 0.42, 0.25), 1.0)
	var r: Dictionary = _recipes[_roast_id]
	var raw := String((r["needs"] as Dictionary).keys()[0])
	var n := maxi(1, _items_tex.get_width() / 16)
	var fr := int(_icons.get(raw, 0))
	var src := Rect2((fr % n) * 16, (fr / n) * 16, 16, 16)
	draw_texture_rect_region(_items_tex, Rect2(tip.round() - Vector2(6, 6), Vector2(12, 12)), src, CampfireMath.roast_tint(_roast_t / CampfireMath.ROAST_T))
