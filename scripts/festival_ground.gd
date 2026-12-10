class_name FestivalGround
extends Node2D
## The Port Halden plaza dressed for a festival day: show table, treat stall, the season's centrepiece, poles with
## swinging bunting and lanterns, neighbours standing about, and fireworks at night. Rules in FestivalModel.

const SHEET := "res://assets/sprites/festival.png"
const FRAME := Vector2(64, 96)
const TABLE := Vector2(5840, 190)
const STALL := Vector2(5936, 226)
const CENTRE := Vector2(5736, 234)
const MORTAR := Vector2(5840, 200)
const POLES := [Vector2(5694, 184), Vector2(5986, 184), Vector2(5986, 266), Vector2(5694, 266)]
const SPANS := [[0, 1], [1, 2], [3, 0]]
const KNOT := Vector2(0, -72)
const NEAR := 760.0
const CROWD := [   # offset from the table, outfit, facing (0 down, 1 left, 2 up, 3 right)
	[Vector2(-44, -6), 5, 3], [Vector2(46, -10), 6, 1], [Vector2(-50, 74), 7, 3], [Vector2(40, 66), 1, 2],
	[Vector2(112, 8), 2, 1], [Vector2(-132, -2), 0, 3], [Vector2(16, -28), 3, 0], [Vector2(-16, 72), 6, 2]]
const FLAGS := [Color(0.86, 0.26, 0.24), Color(0.96, 0.78, 0.26), Color(0.30, 0.55, 0.82), Color(0.42, 0.68, 0.34), Color(0.93, 0.92, 0.86)]
const SPARKS := [Color(1.0, 0.55, 0.35), Color(1.0, 0.85, 0.40), Color(0.55, 0.85, 1.0), Color(0.75, 1.0, 0.55), Color(1.0, 0.60, 0.90)]

signal sound(name: String, gain: float, pitch: float)
signal fireworks_started

var world: Node2D
var player: Node2D
var wind_cb: Callable    # () -> -1..1
var built_day := -1
var nodes: Array = []
var crowd: Array = []    # {sprite, outfit, facing, phase}
var kids: Array = []     # Pip and Wren's sprites (FestKids: round the centrepiece by day)
var kid_tex: Texture2D = load(KidLook.SHEET)
var game_on_cb: Callable # () -> bool: the festival game is being played (the kids are in it, not out here)
var sky_layer: CanvasLayer
var sky: Control
var t := 0.0
var show_t := -1.0       # seconds since tonight's fireworks began
var _booms := -1

func _init() -> void:
	z_index = 6
	sky_layer = CanvasLayer.new()
	sky_layer.layer = 1
	sky = Control.new()
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	sky.material = add
	sky.draw.connect(_draw_sky)
	sky_layer.add_child(sky)
	add_child(sky_layer)

## Builds or clears the decorations to match the day. `season_index` picks the centrepiece.
func sync(day: int) -> void:
	var want := day if not FestivalModel.on(day).is_empty() else -1
	if want == built_day:
		return
	built_day = want
	for n in nodes:
		n.queue_free()
	nodes.clear()
	crowd.clear()
	kids.clear()
	queue_redraw()
	if want < 0:
		return
	var season := int(FestivalModel.on(day)["season"])
	_prop(0, TABLE, Vector2(52, 14))
	_prop(1, STALL, Vector2(48, 14))
	_prop(3 + season, CENTRE, Vector2(30, 14))
	for p in POLES:
		_prop(2, p, Vector2(8, 8))
		var l := PointLight2D.new()
		l.texture = Lantern.light_texture()
		l.color = Color(1.0, 0.72, 0.40)
		l.texture_scale = 0.9
		l.position = p + Vector2(9, -56)
		l.energy = 0.0
		l.add_to_group("night_lights")
		_keep(l)
	for c in CROWD:
		var s := NpcLook.make_sprite(int(c[1]))
		s.position = TABLE + c[0]
		_keep(s)
		var shadow := World.make_shadow(20.0)   # a child, so it follows the spectator and hides with them
		shadow.position = Vector2(0, -1)
		shadow.set_meta("base_pos", shadow.position)
		s.add_child(shadow)
		crowd.append({"sprite": s, "outfit": int(c[1]), "facing": int(c[2]), "phase": float(crowd.size()) * 1.7, "home": s.position, "shuffle": Vector2.ZERO})
	for k in KidLook.KIDS.size():
		var s := Sprite2D.new()
		s.texture = kid_tex
		s.hframes = KidLook.COLS
		s.vframes = 4 * KidLook.KIDS.size()
		s.offset = Vector2(0, -22)
		s.scale = Vector2.ONE * FestKids.SCALE
		s.visible = false
		var shadow := World.make_shadow(16.0)
		shadow.position = Vector2(0, -1)
		shadow.set_meta("base_pos", shadow.position)
		s.add_child(shadow)
		_keep(s)
		kids.append(s)

func _keep(n: Node) -> void:
	world.add_child(n)
	nodes.append(n)

