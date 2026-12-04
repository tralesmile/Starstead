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
var _rack: Sprite2D                    # cargo rack overlay (empty / loaded rows)
var _front: Sprite2D                   # the rover's lower body drawn over the driver's legs
var _gates: Array = []                 # Sprite2D per gate
var _t := 0.0
var _trk := 0.0
var _skid_cd := 0.0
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
	park = MoonView.px(mv.model.rover_pad) + Vector2(16, 30)
	mv._shadow(park, 30.0)
	_shadow = mv.world.get_child(mv.world.get_child_count() - 1)
	mv.nodes.append(_shadow)
	_spr = mv._prop(_tex_buggy, park, Vector2(56, 44), 0)
	_spr.offset = Vector2(0, -22)
	mv.nodes.append(_spr)
	_rack = Sprite2D.new()
	_rack.texture = mv._t("moon_buggy_rack")
	_rack.region_enabled = true
	_rack.region_rect = Rect2(0, 0, 56, 44)
	_rack.z_index = 1
	_spr.add_child(_rack)
	_front = Sprite2D.new()
	_front.texture = _tex_buggy
	_front.region_enabled = true
	_front.region_rect = Rect2(0, 28, 56, 16)
	_front.position = Vector2(0, -8)
	_front.z_index = 1
	_front.visible = false
	_spr.add_child(_front)
	_gates.clear()
	for i in trial().gates.size():   # every site has its own timed lap (data "trial")
		var s := mv._prop(_tex_gate, MoonView.ORIGIN + trial().gpx(i) + Vector2(0, 14), Vector2(32, 48), 0)
		_gates.append(s)
	trial().cancel()
	_tint_gates()
	refresh_rig()

func rover() -> MoonRover:
	return mv.model.rover

## Shows the rack once it is bought; its row says whether the hold has ore.
func refresh_rig() -> void:
	_rack.visible = rover().has("rack")
	_rack.region_rect.position.y = 44.0 if rover().hold_count() > 0 else 0.0

func _tint_gates() -> void:
	var tr := trial()
	for i in _gates.size():
		var passed := tr.running and (i < tr.next and i > 0)
		(_gates[i] as Sprite2D).region_rect = Rect2(32 if passed else 0, 0, 32, 48)
		var live := not tr.running or i == tr.next % trial().gates.size() or passed
		(_gates[i] as Sprite2D).modulate = Color(1, 1, 1, 1.0 if live else 0.55)

func near_park() -> bool:
	return not driving and mv.player.position.distance_to(park) < 46.0

func board() -> void:
	driving = true
	var mb := MoonBuggy.new()
	mb.top_mult = rover().top_mult()
	mb.grip = rover().grip()
	mb.slick = mv.model.slick
	mv.walk = mb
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
	_unload()
	park = mv.player.position + Vector2(0, 8)
	_spr.position = park
	_spr.offset = Vector2(0, -22)
	_spr.region_rect = Rect2(0, 0, 56, 44)
	_rack.offset = _spr.offset
	_rack.region_rect.position.x = 0.0
	_front.visible = false
	_shadow.visible = true
	_shadow.position = park + Vector2(0, -2)
	mv.walk = MoonWalk.new()
	mv.player.lunar = mv.walk
	mv.player.held.visible = true
	mv.player.sprite.offset.y = -22.0

## Hand the hold to the bag: stepping out at the rover tosses the ore out.
func _unload() -> void:
	var cargo := rover().unload()
	for id in cargo:
		mv.ore_broken.emit(id, int(cargo[id]), mv.player.position + Vector2(0, 14))
	if not cargo.is_empty():
		mv.message.emit("Hold unloaded")
	refresh_rig()

func _scoop(p: Vector2, spd: float) -> void:
	var r := rover()
	if not r.has("rack") or r.room() <= 0 or spd < MoonRover.SCOOP_SPEED:
		return
	var here := mv.local()
	var cell := Vector2i(int(here.x / 32.0), int(here.y / 32.0))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var c := cell + Vector2i(dx, dy)
			if not mv.model.ores.has(c):
				continue
			if not MoonRover.scoops(here.distance_to(MoonModel.cell_px(c)), spd):
				continue
			var got := mv.model.scoop_ore(c)
			if got.is_empty():
				continue
			var node: Dictionary = mv.ore_nodes.get(c, {})
			if not node.is_empty():
				(node["sprite"] as Node).queue_free()
				(node["body"] as Node).queue_free()
				mv.ore_nodes.erase(c)
			mv.kick(MoonModel.cell_px(c) + MoonView.ORIGIN, 5, Vector2.ZERO, 22.0)
			mv.sound.emit("coin", 0.7, 0.6 + 0.04 * r.hold_count())
			_say("+%d %s  (hold %d/%d)" % [got["n"], str(got["id"]).replace("_", " "), r.hold_count(), MoonRover.HOLD_MAX], 1.4)
			refresh_rig()
			_retune()

