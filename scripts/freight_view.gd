class_name FreightView
extends CanvasLayer
## Act 5's freight ledger (FreightModel): one row for the home chest and one per world. Outposts are built and
## their crates loaded while you stand on that world; standing orders can be changed from anywhere.

signal said(msg: String)
signal closed
signal story_event(name: String)
signal sound(name: String, gain: float, pitch: float)
signal outpost_built
signal works_changed   # upgraded or repaired: the works on the ground are rebuilt
signal route_set(source: String)

const PANEL := Rect2(48, 30, 544, 300)
const ROW_H := 28.0

var here := ""        # the site you are standing on ("" = at home on Earth)
var cursor := 0
var msg := ""
var canvas: Control
var board := FreightContractsView.new()   # post-game contracts, a page over the ledger

func _init() -> void:
	layer = 9
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	board.sound.connect(func(n: String, g: float, p: float): sound.emit(n, g, p))
	add_child(board)
	visible = false

func open(site: String) -> void:
	here = site
	cursor = maxi(0, FreightModel.source_ids().find(site))
	msg = ""
	board.visible = false
	visible = true
	sync_stats()
	canvas.queue_redraw()

func close() -> void:
	board.visible = false
	visible = false
	closed.emit()

static func contracts_rect() -> Rect2:
	return Rect2(PANEL.position + Vector2(PANEL.size.x - 122, 2), Vector2(116, 16))

## Contracts are post-game work: they open once the lantern has been lit for everyone.
func contracts_open() -> bool:
	return GameState.story.done.has("starstead_end")

func open_contracts() -> void:
	if not contracts_open():
		_no("Clients sign up once the lantern is lit for everyone")
		return
	msg = ""
	board.open()

## The story polls these counters.
func sync_stats() -> void:
	GameState.stats["outposts"] = GameState.freight.outpost_count()
	GameState.stats["routes"] = GameState.freight.route_count()
	GameState.stats["freight"] = GameState.freight.earned

static func row_rect(i: int) -> Rect2:
	return Rect2(PANEL.position + Vector2(8, 46 + i * ROW_H), Vector2(PANEL.size.x - 16, ROW_H - 3))

static func action_rect(i: int) -> Rect2:
	var r := row_rect(i)
	return Rect2(Vector2(r.position.x + 322, r.position.y + 2), Vector2(88, r.size.y - 4))

static func route_rect(i: int) -> Rect2:
	var r := row_rect(i)
	return Rect2(Vector2(r.position.x + 414, r.position.y + 2), Vector2(111, r.size.y - 4))

static func collect_rect() -> Rect2:
	return Rect2(PANEL.position + Vector2(PANEL.size.x - 128, PANEL.size.y - 52), Vector2(118, 22))

## What the row's left button would do: "build", "repair", "brace" (a storm is due), "load", "upgrade", "crew" (repairs
## from elsewhere) or "".
func action_for(source: String) -> String:
	if source == FreightModel.HOME:
		return ""
	var f: FreightModel = GameState.freight
	if f.is_down(source):
		return "repair" if source == here else "crew"
	if source in f.forecast():
		return "brace"
	if source != here:
		return ""
	if not f.has_outpost(source):
		return "build"
	if f.crate_count(source) > 0:
		return "load"
	return "" if f.next_upgrade(source).is_empty() else "upgrade"

## U (or the left button when the crate is empty): the next improvement to the works you stand at.
func upgrade(i: int) -> void:
	var source: String = FreightModel.source_ids()[i]
	if source == FreightModel.HOME or source != here:
		_no("You have to stand on that world for this")
		return
	var u: Dictionary = GameState.freight.next_upgrade(source)
	var r: Dictionary = GameState.freight.upgrade(source, GameState.money)
	if not r["ok"]:
		_no({"outpost": "Build the outpost first", "down": "Repair the damage first", "max": "These works are as good as they get"}.get(r["why"], "%s costs $%d" % [u.get("name", ""), int(u.get("cost", 0))]))
		return
	GameState.money -= int(r["cost"])
	var after: int = GameState.freight.level(source)
	msg = "%s fitted: %s" % [u["name"], "no storm can stop these works now" if after == FreightModel.SHIELD_LEVEL else "the crate fills %d%% faster than new" % (int(u["yield_pct"]) - 100)]
	sound.emit("tree_fall", 0.6, 1.2)
	works_changed.emit()

