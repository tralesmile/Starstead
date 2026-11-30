class_name GiftView
extends CanvasLayer
## Meeting a resident: the first E of the day is a hello, the next one opens this wooden present list
## (rules in Friendship). Arrows or walk keys pick, E or Enter gives; a click picks and a second click gives.

signal message(text: String)
signal closed
signal opened

var canvas: Control
var who := ""
var grudge := false
var entries: Array[String] = []
var selected := 0
var top := 0
var icons: Dictionary = DataDB.load_json("item_icons")
var items: Dictionary = DataDB.load_json("items")
var tex: Texture2D = load("res://assets/sprites/items.png")

func _init() -> void:
	layer = 9
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.draw.connect(_draw_all)
	add_child(canvas)
	visible = false

## What E on this resident will do; `plain` is the verb when there is nothing to hand over.
func prompt_for(name: String, plain: String) -> String:
	if GameState.requests.deliverable(name, GameState.clock.day, GameState.bag) >= 0:
		return "{interact}: Bring %s the order" % name
	return ("{interact}: Give %s a present" % name) if can_offer(name) else "{interact}: %s %s" % [plain, name]

func can_offer(name: String) -> bool:
	var f := GameState.friendship
	var day: int = GameState.clock.day
	return Friendship.is_resident(name) and f.greeted_today(name, day) and f.gift_refusal(name, day) == "" and not Friendship.giftable(GameState.bag.slots, items).is_empty()

## E on a resident. `line` is what they would say anyway.
func meet(name: String, line: String, has_grudge: bool) -> void:
	if _deliver(name, has_grudge):
		return
	if can_offer(name):
		open(name, has_grudge)
		return
	var f := GameState.friendship
	var gained := 0 if has_grudge else f.greet(name, GameState.clock.day)
	if gained > 0:
		line += "  (friendship +%d)" % gained
		var h := f.hint(name)
		if h != "" and GameState.clock.day % 3 == 0:
			line += "  \"%s\"" % h
	message.emit(line)
	_thank(name, has_grudge)

## A finished "help wanted" job comes before the hello and the present list.
func _deliver(name: String, has_grudge: bool) -> bool:
	var day: int = GameState.clock.day
	var r := GameState.requests.deliver(name, day, GameState.bag, has_grudge)
	if r.is_empty():
		return false
	var f := GameState.friendship
	var before := f.points_of(name)
	if not has_grudge:
		f.greet(name, day)
	f.add(name, int(r["points"]))
	GameState.money += int(r["cash"])
	message.emit("%s  (gave %d x %s: +$%d, friendship +%d)" % [r["line"], r["n"], _name_of(r["item"]), r["cash"], f.points_of(name) - before])
	_thank(name, has_grudge)
	return true

func _thank(name: String, has_grudge: bool) -> void:
	var f := GameState.friendship
	var r := f.due_reward(name)
	if r.is_empty() or has_grudge:
		return
	var got: Array[String] = []
	var trial := Inventory.new(GameState.bag.slots.size(), GameState.bag.stack_limits)   # only hand it over if it all fits
	trial.from_array(GameState.bag.to_array())
	for id in r["items"]:
		if trial.add(String(id), int(r["items"][id])) > 0:
			message.emit("%s has a present for you. Make room in your bag!" % name)
			return
	for id in r["items"]:
		GameState.bag.add(String(id), int(r["items"][id]))
		got.append("%d x %s" % [int(r["items"][id]), _name_of(String(id))])
	f.claim(name, int(r["hearts"]))
	message.emit("%s: %s  (got %s)" % [name, r["line"], ", ".join(got)])

func open(name: String, has_grudge: bool) -> void:
	who = name
	grudge = has_grudge
	entries = Friendship.giftable(GameState.bag.slots, items)
	selected = 0
	top = 0
	visible = true
	opened.emit()
	canvas.queue_redraw()

func close() -> void:
	if visible:
		visible = false
		closed.emit()

func give_selected() -> void:
	if selected < 0 or selected >= entries.size():
		return
	var id := entries[selected]
	var r := GameState.friendship.give(who, id, GameState.clock.day, grudge)
	if r["ok"]:
		GameState.bag.remove(id, 1)
		if r["forgiven"] and GameState.city_memory.forgive(who):
			r["line"] = String(r["line"]) + "  All is forgiven."
		r["line"] = "%s  (%+d, %s hearts)" % [r["line"], int(r["delta"]), Friendship.heart_text(GameState.friendship.hearts(who))]
	var name := who
	close()
	message.emit(String(r["line"]))
	if r["ok"]:
		_thank(name, grudge)

