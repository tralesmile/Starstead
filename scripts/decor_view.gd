class_name DecorView
extends CanvasLayer
## Decorating the farmhouse (B indoors): a ghost piece on the room grid, a catalogue strip with prices, and the
## room's comfort. Also owns what stands in every room you walk into: your pieces, the window light on the floor
## with its dust motes, lamp glow, and light furniture that rocks when you brush past.

signal closed
signal said(msg: String)
signal sound(name: String, vol: float, pitch: float)

const STRIP := Rect2(40, 262, 560, 92)
const SLOT := 36.0
const PER_PAGE := 14
const MOVES := {"move_left": Vector2i.LEFT, "move_right": Vector2i.RIGHT, "move_up": Vector2i.UP, "move_down": Vector2i.DOWN}

var room: InteriorView
var rain_cb: Callable   # () -> 0..1
var canvas: Control
var pick := 0
var cursor := Vector2i(1, 4)
var msg := ""
var ghost: Sprite2D
var mine: Array = []      # nodes of your placed pieces
var body: StaticBody2D
var wobbles: Array = []   # {node, spring, rect, mass, inside}
var beams: Array = []     # Polygon2D per window
var motes: Node2D
var lights: Array = []    # PointLight2D of standing lamps
var anim: Array = []      # {sprite, frames, fps}
var t := 0.0
var built_for := ""
var _tex := {}   # held here: a texture loaded inside a draw call would be freed before it is drawn

func tex(sprite: String) -> Texture2D:
	if not _tex.has(sprite):
		_tex[sprite] = load("res://assets/sprites/%s.png" % sprite)
	return _tex[sprite]

func _init() -> void:
	layer = 9
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

func in_farmhouse() -> bool:
	return room != null and room.active and String(room.building.get("id", "")) == "farmhouse"

func ids() -> Array:
	return HomeDecor.catalog().filter(func(d): return GameState.decor.listed(d["id"])).map(func(d): return d["id"])

func current() -> String:
	return String(ids()[pick])

func open() -> bool:
	if not in_farmhouse() or room.busy:
		return false
	visible = true
	msg = ""
	var rel := room.rel()
	cursor = Vector2i(clampi(floori(rel.x / 32.0), 0, int(room.layout["w"]) - 1), clampi(floori(rel.y / 32.0) - 1, 0, int(room.layout["h"]) - 1))
	room.player.set_physics_process(false)
	room.player.velocity = Vector2.ZERO
	room.player.move_v = Vector2.ZERO
	_ghost()
	return true

func close() -> void:
	visible = false
	if is_instance_valid(ghost):
		ghost.queue_free()
	if room != null and room.player != null:
		room.player.set_physics_process(true)
		if room.active:
			room.player.focus = _view_at()
	closed.emit()

func target() -> Vector2i:
	return Vector2i(cursor.x, HomeDecor.WALL_ROW) if HomeDecor.def(current())["kind"] == "wall" else cursor

## World position of a piece: floor pieces stand on the bottom edge of their cells, wall pieces hang on the wall.
static func spot_of(id: String, at: Vector2i) -> Vector2:
	var d := HomeDecor.def(id)
	if d["kind"] == "wall":
		return InteriorView.ORIGIN + Vector2(at.x * 32.0 + 16.0, 0.0)
	return InteriorView.ORIGIN + Vector2(at.x * 32.0 + int(d["w"]) * 16.0, (at.y + int(d["h"])) * 32.0)

func _sprite(id: String, at: Vector2i) -> Sprite2D:
	var d := HomeDecor.def(id)
	var s := Sprite2D.new()
	s.texture = tex(HomeDecor.sprite_for(id, GameState.festival.cups()))
	s.hframes = int(d.get("frames", 1))
	s.offset = Vector2(0, -s.texture.get_height() / 2.0)
	s.position = spot_of(id, at)
	if d["kind"] == "rug":
		s.z_index = -17
	elif d["kind"] == "wall":
		s.z_index = -17
	return s

## player.focus that puts the camera at height `y` of the room (Player leans only 3/4 of the way to its focus).
func _aim(y: float) -> Vector2:
	var feet := room.player.position.y
	return Vector2(InteriorView.ORIGIN.x + int(room.layout["w"]) * 16.0, feet + (InteriorView.ORIGIN.y + y - feet) / 0.75)