func repair(source: String) -> void:
	var r: Dictionary = GameState.freight.repair(source, GameState.money, source == here)
	if not r["ok"]:
		_no("Repairs cost $%d" % FreightModel.repair_cost(source == here))
		return
	GameState.money -= int(r["cost"])
	msg = "Repaired. The works run again tonight" if source == here else "A crew is on it ($%d). The works run again tonight" % int(r["cost"])
	sound.emit("coin", 0.7, 0.8)
	works_changed.emit()

func brace(source: String) -> void:
	var r: Dictionary = GameState.freight.brace(source, GameState.money, source == here)
	if not r["ok"]:
		_no("Bracing from here costs $%d" % FreightModel.brace_cost(false))
		return
	GameState.money -= int(r["cost"])
	msg = "Tied down. The works will ride it out tonight" if source == here else "Braced by radio ($%d). The works will ride it out tonight" % int(r["cost"])
	sound.emit("coin", 0.6, 0.7)

func act(i: int) -> void:
	var source: String = FreightModel.source_ids()[i]
	match action_for(source):
		"build":
			var r: Dictionary = GameState.freight.build(source, GameState.money)
			if not r["ok"]:
				_no("You need $%d to build it" % int(FreightModel.outpost(source)["cost"]))
				return
			GameState.money -= int(r["cost"])
			msg = "%s is up. It fills its crate every night" % FreightModel.outpost(source)["name"]
			sound.emit("tree_fall", 0.7, 0.9)
			outpost_built.emit()
			story_event.emit("outpost_built")
		"repair", "crew":
			repair(source)
		"brace":
			brace(source)
		"upgrade":
			upgrade(i)
		"load":
			var n: int = GameState.freight.take_crate(source, GameState.bag)
			msg = "Loaded %d goods into your bag" % n if n > 0 else "Your bag is full"
			sound.emit("pickup", 0.8, 1.0)
		_:
			_no("You have to stand on that world for this" if source != here and source != FreightModel.HOME else "Nothing to do there yet")
	sync_stats()

func reroute(i: int) -> void:
	var source: String = FreightModel.source_ids()[i]
	var r: Dictionary = GameState.freight.cycle_route(source, GameState.money)
	if not r["ok"]:
		_no("Build the outpost first" if r["why"] == "outpost" else "A freighter costs $%d" % int(FreightModel.data()["route_cost"]))
		return
	GameState.money -= int(r["cost"])
	var to := GameState.freight.route_of(source)
	if to == "":
		msg = "Held: nothing ships from there"
	else:
		msg = "Ships nightly to %s%s" % [board_name(to), ("  (freighter $%d)" % int(r["cost"])) if int(r["cost"]) > 0 else ""]
		route_set.emit(source)
		story_event.emit("route_opened")
	sound.emit("coin", 0.6, 1.1)
	sync_stats()

func collect() -> void:
	var got: int = GameState.freight.collect()
	if got <= 0:
		_no("The account is empty. Freight is paid overnight")
		return
	GameState.money += got
	msg = "Collected $%d" % got
	sound.emit("coin", 0.9, 0.9)

func _no(why: String) -> void:
	msg = why
	sound.emit("error", 0.5, 1.0)

static func board_name(market_id: String) -> String:
	return String(TradeModel.market(market_id).get("short", market_id))

