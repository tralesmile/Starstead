class_name RoadTrafficView
extends Node2D
## Ambient life on the open-world roads (E11): a few cars keep to their lane and slow, stop and honk for whatever
## is in front (you on foot, your car, another car), and hikers stroll the verge by day. They appear out of sight
## and fade away behind you. Rules are in RoadTraffic (pure, tested); cars are solid bodies you can crash into.

var world: Node2D
var player: Node2D
var car: Node2D
var open_cb: Callable = Callable()   # Vector2 -> bool: false inside a story-locked region (no traffic there)
var night := 0.0
var roads: Array = []                # PackedVector2Array per road, in px
var rain := 0.0   # set by main: rain 0..1 and fog 0..1 slow careful drivers
var fog := 0.0
var cars: Array = []                 # {node, body, sprite, style, road, dist, fwd, speed, cruise, blocked, light, honk}
var hikers: Array = []               # {node, sprite, outfit, road, dist, fwd, speed, t, face, wait}
var rng := RandomNumberGenerator.new()
var spawn_cd := 0.0
var _serial := 0
var ring := Vector2(RoadTraffic.SPAWN_MIN, RoadTraffic.SPAWN_MAX)   # demo flags pull it in so a screenshot shows traffic
var honks := 0                       # count, for QA
var passes := 0                      # overtakes started, for QA
var others_cb: Callable = Callable()   # () -> positions of other AI cars (city street traffic)

func setup(w: Node2D, p: Node2D, c: Node2D, net: RoadNet) -> void:
	world = w
	player = p
	car = c
	rng.seed = 7117
	roads.clear()
	for pl in net.polylines:
		roads.append(RoadTraffic.to_px(pl))
	var spine := RoadTraffic.spine_polyline(RoadNet.SPINE_X0, RoadNet.SPINE_X1, RoadNet.spine_y)
	roads.append(RoadTraffic.to_px(spine))

func _hour() -> float:
	return NpcSchedule.hour_of(GameState.clock.minutes)

func _allowed(pos: Vector2) -> bool:
	var cell := Vector2i(floori(pos.x / 32.0), floori(pos.y / 32.0))
	if ChunkGrid.chunk_of_cell(cell) == ChunkGrid.HOME:
		return false
	return not open_cb.is_valid() or bool(open_cb.call(pos))

func _obstacles(skip: Node2D) -> Array:
	var out: Array = [player.position]
	if car != null:
		out.append(car.position)
	for v in cars:
		if v["node"] != skip:
			out.append((v["node"] as Node2D).position)
	if others_cb.is_valid():
		out.append_array(others_cb.call())
	return out

func _extras(skip: Node2D, own: float) -> Array:
	## Same order as _obstacles: px of extra bodywork between the two centres (VehicleStyles.extra_len).
	var out: Array = [own]
	if car != null:
		var sp = car.get("sprite")
		out.append(own + (VehicleStyles.extra_len((sp as CarSprite).style) if sp is CarSprite else 0.0))
	for v in cars:
		if v["node"] != skip:
			out.append(own + VehicleStyles.extra_len(v["style"]))
	if others_cb.is_valid():
		for q in others_cb.call():
			out.append(own)
	return out

func _process(delta: float) -> void:
	if player == null or roads.is_empty():
		return
	_spawn_tick(delta)
	for v in cars.duplicate():
		_step_car(v, delta)
	for h in hikers.duplicate():
		_step_hiker(h, delta)

func _spawn_tick(delta: float) -> void:
	spawn_cd -= delta
	if spawn_cd > 0.0:
		return
	spawn_cd = 0.7
	var hr := _hour()
	if cars.size() < RoadTraffic.car_target(hr):
		_try_spawn(false)
	elif hikers.size() < RoadTraffic.hiker_target(hr):
		_try_spawn(true)

