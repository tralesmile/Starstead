class_name BuildView
extends Node2D
## Build mode: B toggles, Q opens the build palette (Shift+Q steps back a piece), F places, X demolishes. The ghost is green when valid, red when not.
## Placed pieces are sprites in the y-sorted world; solid ones get a collider.

const WALL_SHEET: Texture2D = preload("res://assets/sprites/build_wall_auto.png")
const WALL_LINK := ["wall", "door"]
const FENCE_SHEET: Texture2D = preload("res://assets/sprites/build_fence_auto.png")
var world: Node2D
var gen: WorldGen
var player: Player
var active := false
var idx := 0
var palette: BuildPaletteView
var blueprint_in_hand := false   # the last thing chosen was a blueprint: the chip shows it
var ghost: Sprite2D
var label: Label
var reason := ""
var _roofs: Dictionary = {}  # Vector2i -> roof Sprite2D
var inside := false
var _sprites: Dictionary = {}  # Vector2i -> Node2D
const DOOR_SHEET: Texture2D = preload("res://assets/sprites/build_door_anim.png")
var _doors: Dictionary = {}  # Vector2i -> {"s": Sprite2D, "open": 0..1, "want": bool, "lock": Sprite2D or null}
const PADLOCK: Texture2D = preload("res://assets/sprites/door_padlock.png")
var shadows: BuildShadows
var _landing: Array = []   # pieces still dropping into place: {"body", "t", "dust"}
var dragging := false      # holding {use_tool}: walking lays a line, facing held
var _drag_last := Vector2i.ZERO
var _drag_piece := ""
signal landed(at: Vector2)
signal thud(pitch: float)
var visitors: Array = []   # positions of others who open doors (shoppers)
signal door_moved(opening: bool)
signal message(text: String)

func setup(w: Node2D, g: WorldGen, p: Player) -> void:
	world = w; gen = g; player = p
	ghost = Sprite2D.new()
	ghost.z_index = 50
	ghost.centered = false
	add_child(ghost)
	ghost.visible = false
	if palette == null:   # demos call setup again to redraw
		palette = BuildPaletteView.new(self)
		add_child(palette)
	if shadows == null:
		shadows = BuildShadows.new()
		add_child(shadows)
	shadows.placed = GameState.build.placed
	for c in GameState.build.placed:
		_spawn(c, GameState.build.placed[c])

func piece() -> String:
	return BuildModel.PIECES[idx]

func choose(id: String, is_blueprint: bool) -> void:
	## A pick from the palette: build mode on, with that piece (or blueprint) in hand.
	active = true
	blueprint_in_hand = is_blueprint
	if is_blueprint:
		blueprint = id
		_say_blueprint()
	else:
		idx = BuildModel.PIECES.find(id)
		_say_piece()

func _say_piece() -> void:
	message.emit(RoomModel.piece_label(GameState.build.defs, DataDB.load_json("rooms"), piece()))

func _say_blueprint() -> void:
	message.emit("Blueprint: %s (H builds: %s)" % [BuildModel.BLUEPRINTS[blueprint].name, GameState.build.cost_text(blueprint)])

func _tex(piece_id: String) -> Texture2D:
	return load("res://assets/sprites/%s.png" % GameState.build.defs[piece_id].sprite)

