class_name CityTrafficView
extends Node2D
## Moving cars in the Port Halden streets (rules and simulation in CityTraffic). Cars wait at zebras for anyone
## on foot, take turns at the crossroads, stop and honk for whatever is in their lane and are solid to crash into.

const SPAWN_MIN := 430.0    # px from the player: mid-route cars appear out of sight
const GIVE_UP := 25.0       # s stood still far from the player before a car quietly leaves (a parked car in its lane)
const HONK_EVERY := 4.5

var sim := CityTraffic.new()
var world: Node2D
var player: Node2D
var car: Node2D
var folk: CityFolkView
var commute: CommuteView
var road: RoadTrafficView   # shares night/rain/fog and its cars count as obstacles
var cars: Dictionary = {}   # sim car id -> look {node, sprite, style, light, tail, honk, honk_t, shove, last}
var rng := RandomNumberGenerator.new()
var spawn_cd := 0.0
var spawn_min := SPAWN_MIN   # --citytraffic-demo pulls this in
var parked_cb := Callable()  # -> positions of the cars parked at the kerbs (they block the way round)
var passes := 0              # how many times a driver has pulled out round a vehicle left in the lane
var frozen := false          # QA: hold the scene
var honks := 0
var _serial := 100
var _was_active := false

func setup(w: Node2D, p: Node2D, c: Node2D, r: RoadTrafficView) -> void:
	world = w
	player = p
	car = c
	road = r
	rng.seed = 5190

func positions() -> Array:
	var out: Array = []
	for c in sim.cars:
		out.append(c["pos"])
	return out

func _people() -> Array:
	var out: Array = [player.position]
	if folk != null:
		for w in folk.walkers:
			out.append((w["node"] as Node2D).position)
	if commute != null:
		for k in commute.bodies:
			out.append((commute.bodies[k]["node"] as Node2D).position)
	return out

func _obstacles() -> Array:
	var out: Array = []
	if car != null:
		out.append(car.position)
	if road != null:
		for v in road.cars:
			out.append((v["node"] as Node2D).position)
	return out

func _process(delta: float) -> void:
	if player == null:
		return
	var pc := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	if not CityFolk.active(pc):
		clear()
		return
	var hour := NpcSchedule.hour_of(GameState.clock.minutes)
	if not _was_active:
		_was_active = true
		for i in 40:
			if sim.cars.size() >= CityTraffic.target_count(hour):
				break
			_try_spawn()
	spawn_cd -= delta
	if spawn_cd <= 0.0 and not frozen:
		spawn_cd = 0.9
		if sim.cars.size() < CityTraffic.target_count(hour):
			_try_spawn()
	if frozen:
		return
	var weather := RoadTraffic.weather_cruise(1.0, road.rain, road.fog) if road != null else 1.0
	_crashes()
	var was_passing := _passing()
	for gone in sim.step(delta, _people(), _obstacles(), weather, parked_cb.call() if parked_cb.is_valid() else []):
		_drop(int(gone["id"]))
	passes += maxi(0, _passing() - was_passing)
	for c in sim.cars.duplicate():
		_show(c, delta)

func _passing() -> int:
	var n := 0
	for c in sim.cars:
		if not (c["pass"] as Dictionary).is_empty():
			n += 1
	return n

func _try_spawn() -> void:
	var ri := rng.randi() % sim.routes.size()
	var s := rng.randf() * float(sim.routes[ri]["len"]) * 0.85
	var at: Vector2 = sim.pose(ri, s)["pos"]
	if at.distance_to(player.position) < spawn_min:
		return
	place(ri, s, _people() + _obstacles())

## Puts one car on route `ri` at distance s (unless something in `avoid` is too close).
func place(ri: int, s: float, avoid: Array = []) -> void:
	var style := VehicleStyles.style_for(_serial + 1)
	var cruise := RoadTraffic.cruise_speed(_serial + 1) * 0.85 * float(VehicleStyles.stats(style)["cruise"])
	var c := sim.spawn(_serial + 1, ri, s, cruise, style, avoid)
	if c.is_empty():
		return
	_serial += 1
	var v := RoadTrafficView.make_car(_serial, c["pos"], float(c["heading"]))
	v.merge({"honk_t": 0.0, "shove": Vector2.ZERO, "last": float(c["speed"])})
	world.add_child(v["node"])
	(v["sprite"] as CarSprite).settle(Vector2.from_angle(float(c["heading"])) * float(c["speed"]))
	cars[_serial] = v
	_show(c, 0.0)

func _crashes() -> void:
	if car == null:
		return
	var vel: Vector2 = car.get("vel")
	if vel.length() <= 45.0:
		return
	for c in sim.cars:
		var v: Dictionary = cars[c["id"]]
		var body: Node2D = v["node"]
		if float(c["stall"]) <= 0.0 and CarBody.touching(car.position, car.get("heading"), body.position, body.rotation, 3.0, VehicleStyles.extra_len(v["style"])):
			var hit := RoadTraffic.hit_response(vel.length(), body.position - car.position)
			RoadTrafficView.knock(v, body.position - car.position, vel.length())   # run 112: a dent where you hit it
			c["stall"] = hit["stall"]
			v["shove"] = hit["shove"]

func _show(c: Dictionary, delta: float) -> void:
	var v: Dictionary = cars[c["id"]]
	var body: Node2D = v["node"]
	v["shove"] = RoadTraffic.shove_decay(v["shove"], delta)
	body.position = (c["pos"] as Vector2) + (v["shove"] as Vector2)
	body.rotation = float(c["heading"])
	body.modulate.a = CityTraffic.fade(float(c["s"]), float(sim.routes[int(c["route"])]["len"]))
	var speed: float = c["speed"]
	var braking := speed < float(v["last"]) - 0.3 or speed < 3.0
	v["last"] = speed
	# drivers only lean on the horn when something is in their way, not at a zebra or the crossroads
	var blocked_by := String(c["why"])
	v["honk_t"] = float(v["honk_t"]) - delta
	if (blocked_by == "car" or blocked_by == "person") and RoadTraffic.honks(float(c["blocked"])) and float(v["honk_t"]) <= 1.2 - HONK_EVERY:
		v["honk_t"] = 1.2
		honks += 1
	var stalled := float(c["stall"]) > 0.0
	(v["honk"] as Label).text = "!!" if stalled else "BEEP!"
	v["signal"] = 2 if stalled else CityTraffic.pass_signal(c["pass"], float(c["s"]))
	RoadTrafficView.dress_car(v, speed, delta, braking, road.night if road != null else 0.0, stalled or (float(v["honk_t"]) > 0.0 and float(c["blocked"]) > 0.0))
	if float(c["blocked"]) > GIVE_UP and body.position.distance_to(player.position) > SPAWN_MIN:
		sim.remove(c)
		_drop(int(c["id"]))

func _drop(id: int) -> void:
	if cars.has(id):
		(cars[id]["node"] as Node2D).queue_free()
		cars.erase(id)

func clear() -> void:
	_was_active = false
	if sim.cars.is_empty() and cars.is_empty():
		return
	for id in cars.keys():
		_drop(id)
	sim.cars.clear()
	sim.holder.clear()

func debug_text() -> String:
	var out := "city cars %d honks %d passes %d\n" % [sim.cars.size(), honks, passes]
	for c in sim.cars:
		out += "  %s s%.0f sp%.0f %s blk%.1f pos%s\n" % [sim.routes[int(c["route"])]["id"], c["s"], c["speed"], c["why"], c["blocked"], (c["pos"] as Vector2).round()]
	return out
