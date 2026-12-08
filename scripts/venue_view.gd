class_name VenueView
extends Node2D
## The sports venues you build, at work: E practises at the hoop, goal or punch bag, Shift+E holds the weekly match day
## (the village buys seats on your bleachers and cheers), and a loose ball lies on every finished court and pitch.
## Rules are in VenueModel, ball physics in KickBall; the games themselves are SportsView.

const TROPHY: Texture2D = preload("res://assets/sprites/venue_trophy.png")
const CROWD: Texture2D = preload("res://assets/sprites/venue_crowd.png")
const BALLS: Texture2D = preload("res://assets/sprites/venue_balls.png")

var m   # the Main node
var card := VenueLeagueView.new()   # league results after a match day
var _result := {}          # waits for the game screen to close
var _trophies: Array = []
var _trophy_key := ""
var _hash := 0
var _balls: Array = []   # {"b": KickBall, "home": Vector2, "node": Node2D, "ball": Sprite2D, "venue": Dictionary}
var _crowd: Array = []   # {"s": Sprite2D, "col": int, "phase": float}
var _match := ""         # venue type of the match being played
var _match_stands := 0
var _cheer := 0.0
var _t := 0.0
var _shown_day := -1
var _leavers: Array = []   # neighbours on their way home after the game
var _hosted := ""          # venue type of today's match, until they have been sent home
var _left := {}            # venue type -> day its crowd went home
var _walkers: Array = []   # neighbours on their way in: {"path", "len", "wait", "d", "node", "sprite", "outfit", "seats"}
var _pending := ""         # game that starts once they have sat down
var _wait_t := 0.0
var _charge := {}          # the loose ball being lined up: {"e": ball entry, "t": seconds held}
var _meter: Node2D

const WALK_MAX := 9.0      # the game starts after this even if somebody is still on the way
const SHOT_REACH := 26.0
const RIM_Z := 38.0

func setup(main: Node) -> void:
	m = main
	m.sports.played.connect(_on_played)
	add_child(card)
	card.closed.connect(func(): m.player.set_physics_process(true))
	m.sports.closed.connect(func():
		if m.sports.practice and _match != "":
			_fixture(0.0)   # walked off: the fixture is forfeited
		m.sports.practice = false
		_match = ""
		if _hosted != "":
			go_home(_hosted)
			_hosted = ""
		_show_card())
	_meter = Node2D.new()
	_meter.z_index = 60
	_meter.visible = false
	_meter.draw.connect(_draw_meter)
	m.world.add_child(_meter)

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
	if waiting():
		return KeyBinds.fill("{interact}: Start now")
	if not _charge.is_empty():
		return KeyBinds.fill("Let go of {use_tool} in the green")
	var e := _ball_at_feet()
	var c := station_near(target)
	if not e.is_empty() and c == Vector2i.MAX:
		return KeyBinds.fill("{use_tool}: Hold to %s" % ("shoot" if e.b.kind == 0 else "strike"))
	if c == Vector2i.MAX:
		return current
	var v := _judge(c)
	var def: Dictionary = VenueModel.data()["types"][v["type"]]
	if not v["valid"]:
		return KeyBinds.fill("{interact}: Unfinished %s (what is missing?)" % def["name"])
	return KeyBinds.fill("{interact}: %s    Shift+{interact}: Match day vs %s" % [def["practise"], GameState.venue_league.next_opponent(v["type"])])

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
	m.player.velocity = Vector2.ZERO
	m.player.move_v = Vector2.ZERO
	if host:   # booked as soon as the gate opens: walking off sells the seats but no show bonus
		_match = v["type"]
		_hosted = _match
		_match_stands = v["stands"].size()
		GameState.venue_days[_match] = GameState.clock.day
		GameState.energy.value = maxf(0.0, GameState.energy.value - float(VenueModel.rules()["energy"]))
		GameState.clock.minutes += float(VenueModel.rules()["match_minutes"])
		var gate := VenueModel.takings(_match, _match_stands, 0.0)
		GameState.money += gate
		GameState.bump("match_days")
		_refresh_crowd()
		_call_neighbours(v)
		m.rooms.show_banner("Match day! Gate takings +$%d" % gate, "The neighbours are walking over. Play well for a bonus." if waiting() else "Play well and the crowd pays a bonus.", true, 4.0)
		if waiting():
			_pending = def["game"]
			m.player.set_physics_process(false)
			return true
	_start_game(def["game"])
	return true

func _start_game(game: String) -> void:
	m.sports.practice = true
	if not m.sports.open(game):
		return
	m.player.velocity = Vector2.ZERO
	m.player.move_v = Vector2.ZERO
	m.player.set_physics_process(false)

func waiting() -> bool:
	return not _walkers.is_empty()

