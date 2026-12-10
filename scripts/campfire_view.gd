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
	for l in get_tree().get_nodes_in_group("campfire_lights"):
		var pl := l as PointLight2D
		pl.visible = not hide
		pl.energy = (0.1 + 0.75 * lamp) * CampfireMath.flicker(_t, float(l.get_meta("ph", 0.0)))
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
	queue_redraw()

func _draw() -> void:
	for e in _embers:
		var g := CampfireMath.ember_glow(e[2], e[3])
		var p: Vector2 = (e[0] as Vector2).round()
		var c := CampfireMath.ember_color(g)
		if g > 0.55:   # a soft halo round the hottest sparks
			draw_rect(Rect2(p - Vector2(1, 1), Vector2(4, 4)), Color(c.r, c.g * 0.6, c.b * 0.3, 0.3 * g))
		draw_rect(Rect2(p, Vector2(2, 2) if g > 0.45 else Vector2.ONE), Color(c.r, c.g, c.b, 0.5 + 0.5 * g))
