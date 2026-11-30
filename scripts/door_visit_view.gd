class_name DoorVisitView
extends Node
## Knock at a home door and whoever is in and awake comes out onto the step (rules in DoorVisit). Talk to them there:
## hello, presents and job hand-ins all work as in the street. Friends ask you in for the rest of the day.

signal message(text: String)
signal sound(name: String)

var gifts: GiftView
var world: Node2D
var player: Node2D
var grudge_cb: Callable    # (home id) -> true when that house remembers a robbery
var hour_cb: Callable      # () -> hour of day
var home := ""             # the door being answered ("" = nobody)
var who := ""
var visit: Dictionary = {}
var node: Node2D
var outfit := 0
var turn := 0
var invited: Dictionary = {}   # home id -> day you were asked in

func setup(w: Node2D, p: Node2D) -> DoorVisitView:
	world = w
	player = p
	return self

static func step_pos(door: Vector2i) -> Vector2:
	return (Vector2(door) + Vector2(0.5, 0.5)) * 32.0 + Vector2(0, 14)

func _hour() -> float:
	return float(hour_cb.call()) if hour_cb.is_valid() else 12.0

func _grudge(id: String) -> bool:
	return grudge_cb.is_valid() and bool(grudge_cb.call(id))

func is_guest(id: String) -> bool:
	return int(invited.get(id, -1)) == GameState.clock.day and not _grudge(id)

## The invitation is withdrawn (you went through their drawers).
func uninvite(id: String) -> void:
	invited.erase(id)

## The door prompt for a home: knock when someone is up, walk in when invited, else the burglar's prompt.
func door_prompt(b: Dictionary, pick: String) -> String:
	var id := String(b["id"])
	if Household.members(id).is_empty():
		return pick
	if is_guest(id) and home != id:
		return "{interact}: Go into %s (you're invited)" % b["name"]
	if home == id:
		return "Waiting at the door..." if visit.get("phase", "") == "wait" else pick
	return DoorVisit.prompt(pick, String(b["name"])) if DoorVisit.can_knock(id, _hour()) else pick

## E on a home door. True when it was a knock (the caller then does nothing else). Sneaking means you mean to pick it.
func knock(b: Dictionary, sneaking: bool) -> bool:
	var id := String(b["id"])
	if sneaking or Household.members(id).is_empty() or not DoorVisit.can_knock(id, _hour()):
		return false
	if home == id:
		return true   # already on their way
	_clear()
	var day: int = GameState.clock.day
	var waiting: Array = []
	var greeted: Array = []
	for m in Household.members(id):
		var name := String(m["name"])
		if GameState.requests.deliverable(name, day, GameState.bag) >= 0:
			waiting.append(name)
		if GameState.friendship.greeted_today(name, day):
			greeted.append(name)
	var m := DoorVisit.answerer(id, _hour(), waiting, greeted, turn)
	turn += 1
	home = id
	who = String(m["name"])
	outfit = NpcLook.outfit_of(String(m["outfit"]))
	visit = DoorVisit.begin(String(m["routine"]))
	visit["door"] = b["door"]
	sound.emit("knock")
	message.emit("Knock, knock, knock...")
	return true

func _process(delta: float) -> void:
	if home == "":
		return
	if gifts != null and gifts.visible:
		return   # they wait while you choose
	var at := step_pos(visit["door"])
	var was := String(visit["phase"])
	var next := DoorVisit.tick(visit, delta, player.position.distance_to(at))
	next["door"] = visit["door"]
	visit = next
	if was == "wait" and visit["phase"] == "step":
		_open()
	if home == "":
		return
	if node != null:
		node.modulate.a = float(visit["alpha"])
	if visit["phase"] == "done":
		if node != null and player.position.distance_to(at) <= DoorVisit.LEAVE_DIST:
			message.emit(DoorVisit.goodbye(who, is_guest(home)))
		if node != null:
			sound.emit("door_close")
		_clear()

func _open() -> void:
	if _grudge(home):
		message.emit(DoorVisit.through_the_door(who))
		_clear()
		return
	sound.emit("door_open")
	node = Node2D.new()
	node.position = step_pos(visit["door"])
	var sh := World.make_shadow(20)
	sh.scale = Vector2(0.6, 0.7)
	node.add_child(sh)
	var s := NpcLook.make_sprite(outfit)
	if who == "Ife Okafor":
		s.scale = Vector2(0.8, 0.8)
	s.frame = NpcLook.frame(outfit, PlayerMath.Facing.DOWN, 0)
	node.add_child(s)
	node.modulate.a = 0.0
	world.add_child(node)
	var day: int = GameState.clock.day
	var held := GameState.city_memory.remark(who, day)
	var line := held if held != "" else DoorVisit.hello(who, _hour())
	if DoorVisit.invites(GameState.friendship.hearts(who), false):
		invited[home] = day
	# a first hello or a finished job happens as they open up; presents wait for your E
	var first := not GameState.friendship.greeted_today(who, day) or GameState.requests.deliverable(who, day, GameState.bag) >= 0
	if gifts != null and first and Friendship.is_resident(who):
		gifts.meet(who, line, false)
	else:
		message.emit(line)

func _near() -> bool:
	return node != null and visit.get("phase", "") == "step" and player.position.distance_to(node.position) < DoorVisit.TALK_REACH

func prompt() -> String:
	if not _near():
		return ""
	return gifts.prompt_for(who, "Talk to") if gifts != null else "{interact}: Talk to %s" % who

## E with a resident standing on the step.
func talk() -> bool:
	if not _near():
		return false
	visit = DoorVisit.chat(visit).merged({"door": visit["door"]}, true)
	var line := "%s: %s" % [Commute.title(who), "It's lovely of you to call." if not is_guest(home) else "Go on in once I've shut the door."]
	if gifts != null and Friendship.is_resident(who):
		gifts.meet(who, line, false)
	else:
		message.emit(line)
	return true

func _clear() -> void:
	if node != null:
		node.queue_free()
	node = null
	home = ""
	who = ""
	visit = {}