## E (or a click) while the neighbours walk in seats them at once and starts; other keys wait.
func handle_wait(e: InputEvent) -> void:
	if e.is_action_pressed("interact") or e.is_action_pressed("use_tool") or e.is_action_pressed("pause"):
		_seat_all()

func _call_neighbours(v: Dictionary) -> void:
	_wait_t = 0.0
	var n := 0
	for stand: Vector2i in v["stands"].slice(0, int(VenueModel.rules()["max_seats"])):
		var seats := _crowd.filter(func(c): return c.stand == stand)
		var to := MatchWalk.seat_cell(stand, _solid)
		for half in 2:   # two neighbours to a bench, each takes a back and a front place
			var mine := seats.filter(func(c): return c.i % 2 == half)
			if mine.is_empty():
				continue
			var path := MatchWalk.route(to, n, _solid)
			var outfit: int = NpcLook.CITIZENS[(n * 5 + stand.x) % NpcLook.CITIZENS.size()]
			var node := Node2D.new()
			var sprite := NpcLook.make_sprite(outfit)
			node.add_child(sprite)
			node.add_child(World.make_shadow(20))
			node.position = path[0]
			m.world.add_child(node)
			for c in mine:
				c.s.visible = false
			_walkers.append({"path": path, "len": MatchWalk.length(path), "wait": n * MatchWalk.STAGGER, "d": 0.0,
				"node": node, "sprite": sprite, "outfit": outfit, "seats": mine})
			n += 1

func _sit_down(w: Dictionary) -> void:
	for c in w.seats:
		c.s.visible = true
	w.node.queue_free()

func _seat_all() -> void:
	for w in _walkers:
		_sit_down(w)
	_walkers.clear()
	if _pending != "":
		var game := _pending
		_pending = ""
		m.player.set_physics_process(true)
		_start_game(game)

func _step_walkers(delta: float) -> void:
	if _walkers.is_empty():
		return
	_wait_t += delta
	for w in _walkers.duplicate():
		if w.wait > 0.0:
			w.wait -= delta
			(w.node as Node2D).visible = false
			continue
		(w.node as Node2D).visible = true
		var before: Vector2 = w.node.position
		w.d += MatchWalk.SPEED * delta
		w.node.position = MatchWalk.point_at(w.path, w.d)
		var step: Vector2 = w.node.position - before
		if step.length() > 0.01:
			w.sprite.frame = NpcLook.frame(w.outfit, NpcSchedule.facing_of(step, 0), PlayerMath.walk_frame_hd(w.d / MatchWalk.SPEED, true))
		if w.d >= w.len:
			_sit_down(w)
			_walkers.erase(w)
	if _walkers.is_empty() or _wait_t >= WALK_MAX:
		_seat_all()

## The game is over: once the cheering dies down the benches empty one neighbour at a time.
func go_home(type: String) -> void:
	_left[type] = GameState.clock.day
	var n := 0
	for v in VenueModel.find_venues(GameState.build.placed, GameState.build.under):
		if v["type"] != type or not v["valid"]:
			continue
		for stand: Vector2i in v["stands"].slice(0, int(VenueModel.rules()["max_seats"])):
			var seats := _crowd.filter(func(c): return c.stand == stand)
			var from := MatchWalk.seat_cell(stand, _solid)
			for half in 2:
				var mine := seats.filter(func(c): return c.i % 2 == half)
				if mine.is_empty():
					continue
				var path := MatchWalk.route(from, n, _solid)
				path.reverse()
				var outfit: int = NpcLook.CITIZENS[(n * 5 + stand.x) % NpcLook.CITIZENS.size()]
				var node := Node2D.new()
				var sprite := NpcLook.make_sprite(outfit)
				node.add_child(sprite)
				node.add_child(World.make_shadow(20))
				node.position = path[0]
				node.visible = false
				m.world.add_child(node)
				_leavers.append({"path": path, "len": MatchWalk.length(path), "wait": minf(_cheer, 4.0) + n * MatchWalk.STAGGER * 2.0, "d": 0.0,
					"node": node, "sprite": sprite, "outfit": outfit, "seats": mine})
				n += 1

func _step_leavers(delta: float) -> void:
	for w in _leavers.duplicate():
		if w.wait > 0.0:
			w.wait -= delta
			continue
		var node: Node2D = w.node
		node.visible = true
		for c in w.seats:
			c.s.visible = false
		var before := node.position
		w.d += MatchWalk.SPEED * 0.8 * delta   # strolling now, no hurry
		node.position = MatchWalk.point_at(w.path, w.d)
		var step := node.position - before
		if step.length() > 0.01:
			w.sprite.frame = NpcLook.frame(w.outfit, NpcSchedule.facing_of(step, 0), PlayerMath.walk_frame_hd(w.d / MatchWalk.SPEED, true))
		node.modulate.a = clampf((w.len - w.d) / 48.0, 0.0, 1.0)   # fade out as they reach the edge
		if w.d >= w.len:
			node.queue_free()
			_leavers.erase(w)