func handle(e: InputEvent) -> bool:
	if not visible:
		return false
	if board.visible:
		board.handle(e)
		return true
	var n := FreightModel.source_ids().size()
	if e.is_action_pressed("pause") or e.is_action_pressed("inventory") or e.is_action_pressed("interact"):
		close()
		return true
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		click(canvas.get_local_mouse_position())
	elif e.is_action_pressed("move_up"):
		cursor = posmod(cursor - 1, n)
	elif e.is_action_pressed("move_down"):
		cursor = posmod(cursor + 1, n)
	elif e is InputEventKey and e.pressed and not e.echo:
		var k := TargetMath.key_slot(e.keycode)
		if k >= 0 and k < n:
			cursor = k
		elif e.keycode == KEY_B:
			act(cursor)
		elif e.keycode == KEY_R:
			reroute(cursor)
		elif e.keycode == KEY_U:
			upgrade(cursor)
		elif e.keycode == KEY_C:
			collect()
		elif e.keycode == KEY_T:
			open_contracts()
	canvas.queue_redraw()
	return true

func click(p: Vector2) -> void:
	if contracts_rect().has_point(p):
		open_contracts()
		return
	if collect_rect().has_point(p):
		collect()
		return
	for i in FreightModel.source_ids().size():
		if not row_rect(i).has_point(p):
			continue
		cursor = i
		if route_rect(i).has_point(p):
			reroute(i)
		elif action_rect(i).has_point(p):
			act(i)

func _process(_d: float) -> void:
	if visible:
		canvas.size = get_viewport().get_visible_rect().size
		canvas.queue_redraw()

func status_line(source: String) -> String:
	var f: FreightModel = GameState.freight
	if source == FreightModel.HOME:
		var to := f.route_of(source)
		if to == "":
			return "Sends up to %d wanted goods a night" % int(FreightModel.data()["home_units"])
		var load: Dictionary = FreightModel.home_load(GameState.chest, to)
		var n := 0
		for id in load:
			n += int(load[id])
		return "%d in the chest that they want" % n
	if not f.has_outpost(source):
		var y: Dictionary = FreightModel.outpost(source)["yields"]
		var parts: PackedStringArray = []
		for id in y:
			parts.append("%d %s" % [int(y[id]), TradeModel.item_name(id)])
		return ", ".join(parts) + " a night"
	if f.is_down(source):
		return "%s hit: works stopped" % String(FreightModel.outpost(source)["hazard"]).trim_prefix("A ").capitalize()
	if f.is_braced(source):
		return "Braced for tonight"
	if source in f.forecast():
		return "%s due tonight" % FreightModel.hazard_name(source)
	var held := f.crate_count(source)
	var route := f.route_of(source)
	if route != "":
		return "About $%d a night" % FreightModel.night_value(source, route, f.level(source))
	return "Crate: %d goods" % held if held > 0 else "Crate empty (fills overnight)"

func status_color(source: String) -> Color:
	var f: FreightModel = GameState.freight
	if f.is_down(source) or source in f.forecast():
		return Color(0.72, 0.16, 0.1)
	return WoodUI.GOOD if f.is_braced(source) else WoodUI.INK_SOFT

