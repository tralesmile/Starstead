class_name StalkerView
extends RefCounted
## The fern stalkers of Verdance Basin on screen: crouch, creep, the coil warning (eyes flare), the leap with its
## shadow, leaves thrown on landing, and the maul that shoves you. Rules: FernStalker.

var view: MoonView
var model: MoonModel
var _sprites: Array = []
var _shadows: Node2D
var _marks: Node2D
var _tex: Texture2D
var _t := 0.0
var _hint_shown := false

func _init(v: MoonView, m: MoonModel) -> void:
	view = v
	model = m

func build() -> void:
	_sprites.clear()
	_shadows = null
	_hint_shown = false
	var st := model.stalkers_here()
	if st == null:
		return
	_tex = load("res://assets/sprites/fern_stalker.png")
	_shadows = view._layer(-11, _draw_shadows)
	for s in st.list:
		var spr := Sprite2D.new()
		spr.texture = _tex
		spr.region_enabled = true
		spr.region_rect = Rect2(0, 0, 48, 32)
		spr.offset = Vector2(0, -15)
		view._add(spr)
		_sprites.append(spr)
	_marks = view._layer(27, _draw_marks)
	_sync()

func leave() -> void:
	_sprites.clear()
	_shadows = null

func _free(p: Vector2) -> bool:
	var c := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
	return not model.solid(c) and not model.rift(c) and p.y > 40.0

## Riding, or a tamed free strider within GUARD_R.
func guarded() -> bool:
	if view.fauna_view.riding() or view.buggy.driving:
		return true
	var f := model.fauna_here()
	if f == null:
		return false
	var p := view.local()
	return f.creatures.any(func(c): return c["tamed"] and not c["penned"] and (c["pos"] as Vector2).distance_to(p) <= FernStalker.GUARD_R)

func process(delta: float) -> void:
	var st := model.stalkers_here()
	if st == null or _shadows == null or not view.player.is_physics_processing():
		return
	_t += delta
	var safe := model.near_camp(view.local())
	for e in st.step(delta, view.local(), CombatModel.facing_vec(view.player.facing), safe, guarded(), view.walk.airborne, _free):
		var at: Vector2 = MoonView.ORIGIN + e["pos"]
		match e["kind"]:
			"coil":
				view.sound.emit("stalker_growl", _gain(e["pos"]), 1.0)
				if not _hint_shown:
					_hint_shown = true
					view.message.emit("A fern stalker! Step aside as it leaps, then strike while it is winded")
			"pounce":
				view.kick(at, 8, -(e["dir"] as Vector2) * 60.0, 20.0)
				view.sound.emit("tree_fall", 0.4, 1.9)
			"land":
				view.kick(at, 14, (e["dir"] as Vector2) * 90.0, 30.0)
				view.sound.emit("stalker_thump", _gain(e["pos"]), 1.0)
			"maul":
				GameState.energy.value = maxf(0.0, GameState.energy.value - FernStalker.MAUL_ENERGY)
				view.player.knock = (e["dir"] as Vector2) * FernStalker.MAUL_PUSH
				view.player.shake(2.5, 0.3)
				view.player.squash_left = 0.2
				view.message.emit("The stalker bowls you over (-%d energy)" % int(FernStalker.MAUL_ENERGY))
			"spooked":
				view.message.emit("Your strider hisses and the stalker slinks off")
	_sync()
	_shadows.queue_redraw()
	_marks.queue_redraw()

## Loudness of a stalker at site-local `at`.
func _gain(at: Vector2) -> float:
	return SfxSynth.distance_gain(at.distance_to(view.local()), 90.0, 420.0)

func strike(at: Vector2) -> bool:
	if not model.strike_stalker(at):
		return false
	view.ore_broken.emit(FernStalker.LOOT, FernStalker.LOOT_N, MoonView.ORIGIN + at)
	view.kick(MoonView.ORIGIN + at, 18, Vector2.ZERO, 36.0)
	view.player.shake(1.2, 0.15)
	view.sound.emit("tree_fall", 0.7, 1.5)
	view.message.emit("The stalker yelps and crashes away into the ferns")
	return true

static func frame_for(state: String, speed: float, t: float) -> int:
	match state:
		"pounce":
			return 3
		"winded":
			return 4
		"coil", "gone":
			return 0
	return 0 if speed < 3.0 else 1 + int(fposmod(t * 5.0, 2.0))

func _sync() -> void:
	var st := model.stalkers_here()
	if st == null:
		return
	for i in mini(_sprites.size(), st.list.size()):
		var s: Dictionary = st.list[i]
		var spr: Sprite2D = _sprites[i]
		spr.visible = s["state"] != "gone"
		var shiver := Vector2(sin(_t * 60.0), 0) if s["state"] == "coil" else Vector2.ZERO
		spr.position = (MoonView.ORIGIN + (s["pos"] as Vector2) + shiver).round()
		spr.flip_h = int(s["face"]) < 0
		var up := FernStalker.pounce_height(float(s["t"])) if s["state"] == "pounce" else 0.0
		spr.offset.y = -15.0 - up
		spr.region_rect.position.x = 48.0 * frame_for(s["state"], (s["vel"] as Vector2).length(), _t + i)

func _draw_shadows() -> void:
	var st := model.stalkers_here()
	if st == null:
		return
	for s in st.list:
		if s["state"] == "gone":
			continue
		var k := 1.0 - (FernStalker.pounce_height(float(s["t"])) / 40.0 if s["state"] == "pounce" else 0.0)
		_shadows.draw_set_transform(MoonView.ORIGIN + (s["pos"] as Vector2) + Vector2(0, 1), 0.0, Vector2(1.0, 0.35))
		_shadows.draw_circle(Vector2.ZERO, 15.0 * k, Color(0, 0, 0, 0.32))
	_shadows.draw_set_transform(Vector2.ZERO)

## Warning over a coiling stalker, dizzy sparks over a winded one.
func _draw_marks() -> void:
	var st := model.stalkers_here()
	if st == null:
		return
	for s in st.list:
		var at: Vector2 = (MoonView.ORIGIN + (s["pos"] as Vector2)).round()
		if s["state"] == "coil":
			_marks.draw_rect(Rect2(at + Vector2(-3, -50), Vector2(6, 16)), Color(0.1, 0.05, 0.03))
			_marks.draw_rect(Rect2(at + Vector2(-1, -48), Vector2(2, 8)), Color(1.0, 0.35, 0.2))
			_marks.draw_rect(Rect2(at + Vector2(-1, -38), Vector2(2, 2)), Color(1.0, 0.35, 0.2))
		elif s["state"] == "winded":
			for k in 3:
				var a := _t * 5.0 + k * TAU / 3.0
				var p := at + Vector2(cos(a) * 11.0, -28.0 + sin(a) * 4.0)
				_marks.draw_rect(Rect2(p.round() - Vector2(1, 1), Vector2(3, 3)), Color(1.0, 0.9, 0.4))
