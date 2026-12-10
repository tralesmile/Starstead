class_name CarTheftView
extends Node2D
## Parked cars along the Port Halden kerbs (CarTheft.slots) and the steal/sell flow for your own CarView.
## Hot-wire a parked car with E: the car you drive becomes that car (your own is parked safely and comes back
## when you sell the hot one at the garage chop shop). Taken cars stay gone for the rest of the day.
## Officers recognise a hot car you drive unless the dealer's fake plates are on it (HotPlates).

signal toast(msg: String)
signal crime(kind: String, at: Vector2)

var car: CarView
var player: Player
var police: PoliceView
var folk: CityFolkView        # its beat cops can read your plates too
var _look := 0.0
var _glanced := false         # the "plates passed" line shows once per hot car
var slots: Array = []
var taken: Array = []
var hot := {}                 # the slot being driven ("" id when none)
var own_pos := Vector2.ZERO
var own_heading := 0.0
var own_paint := 0
var _nodes := {}
var day := -1

func refresh(new_day: int) -> void:
	if new_day == day:
		return
	day = new_day
	taken.clear()
	_build()

func _build() -> void:
	for n in _nodes.values():
		(n as Node).queue_free()
	_nodes.clear()
	slots = CarTheft.slots(day)
	for s in slots:
		var n := StaticBody2D.new()
		n.position = (Vector2(s["cell"]) + Vector2(0.5, 0.5)) * 32.0
		n.rotation = float(s["heading"])
		var sp := CarSprite.new()
		sp.set_style(s["style"])
		sp.set_paint(_slot_color(s) * Color(0.92, 0.92, 0.92))
		n.add_child(sp)
		var cs := CollisionShape2D.new()
		var rs := RectangleShape2D.new()
		rs.size = VehicleStyles.stats(s["style"])["box"]
		cs.shape = rs
		n.add_child(cs)
		n.set_meta("shape", cs)
		n.visible = false
		add_child(n)
		_nodes[s["id"]] = n

func _process(d: float) -> void:
	if player == null:
		return
	_plates(d)
	for s in slots:
		var n: Node2D = _nodes[s["id"]]
		n.visible = not taken.has(s["id"]) and n.position.distance_squared_to(player.position) < 900.0 * 900.0

func _officers() -> Array:
	var out: Array = []
	if folk != null:
		for w in folk.walkers:
			if bool(w["cop"]) and not folk._down(w):
				out.append((w["node"] as Node2D).position)
	for c in police.cops:
		if police.combat == null or not police.combat.is_down(c):
			out.append((c as Node2D).position)
	return out

func _plates(d: float) -> void:
	if hot.is_empty() and GameState.plates_fitted:   # the hot car is not saved: after a load the plates are back in the bag
		if DealerModel.give(GameState.bag, HotPlates.ID, 1):
			GameState.plates_fitted = false
	var driving_hot := not hot.is_empty() and car.driving
	if HotPlates.should_fit(driving_hot, GameState.plates_fitted, GameState.bag.count(HotPlates.ID)):
		GameState.bag.remove(HotPlates.ID, 1)
		GameState.plates_fitted = true
		toast.emit("You screw the fake plates on. The police will not know this car")
	if police == null:
		return
	police.watched = false
	if not driving_hot or not police.is_processing():
		_look = 0.0
		return
	var near := HotPlates.officer_near(_officers(), car.position, [] if police.smoke == null else police.smoke.circles())
	if near and GameState.plates_fitted and not _glanced:
		_glanced = true
		toast.emit("An officer glances at your plates and looks away")
	var was := _look
	var r := HotPlates.tick(_look, d, driving_hot, GameState.plates_fitted, near, police.heat)
	_look = r["look"]
	police.watched = r["known"]
	if bool(r["known"]) and was < HotPlates.NOTICE:
		toast.emit("An officer recognises this stolen car!")
	if float(r["add"]) > 0.0:
		police.add_heat(r["add"])

func plate_tag() -> String:
	## Appended to the driving prompt.
	if hot.is_empty():
		return ""
	return "  - fake plates on" if GameState.plates_fitted else "  - HOT car"

func parked_positions() -> Array:
	var out: Array = []
	for s in slots:
		if not taken.has(s["id"]):
			out.append((_nodes[s["id"]] as Node2D).position)
	return out

func car_rects() -> Array:
	## Footprints people on foot walk round (FolkCars): every parked car, and yours while it stands still.
	var out: Array = []
	for s in slots:
		if not taken.has(s["id"]):
			out.append(FolkCars.footprint((_nodes[s["id"]] as Node2D).position, float(s["heading"])))
	if car != null and car.vel.length() < FolkCars.STILL:
		out.append(FolkCars.footprint(car.position, car.heading))
	return out

