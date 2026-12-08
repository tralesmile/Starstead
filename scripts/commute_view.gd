class_name CommuteView
extends Node2D
## Draws the named residents on their way (rules in Commute): a villager sprite with a name tag.
## Visual only. Positions come straight from the clock, so arriving mid-trip finds them mid-trip.

const ROUND_PACE := 64.0   # px/s: briskest walk round a parked car
const TAG_REACH := 110.0   # px: name tags show this close (always with --commute-demo)

signal message(text: String)
var gifts: GiftView       # hello first, then presents
var world: Node2D
var player: Node2D
var grudge_cb: Callable   # (home id) -> true when that house remembers a robbery
var car: Node2D           # residents dive out of its way (CarDodge)
signal near_miss(who: String, pos: Vector2)
var tags_always := false
var props_cb: Callable    # (pos) -> loose street props nearby to walk round (StreetPropsView.obstacles_near)
var cars_cb: Callable     # () -> footprints of the cars standing still (CarTheftView.car_rects), walked round (FolkCars)
var _cars: Array = []     # this frame's footprints
var bodies: Dictionary = {}   # name -> {node, sprite, tag, outfit, face, t, info}
var _held: Dictionary = {}    # name -> seconds they keep standing to chat

func setup(w: Node2D, p: Node2D) -> void:
	world = w
	player = p
	tags_always = Array(OS.get_cmdline_user_args()).any(func(a: String): return a.begins_with("--commute-demo"))

func clear() -> void:
	for k in bodies:
		(bodies[k]["node"] as Node2D).queue_free()
	bodies.clear()
	_held.clear()

func _process(delta: float) -> void:
	if player == null:
		return
	var pc := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	if not CityFolk.active(pc):
		clear()
		return
	var seen := {}
	_cars = cars_cb.call() if cars_cb.is_valid() else []
	for info in Commute.outside(NpcSchedule.hour_of(GameState.clock.minutes)):
		var who := String(info["name"])
		seen[who] = true
		if not bodies.has(who):
			bodies[who] = _spawn(info)
		_update(bodies[who], info, delta)
	for who in bodies.keys():
		if not seen.has(who):   # went in through a door
			(bodies[who]["node"] as Node2D).queue_free()
			bodies.erase(who)
			_held.erase(who)