func _spawn(cell: Vector2i, piece_id: String) -> void:
	if _sprites.has(cell):   # furniture set down on a floor replaces that sprite (the floor is redrawn under it)
		_sprites[cell].queue_free()
		_sprites.erase(cell)
	var body := StaticBody2D.new()
	body.position = Vector2(cell.x * 32 + 16, cell.y * 32 + 32)
	var s := Sprite2D.new()
	s.texture = _tex(piece_id)
	s.centered = false
	s.offset = Vector2(-s.texture.get_width() / 2, -s.texture.get_height())
	if bool(GameState.build.defs[piece_id].get("roof", false)):
		s.z_index = 40  # over the player; faded while you are inside
		s.offset = Vector2(-16, -32 - 8)
		_roofs[cell] = s
	if piece_id == "fence":
		_fence_frame(s, cell)
	if piece_id == "wall":
		_wall_frame(s, cell)
	if piece_id == "door":
		s.texture = DOOR_SHEET
		s.region_enabled = true
		s.region_rect = Rect2(0, 0, 32, 48)
		s.offset = Vector2(-16, -48)
		_doors[cell] = {"s": s, "open": 0.0, "want": false, "lock": null}
	if GameState.build.is_flat(piece_id):
		s.z_index = -8  # under props and the player
	body.add_child(s)
	if piece_id == "door" and GameState.build.bolts.has(cell):
		var lock := Sprite2D.new()
		lock.texture = PADLOCK
		lock.position = Vector2(7, -17)
		body.add_child(lock)
		_doors[cell]["lock"] = lock
	if GameState.build.under.has(cell):
		var fl := Sprite2D.new()
		fl.texture = _tex(String(GameState.build.under[cell]))
		fl.centered = false
		fl.offset = Vector2(-16, -32)
		fl.z_index = -8
		body.add_child(fl)
	if bool(GameState.build.defs[piece_id].get("light", false)):
		var l := PointLight2D.new()   # warm lamp pool, driven by main via the night_lights group
		l.texture = Lantern.light_texture()
		l.texture_scale = 2.4
		l.color = Color(1.0, 0.82, 0.5)
		l.position = Vector2(0, -34)
		l.energy = 0.0
		l.visible = false
		l.add_to_group("night_lights")
		body.add_child(l)
	if bool(GameState.build.defs[piece_id].get("fire", false)):
		CampfireView.dress(body)   # flames + flickering warm light; CampfireView animates them
	if GameState.build.defs[piece_id].solid:
		var cs := CollisionShape2D.new()
		var r := RectangleShape2D.new()
		var furn: bool = GameState.build.is_furniture(piece_id)
		r.size = Vector2(28, 22) if furn else Vector2(32, 32)   # furniture leaves a little room to squeeze past
		cs.shape = r
		cs.position = Vector2(0, -13) if furn else Vector2(0, -16)
		body.add_child(cs)
	world.add_child(body)
	_sprites[cell] = body
	if piece_id == "fence" or piece_id == "wall" or piece_id == "door":
		_refresh_fence_neighbours(cell)

func _wall_frame(s: Sprite2D, cell: Vector2i) -> void:
	## Connected walls: same mask idea as fences (N1|E2|S4|W8), walls and doors link.
	s.texture = WALL_SHEET
	s.region_enabled = true
	s.region_rect = Rect2(Autotile.atlas_index(Autotile.mask(GameState.build.placed, cell, WALL_LINK)) * 32, 0, 32, 48)
	s.offset = Vector2(-16, -48)

func _fence_frame(s: Sprite2D, cell: Vector2i) -> void:
	## Connected fences: the sheet frame follows which neighbours are fences (Autotile mask N1|E2|S4|W8).
	s.texture = FENCE_SHEET
	s.region_enabled = true
	s.region_rect = Rect2(Autotile.atlas_index(Autotile.mask(GameState.build.placed, cell, ["fence"])) * 32, 0, 32, 32)
	s.offset = Vector2(-16, -32)

func _refresh_fence_neighbours(cell: Vector2i) -> void:
	for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
		var n: Vector2i = cell + d
		if not _sprites.has(n):
			continue
		var kind = GameState.build.placed.get(n)
		if kind == "fence":
			_fence_frame(_sprites[n].get_child(0) as Sprite2D, n)
		elif kind == "wall":
			_wall_frame(_sprites[n].get_child(0) as Sprite2D, n)

