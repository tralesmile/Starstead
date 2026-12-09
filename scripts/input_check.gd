class_name InputCheck
extends Node
## QA (--input-check): drives the running game with real key and mouse events, the way a player does, because
## demo flags call the handlers directly and hid dead menu clicks. Prints "INPUT CHECK ok N/N" when every step
## passes and a SCRIPT ERROR line for each one that does not. Needs a window (xvfb); tools/check.sh runs it.

var m   # the Main node
var passed := 0
var failed := 0

static func start(main: Node) -> void:
	var c := InputCheck.new()
	c.m = main
	c.process_mode = Node.PROCESS_MODE_ALWAYS   # keeps going while the pause menu is up
	main.add_child(c)
	c._run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.physical_keycode = code
	e.pressed = down
	Input.parse_input_event(e)

func _tap(code: Key) -> void:
	_key(code, true)
	await _frames(1)
	_key(code, false)
	await _frames(1)

func _click(at: Vector2) -> void:
	get_viewport().warp_mouse(at)
	await _frames(1)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)
		await _frames(1)

func _expect(ok: bool, what: String) -> void:
	if ok:
		passed += 1
		print("INPUT ok   ", what)
	else:
		failed += 1
		printerr("SCRIPT ERROR: input check failed: ", what)

func _slot_center(i: int) -> Vector2:
	return WoodUI.grid_slot_rect(InventoryView.ORIGIN, i).get_center()

## A resident met in the street: E says hello, E again opens the present list, clicks and keys work in it.
func _gift_steps() -> void:
	GameState.bag.add("kale", 3)
	GameState.clock.minutes = 0.0
	while NpcSchedule.hour_of(GameState.clock.minutes) < 8.35:
		GameState.clock.minutes += 5.0
	var out := Commute.outside(NpcSchedule.hour_of(GameState.clock.minutes)).filter(func(w): return Friendship.is_resident(String(w["name"])))
	_expect(not out.is_empty(), "somebody is walking to work")
	if out.is_empty():
		return
	var who := String(out[0]["name"])
	m.player.position = out[0]["pos"] + Vector2(0, 22)
	await _frames(6)
	if not m.commute.bodies.has(who):
		_expect(false, "%s is drawn in the street" % who)
		return
	var body: Node2D = m.commute.bodies[who]["node"]
	m.player.position = body.position + Vector2(0, 22)
	await _frames(1)
	await _tap(KEY_E)
	var met := ""
	for n in GameState.friendship.greeted:
		met = String(n)
	_expect(met != "" and GameState.friendship.points_of(met) > 0, "E greets a resident and counts for friendship")
	m.player.position = (m.commute.bodies[met]["node"] as Node2D).position + Vector2(0, 22) if m.commute.bodies.has(met) else m.player.position
	await _frames(1)
	await _tap(KEY_E)
	_expect(m.gift_view.visible, "E again opens the present list")
	if not m.gift_view.visible:
		return
	await _tap(KEY_ESCAPE)
	_expect(not m.gift_view.visible and not m.pause_view.active, "Esc closes the present list without pausing")
	await _tap(KEY_E)
	_expect(m.gift_view.visible, "and E opens it again")
	if not m.gift_view.visible:
		return
	var i: int = m.gift_view.entries.find("kale")
	for k in i:
		await _tap(KEY_S)
	_expect(m.gift_view.selected == i, "the walk keys move down the list")
	var had: int = GameState.bag.count("kale")
	var energy: float = GameState.energy.value
	await _click(Friendship.row_rect(i - m.gift_view.top).get_center())
	_expect(not m.gift_view.visible and GameState.bag.count("kale") == had - 1, "a click on the picked row gives one kale")
	_expect(is_equal_approx(GameState.energy.value, energy) and not m.swing_hit.busy(), "and that click swings no tool")

## The Neighbours page: its key, a click on Accept, closing, and E handing a finished job over.
func _neighbour_steps() -> void:
	if m.gift_view.visible:
		await _tap(KEY_ESCAPE)
	GameState.requests = NeighbourRequests.new()
	await _tap(KEY_O)
	_expect(m.friends_page.visible, "O opens the Neighbours page")
	if not m.friends_page.visible:
		return
	await _tap(KEY_TAB)
	_expect(not m.friends_page.visible and not m.inv_view.visible, "Tab only closes it, no bag on top")
	await _tap(KEY_O)
	await _tap(KEY_M)
	_expect(m.friends_page.visible and not m.map_view.is_open(), "the map cannot open on top of it")
	var was: Vector2 = m.player.position
	_key(KEY_D, true)
	await _frames(4)
	_key(KEY_D, false)
	await _frames(2)
	_expect(m.player.position.distance_to(was) < 1.0, "nobody walks while it is open")
	await _click(NeighbourRequests.offer_rect().get_center())
	_expect(GameState.requests.accepted.size() == 1, "a click accepts today's request")
	await _tap(KEY_ESCAPE)
	_expect(not m.friends_page.visible and not m.pause_view.active, "Esc closes the page without pausing")
	await _tap(KEY_O)
	await _tap(KEY_O)
	_expect(not m.friends_page.visible, "O closes it too")
	if GameState.requests.accepted.is_empty():
		return
	var job: Dictionary = GameState.requests.accepted[0]
	GameState.bag.add(String(job["item"]), int(job["n"]))
	var money: int = GameState.money
	m.gift_view.meet(String(job["who"]), "Hi!", false)
	_expect(GameState.requests.accepted.is_empty() and GameState.money == money + int(job["cash"]) and not m.gift_view.visible, "meeting them hands the job over before any present list")

func _door_steps() -> void:
	if m.gift_view.visible:
		await _tap(KEY_ESCAPE)
	var house: Dictionary = {}
	for b in m.town.buildings:
		if b["id"] == "city_house2":
			house = b
	GameState.clock.minutes = 12 * 60 - 6 * 60   # noon: Mrs. Lindqvist is up
	m.robbery.model.house("city_house2")["locked"] = true
	m.robbery.model.house("city_house2")["grudge"] = false
	GameState.friendship.add("Mrs. Lindqvist", 250)
	m.player.position = (Vector2(house["door"]) + Vector2(0.5, 1.45)) * 32.0
	m.player.facing = PlayerMath.Facing.UP
	await _frames(4)
	_expect("Knock" in m.prompt.text, "a home with somebody up offers a knock")
	await _tap(KEY_E)
	_expect(m.doorstep.home == "city_house2" and not m.interior.active, "E knocks and picks no lock")
	for i in 40:
		if m.doorstep.visit.get("phase", "") == "step":
			break
		await _frames(1)
	_expect(m.doorstep.visit.get("phase", "") == "step" and GameState.friendship.greeted_today("Mrs. Lindqvist", GameState.clock.day), "she comes to the door and says hello")
	await _frames(2)
	await _tap(KEY_E)
	_expect(m.gift_view.visible and m.gift_view.who == "Mrs. Lindqvist", "E on the step opens the present list")
	await _tap(KEY_ESCAPE)
	m.player.position += Vector2(0, 150)
	await _frames(8)
	_expect(m.doorstep.home == "", "walking off closes the door")
	m.player.position -= Vector2(0, 150)
	await _frames(4)
	await _tap(KEY_E)
	for i in 12:
		await _frames(1)
	_expect(m.interior.active and m.robbery.guest == "city_house2", "a friend is asked in")
	for i in 30:   # long enough for a stranger standing in front of her to be noticed
		await _frames(1)
	_expect(m.robbery.guest == "city_house2" and not m.robbery.model.residents_awake(), "and a guest raises no alarm")

