class_name MoonFlightView
extends CanvasLayer
## The ride between the home pad and the Moon, drawn full screen and skippable: lift-off, the coast between the
## two worlds, and the descent. Timing and curves: FlightMath.

signal arrived(home: bool)
signal sound(name: String, gain: float, pitch: float)

var place := "Crater Marius"   # the site named in the caption
var arid := false              # the far end is the desert planet: rust dunes and a dusty sky
var verdant := false           # the far end is the jungle planet: green ground, air to billow in
var running := false
var homeward := false
var t := 0.0
var _phase := ""
var _ship: Texture2D = load("res://assets/sprites/moonship_flight.png")
var _canvas: Control

func _init() -> void:
	layer = 24
	_canvas = Control.new()
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_canvas.draw.connect(_draw_all)
	add_child(_canvas)
	visible = false

func start(to_home: bool) -> void:
	homeward = to_home
	running = true
	visible = true
	t = 0.0
	_phase = ""
	_canvas.size = get_viewport().get_visible_rect().size
	_canvas.queue_redraw()

func finish() -> void:
	if not running:
		return
	running = false
	visible = false
	arrived.emit(homeward)

## A scene takes every press; {interact} or Esc skips it.
func handle(e: InputEvent) -> bool:
	if not running:
		return false
	if t > 0.7 and (e.is_action_pressed("interact") or e.is_action_pressed("pause")):
		finish()
	return true

func _process(delta: float) -> void:
	if not running:
		return
	t += delta
	var p := FlightMath.phase(t)
	if p != _phase:
		_phase = p
		if p == "lift" or p == "descent":
			sound.emit("tree_fall", 1.0, 0.4)
		elif p == "coast":
			sound.emit("ship_horn", 0.35, 0.45)
	if p == "done":
		finish()
		return
	_canvas.size = get_viewport().get_visible_rect().size
	_canvas.queue_redraw()

func _stars(size: Vector2, drift: Vector2) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for i in 120:
		var depth := rng.randf_range(0.25, 1.0)
		var at := Vector2(rng.randf() * size.x, rng.randf() * size.y) + drift * depth
		at = Vector2(fposmod(at.x, size.x), fposmod(at.y, size.y)).round()
		_canvas.draw_rect(Rect2(at, Vector2.ONE * (2.0 if depth > 0.92 else 1.0)), Color(0.9, 0.93, 1.0, 0.3 + 0.65 * depth))

func _moon_disc(c: Vector2, r: float) -> void:
	_canvas.draw_circle(c, r, Color(0.52, 0.53, 0.57))
	_canvas.draw_circle(c + Vector2(-0.14, -0.14) * r, r * 0.8, Color(0.66, 0.67, 0.71))
	for spot in [[-0.4, -0.2, 0.2], [0.2, -0.5, 0.12], [0.15, 0.2, 0.28], [-0.35, 0.45, 0.13], [0.55, 0.02, 0.1]]:
		var at := c + Vector2(spot[0], spot[1]) * r
		_canvas.draw_circle(at, spot[2] * r, Color(0.44, 0.45, 0.5))
		_canvas.draw_circle(at + Vector2(0.18, 0.18) * spot[2] * r, spot[2] * r * 0.74, Color(0.57, 0.58, 0.62))

func _rocket(foot: Vector2, scale_: float, lean: float, power: float) -> void:
	_canvas.draw_set_transform(foot.round(), lean, Vector2.ONE * scale_)
	if power > 0.02:
		var lick := (26.0 + 5.0 * sin(t * 47.0) + 3.0 * sin(t * 29.0)) * power
		for flame in [[9.0, 1.0, Color(0.98, 0.45, 0.12, 0.9)], [6.0, 0.72, Color(1.0, 0.75, 0.2, 0.95)], [3.0, 0.45, Color(1.0, 0.98, 0.82)]]:
			var w: float = flame[0]
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.6, -8), Vector2(-w, -8 + lick * flame[1] * 0.35),
				Vector2(0, -8 + lick * flame[1]), Vector2(w, -8 + lick * flame[1] * 0.35), Vector2(w * 0.6, -8)]), flame[2])
	_canvas.draw_texture_rect_region(_ship, Rect2(Vector2(-32, -156), Vector2(64, 160)), Rect2(0, 0, 64, 160))
	_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

## Rolling ground clouds on Earth; in vacuum the blast only throws grit in flat fans.
func _blast(at: Vector2, k: float, earth: bool) -> void:
	for i in 18:
		var side := -1.0 if i % 2 == 0 else 1.0
		var spread := fposmod(i * 0.618 + t * 0.9, 1.0)
		var p := at + Vector2(side * spread * 150.0, -sin(spread * PI) * (22.0 if earth else 12.0) + (i % 5) * 2.0)
		if earth:
			_canvas.draw_circle(p.round(), 4.0 + 11.0 * spread, Color(0.7, 0.68, 0.7, k * (1.0 - spread) * 0.85))
		else:
			_canvas.draw_rect(Rect2(p.round(), Vector2(3, 2)), Color(0.82, 0.83, 0.87, k * (1.0 - spread)))

