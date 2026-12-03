class_name MoonPostView
extends RefCounted
## The trading post of Crater Marius as seen and used by the player: greenhouse bed sprites, the counter and the
## tank rack, with their prompts and E actions. MoonView owns one and forwards interact()/prompt().

const NEAR := 40.0

var view: MoonView
var model: MoonModel
var bed_sprites: Array = []
var bed_lights: Array = []
var locker: Sprite2D
var fence_sprite: Sprite2D
var _t := 0.0

func _init(v: MoonView, m: MoonModel) -> void:
	view = v
	model = m

func build() -> void:
	bed_sprites.clear()
	bed_lights.clear()
	var post: MoonPost = model.post
	for i in model.post_beds.size():
		var c: Vector2i = model.post_beds[i]
		var base := MoonView.px(c) + Vector2(16, 30)
		var s := view._prop(view._t("moon_beds"), base, Vector2(32, 48), post.frame(i))
		_tint(s, i)
		bed_sprites.append(s)
		var lt := PointLight2D.new()   # the glass glows once a bed is watered, brighter when ripe
		lt.texture = Lantern.light_texture()
		lt.position = base + Vector2(0, -8)
		lt.texture_scale = 0.8
		lt.energy = MoonPost.bed_glow(post.frame(i))
		lt.color = Color(0.7, 1.0, 0.65)
		view._add(lt)
		bed_lights.append(lt)
		view._body(Rect2(Vector2(c) * 32.0 + Vector2(2, 8), Vector2(28, 22)))
	var cb := MoonView.px(model.counter_cell) + Vector2(32, 30)
	view._shadow(cb, 30.0)
	view._prop(view._t("moon_counter"), cb, Vector2(64, 48), 0)
	view._body(Rect2(Vector2(model.counter_cell) * 32.0 + Vector2(0, 8), Vector2(64, 22)))
	var lb := MoonView.px(model.locker_cell) + Vector2(16, 30)
	locker = view._prop(view._t("moon_locker"), lb, Vector2(32, 48), model.tanks)
	view._body(Rect2(Vector2(model.locker_cell) * 32.0 + Vector2(2, 8), Vector2(28, 22)))
	build_board()
	build_fence()
	if not model.is_home_site():
		return
	var bb := MoonView.px(MoonPost.BAY) + Vector2(16, 30)
	view._shadow(bb, 26.0)
	view._prop(view._t("moon_bay"), bb, Vector2(32, 48), 0)
	view._body(Rect2(Vector2(MoonPost.BAY) * 32.0 + Vector2(2, 8), Vector2(28, 22)))

func _tint(s: Sprite2D, i: int) -> void:
	var crop: String = model.post.beds[i]["crop"]
	var col := Color.WHITE
	if crop != "" and model.post.ripe(i):
		var spec: Dictionary = DataDB.load_json("crops").get(crop, {})
		if spec.has("tint"):
			col = Color(str(spec["tint"])).lerp(Color.WHITE, 0.78)
	s.modulate = col

func refresh() -> void:
	for i in bed_sprites.size():
		bed_sprites[i].frame = model.post.frame(i)
		_tint(bed_sprites[i], i)
		if i < bed_lights.size():
			var f: int = model.post.frame(i)
			bed_lights[i].energy = MoonPost.bed_glow(f)
			bed_lights[i].color = Color(1.0, 0.9, 0.55) if f == 4 else Color(0.7, 1.0, 0.65)
	if locker:
		locker.frame = model.tanks

func _near_cell(c: Vector2i, extra: Vector2 = Vector2.ZERO) -> bool:
	return view.local().distance_to(MoonModel.cell_px(c) + extra) < NEAR + extra.x

func nearest_bed() -> int:
	var best := -1
	var d := NEAR
	for i in model.post_beds.size():
		var k := view.local().distance_to(MoonModel.cell_px(model.post_beds[i]) + Vector2(0, 14))
		if k < d:
			d = k
			best = i
	return best

func near_counter() -> bool:
	return _near_cell(model.counter_cell, Vector2(16, 14))

## The site's export board (every site has one; its cell and market come from data/moon_sites.json).
func build_board() -> void:
	var xb := MoonView.px(model.board_cell) + Vector2(16, 30)
	view._shadow(xb, 20.0)
	view._prop(view._t("moon_board"), xb, Vector2(32, 48), 0)
	view._body(Rect2(Vector2(model.board_cell) * 32.0 + Vector2(6, 14), Vector2(20, 16)))

## The site's fence dealer (Crater Marius builds it with the post, other sites on their own).
func build_fence() -> void:
	var fc: Vector2i = model.fence_cell
	var fb := MoonView.px(fc) + Vector2(16, 30)
	view._shadow(fb, 24.0)
	fence_sprite = view._prop(view._t("moon_fence"), fb, Vector2(32, 48), 0)
	view._body(Rect2(Vector2(fc) * 32.0 + Vector2(2, 8), Vector2(28, 22)))

func near_locker() -> bool:
	return _near_cell(model.locker_cell, Vector2(0, 14))

func near_board() -> bool:
	return _near_cell(model.board_cell, Vector2(0, 14))

func near_fence() -> bool:
	return _near_cell(model.fence_cell, Vector2(0, 14))

func near_bay() -> bool:
	return model.is_home_site() and _near_cell(MoonPost.BAY, Vector2(0, 14))

static func seed_in_bag(bag: Inventory, crops: Dictionary) -> String:
	for crop in crops:
		if bag.count(str(crops[crop]["seed"])) > 0:
			return crop
	return ""