## The load changes top speed and grip as it grows.
func _retune() -> void:
	if mv.walk is MoonBuggy:
		(mv.walk as MoonBuggy).top_mult = rover().top_mult()
		(mv.walk as MoonBuggy).grip = rover().grip()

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
			return "Gate %d of %d    Space: Hop    {interact}: Step out" % [mini(tr.next, trial().gates.size()), trial().gates.size()]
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
	var top := PlayerMath.SPEED * (mv.walk as MoonBuggy).top_mult
	var dir := v.normalized() if v.length() > 6.0 else CombatModel.facing_vec(p.facing)
	# the rover rides under the driver
	_spr.position = p.position
	_spr.offset = Vector2(0, -22 - mv.walk.height())
	var fx := 56 * MoonBuggy.frame(dir, MoonBuggy.wheel_phase(_t, v.length(), top))
	_spr.region_rect = Rect2(fx, 0, 56, 44)
	_front.region_rect = Rect2(fx, 28, 56, 16)
	_rack.offset = _spr.offset
	_rack.region_rect.position.x = fx
	_scoop(p.position, v.length())
	_front.position.y = -8.0 - mv.walk.height()
	p.sprite.offset.y = -22.0 - mv.walk.height() - SEAT
	if not mv.walk.airborne:
		var spd := v.length()
		_trk += p.position.distance_to(_last) if p.position.distance_to(_last) < 20.0 else 0.0
		var steer := p.auto_input if p.auto_input != Vector2.ZERO else Input.get_vector("move_left", "move_right", "move_up", "move_down")
		var skid := MoonBuggy.ice_skid(v, steer, (mv.walk as MoonBuggy).slick, top)
		_skid_cd -= delta
		if skid > 0.15 and _skid_cd <= 0.0:
			_skid_cd = 0.32
			mv.sound.emit("ice_skid", MoonBuggy.skid_gain(skid), MoonBuggy.skid_pitch(skid, spd, top))
		if _trk >= TRACK_STRIDE * (0.5 if skid > 0.15 else 1.0) and spd > 25.0:
			_trk = 0.0
			var mk := {"skid": skid} if skid > 0.15 else {}
			mv.prints.append({"pos": p.position + Vector2(0, 12), "dir": v.normalized() if skid > 0.15 else dir, "side": 2.0}.merged(mk))
			mv.prints.append({"pos": p.position + Vector2(0, 12), "dir": v.normalized() if skid > 0.15 else dir, "side": -2.0}.merged(mk))
			if mv.prints.size() > MoonView.MAX_PRINTS:
				mv.prints.pop_front()
				mv.prints.pop_front()
			mv._print_layer.queue_redraw()
		var rate := MoonBuggy.dust_rate(spd, top)
		if rate > 0.0 and randf() < rate * delta * 0.9:
			var pl := MoonBuggy.crater_plume(mv.walk.ground_mult)
			mv.kick(p.position + Vector2(0, 14) - dir * 14.0, int(round(2.0 * float(pl["n"]))), v * -0.3, 18.0 * float(pl["strength"]))
		var thr := (p.auto_input if p.auto_input != Vector2.ZERO else Input.get_vector("move_left", "move_right", "move_up", "move_down")).length()
		var spin := MoonBuggy.spin_rate(spd, top, thr, (mv.walk as MoonBuggy).grip, mv.walk.ground_mult)
		if spin > 0.0 and randf() < spin * delta * 0.9:
			mv.kick(p.position + Vector2(0, 14) - dir * 16.0, 3, dir * -60.0, 26.0)
	if not mv.walk.airborne:
		var sev := MoonBuggy.wall_impact(p.slide_pre_v.length(), p.slide_real_v.length(), top)
		if sev > 0.0:
			var fx_i := MoonBuggy.impact_effects(sev)
			p.shake(float(fx_i["shake"]), 0.25)
			mv.kick(p.position + Vector2(0, 12) + dir * 16.0, int(fx_i["grains"]), -dir * 30.0, float(fx_i["strength"]))
			mv.sound.emit("hit", 0.5 + 0.4 * sev, 0.7)
			p.move_v *= float(fx_i["keep"])
	_last = p.position
	var tr := trial()
	var ev := tr.update(mv.local(), delta)
	match ev:
		"start":
			_say("GO! %s gates, back through the start" % ["Seven", "Eight", "Nine"][clampi(tr.gates.size() - 7, 0, 2)], 1.6)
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
		var best := "best %.1f" % tr.best if tr.best > 0.0 else "gold %.0f" % trial().medal_t("gold")
		hud.draw_string(font, box.position + Vector2(78, 13), best, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.8, 0.9, 1.0))
		var tgt: Vector2 = MoonView.ORIGIN + trial().gpx(tr.next)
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
	for i in trial().gates.size():
		var at: Vector2 = MoonView.ORIGIN + trial().gpx(i)
		var tr := trial()
		var col := Color(0.4, 1.0, 0.5, 0.5) if tr.running and i > 0 and i < tr.next else Color(1.0, 0.8, 0.3, 0.45 + 0.2 * sin(_t * 4.0))
		n.draw_line(at + Vector2(-10, -20), at + Vector2(10, -20), col, 1.0)
		# the gate you are heading for throws an amber pool on the dust
		var target := tr.running and i == tr.next % tr.gates.size() or (not tr.running and i == 0)
		if target:
			var pulse := 0.5 + 0.5 * sin(_t * 4.0)
			var pool := PackedVector2Array()
			for k in 20:
				var a := TAU * float(k) / 20.0
				pool.append(at + Vector2(0, 14) + Vector2(cos(a) * 30.0, sin(a) * 11.0))
			n.draw_colored_polygon(pool, Color(1.0, 0.78, 0.3, 0.10 + 0.07 * pulse))
			var core := PackedVector2Array()
			for k in 20:
				var a2 := TAU * float(k) / 20.0
				core.append(at + Vector2(0, 14) + Vector2(cos(a2) * 17.0, sin(a2) * 6.0))
			n.draw_colored_polygon(core, Color(1.0, 0.86, 0.45, 0.12 + 0.08 * pulse))