## The back-alley dealer sells smoke bombs to a click; the placeables slot picks them and F throws one.
## Forged blades share slot 8: each press steps to the next one owned, and F swings whatever is out.
func _blade_steps() -> void:
	var owned_before: Array = GameState.tools_owned.duplicate()
	GameState.tools_owned.erase("bow")
	for id in ["sword", "spear"]:
		if not id in GameState.tools_owned:
			GameState.tools_owned.append(id)
	m.hotbar.melee_idx = 0
	for blade in ["sword", "spear"]:
		await _frames(8)
		await _tap(KEY_8)
		_expect(m.hotbar.current() == blade, "8 again brings out the %s" % blade)
		var before: float = GameState.energy.value
		_key(KEY_F, true)
		await _frames(1)
		_key(KEY_F, false)
		_expect(GameState.energy.value < before and m.swing_hit.busy() and m.player.held_tool == blade, "F swings the %s" % blade)
		await _frames(4)
		_expect(not m.swing_hit.busy() and m.combat.cd > 0.0, "the %s blow lands" % blade)
	await _frames(8)
	await _tap(KEY_8)
	_expect(m.hotbar.current() == "club", "8 comes round to the club")
	GameState.tools_owned = owned_before

func _smoke_steps() -> void:
	var back: Vector2 = m.player.position
	var street: int = GameState.rep_street
	GameState.rep_street = 35
	GameState.money += 500
	m.player.position = (Vector2(HarbourModel.DEALER_CELL) + Vector2(0.5, 1.6)) * 32.0
	m.player.facing = PlayerMath.Facing.UP
	await _frames(6)
	await _tap(KEY_E)
	_expect(m.dealer.visible, "E opens the back-alley dealer")
	if m.dealer.visible:
		var money: int = GameState.money
		var had: int = GameState.bag.count(SmokeView.ID)
		await _click(DealerModel.row_rect(2).get_center())
		_expect(GameState.bag.count(SmokeView.ID) == had + DealerModel.SMOKE_PACK and GameState.money == money - DealerModel.SMOKE_PRICE, "a click buys a pack of smoke bombs")
		await _tap(KEY_ESCAPE)
		_expect(not m.dealer.visible and not m.pause_view.active, "Esc closes the dealer without pausing")
	for i in Hotbar.PLACEABLES.size() + 1:
		if m.hotbar.current() == SmokeView.ID:
			break
		await _tap(KEY_0)
	_expect(m.hotbar.current() == SmokeView.ID, "0 cycles the placeables to the smoke bomb")
	var held: int = GameState.bag.count(SmokeView.ID)
	await _tap(KEY_F)
	_expect(GameState.bag.count(SmokeView.ID) == held - 1 and m.smoke.pots.size() == 1, "F throws one")
	for i in 30:
		if not m.smoke.clouds.is_empty():
			break
		await _frames(1)
	_expect(m.smoke.pots.is_empty() and not m.smoke.clouds.is_empty(), "and the pot breaks into a cloud")
	GameState.rep_street = street
	m.player.position = back
	await _frames(4)

## The garage's body-kit page with real keys: 4 opens it, 1 buys the bull bar, 5 goes back, E leaves.
func _kit_steps() -> void:
	GameState.money = 500
	GameState.bag.add("iron_bar", 2)
	GameState.car_kits = {}
	m.player.set_physics_process(false)
	m.garage_view.open()
	await _frames(2)
	await _tap(KEY_4)
	_expect(m.garage_view.kit_page, "4 opens the body-kit page")
	await _tap(KEY_1)
	_expect(CarKits.fitted(GameState.car_kits, "bull_bar") and GameState.money == 420, "1 buys and fits the bull bar")
	await _tap(KEY_5)
	_expect(not m.garage_view.kit_page and m.garage_view.visible, "5 goes back to the garage list")
	await _tap(KEY_E)
	_expect(not m.garage_view.visible, "E leaves the garage")