func _spawn(info: Dictionary) -> Dictionary:
	var outfit := NpcLook.outfit_of(String(info["outfit"]))
	var body := Node2D.new()
	var s := NpcLook.make_sprite(outfit)
	if String(info["name"]) == "Ife Okafor":
		s.scale = Vector2(0.8, 0.8)   # the kid
	body.add_child(s)
	var sh := World.make_shadow(20)
	sh.scale = Vector2(0.6, 0.7)
	body.add_child(sh)
	var l := Label.new()
	l.add_theme_font_size_override("font_size", 8)
	l.add_theme_color_override("font_color", Color(1.0, 0.96, 0.8))
	l.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.03))
	l.add_theme_constant_override("outline_size", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(160, 12)
	l.position = Vector2(-80, -60)
	l.z_index = 20
	body.add_child(l)
	body.position = FolkCars.nearest_outside(info["pos"], _cars, _solid_free)
	world.add_child(body)
	return {"node": body, "sprite": s, "tag": l, "outfit": outfit, "face": 0, "t": 0.0, "info": info}

func _update(b: Dictionary, info: Dictionary, delta: float) -> void:
	var body: Node2D = b["node"]
	var who := String(info["name"])
	var spr: Sprite2D = b["sprite"]
	var dive := CarDodge.drive(b, body, spr, car, _free_px, delta)
	if bool(dive["busy"]):
		b["off"] = Vector2.ZERO
		var tag: Label = b["tag"]
		if bool(dive["started"]):
			near_miss.emit(who, body.position)
		if bool(dive["landed"]) and car != null:
			b["face"] = NpcSchedule.facing_of(car.position - body.position, int(b["face"]))
		spr.frame = NpcLook.frame(b["outfit"], b["face"], 0)
		tag.text = "%s: Hey, watch it!" % Commute.title(who)
		tag.visible = true
		return
	var before := body.position
	var stride := Vector2.ZERO
	var hold := float(_held.get(who, 0.0)) - delta
	var cars := FolkCars.near(_cars, before)
	if hold > 0.0:   # stopped to chat; they catch up with their timetable afterwards
		_held[who] = hold
		if FolkCars.inside(before, cars):   # a car was just parked on them
			b["off"] = Vector2.ZERO
			body.position = FolkCars.step(before, before, cars, FolkCars.EJECT * delta, _solid_free)
	else:
		_held.erase(who)
		var target: Vector2 = info["pos"]
		var off: Vector2 = b.get("off", Vector2.ZERO)
		var base := before - off   # on the timetable's line; only the drawn body steps round loose props
		var way: Vector2 = info.get("dir", Vector2.ZERO)
		target = FolkCars.clear_goal(target, way, cars, _solid_free)
		var round_car := FolkCars.blocked(before, target, cars)
		if round_car:   # walk from where they are drawn, so folding the sidestep in is no jump
			base = before
			b["off"] = Vector2.ZERO
		var gap := base.distance_to(target)
		var jumped := gap > 160.0
		var pace := maxf(gap * 2.0, 40.0)
		if round_car:
			pace = minf(pace, ROUND_PACE)
		var next := target if jumped else FolkCars.step(base, target, cars, pace * delta, _solid_free)
		if jumped:
			b["off"] = Vector2.ZERO
		stride = next - base
		var heading: Vector2 = info.get("dir", Vector2.ZERO)
		heading = heading.normalized() if heading != Vector2.ZERO else stride.normalized()
		var obstacles: Array = props_cb.call(next) if props_cb.is_valid() else []
		if round_car:
			off = Vector2.ZERO
		elif stride.length() > 0.05:
			var free := func(p: Vector2) -> bool: return _pavement_px(p) and not FolkCars.inside(p, cars)
			off = PropAvoid.steer(b, next, heading, obstacles, delta, free)
		else:
			off = b.get("off", Vector2.ZERO)
		body.position = next + off
	var d := stride if stride.length() > 0.05 else body.position - before
	var moving := d.length() > 0.05
	b["face"] = NpcSchedule.facing_of(d, int(b["face"])) if moving else int(b["face"])
	b["t"] = float(b["t"]) + delta if moving else 0.0
	(b["sprite"] as Sprite2D).frame = NpcLook.frame(b["outfit"], b["face"], PlayerMath.walk_frame_hd(float(b["t"]) * 0.8, true) if moving else 0)
	b["info"] = info
	var l: Label = b["tag"]
	l.text = Commute.tag(info)
	l.visible = tags_always or player.position.distance_to(body.position) < TAG_REACH

var _blocked: Dictionary = {}

func _pavement_px(p: Vector2) -> bool:
	_solid_free(p)   # fills _blocked
	return CityFolk.walkable(Vector2i(floori(p.x / 32.0), floori(p.y / 32.0)), _blocked)

func _free_px(p: Vector2) -> bool:
	## Somewhere to leap to: no building or furniture, and not into a parked car.
	return _solid_free(p) and not FolkCars.inside(p, _cars)

func _solid_free(p: Vector2) -> bool:
	if _blocked.is_empty():
		_blocked = CityFolk.blocked_cells()
	return not _blocked.has(Vector2i(floori(p.x / 32.0), floori(p.y / 32.0)))

func _positions() -> Dictionary:
	var out := {}
	for who in bodies:
		out[who] = (bodies[who]["node"] as Node2D).position
	return out

func witnessed(pos: Vector2) -> bool:
	return CityFolk.witnesses(_positions().values(), pos) > 0

func on_crime(kind: String, pos: Vector2) -> void:
	## Residents close enough to see it remember, and say so when you next greet them.
	var at := _positions()
	for who in at:
		if CityFolk.witnesses([at[who]], pos) > 0:
			GameState.city_memory.witness(who, kind, GameState.clock.day)
			GameState.friendship.add(who, int(Friendship.cfg()["crime_points"]))

func _near() -> Dictionary:
	var people: Array = []
	for who in bodies:
		var p: Dictionary = (bodies[who]["info"] as Dictionary).duplicate()
		p["pos"] = (bodies[who]["node"] as Node2D).position   # where they are drawn
		people.append(p)
	return Commute.nearest(people, player.position)

func prompt() -> String:
	var p := _near()
	if p.is_empty():
		return ""
	return gifts.prompt_for(String(p["name"]), "Greet") if gifts != null else "{interact}: Greet %s" % p["name"]

func greet() -> bool:
	var p := _near()
	if p.is_empty():
		return false
	var who := String(p["name"])
	_held[who] = 2.5
	var b: Dictionary = bodies[who]
	b["face"] = NpcSchedule.facing_of(player.position - (b["node"] as Node2D).position, int(b["face"]))
	var grudge: bool = grudge_cb.is_valid() and bool(grudge_cb.call(String(p["home"])))
	var held := "" if grudge else GameState.city_memory.remark(who, GameState.clock.day)
	var line := held if held != "" else Commute.greeting(p, grudge)
	if gifts != null:
		gifts.meet(who, line, grudge)
	else:
		message.emit(line)
	return true
