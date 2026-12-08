class_name VenueView
extends Node2D
## The sports venues you build, at work: E practises at the hoop, goal or punch bag, Shift+E holds the weekly match day
## (the village buys seats on your bleachers and cheers), and a loose ball lies on every finished court and pitch.
## Rules are in VenueModel, ball physics in KickBall; the games themselves are SportsView.

const CROWD: Texture2D = preload("res://assets/sprites/venue_crowd.png")
const BALLS: Texture2D = preload("res://assets/sprites/venue_balls.png")

var m   # the Main node
var _hash := 0
var _balls: Array = []   # {"b": KickBall, "home": Vector2, "node": Node2D, "ball": Sprite2D, "venue": Dictionary}
var _crowd: Array = []   # {"s": Sprite2D, "col": int, "phase": float}
var _match := ""         # venue type of the match being played
var _match_stands := 0
var _cheer := 0.0
var _t := 0.0
var _shown_day := -1

func setup(main: Node) -> void:
	m = main
	m.sports.played.connect(_on_played)
	m.sports.closed.connect(func():
		m.sports.practice = false
		_match = "")

func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))

func station_near(target: Vector2i) -> Vector2i:
	var pc := _cell_of(m.player.position)
	var spots := [target] if (target - pc).length_squared() <= 2 else []
	for d in VenueModel.DIRS:
		spots.append(pc + d)
	for c in spots:
		if VenueModel.type_of_station(String(GameState.build.placed.get(c, ""))) != "":
			return c
	return Vector2i.MAX

func _judge(c: Vector2i) -> Dictionary:
	return VenueModel.judge(GameState.build.placed, GameState.build.under, c)

func _hour() -> float:
	return fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0) if GameState.clock.minutes < 18.0 * 60.0 else 24.0

func prompt_or(current: String, target: Vector2i) -> String:
	if m.car.driving or m.animals.riding != null or m._indoors():
		return current
	var c := station_near(target)
	if c == Vector2i.MAX:
		return current
	var v := _judge(c)
	var def: Dictionary = VenueModel.data()["types"][v["type"]]
	if not v["valid"]:
		return KeyBinds.fill("{interact}: Unfinished %s (what is missing?)" % def["name"])
	return KeyBinds.fill("{interact}: %s    Shift+{interact}: Match day" % def["practise"])

func interact(target: Vector2i, host: bool) -> bool:
	var c := station_near(target)
	if c == Vector2i.MAX:
		return false
	var v := _judge(c)
	var def: Dictionary = VenueModel.data()["types"][v["type"]]
	if not v["valid"]:
		m.rooms.show_banner("Unfinished " + String(def["name"]), "Lay %d more %s tiles joined to it." % [v["missing"], GameState.build.defs[def["surface"]]["name"]], false, 4.0)
		return true
	_match = ""
	if host:
		var day: int = GameState.clock.day
		var last := int(GameState.venue_days.get(v["type"], 0))
		var why := VenueModel.why_not_match(day, _hour(), last, v["lamps"], GameState.energy.value)
		if why != "":
			m.rooms.show_banner(String(def["name"]), VenueModel.why_text(why, day, last), false, 4.5)
			return true
	m.sports.practice = true
	if not m.sports.open(def["game"]):
		return true
	m.player.velocity = Vector2.ZERO
	m.player.move_v = Vector2.ZERO
	m.player.set_physics_process(false)
	if host:   # booked as soon as the crowd sits down: walking off sells the seats but no show bonus
		_match = v["type"]
		_match_stands = v["stands"].size()
		GameState.venue_days[_match] = GameState.clock.day
		GameState.energy.value = maxf(0.0, GameState.energy.value - float(VenueModel.rules()["energy"]))
		GameState.clock.minutes += float(VenueModel.rules()["match_minutes"])
		var gate := VenueModel.takings(_match, _match_stands, 0.0)
		GameState.money += gate
		GameState.bump("match_days")
		_refresh_crowd()
		m.rooms.show_banner("Match day! Gate takings +$%d" % gate, "Play well and the crowd pays a bonus.", true, 4.0)
	return true

func _on_played(score: float) -> void:
	if _match == "":
		return
	var bonus := VenueModel.takings(_match, _match_stands, score) - VenueModel.takings(_match, _match_stands, 0.0)
	GameState.money += bonus
	_match = ""
	_cheer = 4.0 + 4.0 * score
	if score > 0.0:
		m.rooms.show_banner("The crowd pays a bonus: +$%d" % bonus, "Your venue is the talk of the village.", true, 5.0)
		m.sfx_director.play("crowd_cheer", 0.4 + 0.5 * score)