func _run() -> void:
	await _frames(4)
	var bag: Inventory = GameState.bag
	bag.add("stone", 3)
	var from := -1
	var to := -1
	for i in bag.slots.size():
		if bag.slots[i] != null and bag.slots[i].id == "stone":
			from = i
		elif bag.slots[i] == null and to < 0:
			to = i
	await _tap(KEY_TAB)
	_expect(m.inv_view.visible, "Tab opens the bag")
	await _click(_slot_center(from))
	_expect(m.inv_view.picked == from, "a click picks up a bag slot")
	await _click(_slot_center(to))
	_expect(bag.slots[to] != null and bag.slots[to].id == "stone" and bag.slots[from] == null, "a second click moves the stack")
	await _tap(KEY_TAB)
	_expect(not m.inv_view.visible, "Tab closes the bag")

	await _tap(KEY_ESCAPE)
	_expect(m.pause_view.active, "Esc pauses")
	await _tap(KEY_ESCAPE)
	_expect(not m.pause_view.active, "Esc resumes")

	await _tap(KEY_M)
	_expect(m.map_view.is_open(), "M opens the map")
	await _tap(KEY_M)
	_expect(not m.map_view.is_open(), "M closes the map")

	await _tap(KEY_K)
	_expect(m.story_view.log_open(), "K opens the quest log")
	var page: int = m.story_view.page
	var stood: Vector2 = m.player.position
	_key(KEY_D, true)
	await _frames(8)
	_key(KEY_D, false)
	await _frames(1)
	_expect(m.story_view.page == page + 1 and m.player.position == stood, "D turns the journal page and does not walk")
	await _tap(KEY_A)
	_expect(m.story_view.page == page, "A turns back")
	await _tap(KEY_RIGHT)
	await _tap(KEY_LEFT)
	await _tap(KEY_RIGHT)
	_expect(m.story_view.page == page + 1, "arrow keys turn pages")
	await _click(JournalPages.prev_rect().get_center())
	_expect(m.story_view.page == page, "clicking the back arrow turns back")
	await _click(JournalPages.next_rect().get_center())
	_expect(m.story_view.page == page + 1 and m.story_view.log_open(), "clicking the forward arrow turns on")
	await _tap(KEY_ESCAPE)
	_expect(not m.story_view.log_open() and not m.pause_view.active, "Esc closes the journal without pausing")
	await _tap(KEY_K)
	_expect(m.story_view.page == page, "reopening returns to the current step")
	await _tap(KEY_K)
	_expect(not m.story_view.log_open(), "K closes the quest log")

	await _tap(KEY_C)
	_expect(m.craft_view.visible, "C opens crafting")
	await _tap(KEY_ESCAPE)
	_expect(not m.craft_view.visible and not m.pause_view.active, "Esc closes crafting without pausing")

	var moved := false
	for code in [KEY_D, KEY_A, KEY_S, KEY_W]:
		var was: Vector2 = m.player.position
		_key(code, true)
		await _frames(4)
		_key(code, false)
		await _frames(4)
		if m.player.position.distance_to(was) > 8.0:
			moved = true
			break
	_expect(moved, "the walk keys move the player")

	if not ToolKit.owns(GameState.tools_owned, "club"):
		GameState.tools_owned.append("club")
	await _tap(KEY_8)
	_expect(m.hotbar.current() == "club", "8 picks the club")
	var energy: float = GameState.energy.value
	_key(KEY_F, true)
	await _frames(1)
	_key(KEY_F, false)
	_expect(GameState.energy.value < energy and m.swing_hit.busy() and m.combat.cd <= 0.0, "F starts a club swing that has not landed yet")
	await _frames(2)
	_expect(not m.swing_hit.busy() and m.combat.cd > 0.0, "the club blow lands a moment later")
	await _blade_steps()

	var car: CarView = m.car
	var home: Vector2 = car.position
	m.player.position = home + Vector2(0, 28)
	await _frames(3)
	await _tap(KEY_E)
	_expect(car.driving, "E gets into the car from its side")
	_key(KEY_W, true)
	await _frames(4)
	_key(KEY_W, false)
	_expect(car.position.distance_to(home) > 6.0, "W drives the bigger car off its parking spot")
	for i in 40:
		if car.vel.length() < 30.0:
			break
		await _frames(1)
	await _tap(KEY_E)
	_expect(not car.driving and not CarBody.in_footprint(m.player.position - car.position, car.heading, 4.0), "E gets out beside the bodywork")
	var stepped := false
	for code in [KEY_D, KEY_A, KEY_S, KEY_W]:
		var was2: Vector2 = m.player.position
		_key(code, true)
		await _frames(4)
		_key(code, false)
		await _frames(3)
		if m.player.position.distance_to(was2) > 8.0:
			stepped = true
			break
	_expect(stepped, "and can walk away")

	await _smoke_steps()
	await _gift_steps()
	await _neighbour_steps()
	await _door_steps()
	await _kit_steps()
	await _saddle_steps()
	await _auction_steps()
	await _trade_steps()
	await _finale_steps()
	await _ship_steps()
	await _moon_steps()
	await _legend_steps()
	await _venue_steps()
	await _palette_steps()
	await _drag_steps()
	await _decor_steps()
	await _jail_steps()
	await _festival_steps()

	var total := passed + failed
	if failed == 0:
		print("INPUT CHECK ok %d/%d" % [passed, total])
	else:
		printerr("SCRIPT ERROR: input check: %d of %d steps failed" % [failed, total])
	get_tree().quit()

## The build palette with real keys: B, Q, arrows and walk keys, Enter, a click, Esc.
func _palette_steps() -> void:
	var view: BuildView = m.build_view
	var back: Vector2 = m.player.position
	var idx: int = view.idx
	var bp: String = view.blueprint
	var in_hand: bool = view.blueprint_in_hand
	var slot: int = m.hotbar.selected
	view.active = false
	view.idx = 0
	view.blueprint_in_hand = false
	await _tap(KEY_B)
	await _tap(KEY_Q)
	_expect(view.active and view.palette.visible and view.palette.selected == 0, "palette: B then Q opens it on the piece in hand")
	await _tap(KEY_RIGHT)
	await _tap(KEY_S)
	_expect(view.palette.selected == BuildPalette.index_of("shop_counter", false), "palette: arrows and walk keys move the cursor")
	var stood: Vector2 = m.player.position
	_key(KEY_D, true)
	await _frames(4)
	_key(KEY_D, false)
	await _tap(KEY_C)
	await _tap(KEY_3)
	_expect(m.player.position == stood and not m.craft_view.visible and m.hotbar.selected == slot and view.palette.visible, "palette: nobody walks, crafts or switches tools under it")
	var want: int = view.palette.selected
	await _tap(KEY_ENTER)
	_expect(not view.palette.visible and view.active and view.piece() == BuildPalette.entries()[want]["id"] and m.player.is_physics_processing(), "palette: Enter picks the piece and you can walk")
	await _tap(KEY_Q)
	await _click(BuildPalette.cell_rect(BuildPalette.index_of("fence", false)).get_center())
	_expect(not view.palette.visible and view.piece() == "fence" and not m.swing_hit.busy(), "palette: a click picks a piece without swinging a tool")
	await _tap(KEY_Q)
	await _click(BuildPalette.cell_rect(BuildPalette.index_of("house", true)).get_center())
	_expect(view.blueprint == "house" and view.blueprint_in_hand and view.piece() == "fence", "palette: a click picks a blueprint")
	await _tap(KEY_Q)
	await _tap(KEY_ESCAPE)
	_expect(not view.palette.visible and view.active and not m.pause_view.active and m.player.is_physics_processing(), "palette: Esc closes it without pausing")
	view.active = false
	view.idx = idx
	view.blueprint = bp
	view.blueprint_in_hand = in_hand
	m.player.position = back
	await _frames(4)

