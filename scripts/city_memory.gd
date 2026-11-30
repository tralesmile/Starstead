class_name CityMemory
extends RefCounted
## The city remembers (pure, saved): near misses with your car add up to a reckless-driving report, and named
## residents you scared or who saw a crime bring it up when you greet them, for a few days.

const WINDOW_MIN := 90.0         # game minutes in which near misses add up
const REPORT_AT := 3             # this many near misses and somebody rings the police
const REPORT_HEAT := 15.0
const SCARE_DAYS := 1            # today and tomorrow
const SAW_DAYS := 3

var misses: Array = []           # absolute game minutes of recent near misses
var scared: Dictionary = {}      # resident name -> day they had to jump
var saw: Dictionary = {}         # resident name -> {day, kind}

static func stamp(day: int, minutes: float) -> float:
	return day * float(GameClock.DAY_LENGTH_MIN) + minutes

func near_miss(day: int, minutes: float, who: String = "") -> bool:
	## True when this miss is the one that gets reported (the count then starts again).
	if who != "":
		scared[who] = day
	var now := stamp(day, minutes)
	misses = misses.filter(func(m): return now - float(m) <= WINDOW_MIN)
	misses.append(now)
	if misses.size() >= REPORT_AT:
		misses.clear()
		return true
	return false

func witness(who: String, kind: String, day: int) -> void:
	saw[who] = {"day": day, "kind": kind}

static func crime_words(kind: String) -> String:
	return String({"theft": "help yourself to something that wasn't yours", "assault": "hit somebody", "car_theft": "take that car",
		"hit_and_run": "crash and drive on", "robbery": "break in", "smuggling": "move those crates"}.get(kind, "do that"))

func forgive(who: String) -> bool:
	## A welcome present: they let go of the scare and what they saw. True when there was something to let go of.
	var had := scared.erase(who)
	return saw.erase(who) or had

func remark(who: String, day: int) -> String:
	## What `who` says instead of the usual hello, or "" when they hold nothing against you.
	if saw.has(who) and day - int(saw[who]["day"]) <= SAW_DAYS:
		var when := "today" if int(saw[who]["day"]) == day else "the other day"
		return "%s: I saw you %s %s. I'm keeping my distance." % [Commute.title(who), crime_words(String(saw[who]["kind"])), when]
	if scared.has(who) and day - int(scared[who]) <= SCARE_DAYS:
		return "%s: You nearly ran me over! Slow down in town." % Commute.title(who)
	return ""

func to_dict() -> Dictionary:
	return {"misses": misses.duplicate(), "scared": scared.duplicate(), "saw": saw.duplicate(true)}

func from_dict(d: Dictionary) -> void:
	misses = []
	for m in d.get("misses", []):
		misses.append(float(m))
	scared = {}
	for k in d.get("scared", {}):
		scared[String(k)] = int(d["scared"][k])
	saw = {}
	for k in d.get("saw", {}):
		saw[String(k)] = {"day": int(d["saw"][k].get("day", 0)), "kind": String(d["saw"][k].get("kind", ""))}
