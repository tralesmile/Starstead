class_name BuildPaletteView
extends CanvasLayer
## The build palette window (Q in build mode) and, while it is shut, a small chip bottom-left with the piece in hand.
## Owned by BuildView; Main routes every event here while the window is open.

signal toggled(open: bool)

const CHIP := Rect2(4, 314, 156, 41)   # left of the hotbar tray, well under the HUD panel
const PLAN_COLORS := {"wall": Color(0.38, 0.22, 0.11), "fence": Color(0.58, 0.38, 0.19), "door": Color(0.91, 0.62, 0.22),
	"floor": Color(0.80, 0.62, 0.38), "court_floor": Color(0.80, 0.46, 0.24), "turf": Color(0.32, 0.60, 0.24),
	"ring_mat": Color(0.30, 0.45, 0.70), "bleacher": Color(0.55, 0.57, 0.62), "hoop": Color(0.88, 0.22, 0.14),
	"goal": Color(0.97, 0.97, 0.94), "punch_bag": Color(0.70, 0.16, 0.14)}

var build: BuildView
var hidden_cb: Callable   # true while the chip has no business on screen (indoors, driving, another menu)
var selected := 0
var recent: Array = []     # {"id", "bp"} newest first; keys 1-3
var _col := 0             # the column up/down try to keep
var _was_walking := true
var _canvas: Control
var _chip_layer: CanvasLayer
var _chip: Control
var _icons: Dictionary = {}   # piece id -> sprite cropped to its pixels
static var _rooms: Dictionary = {}

func _init(owner_view: BuildView = null) -> void:
	build = owner_view
	layer = 9
	_canvas = _make_canvas(_draw_window)
	add_child(_canvas)
	_chip_layer = CanvasLayer.new()
	_chip_layer.layer = 2
	_chip = _make_canvas(_draw_chip)
	_chip_layer.add_child(_chip)
	add_child(_chip_layer)
	visible = false
	_chip_layer.visible = false

func _make_canvas(draw_cb: Callable) -> Control:
	var c := Control.new()
	c.size = BuildPalette.SCREEN
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	c.draw.connect(draw_cb)
	return c

func open() -> void:
	selected = BuildPalette.index_of(build.piece(), false) if not build.blueprint_in_hand else BuildPalette.index_of(build.blueprint, true)
	_col = int(BuildPalette.entries()[selected]["col"])
	var p := build.player
	_was_walking = p.is_physics_processing()
	p.velocity = Vector2.ZERO
	p.move_v = Vector2.ZERO
	p.set_physics_process(false)
	visible = true
	_chip_layer.visible = false
	_canvas.queue_redraw()
	toggled.emit(true)

func close() -> void:
	if not visible:
		return
	visible = false
	build.player.set_physics_process(_was_walking)
	toggled.emit(false)

func pick(i: int) -> void:
	var e: Dictionary = BuildPalette.entries()[i]
	_take(e)

func _take(e: Dictionary) -> void:
	recent = BuildPalette.push_recent(recent, e["id"], e["bp"])
	close()
	build.choose(e["id"], e["bp"])

func handle(e: InputEvent) -> void:
	if not visible:
		return
	if e is InputEventMouseMotion:
		var h := BuildPalette.index_at(e.position)
		if h >= 0:
			_select(h, true)
	elif e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			var at := BuildPalette.index_at(e.position)
			var again := BuildPalette.recent_at(e.position, recent.size())
			if at >= 0:
				pick(at)
			elif again >= 0:
				_take(recent[again])
		elif e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			close()
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode >= KEY_1 and e.keycode < KEY_1 + recent.size():
		_take(recent[e.keycode - KEY_1])
	elif e.is_action_pressed("pause") or (e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_Q or e.keycode == KEY_ESCAPE)):
		close()
	elif e.is_action_pressed("interact") or (e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_ENTER or e.keycode == KEY_KP_ENTER)):
		pick(selected)
	else:
		for pair in [["move_left", Vector2i.LEFT], ["move_right", Vector2i.RIGHT], ["move_up", Vector2i.UP], ["move_down", Vector2i.DOWN]]:
			if e.is_action_pressed(pair[0], true):
				var dir: Vector2i = pair[1]
				_select(BuildPalette.move(selected, dir, _col), dir.x != 0)
				return