## Drag building and recent picks with real keys: hold F and walk to lay a line while facing it, 1 picks from Recent.
func _drag_steps() -> void:
	var view: BuildView = m.build_view
	var back: Vector2 = m.player.position
	var idx: int = view.idx
	var bm: BuildModel = GameState.build
	var mouse: bool = m.mouse_aim
	m.mouse_aim = false
	var o := Vector2i(floori(back.x / 32.0), floori(back.y / 32.0))
	for y in range(-3, 4):
		for x in range(-3, 9):
			GameState.nodes.nodes.erase(o + Vector2i(x, y))
	m.world.sync_props(GameState.nodes)
	GameState.bag.add("wood", 40)
	m.player.position = Vector2(o) * 32.0 + Vector2(16, 16)
	view.active = false
	await _tap(KEY_B)
	await _tap(KEY_Q)
	await _click(BuildPalette.cell_rect(BuildPalette.index_of("floor", false)).get_center())
	await _tap(KEY_Q)
	await _click(BuildPalette.cell_rect(BuildPalette.index_of("fence", false)).get_center())
	await _tap(KEY_Q)
	await _tap(KEY_2)
	_expect(view.piece() == "floor" and not view.palette.visible, "recent: key 2 takes the pick before last")
	await _tap(KEY_Q)
	await _tap(KEY_1)
	m.player.facing = PlayerMath.Facing.DOWN
	var before := bm.placed.size()
	_key(KEY_F, true)
	await _frames(2)
	_key(KEY_D, true)
	await _frames(12)
	var held: bool = view.dragging and m.player.facing == PlayerMath.Facing.DOWN
	_key(KEY_D, false)
	await _frames(2)
	_key(KEY_F, false)
	await _frames(2)
	_expect(held and bm.placed.size() >= before + 3, "drag: holding F and walking lays a line and keeps you facing it (%d laid)" % (bm.placed.size() - before))
	_expect(not view.dragging and m.player.face_lock == -1, "drag: letting go ends it")
	for c in bm.placed.keys():
		if (c as Vector2i).y == o.y + 1 and (c as Vector2i).x >= o.x and (c as Vector2i).x < o.x + 12:
			bm.placed.erase(c)
			view._unspawn(c)
	view.active = false
	view.idx = idx
	view.blueprint_in_hand = false
	m.mouse_aim = mouse
	m.player.position = back
	await _frames(4)

## A court you built: E practises (no fee, no prize), Shift+E sells the seats once a week, walking knocks the ball on.
func _venue_steps() -> void:
	var back: Vector2 = m.player.position
	var money: int = GameState.money
	var minutes: float = GameState.clock.minutes
	var energy: float = GameState.energy.value
	var bm: BuildModel = GameState.build
	var o := Vector2i(floori(back.x / 32.0), floori(back.y / 32.0))
	var at := o + Vector2i(-2, -1)
	for y in 6:
		for x in 5:
			GameState.nodes.nodes.erase(at + Vector2i(x, y))
	m.world.sync_props(GameState.nodes)
	for id in bm.blueprint_cost("court"):
		GameState.bag.add(id, int(bm.blueprint_cost("court")[id]))
	var built := bm.stamp("court", at, GameState.bag)
	for e in BuildModel.BLUEPRINTS["court"].cells:
		var c := at + Vector2i(int(e[0]), int(e[1]))
		m.build_view._spawn(c, bm.placed[c])
	GameState.clock.minutes = 6.0 * 60.0
	GameState.energy.value = 100.0
	GameState.venue_days = {}
	GameState.venue_league = VenueLeague.new()
	m.mouse_aim = false
	m.player.position = Vector2(at + Vector2i(2, 1)) * 32.0 + Vector2(16, 20)
	m.player.facing = PlayerMath.Facing.UP
	await _frames(8)
	await _tap(KEY_E)
	_expect(built == BuildModel.BLUEPRINTS["court"].cells.size() and m.sports.visible and m.sports.practice, "E at your own hoop starts free throws")
	await _tap(KEY_ESCAPE)
	_expect(not m.sports.visible and not m.sports.practice and not m.pause_view.active and GameState.money == money, "Esc leaves practice, nothing paid")
	var shift := InputEventKey.new()
	shift.keycode = KEY_E
	shift.physical_keycode = KEY_E
	shift.shift_pressed = true
	shift.pressed = true
	Input.parse_input_event(shift)
	await _frames(1)
	_key(KEY_E, false)
	await _frames(2)
	_expect(m.venues.waiting() and not m.sports.visible and GameState.money == money + VenueModel.takings("court", 2, 0.0) and GameState.venue_days.has("court"), "Shift+E sells the seats and the neighbours set off")
	await _tap(KEY_C)
	await _tap(KEY_E)
	_expect(m.sports.visible and not m.venues.waiting() and not m.craft_view.visible, "E seats everyone and starts the match; other keys wait")
	await _tap(KEY_ESCAPE)
	await _frames(2)
	_expect(m.venues.card.visible and m.venues.card.card["result"] == "loss" and not m.player.is_physics_processing(), "walking off a match day forfeits it: the league card opens")
	await _tap(KEY_C)
	await _tap(KEY_TAB)
	_expect(m.venues.card.visible and not m.craft_view.visible, "the league card keeps other keys to itself")
	await _tap(KEY_E)
	_expect(not m.venues.card.visible and not m.sports.visible and m.player.is_physics_processing() and GameState.venue_league.next_opponent("court") == "Dev Rao", "E closes the card; Dev Rao is next")
	var ball: KickBall = null
	for e in m.venues._balls:
		ball = e.b
	if ball != null:
		ball.reset(m.player.position + Vector2(0, 14))
		var was := ball.pos
		_key(KEY_S, true)
		await _frames(8)
		_key(KEY_S, false)
		await _frames(4)
		_expect(ball.pos.y > was.y + 8.0, "walking into the ball knocks it on")
		ball.reset(m.player.position + Vector2(8, -4))
		_key(KEY_F, true)
		await _frames(4)
		var held: bool = not m.venues._charge.is_empty() and not m.player.is_physics_processing()
		_key(KEY_F, false)
		await _frames(2)
		_expect(held and ball.z > 0.0 and m.venues._charge.is_empty() and m.player.is_physics_processing(), "hold F and let go: the ball is shot at your hoop")
	else:
		_expect(false, "a finished court has a ball")
	for e in BuildModel.BLUEPRINTS["court"].cells:
		var c := at + Vector2i(int(e[0]), int(e[1]))
		bm.remove_piece(c, GameState.bag)
		m.build_view._unspawn(c)
	GameState.venue_days = {}
	GameState.venue_league = VenueLeague.new()
	GameState.money = money
	GameState.clock.minutes = minutes
	GameState.energy.value = energy
	m.player.position = back
	await _frames(4)

func _saddle_steps() -> void:
	if m.interior.active:
		m.interior.leave()
		await _frames(20)
	m.player.set_physics_process(true)
	m.player.position = CrossCountry.start_pos() + Vector2(0, 30)
	var st := {"id": "horse", "trust": 100.0, "hunger": 0.0, "gear": {}, "bond": 50}
	GameState.animals.append(st)
	m.animals._spawn("horse", m.player.position, st)
	m.animals._mount(m.animals.critters[m.animals.critters.size() - 1])
	await _frames(2)
	_expect(m.animals.rig != null and not m.player.sprite.visible, "a ridden horse shows the seated rider")
	await _tap(KEY_SPACE)
	_expect(m.animals.riding != null and HopMath.airborne(m.animals.hop_t), "Space jumps and keeps you in the saddle")
	await _frames(10)
	var money: int = GameState.money
	await _tap(KEY_E)
	_expect(m.xc.running and GameState.money == money - CrossCountry.FEE, "E at the start enters the cross-country")
	var line: Vector2 = m.player.position
	_key(KEY_D, true)
	await _frames(4)
	_key(KEY_D, false)
	_expect(m.xc.countdown > 0.0 and m.player.position.distance_to(line) < 1.0, "the countdown holds you at the line")
	await _tap(KEY_E)
	await _frames(3)
	_expect(not m.xc.running and m.animals.riding == null and m.player.sprite.visible and not m.player.held_still, "E dismounts and calls the race off")