func _update_doors(d: float) -> void:
	for c in _doors:
		var st: Dictionary = _doors[c]
		var at := Vector2(c) * 32.0 + Vector2(16, 16)
		var dist := player.position.distance_to(at)
		for v in visitors:
			dist = minf(dist, (v as Vector2).distance_to(at))
		var want := DoorMath.wants_open(dist, st.want)
		if want != st.want:
			door_moved.emit(want)
		st.want = want
		st.open = DoorMath.step(st.open, want, d)
		(st.s as Sprite2D).region_rect = Rect2(DoorMath.frame(st.open) * 32, 0, 32, 48)
		if st.lock != null:
			(st.lock as Sprite2D).visible = st.open < 0.15

func _unspawn(cell: Vector2i) -> void:
	_roofs.erase(cell)
	_doors.erase(cell)
	if _sprites.has(cell):
		_sprites[cell].queue_free()
		_sprites.erase(cell)
	_refresh_fence_neighbours(cell)

func target() -> Vector2i:
	return PlayerMath.facing_tile(player.position, player.facing)

func _blocked(c: Vector2i) -> bool:
	return GameState.nodes.is_solid(c) or GameState.farm.soil.has(c) or (ShipModel.RECT.has_point(c) and ShipModel.site_open(GameState.story.done))

func _update_roofs(d: float) -> void:
	## Roofs fade out while the player stands on an enclosed floor, back in outside.
	var pc := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	inside = _roofs.size() > 0 and GameState.build.placed.has(pc) and GameState.build.placed[pc] in ["floor", "roof"] and GameState.build.is_enclosed(pc)
	var want := 0.0 if inside else 1.0
	for c in _roofs:
		var s: Sprite2D = _roofs[c]
		s.modulate.a = move_toward(s.modulate.a, want, d * 4.0)

var blueprint := "hut"

func stamp_blueprint(name: String) -> void:
	## Place the blueprint with its centre-top at the faced cell; only if every cell is free and dry.
	var o := target() - Vector2i(1, 0)
	var bm: BuildModel = GameState.build
	for e in BuildModel.BLUEPRINTS[name].cells:
		var c := o + Vector2i(int(e[0]), int(e[1]))
		var why := bm.check(c, "floor", gen.sdf_at(c.x, c.y), _blocked(c), GameState.bag) if bm.placed.has(c) == false else "Occupied"
		if why == "Occupied" or why == "Too close to water" or why == "Something is in the way":
			message.emit("No room: " + why)
			return
	if bm.blueprint_short(name, GameState.bag) != "":
		message.emit("Need " + bm.blueprint_short(name, GameState.bag))
		return
	var n := bm.stamp(name, o, GameState.bag)
	for e in BuildModel.BLUEPRINTS[name].cells:
		var c := o + Vector2i(int(e[0]), int(e[1]))
		if bm.placed.has(c) and not _sprites.has(c):
			_spawn(c, bm.placed[c])
			_drop_in(c, 0.03 * (int(e[0]) + int(e[1])))   # the plan lands corner to corner
	message.emit("Built %s (%d pieces)" % [BuildModel.BLUEPRINTS[name].name, n])

func _drop_in(cell: Vector2i, delay := 0.0) -> void:
	if _sprites.has(cell) and not GameState.build.is_flat(String(GameState.build.placed.get(cell, ""))):
		_landing.append({"body": _sprites[cell], "t": -delay, "dust": true, "pitch": _thud_pitch(String(GameState.build.placed[cell]))})
		_pose(_sprites[cell], BuildFeel.drop(0.0))

func _thud_pitch(pid: String) -> float:
	return BuildFeel.thud_pitch(GameState.build.defs.get(pid, {}).get("cost", {}))

func _pose(body: Node2D, pose: Dictionary) -> void:
	var s := body.get_child(0) as Sprite2D
	s.position.y = -roundf(pose["lift"])
	s.scale = pose["scale"]