# --- Lining up the loose ball -------------------------------------------

func _ball_at_feet() -> Dictionary:
	for e in _balls:
		if (e.b as KickBall).z < 22.0 and e.b.pos.distance_to(m.player.position + Vector2(0, -4)) < SHOT_REACH:
			return e
	return {}

## F / click with a ball at your feet: hold to fill the meter. True when it took the press.
func charge() -> bool:
	if not _charge.is_empty():
		return true
	var e := _ball_at_feet()
	if e.is_empty() or m.car.driving or m._indoors() or m.animals.riding != null:
		return false
	_charge = {"e": e, "t": 0.0}
	m.player.velocity = Vector2.ZERO
	m.player.move_v = Vector2.ZERO
	m.player.set_physics_process(false)
	var b: KickBall = e.b
	b.reset(m.player.position + Vector2(0, -4) + (b.pos - m.player.position).limit_length(14.0))
	_meter.visible = true
	_meter.position = m.player.position + Vector2(18, -26)
	_meter.queue_redraw()
	return true

func _hoop_point(station: Vector2i) -> Vector2:
	return Vector2(station) * 32.0 + Vector2(16, 34)

func release() -> void:
	if _charge.is_empty():
		return
	var e: Dictionary = _charge.e
	var power := KickBall.meter(_charge.t)
	var b: KickBall = e.b
	_end_charge()
	if b.kind == 0:
		var hoop := _hoop_point(e.station)
		var to: Vector2 = hoop - m.player.position
		m.player.facing = (PlayerMath.Facing.UP if to.y < 0.0 else PlayerMath.Facing.DOWN) if absf(to.y) > absf(to.x) else (PlayerMath.Facing.LEFT if to.x < 0.0 else PlayerMath.Facing.RIGHT)
		b.shoot(hoop, RIM_Z, power)
	else:
		var face := Vector2(PlayerMath.facing_tile(Vector2(16, 16), m.player.facing))
		var goal: Vector2 = _hoop_point(e.station) - b.pos
		b.strike(goal if face.dot(goal.normalized()) > 0.6 else face, power)   # facing the goal aims at it
	m.sfx_director.play("ball_kick", 0.4 + 0.3 * power)

func _end_charge() -> void:
	_charge = {}
	_meter.visible = false
	m.player.set_physics_process(true)

func _sweet() -> Vector2:
	var b: KickBall = _charge.e.b
	if b.kind != 0:
		return Vector2(0.5, 0.85)
	var need := KickBall.need_power(_hoop_point(_charge.e.station).distance_to(b.pos))
	var half := KickBall.SWISH / KickBall.OVERSHOOT
	return Vector2(need - half, need + half)

func _draw_meter() -> void:
	if _charge.is_empty():
		return
	var p := KickBall.meter(_charge.t)
	var sweet := _sweet()
	_meter.draw_rect(Rect2(-1, -1, 8, 34), Color(0.13, 0.08, 0.04))
	_meter.draw_rect(Rect2(0, 0, 6, 32), Color(0.36, 0.21, 0.10))
	_meter.draw_rect(Rect2(0, roundf(32.0 * (1.0 - sweet.y)), 6, roundf(32.0 * (sweet.y - sweet.x))), Color(0.3, 0.75, 0.25))
	_meter.draw_rect(Rect2(-2, roundf(31.0 - 31.0 * p), 10, 2), Color(1.0, 0.94, 0.72))

func _on_played(score: float) -> void:
	if _match == "":
		return
	var bonus := VenueModel.takings(_match, _match_stands, score) - VenueModel.takings(_match, _match_stands, 0.0)
	GameState.money += bonus
	_fixture(score)
	_cheer = 4.0 + 4.0 * score
	if score > 0.0:
		m.rooms.show_banner("The crowd pays a bonus: +$%d" % bonus, "Your venue is the talk of the village.", true, 5.0)
		m.sfx_director.play("crowd_cheer", 0.4 + 0.5 * score)

# --- The neighbour league ------------------------------------------------

func _fixture(score: float) -> void:
	_result = GameState.venue_league.play(_match, score)
	_match = ""
	if int(_result["prize"]) > 0:
		GameState.money += int(_result["prize"])
		GameState.bump("venue_titles")

func _show_card() -> void:
	if _result.is_empty():
		return
	card.open(_result)
	_result = {}
	m.player.velocity = Vector2.ZERO
	m.player.move_v = Vector2.ZERO
	m.player.set_physics_process.call_deferred(false)   # after Main hands control back from the game screen

