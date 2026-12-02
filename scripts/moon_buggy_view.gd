class_name MoonBuggyView
extends RefCounted
## The Crater Marius rover: a parked buggy by the lander, boarding (E), driving with MoonBuggy physics,
## tyre dust and tracks, and the seven-gate time trial with its clock and arrow. MoonView calls the hooks.

const SEAT := 3.0          # px the driver sits above the ground
const TRACK_STRIDE := 14.0
const GATE_COL := Color(1.0, 0.83, 0.3)

var mv: MoonView
var driving := false
var park := Vector2.ZERO               # world px where the rover waits
var _spr: Sprite2D
var _shadow: Node2D
var _front: Sprite2D                   # the rover's lower body drawn over the driver's legs
var _gates: Array = []                 # Sprite2D per gate
var _t := 0.0
var _trk := 0.0
var _last := Vector2.ZERO
var _flash := 0.0
var _flash_text := ""
var _tex_buggy: Texture2D
var _tex_gate: Texture2D

func _init(view: MoonView) -> void:
	mv = view

func trial() -> MoonTrial:
	return mv.model.trial

func build() -> void:
	driving = false
	_tex_buggy = mv._t("moon_buggy")
	_tex_gate = mv._t("moon_gate")
	park = MoonView.px(MoonTrial.BUGGY_PAD) + Vector2(16, 30)
	mv._shadow(park, 30.0)
	_shadow = mv.world.get_child(mv.world.get_child_count() - 1)
	mv.nodes.append(_shadow)
	_spr = mv._prop(_tex_buggy, park, Vector2(56, 44), 0)
	_spr.offset = Vector2(0, -22)
	mv.nodes.append(_spr)
	_front = Sprite2D.new()
	_front.texture = _tex_buggy
	_front.region_enabled = true
	_front.region_rect = Rect2(0, 28, 56, 16)
	_front.position = Vector2(0, -8)
	_front.z_index = 1
	_front.visible = false
	_spr.add_child(_front)
	_gates.clear()
	for i in MoonTrial.GATES.size():
		var s := mv._prop(_tex_gate, MoonView.ORIGIN + MoonTrial.gate_px(i) + Vector2(0, 14), Vector2(32, 48), 0)
		_gates.append(s)
	trial().cancel()
	_tint_gates()

func _tint_gates() -> void:
	var tr := trial()
	for i in _gates.size():
		var passed := tr.running and (i < tr.next and i > 0)
		(_gates[i] as Sprite2D).region_rect = Rect2(32 if passed else 0, 0, 32, 48)
		var live := not tr.running or i == tr.next % MoonTrial.GATES.size() or passed
		(_gates[i] as Sprite2D).modulate = Color(1, 1, 1, 1.0 if live else 0.55)

func near_park() -> bool:
	return not driving and mv.player.position.distance_to(park) < 46.0

func board() -> void:
	driving = true
	mv.walk = MoonBuggy.new()
	mv.player.lunar = mv.walk
	mv.player.move_v = Vector2.ZERO
	mv.player.held.visible = false
	_last = mv.player.position
	_spr.position = park
	_front.visible = true
	_shadow.visible = false
	mv.message.emit("Rover: Space hops. Roll through the amber gate for a timed lap")
	mv.sound.emit("coin", 0.8, 0.5)

func dismount() -> void:
	driving = false
	trial().cancel()
	_tint_gates()
	park = mv.player.position + Vector2(0, 8)
	_spr.position = park
	_spr.offset = Vector2(0, -22)
	_spr.region_rect = Rect2(0, 0, 56, 44)
	_front.visible = false
	_shadow.visible = true
	_shadow.position = park + Vector2(0, -2)
	mv.walk = MoonWalk.new()
	mv.player.lunar = mv.walk
	mv.player.held.visible = true
	mv.player.sprite.offset.y = -22.0

func interact() -> bool:
	if driving:
		if mv.walk.airborne:
			return false
		dismount()
		return true
	if near_park():
		board()
		return true
	return false

func prompt() -> String:
	if driving:
		var tr := trial()
		if tr.running:
			return "Gate %d of %d    Space: Hop    {interact}: Step out" % [mini(tr.next, MoonTrial.GATES.size()), MoonTrial.GATES.size()]
		return "Space: Hop    {interact}: Step out    Amber gate: start a timed lap"
	if near_park():
		return "{interact}: Drive the rover"
	return ""

func leave() -> void:
	if driving:
		driving = false
		mv.player.held.visible = true
		_front.visible = false
	trial().cancel()