func _near(pts: PackedVector2Array, p: Vector2) -> Vector2:
	## (arc distance along the road of the closest point, distance from p to the road).
	var best := Vector2(0.0, INF)
	var acc := 0.0
	for i in range(pts.size() - 1):
		var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
		var dd := q.distance_to(p)
		if dd < best.y:
			best = Vector2(acc + pts[i].distance_to(q), dd)
		acc += pts[i].distance_to(pts[i + 1])
	return best

func _try_spawn(hiker: bool) -> void:
	var near: Array = []   # roads that pass within spawn range of the player: {road, arc}
	for ri in roads.size():
		var n := _near(roads[ri], player.position)
		if n.y < ring.y:
			near.append({"road": ri, "arc": n.x})
	if near.is_empty():
		return
	for _try in 8:
		var pick: Dictionary = near[rng.randi() % near.size()]
		var ri: int = pick["road"]
		var pts: PackedVector2Array = roads[ri]
		var len := RoadTraffic.length(pts)
		var d := float(pick["arc"]) + rng.randf_range(-ring.y, ring.y)
		if d < 0.0 or d > len:
			continue
		var fwd := rng.randf() < 0.5
		var lp := RoadTraffic.lane_point(pts, d, fwd, RoadTraffic.VERGE if hiker else RoadTraffic.LANE)
		var pos: Vector2 = lp["pos"]
		if not RoadTraffic.in_view_ring(pos.distance_to(player.position), ring.x, ring.y) or not _allowed(pos):
			continue
		var clear := true
		var own := 0.0 if hiker else VehicleStyles.extra_len(VehicleStyles.style_for(_serial + 1))
		var obs := _obstacles(null)
		var ext := _extras(null, own)
		for i in obs.size():
			if (obs[i] as Vector2).distance_to(pos) < 90.0 + float(ext[i]):
				clear = false
		if not clear:
			continue
		_serial += 1
		if hiker:
			_add_hiker(ri, d, fwd, lp)
		else:
			_add_car(ri, d, fwd, lp)
		return

static func make_car(serial: int, at: Vector2, rot: float) -> Dictionary:
	## One AI car body (also used by the city street traffic): {node, sprite, style, light, tail, honk}.
	var body := AnimatableBody2D.new()
	body.sync_to_physics = false
	body.position = at
	var style := VehicleStyles.style_for(serial)
	var st := VehicleStyles.stats(style)
	var sp := CarSprite.new()
	sp.set_style(style)
	var paint: Color = GarageModel.PAINTS[(serial * 3) % GarageModel.PAINTS.size()]["color"]
	sp.set_paint(VehicleStyles.body_color(style, paint * Color(0.92, 0.92, 0.92), serial))
	body.add_child(sp)
	var dents := CarDents.new()   # run 112: knocks leave dents and scrapes on the side that was hit
	dents.style = style
	dents.bold = true
	dents.marks = AiDents.old_marks(serial)   # a few cars are already a little scuffed
	body.add_child(dents)
	var lamps := CarLamps.new()   # tail, head and blinker lamps drawn over the body
	lamps.style = style
	body.add_child(lamps)
	var cs := CollisionShape2D.new()
	var rs := RectangleShape2D.new()
	rs.size = st["box"]
	cs.shape = rs
	body.add_child(cs)
	var light := PointLight2D.new()
	light.texture = CarView.cone_texture()
	light.texture_scale = 1.2
	light.offset = Vector2(100, 0)
	light.energy = 0.0
	light.visible = false
	body.add_child(light)
	var tail := PointLight2D.new()   # red brake glow, lit while the car is braking or stopped
	tail.texture = CarView.cone_texture()
	tail.texture_scale = 0.5
	tail.rotation = PI
	tail.offset = Vector2(52, 0)
	tail.color = Color(1.0, 0.2, 0.15)
	tail.energy = 0.0
	body.add_child(tail)
	var honk := Label.new()
	honk.text = "BEEP!"
	honk.add_theme_font_size_override("font_size", 10)
	honk.add_theme_color_override("font_color", Color(1, 0.9, 0.4))
	honk.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	honk.add_theme_constant_override("font_outline_size", 3)
	honk.position = Vector2(-16, float(st["label_y"]))
	honk.visible = false
	body.add_child(honk)
	body.rotation = rot
	honk.rotation = -rot   # keep the label upright
	return {"node": body, "sprite": sp, "style": style, "light": light, "tail": tail, "honk": honk, "lamps": lamps, "dents": dents, "signal": 0}