func _step_landing(d: float) -> void:
	for l in _landing.duplicate():
		if not is_instance_valid(l.body) or l.body.is_queued_for_deletion():
			_landing.erase(l)
			continue
		l.t += d
		var pose := BuildFeel.drop(l.t)
		_pose(l.body, pose)
		if l.dust and l.t >= BuildFeel.FALL:
			l.dust = false
			landed.emit((l.body as Node2D).position)
			thud.emit(l.pitch)
		if pose["done"]:
			_landing.erase(l)

## Try to lay `pid` at `c`; returns "" or the reason it will not go there.
func _lay(c: Vector2i, pid: String) -> String:
	var why := GameState.build.place(c, pid, gen.sdf_at(c.x, c.y), _blocked(c), GameState.bag)
	if why == "":
		var shown: String = GameState.build.placed[c]
		_spawn(c, shown)
		_drop_in(c)
		if GameState.build.is_flat(shown):
			landed.emit(Vector2(c) * 32.0 + Vector2(16, 24))
			thud.emit(_thud_pitch(shown))
	return why

func stop_drag() -> void:
	if dragging:
		dragging = false
		player.face_lock = -1

func _step_drag() -> void:
	if not dragging:
		return
	if not active or palette.visible or piece() != _drag_piece or not player.is_physics_processing() or not Input.is_action_pressed("use_tool"):
		stop_drag()
		return
	var to := target()
	if to == _drag_last:
		return
	var here := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	for c in BuildFeel.line(_drag_last, to):
		if c == here and GameState.build.defs[_drag_piece].solid:
			continue
		var why := _lay(c, _drag_piece)
		if why == "Need materials":
			message.emit(why)
			stop_drag()
			break
	_drag_last = to

func _process(_d: float) -> void:
	_step_drag()
	_step_landing(_d)
	_update_roofs(_d)
	_update_doors(_d)
	ghost.visible = active
	if not active:
		return
	var c := target()
	var pid := piece()
	ghost.texture = _tex(pid)
	ghost.offset = Vector2((32 - ghost.texture.get_width()) / 2, -(ghost.texture.get_height() - 32))
	ghost.position = Vector2(c) * 32.0
	reason = GameState.build.check(c, pid, gen.sdf_at(c.x, c.y), _blocked(c), GameState.bag)
	if reason == "":
		ghost.modulate = Color(0.5, 1.0, 0.5, 0.65)
	else:
		ghost.modulate = Color(1.0, 0.4, 0.4, 0.65)

func handle_key(e: InputEvent) -> bool:
	## Returns true when the event was consumed by build mode.
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_B:
			active = not active
			message.emit(KeyBinds.fill("Build mode ON (Q all pieces, Shift+Q previous, {use_tool} place, hold it and walk to lay a line, R blueprint, H build it, X demolish)") if active else "Build mode off")
			return true
		if not active:
			return false
		if e.keycode == KEY_Q:
			if e.shift_pressed:
				idx = posmod(idx - 1, BuildModel.PIECES.size())
				blueprint_in_hand = false
				_say_piece()
			elif player.is_physics_processing():   # not from the driver's seat: the walk keys drive the car
				palette.open()
			return true
		if e.keycode == KEY_R:
			blueprint = BuildModel.next_blueprint(blueprint)
			blueprint_in_hand = true
			_say_blueprint()
			return true
		if e.keycode == KEY_H:
			stamp_blueprint(blueprint)
			return true
		if e.keycode == KEY_X:
			var c := target()
			if GameState.build.remove_piece(c, GameState.bag):
				_unspawn(c)
				if GameState.build.placed.has(c):
					_spawn(c, GameState.build.placed[c])
				message.emit("Removed")
			return true
	if active and e.is_action_pressed("use_tool"):
		var c := target()
		var pid := piece()
		var why := _lay(c, pid)
		if why != "":
			message.emit(why)
		if pid in BuildFeel.DRAGGABLE and why != "Need materials":
			dragging = true
			_drag_piece = pid
			_drag_last = c
			player.face_lock = player.facing
		return true
	return false