## The ring of dust thrown out when the legs touch: soft grey puffs on Earth, flat grit that flies further on the Moon.
func _touch_dust(at: Vector2, dt: float, earth: bool) -> void:
	var ring := LandingMath.dust_ring(dt, not earth)
	var r: float = ring["radius"]
	var a: float = ring["alpha"]
	for i in 16:
		var side := -1.0 if i % 2 == 0 else 1.0
		var share := 0.45 + 0.55 * fposmod(i * 0.618, 1.0)
		var x := side * r * share
		if earth:
			var puff := 5.0 + 9.0 * share * (1.0 - a * 0.4)
			_canvas.draw_circle((at + Vector2(x, -puff * 0.5 - (i % 3) * 3.0)).round(), puff, Color(0.72, 0.69, 0.66, a * 0.8))
		else:
			_canvas.draw_rect(Rect2((at + Vector2(x, -2.0 - (i % 4) * 2.0 * (1.0 - a))).round(), Vector2(4, 2)), Color(0.84, 0.85, 0.89, a))

func _verdant_disc(c: Vector2, r: float) -> void:
	_canvas.draw_circle(c, r, Color(0.1, 0.35, 0.3))
	_canvas.draw_circle(c + Vector2(-0.14, -0.14) * r, r * 0.8, Color(0.2, 0.55, 0.34))
	for spot in [[-0.35, -0.25, 0.3], [0.25, 0.15, 0.34], [-0.2, 0.45, 0.16], [0.45, -0.35, 0.14]]:
		_canvas.draw_circle(c + Vector2(spot[0], spot[1]) * r, spot[2] * r, Color(0.36, 0.66, 0.3))
	_canvas.draw_arc(c, r + 1.5, 0.0, TAU, 40, Color(0.6, 0.95, 0.9, 0.5), 2.0)

func _arid_disc(c: Vector2, r: float) -> void:
	_canvas.draw_circle(c, r, Color(0.55, 0.24, 0.18))
	_canvas.draw_circle(c + Vector2(-0.14, -0.14) * r, r * 0.8, Color(0.85, 0.48, 0.26))
	for band in [-0.35, 0.05, 0.42]:
		_canvas.draw_line(c + Vector2(-0.7, band) * r, c + Vector2(0.6, band - 0.12) * r, Color(0.98, 0.74, 0.45), maxf(1.0, r * 0.1))
	_canvas.draw_arc(c, r + 1.5, 0.0, TAU, 40, Color(1.0, 0.72, 0.5, 0.45), 2.0)

func _arid_surface(size: Vector2, top: float) -> void:
	_canvas.draw_rect(Rect2(0, top, size.x, size.y - top + 200.0), Color(0.78, 0.45, 0.25))
	for i in 12:
		var x := fposmod(i * 131.0, size.x + 120.0) - 60.0
		var h := 14.0 + (i % 4) * 8.0
		_canvas.draw_colored_polygon(PackedVector2Array([Vector2(x - 70, top + 2), Vector2(x + 8, top - h), Vector2(x + 62, top + 2)]), Color(0.9, 0.58, 0.31))
		_canvas.draw_colored_polygon(PackedVector2Array([Vector2(x + 8, top - h), Vector2(x + 62, top + 2), Vector2(x + 14, top + 2)]), Color(0.58, 0.29, 0.24))

func _far_disc(c: Vector2, r: float) -> void:
	if arid:
		_arid_disc(c, r)
	elif verdant:
		_verdant_disc(c, r)
	else:
		_moon_disc(c, r)

## Jungle floor under a crowd of round canopies.
func _jungle_surface(size: Vector2, top: float) -> void:
	_canvas.draw_rect(Rect2(0, top, size.x, size.y - top + 200.0), Color(0.1, 0.27, 0.17))
	for i in 70:
		var x := fposmod(i * 53.7, size.x + 40.0) - 20.0
		var r := 10.0 + (i % 5) * 4.0
		_canvas.draw_circle(Vector2(x, top - 4.0 - (i % 3) * 5.0), r, Color(0.07, 0.2, 0.14))
		_canvas.draw_circle(Vector2(x - 3.0, top - 7.0 - (i % 3) * 5.0), r * 0.55, Color(0.14, 0.38, 0.22))

func _surface(size: Vector2, top: float, earth: bool) -> void:
	if top >= size.y:
		return
	if verdant and not earth:
		_jungle_surface(size, top)
		return
	if arid and not earth:
		_arid_surface(size, top)
		return
	var base := Color(0.13, 0.24, 0.17) if earth else Color(0.5, 0.51, 0.55)
	_canvas.draw_rect(Rect2(0, top, size.x, size.y - top + 200.0), base)
	_canvas.draw_rect(Rect2(0, top, size.x, 3), base.lightened(0.3))
	for i in 16:
		var x := fposmod(i * 97.0, size.x)
		if earth:   # a dark treeline
			_canvas.draw_colored_polygon(PackedVector2Array([Vector2(x - 12, top + 2), Vector2(x, top - 24 - (i % 3) * 7), Vector2(x + 12, top + 2)]), Color(0.07, 0.15, 0.11))
		else:
			_canvas.draw_circle(Vector2(x, top + 14 + (i % 4) * 12), 3.0 + i % 3, base.darkened(0.2))