static func dress_car(v: Dictionary, speed: float, delta: float, braking: bool, night_k: float, honking: bool) -> void:
	## Per-frame looks shared by all AI cars: body lean, BEEP label above the roof, brake and head lights.
	var body: Node2D = v["node"]
	(v["sprite"] as CarSprite).feed(Vector2.from_angle(body.rotation) * speed, body.rotation, delta)   # lean and dive
	var honk: Label = v["honk"]
	honk.visible = honking
	honk.rotation = -body.rotation
	honk.position = Vector2(-16, float(VehicleStyles.stats(v["style"])["label_y"])).rotated(-body.rotation)   # stays above the roof whichever way it faces
	var tail: PointLight2D = v["tail"]
	tail.energy = 1.4 if braking else 0.35 * night_k
	tail.visible = braking or night_k > 0.05
	var light: PointLight2D = v["light"]
	light.energy = 1.2 * night_k
	light.visible = night_k > 0.05
	(v["lamps"] as CarLamps).feed(delta, braking, night_k, int(v.get("signal", 0)))
	if v.has("dents"):
		(v["dents"] as CarDents).body_off = (v["sprite"] as CarSprite).body_offset()   # marks ride the sprung body

static func knock(v: Dictionary, away: Vector2, impact_speed: float) -> void:
	## An AI car struck at impact_speed px/s; `away` points from the striker to the car. A real crash (not a nudge)
	## leaves a dent or scrape on the side that was hit, kept for the car's lifetime; hard hits crack the glass.
	if not v.has("dents") or not AiDents.marks(impact_speed):
		return
	var d: CarDents = v["dents"]
	var body: Node2D = v["node"]
	var dmg := AiDents.damage(impact_speed)
	d.knock(AiDents.local_normal(body.rotation, away), dmg)
	d.health = maxf(0.0, d.health - dmg)

func _add_car(ri: int, d: float, fwd: bool, lp: Dictionary) -> void:
	var v := make_car(_serial, lp["pos"], float(lp["heading"]))
	var body: Node2D = v["node"]
	world.add_child(body)
	var cruise := RoadTraffic.cruise_speed(_serial) * float(VehicleStyles.stats(v["style"])["cruise"])
	(v["sprite"] as CarSprite).settle(Vector2.from_angle(body.rotation) * cruise)   # already rolling: no lurch on the first frame
	v.merge({"road": ri, "dist": d, "fwd": fwd, "speed": cruise, "cruise": cruise, "blocked": 0.0, "stall": 0.0, "shove": Vector2.ZERO, "honk_t": 0.0, "trip": 0.0, "pass": {}})
	cars.append(v)

func _add_hiker(ri: int, d: float, fwd: bool, lp: Dictionary) -> void:
	var body := Node2D.new()
	var outfit := NpcLook.outfit_of("hiker_%d" % _serial)
	var s := NpcLook.make_sprite(outfit)
	body.add_child(s)
	var sh := World.make_shadow(20)
	sh.scale = Vector2(0.6, 0.7)
	body.add_child(sh)
	body.position = lp["pos"]
	world.add_child(body)
	hikers.append({"node": body, "sprite": s, "outfit": outfit, "road": ri, "dist": d, "fwd": fwd,
		"speed": RoadTraffic.hiker_speed(_serial), "t": 0.0, "face": 0})