func _select(i: int, new_col: bool) -> void:
	selected = i
	if new_col:
		_col = int(BuildPalette.entries()[i]["col"])
	_canvas.queue_redraw()

func _process(_d: float) -> void:
	if visible:
		_canvas.queue_redraw()
	_chip_layer.visible = build != null and build.active and not visible and not (hidden_cb.is_valid() and hidden_cb.call())
	if _chip_layer.visible:
		_chip.queue_redraw()

# --- What a cell says ------------------------------------------------------

static func affordable(id: String, bp: bool) -> bool:
	var m: BuildModel = GameState.build
	return m.blueprint_short(id, GameState.bag) == "" if bp else m.can_afford(id, GameState.bag)

static func cost_line(id: String, bp: bool) -> String:
	var m: BuildModel = GameState.build
	if bp:
		return m.cost_text(id)
	var parts: PackedStringArray = []
	for item in m.defs[id].cost:
		parts.append("%d %s" % [int(m.defs[id].cost[item]), item])
	return ", ".join(parts)

static func full_name(id: String, bp: bool) -> String:
	if bp:
		return "%s (blueprint)" % BuildModel.BLUEPRINTS[id].name
	var room := String(GameState.build.defs[id].get("room", ""))
	var title := String(GameState.build.defs[id].name)
	if room == "":
		return title
	if _rooms.is_empty():
		_rooms = DataDB.load_json("rooms")
	return "%s, for a %s" % [title, _rooms[room].name]

# --- Drawing ---------------------------------------------------------------

func _icon(id: String) -> Texture2D:
	if not _icons.has(id):
		var tex: Texture2D = load("res://assets/sprites/%s.png" % GameState.build.defs[id].sprite)
		var cut := AtlasTexture.new()
		cut.atlas = tex
		cut.region = Rect2(tex.get_image().get_used_rect())
		_icons[id] = cut
	return _icons[id]

func _picture(c: Control, id: String, bp: bool, box: Rect2) -> void:
	if not bp:
		var t := _icon(id)
		c.draw_texture_rect(t, BuildPalette.fit(t.get_size(), box), false)
		return
	# a blueprint is drawn as a little floor plan, one block per tile
	var cells: Array = BuildModel.BLUEPRINTS[id].cells
	var span := Vector2i.ONE
	for e in cells:
		span = span.max(Vector2i(int(e[0]) + 1, int(e[1]) + 1))
	var t := floorf(minf(box.size.x / span.x, box.size.y / span.y))
	var o := (box.position + (box.size - Vector2(span) * t) * 0.5).round()
	for e in cells:
		var r := Rect2(o + Vector2(int(e[0]), int(e[1])) * t, Vector2(t, t))
		c.draw_rect(r, PLAN_COLORS.get(String(e[2]), WoodUI.WOOD))
		c.draw_rect(r, Color(0.13, 0.08, 0.04, 0.45), false, 1.0)