func handle(e: InputEvent) -> bool:
	if not visible:
		return false
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_move(-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			close()
		elif e.button_index == MOUSE_BUTTON_LEFT:
			var i := Friendship.row_at(e.position, entries.size() - top)
			if i >= 0:
				if selected == top + i:
					give_selected()
				else:
					selected = top + i
			elif not Friendship.PANEL.grow(6).has_point(e.position):
				close()
	elif e.is_action_pressed("pause") or e.is_action_pressed("inventory"):
		close()
	elif e.is_action_pressed("move_up"):
		_move(-1)
	elif e.is_action_pressed("move_down"):
		_move(1)
	elif e.is_action_pressed("interact") or (e is InputEventKey and e.pressed and e.keycode == KEY_ENTER):
		give_selected()
	canvas.queue_redraw()
	return true

func _move(d: int) -> void:
	if not entries.is_empty():
		selected = posmod(selected + d, entries.size())
		top = Friendship.scroll_for(selected, entries.size(), top)
	canvas.queue_redraw()

func _name_of(id: String) -> String:
	return String(items.get(id, {}).get("name", id))

static func heart(c: CanvasItem, at: Vector2, full: float) -> void:
	## An 11x9 pixel heart: dark outline, filled from the left by `full`.
	var shape := [[1, 3], [6, 8], [0, 9], [0, 9], [0, 9], [1, 8], [2, 7], [3, 6], [4, 5]]
	for pass_i in 2:
		for y in shape.size():
			var spans: Array = [shape[0], shape[1]] if y == 0 else [shape[y]]
			if y == 1:
				spans = [[0, 4], [5, 9]]
			for s in spans:
				var x0 := float(s[0])
				var w := float(s[1]) - x0 + 1.0
				if pass_i == 0:
					c.draw_rect(Rect2(at + Vector2(x0 - 1, y - 1), Vector2(w + 2, 3)), WoodUI.OUTLINE)
				else:
					c.draw_rect(Rect2(at + Vector2(x0, y), Vector2(w, 1)), Color(0.55, 0.45, 0.36))
					var lit := clampf(full * 10.0 - x0, 0.0, w)
					if lit > 0.0:
						c.draw_rect(Rect2(at + Vector2(x0, y), Vector2(lit, 1)), Color(0.86, 0.20, 0.22) if y > 2 else Color(0.96, 0.40, 0.38))

func _draw_all() -> void:
	var f := GameState.friendship
	var panel := Friendship.PANEL
	WoodUI.panel(canvas, panel, "A present for %s" % Commute.title(who), WoodUI.Trim.GINGHAM)
	var per := float(Friendship.cfg()["per_heart"])
	for i in int(Friendship.cfg()["max_hearts"]):
		heart(canvas, panel.position + Vector2(12 + i * 15, 31), clampf(f.points_of(who) / per - i, 0.0, 1.0))
	WoodUI.text(canvas, panel.position + Vector2(138, 40), f.hint(who) if f.hint(who) != "" else "Get to know them to learn their tastes.", 9, WoodUI.INK_SOFT, panel.size.x - 146)
	WoodUI.text(canvas, panel.position + Vector2(12, 56), "Click twice or press %s to give. Esc to keep your things." % KeyBinds.label("interact"), 9, WoodUI.INK_SOFT)
	for i in mini(entries.size() - top, Friendship.ROWS):
		var id := entries[top + i]
		var row := Friendship.row_rect(i)
		WoodUI.row(canvas, row, top + i == selected, true)
		var ir := Rect2(row.position + Vector2(5, 2.5), Vector2(16, 16))
		canvas.draw_texture_rect_region(tex, ir, Rect2(int(icons.get(id, 0)) * 16, 0, 16, 16))
		WoodUI.text(canvas, row.position + Vector2(28, 14), "%s  x%d" % [_name_of(id), GameState.bag.count(id)], 10)
		var taste := String((f.known.get(who, {}) as Dictionary).get(Friendship.base_item(id), ""))
		if taste != "":
			WoodUI.text(canvas, row.position + Vector2(220, 14), "they " + {"loved": "love it", "liked": "like it", "neutral": "don't mind", "disliked": "dislike it"}[taste], 9, WoodUI.BAD if taste == "disliked" else WoodUI.GOOD, 112, HORIZONTAL_ALIGNMENT_RIGHT)
	if entries.size() > Friendship.ROWS:
		WoodUI.text(canvas, Vector2(panel.end.x - 80, panel.end.y - 6), "%d of %d" % [selected + 1, entries.size()], 9, WoodUI.INK_SOFT, 72, HORIZONTAL_ALIGNMENT_RIGHT)