## F1 folds the key legend into its tab and opens it again.
func _legend_steps() -> void:
	var was: bool = m.hud.fold.is_open()
	await _tap(KEY_F1)
	_expect(m.hud.fold.is_open() != was, "F1 folds or opens the key legend")
	await _tap(KEY_F1)
	_expect(m.hud.fold.is_open() == was, "F1 puts the key legend back")

## The export board with real input: E opens it, a click delivers the order, E sells or leaves, Esc closes without pausing.
## The Act 2 finale with real keys: E digs up the tin; the night launch takes over, and Esc skips it without pausing.
func _finale_steps() -> void:
	var back: Vector2 = m.player.position
	var done_before: Array = GameState.story.to_array()
	var money: int = GameState.money
	var minutes: float = GameState.clock.minutes
	for q in GameState.story.quests:
		for st in q["steps"]:
			if q["id"] != "moon_claim":
				GameState.story.done[str(st["id"])] = true
			else:
				GameState.story.done.erase(str(st["id"]))
	m.player.position = FinaleSpots.cell_centre(FinaleSpots.LIGHT_CELL + Vector2i(-1, 0))
	await _frames(8)
	await _tap(KEY_E)
	_expect(m.finale.step_id() == FinaleSpots.MINE_STEP, "E digs up grandmother's tin")
	GameState.story.notify("claim_mine")
	GameState.clock.minutes = 16.0 * 60.0
	m.player.position = FinaleSpots.cell_centre(FinaleSpots.WATCH_CENTRE)
	await _frames(12)
	_expect(m.finale.running, "after 21:00 at the gate the test launch starts")
	await _frames(14)
	await _tap(KEY_ESCAPE)
	await _frames(2)
	_expect(not m.finale.running and not m.pause_view.active and GameState.story.finished() and m.player.is_physics_processing(), "Esc skips the launch, lands the story beat, no pause menu")
	GameState.story.from_array(done_before)
	GameState.money = money
	GameState.clock.minutes = minutes
	m.player.position = back
	await _frames(4)

## The Moon rocket with real keys: E opens it, E hands over and pays, E calls the crane, E skips the lift.
func _ship_steps() -> void:
	var back: Vector2 = m.player.position
	var done_before: Array = GameState.story.to_array()
	var ship_before: Dictionary = GameState.ship.to_dict()
	var money: int = GameState.money
	var day: int = GameState.clock.day
	GameState.story.done["night_launch"] = true
	GameState.ship.from_dict({})
	var part: Dictionary = GameState.ship.current()
	for id in part["items"]:
		GameState.bag.add(String(id), int(part["items"][id]))
	GameState.money = int(part["money"]) + 10
	m.player.position = ShipModel.base_px() + Vector2(0, 52)
	await _frames(8)
	await _tap(KEY_E)
	_expect(m.ship_view.visible, "E opens the Moon rocket window")
	await _tap(KEY_E)
	_expect(GameState.ship.stocked(), "E hands over the materials")
	await _click(ShipView.button_rect().get_center())
	_expect(GameState.ship.ready_day > day, "a click pays and starts the assembly")
	GameState.clock.day = GameState.ship.ready_day
	await _tap(KEY_E)
	await _frames(20)
	_expect(m.ship_site.running and not m.ship_view.visible, "E calls the crane")
	await _tap(KEY_E)
	await _frames(3)
	_expect(not m.ship_site.running and GameState.ship.installed == 1 and m.player.is_physics_processing() and not m.pause_view.active, "E skips the lift and the part is on")
	GameState.clock.day = day
	GameState.story.from_array(done_before)
	GameState.ship.from_dict(ship_before)
	GameState.money = money
	m.player.position = back
	await _frames(4)