## A cup on a plinth beside the station of every venue type whose league you have won.
func _refresh_trophies() -> void:
	for n in _trophies:
		n.queue_free()
	_trophies.clear()
	for v in VenueModel.find_venues(GameState.build.placed, GameState.build.under):
		if not v["valid"] or GameState.venue_league.titles(v["type"]) <= 0:
			continue
		var s := Sprite2D.new()
		s.texture = TROPHY
		s.offset = Vector2(0, -TROPHY.get_height() / 2.0)
		s.position = Vector2(v["station"]) * 32.0 + Vector2(40, 33)
		m.world.add_child(s)
		_trophies.append(s)

func _process(delta: float) -> void:
	if m == null:
		return
	_t += delta
	_step_walkers(delta)
	_step_leavers(delta)
	if not _charge.is_empty():
		_charge.t += delta
		_meter.queue_redraw()
		if _charge.t > 5.0:
			_end_charge()   # held too long: put it down
	_cheer = maxf(0.0, _cheer - delta)
	var h: int = GameState.build.placed.hash()
	if h != _hash:
		_hash = h
		_refresh_balls()
		_refresh_crowd()
		_refresh_lines()
		_trophy_key = ""
	var key := "%d,%d,%d" % [GameState.venue_league.titles("court"), GameState.venue_league.titles("pitch"), GameState.venue_league.titles("ring")]
	if key != _trophy_key:
		_trophy_key = key
		_refresh_trophies()
	if _shown_day != GameState.clock.day:
		_shown_day = GameState.clock.day
		_refresh_crowd()
	for c in _crowd:
		var up: bool = _cheer > 0.0 and fposmod(_t * 3.0 + c.phase, 1.0) < 0.55 or fposmod(_t * 0.23 + c.phase, 1.0) < 0.06
		(c.s as Sprite2D).region_rect = Rect2(c.col * 16, 20 if up else 0, 16, 20)
	_step_balls(delta)
	_step_ropes(delta)

func _step_ropes(delta: float) -> void:
	var walking: bool = not m.car.driving and not m._indoors() and m.player.is_physics_processing()
	for ropes: RingRopes in _ropes:
		var back := ropes.step(delta, m.player.position, m.player.velocity, walking)
		if back != Vector2.ZERO:
			m.player.move_v = back
			m.sfx_director.play("step_wood", 0.6, 0.6)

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
			elif ev == "basket":
				_basket()
			elif ev == "rim":
				m.sfx_director.play("ball_post", 0.5)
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

func _basket() -> void:
	m.sfx_director.play("crowd_cheer", 0.35)
	_cheer = 3.0
	GameState.bump("home_baskets")
	m._say("BASKET! (%d at home)" % int(GameState.stats.get("home_baskets", 0)))

func _place_ball(e: Dictionary) -> void:
	var b: KickBall = e.b
	(e.node as Node2D).position = b.pos.round()
	var s: Sprite2D = e.ball
	s.position = Vector2(0, -5 - roundf(b.z))
	s.rotation = floorf(b.roll / 9.0) * PI * 0.5   # quarter turns keep the pixels square
	var shadow: Sprite2D = e.shadow
	shadow.scale = Vector2.ONE * clampf(1.0 - b.z / 90.0, 0.5, 1.0)

var _lines: Array = []
var _ropes: Array = []   # RingRopes, one per finished training ring

## Painted markings over each finished surface, and ropes round the training ring.
func _refresh_lines() -> void:
	for n in _lines:
		n.queue_free()
	_lines.clear()
	for ropes: RingRopes in _ropes:
		ropes.clear()
		ropes.queue_free()
	_ropes.clear()
	for v in VenueModel.find_venues(GameState.build.placed, GameState.build.under):
		if not v["valid"]:
			continue
		var r := VenueModel.bounds_px(v["cells"])
		var type: String = v["type"]
		var sx: float = v["station"].x * 32.0 + 16.0
		if type == "ring":
			var ropes := RingRopes.new()
			add_child(ropes)
			ropes.setup(m.world, r)
			_ropes.append(ropes)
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
	for w in _walkers:
		w.node.queue_free()
	_walkers.clear()
	for w in _leavers:
		w.node.queue_free()
	_leavers.clear()
	for c in _crowd:
		c.s.queue_free()
	_crowd.clear()
	var seated := {}
	for v in VenueModel.find_venues(GameState.build.placed, GameState.build.under):
		if not v["valid"] or int(GameState.venue_days.get(v["type"], 0)) != GameState.clock.day or int(_left.get(v["type"], 0)) == GameState.clock.day:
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
				_crowd.append({"s": s, "col": col, "phase": fposmod(i * 0.37 + stand.x * 0.19, 1.0), "stand": stand, "i": i})