func _draw_all() -> void:
	var size := _canvas.size
	var p := FlightMath.phase(t)
	var f := FlightMath.part(t)
	var from_earth := not homeward
	var caption := ""
	var ground := size.y - 56.0
	var mid := size.x * 0.5
	_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.015, 0.018, 0.045))
	if p == "lift":
		var up := FlightMath.climb(f)
		if from_earth:   # the evening air thins to black as you climb
			_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.33, 0.58, 1.0 - up))
		_stars(size, Vector2(0, up * 90.0))
		_surface(size, ground + up * 170.0, from_earth)
		var foot := Vector2(mid, ground + 4.0 - smoothstep(0.1, 0.75, f) * (ground * 0.38))
		_blast(Vector2(mid, ground + up * 170.0), clampf(f * 4.0, 0.0, 1.0) * (1.0 - up), from_earth)
		_rocket(foot + Vector2(sin(t * 60.0) * 1.2 * (1.0 - up), 0), 1.0, 0.0, clampf(f * 3.0, 0.0, 1.0))
		caption = "Hold on to something." if from_earth else "Leaving %s." % place
	elif p == "coast":
		_stars(size, Vector2(-f * 70.0, f * 26.0))
		var behind := Vector2(size.x * 0.16, size.y * 0.76)
		var ahead := Vector2(size.x * 0.82, size.y * 0.3)
		if from_earth:
			MoonView.draw_earth(_canvas, behind, FlightMath.radius_behind(f))
			_far_disc(ahead, FlightMath.radius_ahead(f))
		else:
			_far_disc(behind, FlightMath.radius_behind(f))
			MoonView.draw_earth(_canvas, ahead, FlightMath.radius_ahead(f))
		var along := behind.lerp(ahead, lerpf(0.28, 0.66, f)) + Vector2(0, -sin(f * PI) * 40.0)
		var lean := (ahead - behind).angle() + PI * 0.5
		_rocket(along, 0.42, lean, 0.35 if fmod(t, 0.9) < 0.5 else 0.0)
		caption = "Grandmother's course, drawn in pencil." if from_earth else "Home gets bigger."
	else:
		var settling := p == "settle"
		var height := 0.0 if settling else FlightMath.descent_height(f)
		var to_earth := homeward
		var dt := f * FlightMath.SETTLE if settling else 0.0
		if settling:
			_canvas.draw_set_transform(LandingMath.jolt(dt, not to_earth))   # the touchdown thump shakes the whole view
		if to_earth:
			_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.33, 0.58, 1.0 - height))
		_stars(size, Vector2(0, -height * 90.0))
		if verdant and not to_earth:
			_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.48, 0.46, 1.0 - height))
		if arid and not to_earth:
			_canvas.draw_rect(Rect2(Vector2.ZERO, size), Color(0.8, 0.42, 0.3, 1.0 - height))
		if not to_earth and not verdant and not arid:
			MoonView.draw_earth(_canvas, Vector2(size.x * 0.8, 62.0), 30.0)
		_surface(size, ground + height * 260.0, to_earth)
		var foot := Vector2(mid, ground + 4.0 - height * ground * 0.45)
		_blast(Vector2(mid, ground + height * 260.0), clampf((0.45 - height) * 4.0, 0.0, 1.0), to_earth or verdant or arid)
		if settling:   # engines cut: the legs squat under the weight and the dust ring rolls out
			foot.y += LandingMath.settle(dt, not to_earth)
			_touch_dust(Vector2(mid, ground + 6.0), dt, to_earth or verdant or arid)
		_rocket(foot, 1.0, 0.0, clampf(0.45 + height, 0.0, 1.0) if f < 0.96 and not settling else 0.0)
		caption = ("Down. She holds." if to_earth else "Contact. Nobody has stood here before.") if f > 0.8 or settling else "Easy... easy..."
	_canvas.draw_set_transform(Vector2.ZERO)
	_canvas.draw_rect(Rect2(0, 0, size.x, 24), Color(0.02, 0.02, 0.04))
	_canvas.draw_rect(Rect2(0, size.y - 26, size.x, 26), Color(0.02, 0.02, 0.04))
	var font := ThemeDB.fallback_font
	_canvas.draw_string(font, Vector2(0, size.y - 9), caption, HORIZONTAL_ALIGNMENT_CENTER, size.x, 11, Color(1.0, 0.9, 0.7))
	_canvas.draw_string(font, Vector2(0, 16), KeyBinds.fill("{interact} / Esc: skip"), HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 9, Color(0.75, 0.75, 0.8))