func _lead_of(v: Dictionary, heading: float) -> Dictionary:
	## The vehicle directly ahead in my lane, if any: {node, speed, len, gap}. Traffic cars and your parked/slow car.
	var body: Node2D = v["node"]
	var best := {}
	var cand: Array = []
	for o in cars:
		if o != v:
			cand.append({"node": o["node"], "speed": float(o["speed"]), "len": 2.0 * float(VehicleStyles.stats(o["style"])["half_len"])})
	if car != null:
		cand.append({"node": car, "speed": (car.get("vel") as Vector2).length(), "len": 58.0})
	for c in cand:
		var g := RoadTraffic.gap_ahead(body.position, heading, [(c["node"] as Node2D).position])
		if g < RoadTraffic.FREE_GAP and (best.is_empty() or g < float(best["gap"])):
			c["gap"] = g
			best = c
	return best

func _oncoming_gap(v: Dictionary, heading: float, skip: Node2D) -> float:
	## Clear road ahead in the oncoming lane, measured from where I would be once pulled out.
	var body: Node2D = v["node"]
	var at := body.position + Vector2.from_angle(heading).rotated(PI * 0.5) * (RoadTraffic.PASS_OFF - RoadTraffic.lane_shift(v["pass"], float(v["trip"])))
	var obs: Array = []
	for q in _obstacles(body):
		if skip == null or (q as Vector2).distance_to(skip.position) > 4.0:
			obs.append(q)
	return RoadTraffic.gap_ahead(at, heading, obs)

func _pass_tick(v: Dictionary, heading: float, gap: float, pts: PackedVector2Array, delta: float) -> void:
	## Starts, holds, aborts or ends an overtake. The plan is {s0, s1, off, lead, len} on the car's odometer.
	var trip := float(v["trip"])
	var plan: Dictionary = v["pass"]
	if not plan.is_empty():
		var lead: Node2D = plan["lead"]
		if not is_finite(float(plan["s0"])):
			plan["wait"] = float(plan["wait"]) - delta   # blinking before pulling out
			if _oncoming_gap(v, heading, lead if is_instance_valid(lead) else null) < 220.0 or not is_instance_valid(lead):
				v["pass"] = {}   # changed my mind: someone is coming
			elif float(plan["wait"]) <= 0.0:
				plan["s0"] = trip
			return
		if is_finite(float(plan["s1"])):
			if trip >= float(plan["s1"]) + RoadTraffic.PASS_RAMP:
				v["pass"] = {}
			return
		var behind_me := not is_instance_valid(lead) or (lead.position - (v["node"] as Node2D).position).dot(Vector2.from_angle(heading)) < -(float(plan["len"]) * 0.5 + RoadTraffic.PASS_CLEAR)
		var danger := _oncoming_gap(v, heading, lead if is_instance_valid(lead) else null) < 150.0
		if behind_me or danger:
			plan["s1"] = trip   # past it (or someone is coming): signal right and cut back in
		return
	if float(v["stall"]) > 0.0:
		return
	var ahead := _lead_of(v, heading)
	if ahead.is_empty() or absf(float(ahead["gap"]) - gap) > 2.0:
		return   # nothing slow ahead, or the nearest blocker is a person on foot: wait behind
	var cruise := RoadTraffic.weather_cruise(float(v["cruise"]), rain, fog)
	var look := RoadTraffic.pass_room(float(ahead["gap"]), cruise * RoadTraffic.PASS_BOOST, float(ahead["speed"]), float(ahead["len"]))
	if is_inf(look):
		return
	var run := RoadTraffic.pass_time(float(ahead["gap"]), cruise * RoadTraffic.PASS_BOOST, float(ahead["speed"]), float(ahead["len"])) * cruise * RoadTraffic.PASS_BOOST
	var bend := RoadTraffic.bend_ahead(pts, float(v["dist"]), bool(v["fwd"]), minf(run, 520.0))
	if RoadTraffic.can_overtake(cruise, float(ahead["speed"]), float(ahead["gap"]), _oncoming_gap(v, heading, ahead["node"]), bend, float(ahead["len"])) and rain < 0.5 and fog < 0.5:
		v["pass"] = {"wait": RoadTraffic.PASS_SIGNAL, "s0": INF, "s1": INF, "off": RoadTraffic.PASS_OFF, "lead": ahead["node"], "len": ahead["len"]}
		passes += 1