func _process(delta: float) -> void:
	if m == null:
		return
	_t += delta
	_cheer = maxf(0.0, _cheer - delta)
	var h: int = GameState.build.placed.hash()
	if h != _hash:
		_hash = h
		_refresh_balls()
		_refresh_crowd()
		_refresh_lines()
	if _shown_day != GameState.clock.day:
		_shown_day = GameState.clock.day
		_refresh_crowd()
	for c in _crowd:
		var up: bool = _cheer > 0.0 and fposmod(_t * 3.0 + c.phase, 1.0) < 0.55 or fposmod(_t * 0.23 + c.phase, 1.0) < 0.06
		(c.s as Sprite2D).region_rect = Rect2(c.col * 16, 20 if up else 0, 16, 20)
	_step_balls(delta)

func _solid(c: Vector2i) -> bool:
	return GameState.build.is_solid(c) or GameState.nodes.is_solid(c) or m.world.gen.sdf_at(c.x, c.y) < 0.9

func _is_goal(c: Vector2i) -> bool:
	return String(GameState.build.placed.get(c, "")) == "goal"

func _step_balls(delta: float) -> void:
	var walking: bool = not m.car.driving and not m._indoors() and m.player.is_physics_processing()
	for e in _balls:
		var b: KickBall = e.b
		if walking and b.push(m.player.position + Vector2(0, -4), m.player.velocity):
			if b.kind == 1:
				m.sfx_director.play("ball_kick", 0.5)
		if not b.resting():
			var ev := b.step(delta, _solid, _is_goal)
			if ev == "goal":
				_scored(e)
			elif ev == "wall":
				m.sfx_director.play("ball_post", 0.25)
			elif ev == "bounce" and b.kind == 0 and b.vz > 40.0:
				m.sfx_director.play("step_wood", 0.5, 0.7)
		if b.pos.distance_to(e.home) > 9.0 * 32.0:
			b.reset(e.home)   # fetched back
		_place_ball(e)

func _scored(e: Dictionary) -> void:
	var b: KickBall = e.b
	m.sfx_director.play("crowd_cheer", 0.35)
	_cheer = 3.0
	GameState.bump("home_goals")
	m._say("GOAL! (%d at home)" % int(GameState.stats.get("home_goals", 0)))
	b.reset(e.home)

func _place_ball(e: Dictionary) -> void:
	var b: KickBall = e.b
	(e.node as Node2D).position = b.pos.round()
	var s: Sprite2D = e.ball
	s.position = Vector2(0, -5 - roundf(b.z))
	s.rotation = floorf(b.roll / 9.0) * PI * 0.5   # quarter turns keep the pixels square
	var shadow: Sprite2D = e.shadow
	shadow.scale = Vector2.ONE * clampf(1.0 - b.z / 90.0, 0.5, 1.0)

var _lines: Array = []

## Painted markings over each finished surface, and ropes round the training ring.
func _refresh_lines() -> void:
	for n in _lines:
		n.queue_free()
	_lines.clear()
	for v in VenueModel.find_venues(GameState.build.placed, GameState.build.under):
		if not v["valid"]:
			continue
		var r := VenueModel.bounds_px(v["cells"])
		var type: String = v["type"]
		var sx: float = v["station"].x * 32.0 + 16.0
		if type == "ring":
			_painter(Vector2(r.get_center().x, r.position.y + 2), 0, _draw_ropes.bind(r, true))
			_painter(Vector2(r.get_center().x, r.end.y - 1), 0, _draw_ropes.bind(r, false))
		else:
			_painter(Vector2.ZERO, -7, _draw_marks.bind(r, type, sx))

func _painter(at: Vector2, z: int, draw_fn: Callable) -> void:
	var n := Node2D.new()
	n.position = at
	n.z_index = z
	n.draw.connect(func(): draw_fn.call(n))
	m.world.add_child(n)
	_lines.append(n)

func _draw_marks(n: Node2D, r: Rect2, type: String, sx: float) -> void:
	var chalk := Color(0.97, 0.96, 0.88, 0.75)
	var o := -n.position
	var inner := r.grow(-3.0)
	n.draw_rect(Rect2(inner.position + o, inner.size), chalk, false, 2.0)
	var top := Vector2(sx, inner.position.y) + o
	if type == "court":
		n.draw_rect(Rect2(top + Vector2(-22, 0), Vector2(44, 48)), Color(0.55, 0.18, 0.12, 0.45))
		n.draw_rect(Rect2(top + Vector2(-22, 0), Vector2(44, 48)), chalk, false, 2.0)
		n.draw_arc(top + Vector2(0, 48), 16.0, 0.0, PI, 14, chalk, 2.0)
		n.draw_arc(top, minf(inner.size.x * 0.5 - 4.0, 76.0), 0.15, PI - 0.15, 28, chalk, 2.0)
	else:
		n.draw_rect(Rect2(top + Vector2(-38, 0), Vector2(76, 36)), chalk, false, 2.0)
		n.draw_circle(top + Vector2(0, 52), 2.0, chalk)
		n.draw_arc(top + Vector2(0, 52), 20.0, 0.65, PI - 0.65, 12, chalk, 2.0)