## The Moon with real keys: fly from the pad, leap, mine, and fly home from the lander.
func _moon_steps() -> void:
	var back: Vector2 = m.player.position
	var done_before: Array = GameState.story.to_array()
	var ship_before: Dictionary = GameState.ship.to_dict()
	var moon_before: Dictionary = GameState.moon.to_dict()
	var money: int = GameState.money
	var minutes: float = GameState.clock.minutes
	var slot: int = m.hotbar.selected
	GameState.story.done["night_launch"] = true
	GameState.ship.from_dict({"installed": 5})
	GameState.money = 1000
	GameState.clock.minutes = 120.0
	GameState.energy.value = 100.0
	m.player.position = ShipModel.base_px() + Vector2(0, 52)
	await _frames(8)
	await _tap(KEY_E)
	await _tap(KEY_E)
	await _frames(12)
	_expect(m.moon_flight.running and GameState.money == 1000 - MoonModel.FUEL_COST, "E flies: fuel paid and the flight plays")
	await _tap(KEY_E)
	await _frames(8)
	_expect(m.moon.active and not m.moon_flight.running and m.player.is_physics_processing(), "E skips to the Moon and you can walk")
	await _tap(KEY_SPACE)
	await _frames(4)
	_expect(m.moon.walk.airborne and m.player.hop_h > 4.0, "Space leaps")
	await _frames(24)
	_expect(not m.moon.walk.airborne, "and lands")
	var ore := Vector2i(-1, -1)
	for c in GameState.moon.ores:
		if not GameState.moon.solid(c + Vector2i(0, 1)) and not MoonModel.is_rift(c + Vector2i(0, 1)):
			ore = c
			break
	m.player.position = MoonView.px(ore + Vector2i(0, 1)) + Vector2(16, 12)
	m.player.facing = PlayerMath.Facing.UP
	m.hotbar.selected = ToolUse.TOOLS.find("pickaxe")
	var left: int = GameState.moon.ores.size()
	for i in 6:
		await _tap(KEY_F)
		await _frames(8)
		if GameState.moon.ores.size() < left:
			break
	_expect(GameState.moon.ores.size() == left - 1, "F with the pickaxe breaks moon rock")
	m.player.position = MoonView.ORIGIN + MoonModel.cell_px(MoonModel.ARRIVE)
	await _frames(4)
	await _tap(KEY_E)
	await _frames(10)
	await _tap(KEY_E)
	await _frames(8)
	_expect(not m.moon.active and m.player.position.distance_to(ShipModel.base_px()) < 90.0 and m.player.lunar == null and m.player.collision_mask == 1 and not m.pause_view.active, "E flies home to the pad")
	# the jungle planet: saddle a tamed strider with E, gallop, spring, climb down
	GameState.moon.switch_site("verdance")
	m.moon.enter(GameState.clock.day, ShipModel.base_px() + Vector2(0, 52))
	await _frames(6)
	var herd: MoonFauna = GameState.moon.fauna_here()
	herd.creatures[0]["tamed"] = true
	herd.creatures[0]["fleece_day"] = GameState.moon.day
	herd.creatures[0]["pos"] = m.moon.local() + Vector2(30, 0)
	await _frames(2)
	await _tap(KEY_E)
	await _frames(3)
	_expect(m.moon.fauna_view.riding() and m.player.lunar is StriderRide, "E saddles a tamed strider")
	var from_x: float = m.player.position.x
	_key(KEY_A, true)
	await _frames(12)
	_expect(m.player.position.x < from_x - 60.0 and herd.creatures[0]["pos"].distance_to(m.moon.local()) < 20.0, "A gallops and the strider carries you")
	_key(KEY_A, false)
	await _tap(KEY_SPACE)
	await _frames(3)
	_expect(m.moon.walk.airborne and m.player.hop_h > StriderRide.SEAT + 4.0, "Space springs from the saddle")
	await _frames(30)
	await _tap(KEY_E)
	await _frames(3)
	_expect(not m.moon.fauna_view.riding() and not m.player.lunar is StriderRide and m.player.hop_h < 5.0, "E climbs down")
	# across the gorge it cannot follow on foot: only the whistle brings it
	m.player.position = MoonView.ORIGIN + MoonModel.cell_px(Vector2i(26, 26))
	herd.creatures[0]["pos"] = MoonModel.cell_px(Vector2i(26, 13))
	await _frames(2)
	await _tap(KEY_E)
	await _frames(25)
	_expect((herd.creatures[0]["pos"] as Vector2).distance_to(m.moon.local()) < 90.0, "E whistles a strider back")
	m.moon.leave_site()
	await _frames(4)
	# the desert planet: a gust carries you, a maw that is up can be struck with the pickaxe
	GameState.moon.switch_site("sirocco")
	m.moon.enter(GameState.clock.day, ShipModel.base_px() + Vector2(0, 52))
	await _frames(6)
	m.moon.desert_view.t = DesertMath.BLOW_AT + 0.5
	var gust_x: float = m.player.position.x
	await _frames(6)
	_expect(m.moon.desert_view.lee or absf(m.player.position.x - gust_x) > 6.0, "a gust carries the walker")
	m.moon.desert_view.t = 0.0
	var maw: Dictionary = GameState.moon.maws_here().list[0]
	maw["pos"] = m.moon.local() + CombatModel.facing_vec(m.player.facing) * 24.0
	maw["state"] = "up"
	maw["t"] = 0.0
	m.hotbar.selected = ToolUse.TOOLS.find("pickaxe")
	var fangs: int = GameState.bag.count(SandMaw.FANG)
	await _tap(KEY_F)
	await _frames(30)
	_expect(maw["state"] == "gone", "F strikes a sand maw that is out of the sand")
	m.moon.leave_site()
	GameState.bag.remove(SandMaw.FANG, GameState.bag.count(SandMaw.FANG) - fangs)
	await _frames(4)
	_expect(m.player.drift == Vector2.ZERO, "no wind follows you home")
	# Act 5: fit the house at grandmother's lantern, find it by the lander, sleep, open the chest; strike a stalker
	var story_now: Array = GameState.story.to_array()
	for sid in ["sirocco_land", "sirocco_mast", "sirocco_home"]:
		GameState.story.done[sid] = true
	for id in HomeModule.COST:
		GameState.bag.add(id, int(HomeModule.COST[id]))
	GameState.money = HomeModule.MONEY + 100
	m.player.position = HomeModuleView.lantern_base(m._home_door()) + Vector2(8, 16)
	await _frames(6)
	await _tap(KEY_E)
	_expect(m.house_view.visible, "E at grandmother's lantern offers to carry the house")
	await _tap(KEY_1)
	_expect(GameState.module.fitted and not m.house_view.visible, "1 fits the house into the rocket")
	GameState.moon.switch_site("verdance")
	m.moon.enter(GameState.clock.day, back)
	m.player.position = MoonView.ORIGIN + GameState.moon.module_door_px()
	await _frames(6)
	await _tap(KEY_E)
	_expect(m.house_view.visible and m.house_view.mode == "camp", "E at the module door goes in")
	GameState.energy.value = 20.0
	await _tap(KEY_1)
	_expect(GameState.energy.value > 70.0, "1 sleeps in your own bed")
	await _frames(4)
	await _tap(KEY_E)
	await _tap(KEY_2)
	_expect(m.chest_view.visible, "2 opens the home chest off-world")
	await _tap(KEY_ESCAPE)
	_expect(not m.chest_view.visible and m.player.is_physics_processing(), "Esc closes it and you can walk")
	var prowler: Dictionary = GameState.moon.stalkers_here().list[0]
	m.player.position = MoonView.ORIGIN + MoonModel.cell_px(GameState.moon.arrive)
	m.player.facing = PlayerMath.Facing.RIGHT
	prowler["pos"] = m.moon.local() + Vector2(24, 0)
	prowler["vel"] = Vector2.ZERO
	prowler["state"] = "winded"
	prowler["t"] = 0.0
	m.hotbar.selected = ToolUse.TOOLS.find("pickaxe")
	var meat: int = GameState.bag.count(FernStalker.LOOT)
	await _tap(KEY_F)
	await _frames(30)
	_expect(prowler["state"] == "gone", "F strikes a winded fern stalker")
	# Act 5 freight: build an outpost from the module, give it a standing order, then end the story at the lantern
	m.player.position = MoonView.ORIGIN + GameState.moon.module_door_px()
	await _frames(6)
	GameState.money = 20000
	await _tap(KEY_E)
	await _tap(KEY_4)
	_expect(m.freight_view.visible and m.freight_view.here == "verdance", "4 in your house opens the freight ledger")
	await _tap(KEY_B)
	_expect(GameState.freight.has_outpost("verdance") and GameState.moon.depot_built, "B builds the outpost where you stand")
	await _tap(KEY_R)
	_expect(GameState.freight.route_of("verdance") == "halden", "R gives it a standing order")
	await _tap(KEY_U)
	_expect(GameState.freight.level("verdance") == 2, "U fits the next upgrade where you stand")
	GameState.freight.down["verdance"] = true
	await _tap(KEY_B)
	_expect(not GameState.freight.is_down("verdance"), "B repairs storm damage on site")
	await _tap(KEY_ESCAPE)
	_expect(not m.freight_view.visible and m.player.is_physics_processing(), "Esc closes the ledger")
	m.moon.leave_site()
	var paid := GameState.freight.day_tick(GameState.chest)
	for q in GameState.story.quests:   # everything but the last step is behind you
		for st in q["steps"]:
			if q["id"] != "starstead":
				GameState.story.done[str(st["id"])] = true
	m.player.position = HomeModuleView.lantern_base(m._home_door()) + Vector2(8, 16)
	await _frames(6)
	await _tap(KEY_E)
	_expect(m.ending_view.running, "E at the lantern begins the ending")
	await _frames(12)
	for i in 4:
		await _tap(KEY_E)
		await _frames(8)
	_expect(not m.ending_view.running and GameState.story.done.has("starstead_end") and m.player.is_physics_processing(), "the last page hands the world back")
	await _tap(KEY_E)
	_expect(m.freight_view.visible, "E at the lantern is the ledger from then on")
	var cash: int = GameState.money
	await _tap(KEY_C)
	_expect(paid > 0 and GameState.money == cash + paid, "C collects what the freighters earned")
	await _tap(KEY_T)
	_expect(m.freight_view.board.visible, "T in the ledger opens the contract board")
	await _tap(KEY_B)
	_expect(GameState.contracts.active.size() == 1, "B signs the chosen contract")
	if GameState.contracts.active.size() == 1:
		var job: Dictionary = GameState.contracts.active[0]
		var held: int = GameState.bag.count(job["good"])
		GameState.bag.add(job["good"], 1)
		await _click(FreightContracts.button_rect(FreightContracts.active_rect(0)).get_center())
		_expect(GameState.contracts.completed == 1 or int(GameState.contracts.active[0]["done"]) > 0, "a click on Deliver sends goods")
		GameState.bag.remove(job["good"], maxi(0, GameState.bag.count(job["good"]) - held))
	await _tap(KEY_ESCAPE)
	_expect(not m.freight_view.board.visible and m.freight_view.visible, "Esc goes back to the ledger")
	GameState.contracts.from_dict({})
	await _tap(KEY_ESCAPE)
	GameState.freight.from_dict({})
	for k in ["outposts", "routes", "freight"]:
		GameState.stats.erase(k)
	GameState.bag.remove(FernStalker.LOOT, GameState.bag.count(FernStalker.LOOT) - meat)
	for id in HomeModule.COST:
		GameState.bag.remove(id, GameState.bag.count(id))
	GameState.module.from_dict({})
	GameState.story.from_array(story_now)
	GameState.clock.minutes = minutes
	GameState.story.from_array(done_before)
	GameState.ship.from_dict(ship_before)
	GameState.moon.from_dict(moon_before)
	GameState.money = money
	m.hotbar.selected = slot
	m.player.position = back
	await _frames(4)