func prompt() -> String:
	var bag: Inventory = GameState.bag
	var crops: Dictionary = DataDB.load_json("crops")
	var i := nearest_bed()
	if i >= 0:
		var post: MoonPost = model.post
		if post.ripe(i):
			return "{interact}: Harvest %s" % post.beds[i]["crop"]
		if post.beds[i]["crop"] == "":
			var sd := seed_in_bag(bag, crops)
			return "{interact}: Plant %s" % sd if sd != "" else "Greenhouse bed: bring seeds"
		if not post.beds[i]["wet"]:
			return "{interact}: Water with lunar ice" if bag.count(MoonPost.ICE) > 0 else "Needs lunar ice (mine it north of the rift)"
		return "Growing: %d/%d days (watered)" % [post.beds[i]["days"], post.beds[i]["need"]]
	if near_counter():
		return "{interact}: Sell farm goods here (+%d%%)" % int(round((model.farm_mult - 1.0) * 100.0))
	if near_locker():
		return "Both tanks fitted" if model.tanks >= MoonPost.TANK_MAX else "{interact}: Buy oxygen tank $%d" % MoonPost.TANK_COST
	if near_board():
		return "{interact}: Export board (Earth goods pay well here)"
	if near_fence():
		return fence_prompt()
	if near_bay():
		var nx: Dictionary = model.rover.next_upgrade()
		return "Rover bay: all upgrades fitted" if nx.is_empty() else "{interact}: Fit %s $%d (%s)" % [nx["name"], int(nx["cost"]), nx["note"]]
	return ""

## Returns true when the press was used.
func interact() -> bool:
	var bag: Inventory = GameState.bag
	var crops: Dictionary = DataDB.load_json("crops")
	var post: MoonPost = model.post
	var i := nearest_bed()
	if i >= 0:
		if post.ripe(i):
			var res := post.harvest(i, int(crops[post.beds[i]["crop"]].get("yield", 1)))
			view.ore_broken.emit(res["id"], res["n"], MoonView.px(model.post_beds[i]) + Vector2(16, 20))
			view.message.emit("Harvested %d %s" % [res["n"], res["id"]])
			view.sound.emit("coin", 0.6, 1.2)
		elif post.beds[i]["crop"] == "":
			var sd := seed_in_bag(bag, crops)
			if sd == "":
				view.message.emit("Bring seeds from Earth")
			else:
				bag.remove(str(crops[sd]["seed"]), 1)
				post.plant(i, sd, int(crops[sd]["grow_days"]))
				view.sound.emit("hoe", 0.5, 0.8)
				view.message.emit("Planted %s: water it with lunar ice" % sd)
		elif not post.beds[i]["wet"]:
			if bag.count(MoonPost.ICE) <= 0:
				view.message.emit("Needs lunar ice")
			else:
				bag.remove(MoonPost.ICE, 1)
				post.water(i)
				view.sound.emit("splash", 0.4, 1.4)
				view.message.emit("Watered: it grows overnight")
		else:
			return true
		refresh()
		return true
	if near_counter():
		var items: Dictionary = DataDB.load_json("items")
		var prices := {}
		for id in items:
			prices[id] = int(items[id].get("price", 0))
		var r := post.sell_all(bag, prices, crops)
		if int(r["units"]) == 0:
			view.message.emit("Nothing here the counter buys (crops, eggs, milk, moon rock)")
		else:
			GameState.money += int(r["money"])
			view.sound.emit("coin", 0.9, 1.0)
			view.message.emit("Sold %d goods for $%d" % [r["units"], r["money"]])
		return true
	if near_board():
		view.trade_wanted.emit(model.board_market)
		return true
	if near_fence():
		return sell_to_fence()
	if near_bay():
		var nx: Dictionary = model.rover.next_upgrade()
		var bwhy := MoonRover.why_not(nx, GameState.money)
		if bwhy != "":
			view.message.emit(bwhy)
		else:
			GameState.money -= int(nx["cost"])
			model.rover.buy()
			view.buggy.refresh_rig()
			view.sound.emit("coin", 0.9, 0.8)
			view.message.emit("%s fitted to the rover" % nx["name"])
		return true
	if near_locker():
		var why := MoonPost.tank_why_not(model.tanks, GameState.money)
		if why != "":
			view.message.emit(why)
		else:
			GameState.money -= MoonPost.TANK_COST
			model.tanks += 1
			model.air = model.air_cap()
			refresh()
			view.sound.emit("coin", 0.9, 0.8)
			view.message.emit("Tank fitted: suit air %d" % int(model.air_cap()))
		return true
	return false

func fence_prompt() -> String:
	var tail := "" if model.is_home_site() else " (%s rates)" % model.site_name
	return "{interact}: Fence moon goods, no questions (customs will notice)%s" % tail

## Other sites only have the fence: the rest of the post stays at Crater Marius.
func site_prompt() -> String:
	if near_board():
		return "{interact}: Export board (%s prices)" % model.site_name
	return fence_prompt() if near_fence() else ""

func site_interact() -> bool:
	if near_board():
		view.trade_wanted.emit(model.board_market)
		return true
	return near_fence() and sell_to_fence()

func sell_to_fence() -> bool:
	var fitems: Dictionary = DataDB.load_json("items")
	var fprices := {}
	for fid in model.fence_premium:
		fprices[fid] = int(fitems.get(fid, {}).get("price", 0))
	var fr := model.fence.sell_all(GameState.bag, fprices, model.site_id, model.fence_premium)
	if int(fr["units"]) == 0:
		view.message.emit("The fence wants ilmenite, lunar ice or moon rock")
	else:
		GameState.money += int(fr["money"])
		view.sound.emit("coin", 0.9, 0.7)
		view.message.emit("Fenced %d goods for $%d. Customs will remember" % [fr["units"], fr["money"]])
	return true
