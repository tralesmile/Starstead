class_name DoorVisit
extends RefCounted
## Pure rules for knocking at a home door: who answers, how long they take, how long they stand on the step,
## and whether a friend asks you in. DoorVisitView draws it; Household says who is in and awake.

const STAY := 9.0          # s on the step before they say goodbye and go back in
const TALK_EXTRA := 6.0    # s a chat keeps them there (at least this long is left after you talk)
const LEAVE_DIST := 96.0   # px: walk this far off and they shut the door
const TALK_REACH := 56.0   # px
const FADE := 0.25         # s to step out of, or back into, the doorway
const INVITE_HEARTS := 2   # friends are asked in

## Seconds between the knock and the door opening: the kid runs, the old lady takes her time.
static func delay(routine: String) -> float:
	return float({"kid": 0.6, "homebody": 1.4, "nightowl": 1.7}.get(routine, 1.0))

## Can somebody come to this door now? Only when a resident is in and awake.
static func can_knock(home: String, hour: float) -> bool:
	return not Household.awake_home(home, hour).is_empty()

## Who comes to the door, or {} when nobody is up. First someone whose order you can fill, then someone you have not
## greeted today, and after that they take turns (`turn` counts your knocks).
static func answerer(home: String, hour: float, waiting: Array, greeted: Array, turn: int) -> Dictionary:
	var up := Household.awake_home(home, hour)
	if up.is_empty():
		return {}
	for pool in [up.filter(func(m): return m["name"] in waiting), up.filter(func(m): return Friendship.is_resident(m["name"]) and not (m["name"] in greeted))]:
		if not pool.is_empty():
			return pool[posmod(turn, pool.size())]
	return up[posmod(turn, up.size())]

static func no_answer(home: String, hour: float) -> String:
	if Household.nobody_home(home, hour):
		return "Knock, knock... nobody is home."
	return "Knock, knock... no answer. They must be asleep."

static func hello(who: String, hour: float) -> String:
	var line := "Oh, a visitor! Hello."
	if hour >= 21.0 or hour < 6.0:
		line = "A knock at this hour? Oh, it's you."
	elif hour < 11.0:
		line = "Morning! You're up and about early."
	elif hour >= 18.0:
		line = "Good evening! Nice of you to call."
	return "%s: %s" % [Commute.title(who), line]

static func through_the_door(who: String) -> String:
	return "%s (through the door): I know it was you in my house. Go away!" % Commute.title(who)

static func invites(hearts: int, grudge: bool) -> bool:
	return hearts >= INVITE_HEARTS and not grudge

static func goodbye(who: String, invited: bool) -> String:
	return "%s: %s" % [Commute.title(who), "Come in whenever you like today, it's open." if invited else "Take care now. Bye!"]

## One visit: {phase: wait|step|done, t: seconds left in the phase, alpha}. `dist` is how far you are from the step.
static func begin(routine: String) -> Dictionary:
	return {"phase": "wait", "t": delay(routine), "alpha": 0.0}

static func tick(v: Dictionary, dt: float, dist: float) -> Dictionary:
	var out := v.duplicate()
	out["t"] = float(v["t"]) - dt
	if out["phase"] == "wait":
		if dist > LEAVE_DIST:
			out["phase"] = "done"   # you left before they got there
		elif float(out["t"]) <= 0.0:
			out["phase"] = "step"
			out["t"] = STAY
	elif out["phase"] == "step":
		if dist > LEAVE_DIST:
			out["t"] = minf(float(out["t"]), FADE)
		out["alpha"] = clampf(minf(float(v["alpha"]) + dt / FADE, float(out["t"]) / FADE), 0.0, 1.0)
		if float(out["t"]) <= 0.0:
			out["phase"] = "done"
	return out

static func chat(v: Dictionary) -> Dictionary:
	var out := v.duplicate()
	if out["phase"] == "step":
		out["t"] = maxf(float(out["t"]), TALK_EXTRA)
	return out

## The door prompt for a home with someone up. `pick` is the burglar's prompt for the same door; it is kept short
## (the knock already says whose door and that the lights are on).
static func prompt(pick: String, door_name: String) -> String:
	var knock := "{interact}: Knock at %s" % door_name
	if not pick.begins_with("{interact}: "):
		return knock
	var tail := pick.trim_prefix("{interact}: ").replace(" " + door_name, "").replace(" - lights on", "")
	return "%s   {sneak}+{interact}: %s" % [knock, tail]