func _trade_steps() -> void:
	var back: Vector2 = m.player.position
	var o := TradeModel.order("halden", GameState.clock.day)
	GameState.trade.from_dict({})
	GameState.bag.add(String(o["item"]), int(o["n"]))
	var at: Array = TradeModel.market("halden")["board"]["at"]
	m.player.position = (Vector2(int(at[0]), int(at[1])) + Vector2(0.5, 1.9)) * 32.0
	m.player.facing = PlayerMath.Facing.UP
	await _frames(8)
	await _tap(KEY_E)
	_expect(m.trade_view.visible, "E opens the price board")
	if m.trade_view.visible:
		var money: int = GameState.money
		await _click(TradeModel.order_rect().get_center())
		_expect(GameState.money == money + int(o["pay"]) and GameState.trade.is_claimed("halden", GameState.clock.day), "a click on the order delivers it")
		await _tap(KEY_ESCAPE)
		_expect(not m.trade_view.visible and not m.pause_view.active, "Esc closes the board without pausing")
		await _tap(KEY_E)
		_expect(m.trade_view.visible, "E reads the board again")
		for i in TradeModel.ROOM + 1:   # E sells wanted goods while there is room, then leaves
			if m.trade_view.visible:
				await _tap(KEY_E)
		_expect(not m.trade_view.visible and not m.pause_view.active, "E leaves when there is nothing left to hand over")
	m.player.position = back
	await _frames(4)

## The quay fish auction with real keys: E opens it, E puts the lot up, Esc lets the room finish, E leaves.
func _auction_steps() -> void:
	var back: Vector2 = m.player.position
	var minutes: float = GameState.clock.minutes
	GameState.clock.minutes = 11.0 * 60.0
	GameState.auction_day = -1
	GameState.bag.add("tuna", 2)
	m.player.position = (Vector2(AuctionModel.CELL) + Vector2(0.5, 1.9)) * 32.0
	m.player.facing = PlayerMath.Facing.UP
	await _frames(8)
	await _tap(KEY_E)
	_expect(m.auction.visible, "E opens the fish auction")
	if m.auction.visible:
		var had: int = GameState.bag.count("tuna")
		var money: int = GameState.money
		await _tap(KEY_E)
		_expect(m.auction.state == "bid" and GameState.bag.count("tuna") < had, "E puts the lot on the block")
		await _tap(KEY_ESCAPE)
		_expect(m.auction.state == "done" and GameState.money > money, "Esc lets the room finish and pays out")
		await _tap(KEY_E)
		_expect(not m.auction.visible and not m.pause_view.active, "E leaves the auction")
		await _tap(KEY_E)
		_expect(not m.auction.visible, "and it takes only one lot a day")
	GameState.clock.minutes = minutes
	m.player.position = back
	await _frames(4)

## Decorating the farmhouse with real keys: B opens it, Q/R choose, E places and pays, X packs away.
func _decor_steps() -> void:
	for b in m.town.buildings:
		if b["id"] == "farmhouse":
			m.player.position = TownModel.sprite_bottom_center(b) + Vector2(0, 40)
			m.interior.enter(b)
	await _frames(12)
	GameState.decor.from_dict({})
	GameState.money = 1000
	await _tap(KEY_B)
	_expect(m.decor_view.visible and not m.player.is_physics_processing(), "B in the farmhouse opens decorating")
	await _tap(KEY_R)
	await _tap(KEY_R)
	_expect(m.decor_view.current() == "plant", "R steps through the pieces")
	m.decor_view.cursor = Vector2i(1, 4)
	await _tap(KEY_A)
	_expect(m.decor_view.cursor == Vector2i(0, 4), "A moves the ghost")
	await _tap(KEY_E)
	_expect(GameState.decor.placed.size() == 1 and GameState.money == 940, "E places it and pays $60")
	await _tap(KEY_X)
	_expect(GameState.decor.placed.is_empty() and int(GameState.decor.owned.get("plant", 0)) == 1, "X packs it away")
	await _tap(KEY_ESCAPE)
	_expect(not m.decor_view.visible and m.player.is_physics_processing(), "Esc leaves decorating")
	m.interior.leave()
	await _frames(12)