func near_slot() -> Dictionary:
	if car.driving or player == null or not hot.is_empty():
		return {}
	return CarTheft.nearest(slots, player.position, taken)

func prompt() -> String:
	var s := near_slot()
	if s.is_empty():
		return ""
	return "{interact}: Hot-wire the %s car (%d%%)" % [String(s["lock"]), int(100.0 * CarTheft.hotwire_chance(GameState.rep_street / 5, String(s["lock"])))]

## Returns true when the key press was used up.
func try_steal(crowd: int, hour: float) -> bool:
	var s := near_slot()
	if s.is_empty():
		return false
	var lvl: int = GameState.rep_street / 5
	var r := CarTheft.attempt(lvl, String(s["lock"]), randf(), randf())
	var at: Vector2 = (Vector2(s["cell"]) + Vector2(0.5, 0.5)) * 32.0
	if bool(r["alarm"]):
		toast.emit("The alarm shrieks!")
		crime.emit("theft", at)
	if not bool(r["ok"]):
		toast.emit("The wires won't take. Try again" if not bool(r["alarm"]) else "The wires won't take, and the alarm shrieks!")
		return true
	taken.append(s["id"])
	_remove_parked(String(s["id"]))
	hot = s
	GameState.plates_fitted = false
	_look = 0.0
	_glanced = false
	own_pos = car.position
	own_heading = car.heading
	own_paint = GameState.car_paint
	car.position = at
	car.heading = float(s["heading"])
	car.vel = Vector2.ZERO
	car.rotation = car.heading
	car.borrowed = true
	car.sprite.set_kits([])
	car.sprite.set_style(s["style"])   # looks and bounces like what you took; it drives like any car
	car.sprite.set_paint(_slot_color(s))
	car.sprite.settle()
	car.enter()
	GameState.rep_street += 2
	GameState.rep_honest = maxi(0, GameState.rep_honest - 2)
	GameState.stats["cars_stolen"] = int(GameState.stats.get("cars_stolen", 0)) + 1
	if CarTheft.owner_sees(crowd, hour, randf()):
		crime.emit("car_theft", at)
	else:
		toast.emit("Engine sparks to life, nobody saw")
	return true

func _slot_color(s: Dictionary) -> Color:
	return VehicleStyles.body_color(s["style"], GarageModel.PAINTS[int(s["paint"])]["color"], int(s["cell"].x) * 7 + int(s["cell"].y))

func _remove_parked(id: String) -> void:
	## A taken car is gone: hidden AND no longer solid (it used to stay as an invisible wall under your wheels).
	var n: Node2D = _nodes[id]
	n.visible = false
	(n.get_meta("shape") as CollisionShape2D).disabled = true

func can_sell() -> bool:
	return not hot.is_empty() and car.driving

## Booked: the stolen car goes back to its owner and yours waits where you left it. True when there was one.
func impound() -> bool:
	if hot.is_empty():
		return false
	GameState.plates_fitted = false
	police.watched = false
	_give_back()
	return true

func _give_back() -> void:
	car.position = own_pos
	car.heading = own_heading
	car.rotation = own_heading
	car.health = VehicleMath.HEALTH_MAX
	car.dents.clear()
	car.borrowed = false
	car.sprite.set_style(VehicleStyles.SEDAN)
	car.sprite.set_paint(GarageModel.PAINTS[own_paint]["color"])
	car.sprite.settle()
	hot = {}

## Chop shop: pay out, give your own car back and put the player on foot at the garage.
func sell() -> int:
	var plated: bool = GameState.plates_fitted
	var price := HotPlates.chop_price(CarTheft.chop_price(int(hot["value"]), car.health / VehicleMath.HEALTH_MAX), plated)
	GameState.plates_fitted = false   # the plates stay on the car you sold
	GameState.money += price
	GameState.stats["cars_chopped"] = int(GameState.stats.get("cars_chopped", 0)) + 1
	car.vel = Vector2.ZERO
	car.driving = false
	car.remove_collision_exception_with(player)
	player.remove_collision_exception_with(car)
	player.sprite.visible = true
	player.set_physics_process(true)
	player.position = car.position + Vector2(0, 40)
	_give_back()
	toast.emit("The chop shop pays $%d%s. Your own car is waiting where you left it." % [price, " (extra for the plates)" if plated else ""])
	return price