func _view_at() -> Vector2:
	return _aim(WindowLight.look_y(room.rel().y, int(room.layout["h"])))

## The camera keeps the ghost above the catalogue strip (top wall and bottom row included).
func _look() -> void:
	var y := -24.0 if target().y == HomeDecor.WALL_ROW else cursor.y * 32.0 + 16.0
	room.player.focus = _aim(clampf(y + 20.0, 38.0, 154.0))

func _ghost() -> void:
	_look()
	if is_instance_valid(ghost):
		ghost.queue_free()
	ghost = _sprite(current(), target())
	ghost.z_index = 5
	room.world.add_child(ghost)
	_tint_ghost()

func _tint_ghost() -> void:
	if not is_instance_valid(ghost):
		return
	var why := _why()
	ghost.modulate = Color(0.75, 1.0, 0.75, 0.75) if why == "" else Color(1.0, 0.45, 0.4, 0.75)

func _why() -> String:
	var why := GameState.decor.why_not(room.layout, current(), target())
	if why == "" and HomeDecor.def(current())["kind"] == "solid":
		var feet := room.rel()
		for c in HomeDecor.cells(current(), target()):
			if Rect2(Vector2(c) * 32.0, Vector2(32, 32)).grow(6.0).has_point(feet):
				return "you"
	return why

func move(step: Vector2i) -> void:
	cursor.x = clampi(cursor.x + step.x, 0, int(room.layout["w"]) - 1)
	cursor.y = clampi(cursor.y + step.y, 0, int(room.layout["h"]) - 1)
	msg = ""
	_ghost()

func choose(i: int) -> void:
	pick = posmod(i, ids().size())
	msg = ""
	_ghost()

func put() -> void:
	var id := current()
	var why := _why()
	if why == "":
		var r := GameState.decor.place(room.layout, id, target(), GameState.bag, GameState.money)
		why = r["why"]
		if r["ok"]:
			GameState.money -= int(r["money"])
			sound.emit("build_thud", 0.7, 1.1)
			msg = "%s placed  (comfort %d, %s)" % [HomeDecor.def(id)["name"], GameState.decor.comfort(), GameState.decor.tier_name()]
			_rebuild_mine()
			_settle(mine.back() if not mine.is_empty() else null)
			_tint_ghost()
			return
	msg = {"money": "Not enough money", "wood": "Not enough wood", "taken": "Something is already there", "door": "Keep the doorway clear",
		"blocks": "That would wall something off", "wall": "Hang it on a free stretch of wall", "you": "You are standing there", "room": "It does not fit"}.get(why, "Not there")
	sound.emit("error", 0.6, 1.0)

func take() -> void:
	var id := GameState.decor.pick_up(target())
	if id == "":
		id = GameState.decor.pick_up(Vector2i(cursor.x, HomeDecor.WALL_ROW)) if cursor.y == 0 else ""
	if id == "":
		msg = "Nothing of yours there"
		return
	msg = "%s packed away (free to place again)" % HomeDecor.def(id)["name"]
	sound.emit("coin", 0.4, 1.4)
	_rebuild_mine()
	_ghost()

func _settle(n: Node) -> void:
	if n is Sprite2D and (n as Sprite2D).z_index == 0:
		n.scale = Vector2(1.12, 0.84)
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector2(0.97, 1.05), 0.09)
		tw.tween_property(n, "scale", Vector2.ONE, 0.11)

func handle(e: InputEvent) -> bool:
	if not visible:
		return false
	if e.is_action_pressed("pause") or e.is_action_pressed("inventory") or (e is InputEventKey and e.pressed and e.keycode == KEY_B):
		close()
		return true
	for a in MOVES:
		if e.is_action_pressed(a):
			move(MOVES[a])
			return true
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_Q:
			choose(pick - 1)
		elif e.keycode == KEY_R:
			choose(pick + 1)
		elif e.keycode == KEY_X:
			take()
		elif e.is_action_pressed("interact") or e.is_action_pressed("use_tool"):
			put()
		return true
	if e is InputEventMouseButton and e.pressed:
		var p := canvas.get_local_mouse_position()
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			choose(pick - 1)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			choose(pick + 1)
		elif STRIP.has_point(p):
			for i in ids().size():
				if slot_rect(i).has_point(p):
					choose(i)
		else:
			var rel := room.world.get_global_mouse_position() - InteriorView.ORIGIN
			cursor = Vector2i(clampi(floori(rel.x / 32.0), 0, int(room.layout["w"]) - 1), clampi(floori(rel.y / 32.0), 0, int(room.layout["h"]) - 1))
			_ghost()
			if e.button_index == MOUSE_BUTTON_LEFT:
				put()
			elif e.button_index == MOUSE_BUTTON_RIGHT:
				take()
	return true