func process(delta: float) -> void:
	_t += delta
	_flash = maxf(0.0, _flash - delta)
	if not driving:
		return
	var p := mv.player
	var v := p.move_v
	var top := PlayerMath.SPEED * MoonBuggy.TOP_MULT
	var dir := v.normalized() if v.length() > 6.0 else CombatModel.facing_vec(p.facing)
	# the rover rides under the driver
	_spr.position = p.position
	_spr.offset = Vector2(0, -22 - mv.walk.height())
	var fx := 56 * MoonBuggy.frame(dir, MoonBuggy.wheel_phase(_t, v.length(), top))
	_spr.region_rect = Rect2(fx, 0, 56, 44)
	_front.region_rect = Rect2(fx, 28, 56, 16)
	_front.position.y = -8.0 - mv.walk.height()
	p.sprite.offset.y = -22.0 - mv.walk.height() - SEAT
	if not mv.walk.airborne:
		var spd := v.length()
		_trk += p.position.distance_to(_last) if p.position.distance_to(_last) < 20.0 else 0.0
		if _trk >= TRACK_STRIDE and spd > 25.0:
			_trk = 0.0
			mv.prints.append({"pos": p.position + Vector2(0, 12), "dir": dir, "side": 2.0})
			mv.prints.append({"pos": p.position + Vector2(0, 12), "dir": dir, "side": -2.0})
			if mv.prints.size() > MoonView.MAX_PRINTS:
				mv.prints.pop_front()
				mv.prints.pop_front()
			mv._print_layer.queue_redraw()
		var rate := MoonBuggy.dust_rate(spd, top)
		if rate > 0.0 and randf() < rate * delta * 0.9:
			mv.kick(p.position + Vector2(0, 14) - dir * 14.0, 2, v * -0.3, 18.0)
	_last = p.position
	var tr := trial()
	var ev := tr.update(mv.local(), delta)
	match ev:
		"start":
			_say("GO! Seven gates, back through the start", 1.6)
			mv.sound.emit("coin", 0.9, 0.8)
			_tint_gates()
		"gate":
			mv.sound.emit("coin", 0.8, 1.0 + 0.08 * tr.next)
			_tint_gates()
		"finish":
			var res := tr.settle(GameState.clock.day)
			var txt := "Lap %.1f s" % tr.time
			if res["record"]:
				txt += " (new best)"
			if res["medal"] != "":
				txt += ", %s medal" % res["medal"]
			if int(res["purse"]) > 0:
				GameState.money += int(res["purse"])
				txt += ", purse $%d" % int(res["purse"])
			elif res["medal"] != "":
				txt += ", today's purse is paid"
			else:
				txt += ", too slow for a medal"
			_say(txt, 4.0)
			mv.message.emit(txt)
			mv.sound.emit("coin", 1.0, 1.0)
			mv.story_event.emit("moon_buggy_lap")
			_tint_gates()
		"timeout":
			_say("Time up. Roll through the amber gate to try again", 3.0)
			_tint_gates()

func _say(text: String, secs: float) -> void:
	_flash_text = text
	_flash = secs

## Lap clock, next-gate arrow and the result line, drawn on the Moon HUD.
func draw_hud(hud: Control) -> void:
	var font := ThemeDB.fallback_font
	var size := hud.size
	var tr := trial()
	if driving and tr.running:
		var box := Rect2(size.x - 172, 30, 164, 18)
		hud.draw_rect(box, TextPlate.BG)
		hud.draw_rect(box, TextPlate.RIM, false, 1.0)
		hud.draw_string(font, box.position + Vector2(7, 13), "LAP %.1f" % tr.time, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 0.92, 0.7))
		var best := "best %.1f" % tr.best if tr.best > 0.0 else "gold %.0f" % MoonTrial.medal_time("gold")
		hud.draw_string(font, box.position + Vector2(78, 13), best, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.8, 0.9, 1.0))
		var tgt: Vector2 = MoonView.ORIGIN + MoonTrial.gate_px(tr.next)
		var on: Vector2 = mv.player.get_viewport().get_canvas_transform() * tgt
		if not Rect2(Vector2(24, 60), size - Vector2(48, 150)).has_point(on):
			var dir := (on - size * 0.5).normalized()
			var at := size * 0.5 + dir * minf(size.x * 0.42 / maxf(absf(dir.x), 0.01), size.y * 0.23 / maxf(absf(dir.y), 0.01))
			var side := dir.orthogonal()
			hud.draw_colored_polygon(PackedVector2Array([at + dir * 12.0, at - dir * 4.0 + side * 9.0, at - dir * 4.0 - side * 9.0]), Color(0.1, 0.07, 0.03))
			hud.draw_colored_polygon(PackedVector2Array([at + dir * 9.0, at - dir * 2.0 + side * 6.0, at - dir * 2.0 - side * 6.0]), GATE_COL)
	if _flash > 0.0:
		var w := font.get_string_size(_flash_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 16.0
		var r := Rect2(size.x * 0.5 - w * 0.5, 74, w, 20)
		hud.draw_rect(r, TextPlate.BG)
		hud.draw_rect(r, TextPlate.RIM, false, 1.0)
		hud.draw_string(font, r.position + Vector2(8, 14), _flash_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, GATE_COL)

## The gate span between two posts, drawn in code under the sprites' lamps.
func draw_span(n: CanvasItem) -> void:
	for i in MoonTrial.GATES.size():
		var at: Vector2 = MoonView.ORIGIN + MoonTrial.gate_px(i)
		var tr := trial()
		var col := Color(0.4, 1.0, 0.5, 0.5) if tr.running and i > 0 and i < tr.next else Color(1.0, 0.8, 0.3, 0.45 + 0.2 * sin(_t * 4.0))
		n.draw_line(at + Vector2(-10, -20), at + Vector2(10, -20), col, 1.0)