func _step_car(v: Dictionary, delta: float) -> void:
	var body: Node2D = v["node"]
	var pts: PackedVector2Array = roads[int(v["road"])]
	var len := RoadTraffic.length(pts)
	var along := float(v["dist"]) * 1.0
	var sign_ := 1.0 if bool(v["fwd"]) else -1.0
	var lp := RoadTraffic.lane_point(pts, along, bool(v["fwd"]))
	var heading := float(lp["heading"])
	var style: String = v["style"]
	var plan: Dictionary = v["pass"]
	var obs := _obstacles(body)
	var ext := _extras(body, VehicleStyles.extra_len(style))
	var out_lane := not plan.is_empty() and (not is_finite(float(plan["s1"])) or absf(RoadTraffic.lane_shift(plan, float(v["trip"]))) > 24.0)
	if out_lane and is_finite(float(plan["s0"])) and is_instance_valid(plan["lead"]):
		for i in range(obs.size() - 1, -1, -1):   # out in the other lane: the car being passed is no longer in the way
			if (obs[i] as Vector2).distance_to((plan["lead"] as Node2D).position) < 4.0:
				obs.remove_at(i)
				ext.remove_at(i)
	var gap := RoadTraffic.gap_ahead(body.position, heading, obs, ext)
	var cruise := RoadTraffic.weather_cruise(float(v["cruise"]), rain, fog)
	_pass_tick(v, heading, gap, pts, delta)
	plan = v["pass"]
	if not plan.is_empty() and is_finite(float(plan["s0"])) and not is_finite(float(plan["s1"])):
		cruise *= RoadTraffic.PASS_BOOST
	var target := RoadTraffic.follow_speed(cruise, gap / RoadTraffic.weather_brake(rain))
	if car != null and float(v["stall"]) <= 0.0 and CarBody.touching(car.position, car.heading, body.position, body.rotation, 3.0, VehicleStyles.extra_len(style)) and (car.get("vel") as Vector2).length() > 45.0:
		var hit := RoadTraffic.hit_response((car.get("vel") as Vector2).length(), body.position - car.position)
		knock(v, body.position - car.position, (car.get("vel") as Vector2).length())
		v["stall"] = hit["stall"]
		v["shove"] = hit["shove"]
		v["speed"] = 0.0
	if float(v["stall"]) > 0.0:
		v["stall"] = float(v["stall"]) - delta
		target = 0.0
		(v["honk"] as Label).text = "!!" if float(v["stall"]) > 0.0 else "BEEP!"
	v["shove"] = RoadTraffic.shove_decay(v["shove"], delta)
	if not _allowed(body.position):
		target = 0.0
	v["speed"] = RoadTraffic.ease_speed(float(v["speed"]), target, delta, style)
	v["blocked"] = (float(v["blocked"]) + delta) if (target < 5.0 and float(v["speed"]) < 5.0) else 0.0
	if RoadTraffic.honks(float(v["blocked"])) and float(v["honk_t"]) <= 0.0:
		v["honk_t"] = 1.2
		honks += 1
	var ht := float(v["honk_t"])
	if ht > 0.0:
		v["honk_t"] = ht - delta
	v["dist"] = along + sign_ * float(v["speed"]) * delta
	v["trip"] = float(v["trip"]) + float(v["speed"]) * delta
	var trip := float(v["trip"])
	var np := RoadTraffic.lane_point(pts, float(v["dist"]), bool(v["fwd"]), RoadTraffic.LANE + RoadTraffic.lane_shift(plan, trip))
	body.position = (np["pos"] as Vector2) + (v["shove"] as Vector2)
	body.rotation = lerp_angle(body.rotation, float(np["heading"]) + RoadTraffic.lane_yaw(plan, trip), clampf(delta * 6.0, 0.0, 1.0))
	v["signal"] = 2 if float(v["stall"]) > 0.0 else RoadTraffic.pass_signal(plan, trip)
	var braking := target < float(v["speed"]) - 2.0 or (float(v["speed"]) < 3.0 and target < 3.0)
	dress_car(v, float(v["speed"]), delta, braking, night, float(v["honk_t"]) > 0.0 or float(v["stall"]) > 0.0)
	if RoadTraffic.should_despawn(body.position.distance_to(player.position), float(v["dist"]), len):
		body.queue_free()
		cars.erase(v)