static func slot_rect(i: int) -> Rect2:
	return Rect2(STRIP.position + Vector2(10 + i * (SLOT + 2.6), 22), Vector2(SLOT, SLOT))

func _draw_all() -> void:
	if not visible:
		return
	var d := HomeDecor.def(current())
	var c := GameState.decor.cost(current())
	var price := "yours" if int(GameState.decor.owned.get(current(), 0)) > 0 else ("$%d" % c["money"]) + (" + %d wood" % c["wood"] if int(c["wood"]) > 0 else "")
	WoodUI.panel(canvas, STRIP, "%s (%s, comfort +%d)   Home: %s %d, rested +%d" % [d["name"], price, d["comfort"], GameState.decor.tier_name(), GameState.decor.comfort(), GameState.decor.rested_bonus()], WoodUI.Trim.SAWDUST)
	for i in ids().size():
		var r := slot_rect(i)
		WoodUI.slot(canvas, r, i == pick, i == pick)
		var def := HomeDecor.def(String(ids()[i]))
		var art := tex(def["sprite"])
		var fs := Vector2(art.get_width() / int(def.get("frames", 1)), art.get_height())
		var k := minf((SLOT - 6) / fs.x, (SLOT - 6) / fs.y)
		canvas.draw_texture_rect_region(art, Rect2((r.get_center() - fs * k * 0.5).round(), fs * k), Rect2(Vector2.ZERO, fs))
		if int(GameState.decor.owned.get(def["id"], 0)) > 0:
			WoodUI.count_badge(canvas, r, int(GameState.decor.owned[def["id"]]))
	var help := msg if msg != "" else KeyBinds.fill("{move} move  Q/R piece  {interact} place  X pack away  B / Esc done")
	WoodUI.text(canvas, STRIP.position + Vector2(0, 74), help, 10, WoodUI.INK_SOFT, STRIP.size.x, HORIZONTAL_ALIGNMENT_CENTER)

## ---- what stands in the room -------------------------------------------------

func _build_room() -> void:
	built_for = String(room.building.get("id", ""))
	wobbles.clear()
	beams.clear()
	lights.clear()
	anim.clear()
	mine.clear()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for x in room.layout.get("window_x", []):
		var beam := Polygon2D.new()
		beam.material = add
		beam.z_index = -16
		beam.set_meta("x", int(x))
		room._add(beam)
		beams.append(beam)
	motes = Node2D.new()
	motes.material = add
	motes.z_index = 4
	motes.draw.connect(_draw_motes)
	room._add(motes)
	for f in room.layout["furniture"]:
		if DecorWobble.MASS.has(f["id"]) and room.furniture_nodes.has(f["id"]):
			_can_rock(room.furniture_nodes[f["id"]], Rect2(Vector2(f["cell"]) * 32.0, Vector2(f["size"]) * 32.0), f["id"])
	if built_for == "farmhouse":
		_rebuild_mine()

func _can_rock(n: Node2D, rect: Rect2, id: String) -> void:
	wobbles.append({"node": n, "spring": DecorWobble.new(), "rect": rect, "mass": float(DecorWobble.MASS[id]), "inside": false})