## Each festival's game with real keys: the card, Esc, the egg hunt on foot, a heave, a wound-up throw and launch.
func _festival_game_steps() -> void:
	var g: FestivalGameView = m.fest_game
	for day in [13, 69, 97, 41]:
		GameState.clock.day = day
		GameState.clock.minutes = 360.0
		m.player.position = FestivalGameView.SPOT
		await _frames(6)
		await _tap(KEY_E)
		_expect(g.visible and g.mode == "intro" and not m.player.is_physics_processing(), "E at the centrepiece opens the game card (day %d)" % day)
		await _tap(KEY_E)
		_expect(g.mode == "play", "E starts it (day %d)" % day)
		match g.kind:
			"egg_hunt":
				_expect(not g.visible and m.player.is_physics_processing(), "the egg hunt is played on foot")
				var stood: Vector2 = m.player.position
				Input.action_press("move_left")
				await _frames(20)
				Input.action_release("move_left")
				_expect(m.player.position.x < stood.x - 4.0, "you walk while the clock runs")
				m.player.position = g.egg.eggs[0]["pos"]
				await _frames(4)
				_expect(g.egg.score() >= 1, "walking over an egg takes it")
				var money: int = GameState.money
				g.egg.time_left = 0.01
				await _frames(10)
				_expect(g.mode == "done" and GameState.money >= money and GameState.festival.game_day == day, "time up: the result card")
				await _tap(KEY_E)
			"tug":
				var vel: float = g.tug.vel
				await _tap(KEY_E)
				_expect(g.tug.last_grade != "" and g.tug.vel != vel, "E heaves on the rope")
				await _tap(KEY_ESCAPE)
			"snowballs":
				_key(KEY_E, true)
				await _frames(12)
				var charge: float = g.snow.charge
				_key(KEY_E, false)
				await _frames(2)
				_expect(charge > 0.0 and g.snow.balls_left == 6, "hold E winds up, letting go throws")
				var angle: float = g.snow.angle
				await _tap(KEY_W)
				_expect(g.snow.angle > angle, "W raises the throw")
				await _tap(KEY_ESCAPE)
			"lanterns":
				var aim: float = g.pond.aim
				await _tap(KEY_D)
				_expect(g.pond.aim > aim, "D turns the lantern")
				_key(KEY_E, true)
				await _frames(12)
				_key(KEY_E, false)
				await _frames(2)
				_expect(g.pond.lanterns.size() == 1, "letting go floats a lantern")
				await _tap(KEY_ESCAPE)
		_expect(g.mode == "" and not g.visible and m.player.is_physics_processing() and not m.pause_view.active, "back to the plaza without pausing (day %d)" % day)
	GameState.clock.day = 69

## The season festival with real keys: the treat stall, the show window (open, Esc, move, enter) and its prize.
func _festival_steps() -> void:
	var back: Vector2 = m.player.position
	var money: int = GameState.money
	var day: int = GameState.clock.day
	var minutes: float = GameState.clock.minutes
	GameState.clock.day = 69
	GameState.clock.minutes = 360.0
	GameState.money = 100
	GameState.energy.value = 40.0
	GameState.bag.add("pumpkin_gold", 1)
	GameState.bag.add("turnip", 1)
	m.player.position = FestivalGround.STALL + Vector2(0, 14)
	await _frames(6)
	await _tap(KEY_E)
	_expect(GameState.money == 75 and GameState.energy.value > 40.0, "E at the festival stall buys a treat")
	m.player.position = FestivalGround.TABLE + Vector2(0, 14)
	await _frames(6)
	await _tap(KEY_E)
	_expect(m.fest.visible and not m.player.is_physics_processing(), "E at the show table opens the entry list")
	await _tap(KEY_ESCAPE)
	_expect(not m.fest.visible and not m.pause_view.active and m.player.is_physics_processing(), "Esc leaves it without pausing")
	await _tap(KEY_E)
	await _tap(KEY_S)
	_expect(m.fest.selected == 1, "S moves down the entries")
	await _tap(KEY_W)
	await _tap(KEY_E)
	_expect(not m.fest.result.is_empty() and GameState.money == 375 and GameState.festival.entered == 69, "E enters the gold pumpkin and wins $300")
	await _tap(KEY_E)
	_expect(not m.fest.visible and m.player.is_physics_processing(), "E closes the standings")
	await _festival_game_steps()
	GameState.festival.from_dict({})
	GameState.clock.day = day
	GameState.clock.minutes = minutes
	GameState.money = money
	m.player.position = back
	await _frames(4)

## The Halden cells with real keys: no way out but the cell's choices, Esc pauses, the lock, then bail.
func _jail_steps() -> void:
	var back: Vector2 = m.player.position
	var money: int = GameState.money
	GameState.money = 1000
	m.police.heat = 2.0 * WantedMath.STAR_STEP
	m.police._arrest()   # the real grab, so the signal wiring is covered
	await _frames(6)
	_expect(m.jail_view.visible and not m.player.is_physics_processing(), "an arrest at two stars opens the cells")
	await _tap(KEY_TAB)
	await _tap(KEY_M)
	_expect(not m.inv_view.visible and not m.map_view.is_open(), "no bag or map behind bars")
	await _tap(KEY_ESCAPE)
	_expect(m.pause_view.active, "Esc pauses in the cells")
	await _tap(KEY_ESCAPE)
	_expect(not m.pause_view.active and m.jail_view.visible, "and resumes to the cell")
	await _tap(KEY_4)
	_expect(GameState.jail.tip == "lock" and m.jail_view.msg == String(JailModel.TIP_LINES["lock"]), "4 asks Piet for a tip")
	await _tap(KEY_4)
	_expect(m.jail_view.msg == JailModel.TIP_SPENT, "one tip a booking")
	await _tap(KEY_3)
	_expect(m.jail_view.picking, "3 works the lock")
	m.jail_view.t = float(JailModel.PIN_AT[0]) * JailModel.SWEEP * 0.5 - 0.1
	await _tap(KEY_E)
	_expect(GameState.jail.pins == 1, "E on the green sets a pin")
	await _tap(KEY_ESCAPE)
	_expect(not m.jail_view.picking and not m.pause_view.active, "Esc stops picking")
	await _tap(KEY_1)
	_expect(not m.jail_view.visible and GameState.money == 600 and m.player.is_physics_processing(), "1 pays $400 bail and you walk out")
	m.police.heat = 2.0 * WantedMath.STAR_STEP
	m.police._arrest()
	await _frames(6)
	_expect(GameState.jail.priors == 1 and GameState.jail.record == 2, "the record outlives the release")
	await _click(JailView.row_rect(3).get_center())
	_expect(GameState.jail.tip == "guard", "a click on the fourth row asks Piet")
	GameState.money = 1000
	await _tap(KEY_1)
	_expect(not m.jail_view.visible and GameState.money == 500, "a second booking costs a quarter more bail")
	GameState.jail.from_dict({})
	GameState.money = money
	m.player.position = back
	await _frames(4)