func _step_hiker(h: Dictionary, delta: float) -> void:
	var body: Node2D = h["node"]
	var pts: PackedVector2Array = roads[int(h["road"])]
	var len := RoadTraffic.length(pts)
	var sign_ := 1.0 if bool(h["fwd"]) else -1.0
	var wait := float(h["wait"]) if h.has("wait") else 0.0
	var before := body.position
	var dive := CarDodge.drive(h, body, h["sprite"], car, _verge_free, delta)   # jumps clear of your car
	if dive["busy"]:
		h["off"] = body.position - (RoadTraffic.lane_point(pts, float(h["dist"]), bool(h["fwd"]), RoadTraffic.VERGE)["pos"] as Vector2)
		(h["sprite"] as Sprite2D).frame = NpcLook.frame(h["outfit"], h["face"], 0)
		return
	if player.position.distance_to(body.position) < 22.0:
		wait = 0.5   # stops to let you by
	if wait > 0.0:
		h["wait"] = wait - delta
	else:
		h["dist"] = float(h["dist"]) + sign_ * float(h["speed"]) * delta
	var lp := RoadTraffic.lane_point(pts, float(h["dist"]), bool(h["fwd"]), RoadTraffic.VERGE)
	var off: Vector2 = h.get("off", Vector2.ZERO)
	off = off.move_toward(Vector2.ZERO, float(h["speed"]) * delta)   # strolls back to the verge after a dive
	h["off"] = off
	body.position = (lp["pos"] as Vector2) + off
	h["face"] = NpcSchedule.facing_of(body.position - before, int(h["face"]))
	var moving := body.position.distance_to(before) > 0.01
	h["t"] = float(h["t"]) + (delta if moving else 0.0)
	(h["sprite"] as Sprite2D).frame = NpcLook.frame(h["outfit"], h["face"], PlayerMath.walk_frame_hd(float(h["t"]) * 0.8, true) if moving else 0)
	if body.position.distance_to(player.position) > RoadTraffic.DESPAWN or float(h["dist"]) < -40.0 or float(h["dist"]) > len + 40.0 or not _allowed(body.position) or hikers.size() > RoadTraffic.hiker_target(_hour()) + 1:
		body.queue_free()
		hikers.erase(h)

func _verge_free(p: Vector2) -> bool:
	if world == null or not "gen" in world:
		return true
	var c := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
	var g = world.gen
	return g.sdf_at(c.x, c.y) >= 0.5 and not (c in g.trees) and not (c in g.rocks) and not (c in g.bushes) and not GameState.nodes.is_solid(c) and not (GameState.build.placed.has(c) and GameState.build.defs[GameState.build.placed[c]].solid)

func clear() -> void:
	for v in cars:
		(v["node"] as Node2D).queue_free()
	for h in hikers:
		(h["node"] as Node2D).queue_free()
	cars.clear()
	hikers.clear()

func debug_text() -> String:
	var out := ""
	for v in cars:
		var b: Node2D = v["node"]
		out += "car r%d d%.0f fwd%s sp%.0f blk%.1f pos%s\n" % [v["road"], v["dist"], v["fwd"], v["speed"], v["blocked"], b.position]
	return out