func _rebuild_mine() -> void:
	for n in mine:
		if is_instance_valid(n):
			n.queue_free()
	mine.clear()
	if is_instance_valid(body):
		body.queue_free()
	wobbles = wobbles.filter(func(w): return is_instance_valid(w["node"]) and not (w["node"] as Node).has_meta("mine"))
	lights.clear()
	anim.clear()
	body = StaticBody2D.new()
	body.position = InteriorView.ORIGIN
	for r in GameState.decor.solid_rects():
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = r.size - Vector2(2, 2)
		cs.shape = rs
		cs.position = r.get_center()
		body.add_child(cs)
	room._add(body)
	for p in GameState.decor.placed:
		var d := HomeDecor.def(p["id"])
		var s := _sprite(p["id"], p["cell"])
		s.set_meta("mine", true)
		if d["kind"] == "solid":
			var sh := World.make_shadow(float(d["w"]) * 24.0)
			sh.position = s.position + Vector2(0, -2)
			room._add(sh)
			mine.append(sh)
			if DecorWobble.MASS.has(p["id"]):
				_can_rock(s, Rect2(Vector2(p["cell"]) * 32.0, Vector2(int(d["w"]), int(d["h"])) * 32.0), p["id"])
		if bool(d.get("light", false)):
			var l := PointLight2D.new()
			l.texture = Lantern.light_texture()
			l.texture_scale = 1.3
			l.color = Color(1.0, 0.78, 0.45)
			l.position = Vector2(0, -30)
			s.add_child(l)
			lights.append(l)
		if int(d.get("frames", 1)) > 1:
			anim.append({"sprite": s, "frames": int(d["frames"]), "fps": float(d["fps"])})
		room._add(s)
		mine.append(s)

func _hour() -> float:
	return float(room.hour_cb.call()) if room.hour_cb.is_valid() else 12.0

func _process(delta: float) -> void:
	if room == null:
		return
	if not room.active:
		built_for = ""
		if visible:
			close()
		return
	if built_for != String(room.building.get("id", "")) or not is_instance_valid(motes):
		_build_room()
	t += delta
	var hour := _hour()
	var light := WindowLight.patch(hour, float(rain_cb.call()) if rain_cb.is_valid() else 0.0)
	var w := float(room.layout["w"]) * 32.0
	var h := float(room.layout["h"]) * 32.0
	for b in beams:
		var sill := Vector2(int(b.get_meta("x")) * 32.0 + 16.0, 0.0)
		var poly := WindowLight.polygon(sill, light, 0.0, w, h)
		for i in poly.size():
			poly[i] += InteriorView.ORIGIN
		(b as Polygon2D).polygon = poly
		var near: Color = light["color"]
		near.a = light["alpha"]
		var far := Color(near, near.a * 0.25)
		(b as Polygon2D).vertex_colors = PackedColorArray([near, near, far, far])
	motes.queue_redraw()
	var glow := DayNight.lamp_strength(fposmod(hour - 6.0, 24.0) * 60.0)
	for l in lights:
		(l as PointLight2D).energy = 0.25 + 0.8 * glow
	for a in anim:
		(a["sprite"] as Sprite2D).frame = int(t * a["fps"]) % int(a["frames"])
	_rock(delta)
	if not visible and not room.busy:
		room.player.focus = _view_at()
	if visible:
		canvas.size = get_viewport().get_visible_rect().size
		canvas.queue_redraw()

func _rock(delta: float) -> void:
	var feet := room.rel()
	var speed: float = (room.player.velocity as Vector2).length() if room.player.is_physics_processing() else 0.0
	for wb in wobbles:
		if not is_instance_valid(wb["node"]):
			continue
		var rect: Rect2 = wb["rect"]
		var near := rect.grow(11.0).has_point(feet)
		var spring: DecorWobble = wb["spring"]
		if near and not wb["inside"] and spring.kick(speed, feet.x - rect.get_center().x, wb["mass"]) and float(wb["mass"]) <= 2.0:
			sound.emit("drop", 0.25, 1.5)
		wb["inside"] = near
		(wb["node"] as Node2D).skew = spring.step(delta)

## Slow dust drifting in the sunbeams.
func _draw_motes() -> void:
	var light := WindowLight.patch(_hour(), float(rain_cb.call()) if rain_cb.is_valid() else 0.0)
	var col: Color = light["color"]
	for b in beams:
		var sill := InteriorView.ORIGIN + Vector2(int(b.get_meta("x")) * 32.0 + 16.0, 0.0)
		for i in 7:
			var u := fposmod(i * 0.137 + t * (0.025 + 0.004 * i), 1.0)
			var at := sill + Vector2(float(light["slant"]) * u + sin(t * 0.7 + i * 2.3) * 7.0 + (i % 3 - 1) * 5.0, u * float(light["length"]) - 14.0)
			col.a = float(light["alpha"]) * 3.0 * sin(u * PI)
			motes.draw_rect(Rect2(at.floor(), Vector2.ONE), col)