func _prop(frame: int, base: Vector2, solid: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = load(SHEET)
	s.hframes = 8
	s.frame = frame
	s.offset = Vector2(0, FRAME.y * 0.5 - 92.0)
	s.position = base
	_keep(s)
	var body := StaticBody2D.new()
	body.position = base + Vector2(0, -solid.y * 0.5 - 1.0)
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = solid
	cs.shape = rs
	body.add_child(cs)
	_keep(body)

func near_plaza() -> bool:
	return player != null and player.position.distance_to(TABLE) < NEAR and not bool(player.get("indoors"))

## Called every frame by FestivalView with the clock.
func tick(delta: float, minutes: float) -> void:
	t += delta
	var live := built_day >= 0 and FestivalModel.open_at(minutes)
	for c in crowd:
		var s: Sprite2D = c["sprite"]
		s.visible = live
		if live and player != null:
			c["shuffle"] = FestivalMath.crowd_shuffle(c["shuffle"], c["home"], player.position, delta)
			s.position = c["home"] + (c["shuffle"] as Vector2).round()
		var watching := show_t >= 0.0
		var cheer := maxf(0.0, sin(t * 6.0 + c["phase"])) * 3.0 if watching and fmod(t + c["phase"], 4.0) < 1.0 else 0.0
		s.offset.y = -22.0 - roundf(cheer)
		s.frame = NpcLook.frame(c["outfit"], 2 if watching else c["facing"], 0)
	var game_on: bool = game_on_cb.is_valid() and bool(game_on_cb.call())
	var out := built_day >= 0 and FestKids.out_at(built_day, minutes, game_on)
	for k in kids.size():
		var s: Sprite2D = kids[k]
		s.visible = out
		if out:
			s.position = FestKids.pos(k, t).round()
			s.offset.y = -22.0 - FestKids.bob(k, t)
			s.frame = KidLook.frame(k, FestKids.facing(k, t), FestKids.column(k, t))
	var firing := built_day >= 0 and FestivalModel.fireworks_at(minutes) and near_plaza()
	if firing and show_t < 0.0:
		show_t = 0.0
		_booms = -1
		fireworks_started.emit()
	elif not firing:
		show_t = -1.0
	if show_t >= 0.0:
		show_t += delta
		var burst := int(floor((show_t - FestivalMath.RISE) / FestivalMath.EVERY))
		if burst > _booms:
			_booms = burst
			sound.emit("build_thud", 0.45, 0.55 + 0.05 * float(burst % 4))
	if built_day >= 0 and near_plaza():
		queue_redraw()
	sky.size = get_viewport().get_visible_rect().size
	sky.queue_redraw()

func _draw() -> void:
	if built_day < 0:
		return
	var wind: float = float(wind_cb.call()) if wind_cb.is_valid() else 0.0
	for span in SPANS:
		var a: Vector2 = POLES[span[0]] + KNOT
		var b: Vector2 = POLES[span[1]] + KNOT
		var sag := 10.0 + a.distance_to(b) * 0.045
		var line := PackedVector2Array()
		for i in 21:
			line.append(FestivalMath.rope(a, b, i / 20.0, sag, t, wind))
		draw_polyline(line, Color(0.22, 0.14, 0.09), 1.0)
		var flags := int(a.distance_to(b) / 13.0)
		for i in range(1, flags):
			var at := FestivalMath.rope(a, b, float(i) / flags, sag, t, wind).round()
			var tip := at + Vector2(roundf(wind * 4.0 + sin(t * 5.0 + i * 1.3) * (0.7 + absf(wind) * 2.0)), 9)
			var col: Color = FLAGS[i % FLAGS.size()]
			draw_colored_polygon(PackedVector2Array([at + Vector2(-4, 0), at + Vector2(4, 0), tip]), col)
			draw_polyline(PackedVector2Array([at + Vector2(-4, 0), tip, at + Vector2(4, 0)]), Color(0.18, 0.11, 0.09, 0.8), 1.0)

## Fireworks are drawn on the screen's own sky, above the plaza lights and the night tint.
func _draw_sky() -> void:
	if show_t < 0.0:
		return
	var mortar := Vector2(sky.size.x * 0.5, sky.size.y * 0.68)
	var newest := int(floor(show_t / FestivalMath.EVERY))
	for n in range(maxi(0, newest - 2), newest + 1):
		var age := show_t - n * FestivalMath.EVERY
		var shell := FestivalMath.shell(n)
		var col: Color = SPARKS[shell["color"]]
		if age < FestivalMath.RISE:
			for k in 5:
				var back := maxf(0.0, age - k * 0.035)
				var at: Vector2 = mortar + shell["from"] + FestivalMath.fly(shell["vel"], back, FestivalMath.SHELL_DRAG)
				sky.draw_rect(Rect2(at.round() - Vector2.ONE, Vector2(3, 3)), Color(1.0, 0.82, 0.55, 1.0 - k * 0.2))
			continue
		var boom := age - FestivalMath.RISE
		if boom > FestivalMath.SPARK_LIFE:
			continue
		var centre := mortar + FestivalMath.burst_at(n)
		var a := FestivalMath.spark_alpha(boom)
		if boom < 0.3:
			sky.draw_circle(centre, 90.0 * (1.0 - boom * 2.0), Color(col.r, col.g, col.b, 0.22))
		sky.draw_circle(centre, 30.0 + 70.0 * minf(1.0, boom * 2.0), Color(col.r, col.g, col.b, 0.07 * a))   # the glow it throws on the night
		for i in FestivalMath.SPARKS:
			var tip := (centre + FestivalMath.spark(n, i, boom)).round()
			var tail := (centre + FestivalMath.spark(n, i, maxf(0.0, boom - 0.2))).round()
			sky.draw_line(tail, tip, Color(col.r, col.g, col.b, a * 0.6), 2.0)
			if boom < 1.0 or (i + int(t * 14.0)) % 3 != 0:   # the last sparks crackle
				sky.draw_rect(Rect2(tip - Vector2(2, 2), Vector2(4, 4)), Color(col.r, col.g, col.b, a))
				sky.draw_rect(Rect2(tip - Vector2.ONE, Vector2(2, 2)), Color(1.0, 0.97, 0.9, a * a))