func _draw_all() -> void:
	WoodUI.panel(canvas, PANEL, "Starstead Freight", WoodUI.Trim.NIGHT)
	var mouse := canvas.get_local_mouse_position()
	var f: FreightModel = GameState.freight
	WoodUI.text(canvas, PANEL.position + Vector2(18, 39), "Source", 9, WoodUI.INK_SOFT, 100)
	WoodUI.text(canvas, PANEL.position + Vector2(422, 39), "Standing order", 9, WoodUI.INK_SOFT, 110)
	var t := contracts_rect()
	WoodUI.row(canvas, t, t.has_point(mouse), contracts_open())
	WoodUI.text(canvas, t.position + Vector2(0, 12), "T Contracts" if contracts_open() else "Contracts (later)", 9, WoodUI.INK if contracts_open() else WoodUI.INK_SOFT, t.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var ids := FreightModel.source_ids()
	for i in ids.size():
		var source: String = ids[i]
		var r := row_rect(i)
		var mine := source == FreightModel.HOME or f.has_outpost(source)
		WoodUI.row(canvas, r, i == cursor, mine or source == here)
		var title := "Home chest" if source == FreightModel.HOME else String(FreightModel.outpost(source)["name"])
		WoodUI.text(canvas, r.position + Vector2(8, 16), "%d  %s%s" % [i + 1, title, "  *" if source == here else ""], 10, WoodUI.INK if mine else WoodUI.INK_SOFT, 150)
		WoodUI.text(canvas, r.position + Vector2(160, 16), status_line(source), 9, status_color(source), 160)
		if f.has_outpost(source):   # works level: one pip per upgrade, the shield pip blue
			for k in FreightModel.max_level() - 1:
				var pip := Rect2(r.position + Vector2(151, 4 + (2 - k) * 7), Vector2(5, 5))
				canvas.draw_rect(pip.grow(1), WoodUI.OUTLINE)
				var lit := Color(0.35, 0.8, 0.95) if k == FreightModel.SHIELD_LEVEL - 2 else Color(1.0, 0.8, 0.25)
				canvas.draw_rect(pip, lit if f.level(source) >= k + 2 else Color(0.45, 0.4, 0.34))
		var what := action_for(source)
		if what != "":
			var a := action_rect(i)
			var price := 0
			match what:
				"build": price = int(FreightModel.outpost(source)["cost"])
				"upgrade": price = int(f.next_upgrade(source)["cost"])
				"repair": price = FreightModel.repair_cost(true)
				"crew": price = FreightModel.repair_cost(false)
				"brace": price = FreightModel.brace_cost(source == here)
			var can := price == 0 or GameState.money >= price
			WoodUI.row(canvas, a, a.has_point(mouse), can)
			var label: String = "B Load crate" if what == "load" else "B %s $%d" % [{"build": "Build", "upgrade": "Upgrade", "repair": "Repair", "crew": "Crew", "brace": "Brace"}[what], price]
			if what == "brace" and price == 0:
				label = "B Brace free"
			WoodUI.text(canvas, a.position + Vector2(0, 14), label, 9, WoodUI.INK if can else WoodUI.INK_SOFT, a.size.x, HORIZONTAL_ALIGNMENT_CENTER)
		elif source != FreightModel.HOME and not f.has_outpost(source):
			WoodUI.text(canvas, action_rect(i).position + Vector2(0, 14), "$%d on site" % int(FreightModel.outpost(source)["cost"]), 9, WoodUI.INK_SOFT, 88, HORIZONTAL_ALIGNMENT_CENTER)
		if mine:
			var b := route_rect(i)
			WoodUI.row(canvas, b, b.has_point(mouse), true)
			var to := f.route_of(source)
			var label2 := board_name(to) if to != "" else ("R Held" if f.haulers.has(source) else "R Ship $%d" % int(FreightModel.data()["route_cost"]))
			WoodUI.text(canvas, b.position + Vector2(0, 14), label2, 9, WoodUI.GOOD if to != "" else WoodUI.INK, b.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var y := PANEL.position.y + PANEL.size.y - 46
	WoodUI.text(canvas, Vector2(PANEL.position.x + 12, y + 6), "Account $%d    last night $%d    all time $%d" % [f.account, f.last_night, f.earned], 11, WoodUI.PRICE, 390)
	var c := collect_rect()
	WoodUI.row(canvas, c, c.has_point(mouse), f.account > 0)
	WoodUI.text(canvas, c.position + Vector2(0, 15), "C Collect", 11, WoodUI.INK if f.account > 0 else WoodUI.INK_SOFT, c.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	var hint := msg if msg != "" else KeyBinds.fill("1-7 row   B build/load/repair/brace   R board   C collect   T contracts   {interact}/Esc back")
	var sel: String = ids[cursor]
	if msg == "" and sel == here and not f.next_upgrade(sel).is_empty() and not f.is_down(sel):
		var u: Dictionary = f.next_upgrade(sel)
		hint = KeyBinds.fill("U: %s $%d   B build/load   R board   C collect   {interact}/Esc back" % [u["name"], int(u["cost"])])
	WoodUI.text(canvas, Vector2(PANEL.position.x, PANEL.position.y + PANEL.size.y - 10), hint, 9, WoodUI.INK if msg != "" else WoodUI.INK_SOFT, PANEL.size.x, HORIZONTAL_ALIGNMENT_CENTER)