func _draw_ropes(n: Node2D, r: Rect2, back: bool) -> void:
	var o := -n.position
	var y := (r.position.y + 2.0) if back else (r.end.y - 1.0)
	var a := Vector2(r.position.x + 2, y) + o
	var b := Vector2(r.end.x - 2, y) + o
	for h in [9.0, 17.0]:
		var rope := Color(0.82, 0.2, 0.16) if h > 10.0 else Color(0.9, 0.9, 0.86)
		n.draw_line(a - Vector2(0, h), b - Vector2(0, h), rope, 2.0)
		if back:   # the side ropes run down to the front posts
			n.draw_line(a - Vector2(0, h), a + Vector2(0, r.size.y - 3.0 - h), rope, 1.0)
			n.draw_line(b - Vector2(0, h), b + Vector2(0, r.size.y - 3.0 - h), rope, 1.0)
	for p in [a, b]:
		n.draw_rect(Rect2(p + Vector2(-3, -21), Vector2(6, 22)), Color(0.12, 0.08, 0.06))
		n.draw_rect(Rect2(p + Vector2(-2, -20), Vector2(4, 20)), Color(0.55, 0.6, 0.68))
		n.draw_rect(Rect2(p + Vector2(-2, -20), Vector2(4, 4)), Color(0.9, 0.78, 0.3))

func _refresh_balls() -> void:
	var kept := {}
	for e in _balls:
		kept[e.station] = e
	_balls.clear()
	for v in VenueModel.find_venues(GameState.build.placed, GameState.build.under):
		var kind := int(VenueModel.data()["types"][v["type"]]["ball"])
		if kind < 0 or not v["valid"]:
			continue
		var station: Vector2i = v["station"]
		if kept.has(station):
			_balls.append(kept[station])
			kept.erase(station)
			continue
		# the ball waits on the surface cell two or three steps in front of the station
		var spot: Vector2i = station + Vector2i(0, 1)
		for c in v["cells"]:
			if not _solid(c) and Vector2(c - station - Vector2i(0, 3)).length() < Vector2(spot - station - Vector2i(0, 3)).length():
				spot = c
		var b := KickBall.new()
		b.kind = kind
		var home := Vector2(spot) * 32.0 + Vector2(16, 16)
		b.reset(home)
		var node := Node2D.new()
		var shadow := Sprite2D.new()
		shadow.texture = Lantern.light_texture()
		shadow.modulate = Color(0, 0, 0, 0.55)
		shadow.scale = Vector2.ONE
		var base := 14.0 / maxf(1.0, shadow.texture.get_width())
		var holder := Node2D.new()
		holder.scale = Vector2(base, base * 0.5)
		holder.add_child(shadow)
		node.add_child(holder)
		var s := Sprite2D.new()
		s.texture = BALLS
		s.region_enabled = true
		s.region_rect = Rect2(kind * 12, 0, 12, 12)
		node.add_child(s)
		m.world.add_child(node)
		var e := {"station": station, "b": b, "home": home, "node": node, "ball": s, "shadow": shadow}
		_balls.append(e)
		_place_ball(e)
	for k in kept:
		kept[k].node.queue_free()

func _refresh_crowd() -> void:
	for c in _crowd:
		c.s.queue_free()
	_crowd.clear()
	var seated := {}
	for v in VenueModel.find_venues(GameState.build.placed, GameState.build.under):
		if not v["valid"] or int(GameState.venue_days.get(v["type"], 0)) != GameState.clock.day:
			continue
		for stand in v["stands"].slice(0, int(VenueModel.rules()["max_seats"])):
			if seated.has(stand):
				continue
			seated[stand] = true
			for i in 4:   # two on the back bench, two in front
				var s := Sprite2D.new()
				s.texture = CROWD
				s.region_enabled = true
				var col := posmod(stand.x * 7 + stand.y * 3 + i * 5, 6)
				s.region_rect = Rect2(col * 16, 0, 16, 20)
				s.centered = false
				var front := i >= 2
				s.offset = Vector2(-8, -42 if not front else -30)
				s.position = Vector2(stand.x * 32 + 8 + (i % 2) * 16, stand.y * 32 + (32.4 if not front else 32.8))
				m.world.add_child(s)
				_crowd.append({"s": s, "col": col, "phase": fposmod(i * 0.37 + stand.x * 0.19, 1.0)})
