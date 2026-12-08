class_name PoliceView
extends Node2D
## Wanted stars (top-right label), police sprites that chase the player. Arrest: a fine at 1 star, the cells above it.

signal message(msg: String)
signal arrested(stars: int)   # 2+ stars: Main books you into the cells (JailModel)

var player: Node2D
var world: Node2D
var heat := 0.0
var watched := false   # an officer has recognised the hot car you drive (CarTheftView): heat fades as if seen
var cops: Array = []   # Node2D
var stars_label: Label
var hud: WantedHud
var home := Vector2.ZERO
var gen: WorldGen
var combat: CombatView
var smoke: SmokeView   # smoke bombs: clouds hide the player from officers
var cars_cb: Callable    # () -> footprints of the cars standing still (CarTheftView.car_rects)

func setup(w: Node2D, p: Node2D, hud_parent: Node, g: WorldGen) -> void:
	world = w
	player = p
	gen = g
	home = p.position
	if "--wanted" in OS.get_cmdline_user_args():
		heat = 70.0
	var layer := CanvasLayer.new()
	layer.layer = 6
	hud = WantedHud.new()
	hud.position = Vector2(508, 8)
	layer.add_child(hud)
	hud_parent.add_child(layer)

signal crime_seen(kind: String, pos: Vector2)
var witness_cb: Callable   # CityFolkView: true when pedestrians or beat cops saw the crime

func commit(kind: String, pos: Vector2) -> void:
	var cop_pos: Array = []
	for c in cops:
		cop_pos.append((c as Node2D).position)
	var seen_by_folk := witness_cb.is_valid() and bool(witness_cb.call(pos))
	heat = WantedMath.add(heat, kind, PoliceModel.witnessed(cop_pos, pos) or cops.size() > 0 or seen_by_folk or randf() < 0.5)
	_sync_cops()
	crime_seen.emit(kind, pos)

func add_heat(h: float) -> void:
	heat = clampf(heat + h, 0.0, WantedMath.MAX_HEAT)
	_sync_cops()

func stars() -> int:
	return WantedMath.stars(heat)

func _make_cop(p: Vector2) -> Node2D:
	var n := Node2D.new()
	var s := NpcLook.make_sprite(NpcLook.POLICE)   # navy uniform + peaked cap (tools/gen_npcs.py)
	s.name = "Sprite"
	n.add_child(s)
	n.set_meta("t", 0.0)
	n.set_meta("face", 0)
	n.add_child(World.make_shadow(20))
	n.position = p
	world.add_child(n)
	return n

func clear_heat() -> void:
	heat = 0.0
	_sync_cops()

func _sync_cops() -> void:
	var want := WantedMath.police_count(stars())
	while cops.size() < want:
		var pts := PoliceModel.spawn_positions(player.position, want)
		cops.append(_make_cop(pts[cops.size() % pts.size()]))
	while cops.size() > want:
		(cops.pop_back() as Node2D).queue_free()

func _process(delta: float) -> void:
	var cp: Array = []
	for c in cops:
		cp.append((c as Node2D).position)
	var clouds: Array = [] if smoke == null else smoke.circles()
	var memos: Array = cops.map(func(c: Node2D) -> Dictionary: return c.get_meta("memo", {}))
	heat = WantedMath.decay(heat, delta, watched or PoliceModel.any_sees_clear(cp, memos, player.position, clouds), ReputationModel.decay_mult(GameState.rep_honest, GameState.rep_street))
	var n := stars()
	hud.heat = heat
	hud.seen = watched or PoliceModel.any_sees_clear(cp, memos, player.position, clouds)
	if n != WantedMath.stars(heat) or cops.size() != WantedMath.police_count(n):
		_sync_cops()
	var cars: Array = cars_cb.call() if cars_cb.is_valid() and not cops.is_empty() else []
	for c in cops:
		var cn := c as Node2D
		if not cn.has_meta("grab"):
			cn.set_meta("grab", TelegraphMath.new_state())
		var grab: Dictionary = cn.get_meta("grab")
		if combat != null and combat.is_down(cn):
			grab["wind"] = -1.0
			show_windup(cn)
			_show_lost(cn, false)
			continue  # knocked out
		if not cn.has_meta("memo"):
			cn.set_meta("memo", {})
		var before := cn.position
		var r := PoliceModel.chase_tick(cn.get_meta("memo"), grab, cn.position, player.position, n, delta, clouds, cars)
		cn.position = r["pos"]
		_animate(cn, cn.position - before, delta)
		show_windup(cn)
		_show_lost(cn, r["blind"])
		if r["event"] == TelegraphMath.HIT:
			_arrest()
			return

func _show_lost(cn: Node2D, on: bool) -> void:
	## A "?" over an officer who has lost you in the smoke.
	var mark := cn.get_node_or_null("Lost") as Label
	if mark == null:
		if not on:
			return
		mark = Label.new()
		mark.name = "Lost"
		mark.text = "?"
		mark.z_index = 15
		mark.position = Vector2(-5, -64)
		mark.add_theme_font_size_override("font_size", 16)
		mark.add_theme_color_override("font_color", Color(1.0, 0.85, 0.2))
		mark.add_theme_color_override("font_outline_color", Color(0.15, 0.08, 0.05))
		mark.add_theme_constant_override("outline_size", 5)
		cn.add_child(mark)
	mark.visible = on

func show_windup(cn: Node2D) -> void:
	TelegraphMark.show_on(cn, cn.get_node("Sprite") as Sprite2D, TelegraphMath.progress(cn.get_meta("grab"), TelegraphMath.COP_WINDUP), 50.0)

func _animate(cn: Node2D, d: Vector2, delta: float) -> void:
	var moving := d.length() > 0.01
	var face := NpcSchedule.facing_of(d, int(cn.get_meta("face", 0)))
	var t: float = float(cn.get_meta("t", 0.0)) + delta if moving else 0.0
	cn.set_meta("face", face)
	cn.set_meta("t", t)
	var s := cn.get_node_or_null("Sprite") as Sprite2D
	if s != null:
		s.frame = NpcLook.frame(NpcLook.POLICE, face, PlayerMath.walk_frame_hd(t, moving))

func _arrest() -> void:
	var n := stars()
	if JailModel.jails(n):
		GameState.rep_honest = maxi(GameState.rep_honest - n, 0)
		heat = 0.0
		_sync_cops()
		arrested.emit(n)
		return
	var fine := mini(ReputationModel.apply_fine(WantedMath.fine(stars()), GameState.rep_honest), GameState.money)
	GameState.money -= fine
	GameState.rep_honest = maxi(GameState.rep_honest - stars(), 0)
	heat = 0.0
	_sync_cops()
	player.position = home
	message.emit("Arrested! Fine $%d" % fine)