func _draw_window() -> void:
	var c := _canvas
	var w := BuildPalette.WINDOW
	c.draw_rect(Rect2(Vector2.ZERO, BuildPalette.SCREEN), Color(0.04, 0.03, 0.06, 0.45))
	WoodUI.panel(c, w, "Build - pick a piece or a blueprint")
	WoodUI.plank_note(c, w, KeyBinds.fill("Enter / {interact}: pick    Q / Esc: close"))
	for row in BuildPalette.SECTIONS.size():
		WoodUI.text(c, BuildPalette.heading_pos(row) + Vector2(1, 8), BuildPalette.SECTIONS[row][0], 9, WoodUI.INK_SOFT)
	var all := BuildPalette.entries()
	for i in all.size():
		var id: String = all[i]["id"]
		var bp: bool = all[i]["bp"]
		var r := BuildPalette.cell_rect(i)
		var ok := affordable(id, bp)
		WoodUI.slot(c, r, i == selected, i == selected)
		_picture(c, id, bp, Rect2(r.position + Vector2(4, 3), Vector2(r.size.x - 8, 32)))
		if not ok:
			c.draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(r.size.x - 3, 34)), Color(0.80, 0.65, 0.42, 0.45))
			c.draw_circle(r.position + Vector2(r.size.x - 6, 7), 3.0, WoodUI.OUTLINE)
			c.draw_circle(r.position + Vector2(r.size.x - 6, 7), 2.0, WoodUI.BAD)
		WoodUI.text(c, r.position + Vector2(0, r.size.y - 4), BuildPalette.short_name(id, bp), BuildPalette.NAME_SIZE, WoodUI.INK, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		WoodUI.slot_mark(c, r, false, i == selected)
	if not recent.is_empty():
		var first := BuildPalette.recent_rect(0)
		WoodUI.text(c, Vector2(first.position.x + 1, BuildPalette.heading_pos(BuildPalette.SECTIONS.size() - 1).y + 8), "Recent (keys 1-%d)" % recent.size(), 9, WoodUI.INK_SOFT)
	for i in recent.size():
		var r := BuildPalette.recent_rect(i)
		WoodUI.slot(c, r, false, false)
		_picture(c, recent[i]["id"], recent[i]["bp"], Rect2(r.position + Vector2(4, 3), Vector2(r.size.x - 8, 32)))
		WoodUI.text(c, r.position + Vector2(3, 10), str(i + 1), 8, WoodUI.INK_SOFT)
		WoodUI.text(c, r.position + Vector2(0, r.size.y - 4), BuildPalette.short_name(recent[i]["id"], recent[i]["bp"]), BuildPalette.NAME_SIZE, WoodUI.INK, r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var s: Dictionary = all[selected]
	var foot := Rect2(w.position.x + 6, BuildPalette.FOOTER_Y, w.size.x - 12, w.end.y - BuildPalette.FOOTER_Y - 5)
	WoodUI.row(c, foot, false, true)
	var can := affordable(s["id"], s["bp"])
	WoodUI.text(c, foot.position + Vector2(6, 13), full_name(s["id"], s["bp"]), 11, WoodUI.INK, 250)
	var line := cost_line(s["id"], s["bp"])
	if not can:
		line += "  - not enough"
	WoodUI.text(c, foot.position + Vector2(260, 13), line, 11, WoodUI.GOOD if can else WoodUI.BAD, foot.size.x - 266, HORIZONTAL_ALIGNMENT_RIGHT)
	var how := "H builds it where you face" if s["bp"] else KeyBinds.fill("{use_tool} places it where you face")
	WoodUI.text(c, foot.position + Vector2(6, 25), how, 8, WoodUI.INK_SOFT)

func _draw_chip() -> void:
	var c := _chip
	var bp := build.blueprint_in_hand
	var id: String = build.blueprint if bp else build.piece()
	c.draw_rect(CHIP.grow(1), Color(0.13, 0.08, 0.04, 0.9))
	c.draw_rect(CHIP, WoodUI.WOOD)
	c.draw_rect(CHIP.grow(-2), Color(WoodUI.PAPER, 0.94))
	var well := Rect2(CHIP.position + Vector2(4, 4), Vector2(30, CHIP.size.y - 8))
	WoodUI.icon_well(c, well)
	_picture(c, id, bp, well.grow(-2))
	var x := CHIP.position.x + 38
	var wide := CHIP.size.x - 42
	var title: String = BuildModel.BLUEPRINTS[id].name if bp else GameState.build.defs[id].name
	WoodUI.text(c, Vector2(x, CHIP.position.y + 13), title, 10, WoodUI.INK, wide)
	WoodUI.text(c, Vector2(x, CHIP.position.y + 24), cost_line(id, bp), 8, WoodUI.GOOD if affordable(id, bp) else WoodUI.BAD, wide)
	WoodUI.text(c, Vector2(x, CHIP.position.y + 35), "H: build   Q: all" if bp else "Q: all pieces", 8, WoodUI.INK_SOFT, wide)
