extends BaseTest

const HOME := "city_house1"   # worker Mr. Okafor, homebody Mrs. Okafor, kid Ife

func _day(d: int) -> void:
	Household.today = d

func test_nobody_up_means_no_knock() -> void:
	_day(1)
	check(not DoorVisit.can_knock(HOME, 2.0), "all asleep")
	check(DoorVisit.answerer(HOME, 2.0, [], [], 0).is_empty())
	check("asleep" in DoorVisit.no_answer(HOME, 2.0))
	check(DoorVisit.can_knock(HOME, 12.0), "the homebody is in at noon")
	check_eq(DoorVisit.answerer(HOME, 12.0, [], [], 5)["name"], "Mrs. Okafor")

func test_who_answers() -> void:
	_day(1)
	check_eq(DoorVisit.answerer(HOME, 19.0, ["Ife Okafor"], [], 0)["name"], "Ife Okafor", "a waiting order comes first")
	check_eq(DoorVisit.answerer(HOME, 19.0, [], ["Mr. Okafor", "Ife Okafor"], 0)["name"], "Mrs. Okafor", "then someone not greeted")
	var seen := {}
	var all := ["Mr. Okafor", "Mrs. Okafor", "Ife Okafor"]
	for turn in 3:
		seen[DoorVisit.answerer(HOME, 19.0, [], all, turn)["name"]] = true
	check_eq(seen.size(), 3, "after that they take turns")
	check_eq(DoorVisit.answerer(HOME, 19.0, ["Dev Rao"], [], 0)["name"], "Mr. Okafor", "another house's order changes nothing")

func test_visit_timeline() -> void:
	var v := DoorVisit.begin("homebody")
	check_eq(v["phase"], "wait")
	v = DoorVisit.tick(v, 1.0, 20.0)
	check_eq(v["phase"], "wait", "an older resident takes a moment")
	v = DoorVisit.tick(v, 0.5, 20.0)
	check_eq(v["phase"], "step")
	v = DoorVisit.tick(v, 0.1, 20.0)
	check(float(v["alpha"]) > 0.0 and float(v["alpha"]) < 1.0, "fades into the doorway")
	v = DoorVisit.tick(v, 1.0, 20.0)
	check_eq(v["alpha"], 1.0)
	v = DoorVisit.tick(v, DoorVisit.STAY - 3.0, 20.0)
	v = DoorVisit.chat(v)
	check(float(v["t"]) >= DoorVisit.TALK_EXTRA, "a chat keeps them there")
	v = DoorVisit.tick(v, DoorVisit.TALK_EXTRA + 0.1, 20.0)
	check_eq(v["phase"], "done")

func test_walking_off() -> void:
	var v := DoorVisit.tick(DoorVisit.begin("kid"), 0.1, DoorVisit.LEAVE_DIST + 1.0)
	check_eq(v["phase"], "done", "gone before the door opens")
	v = DoorVisit.tick(DoorVisit.begin("kid"), 1.0, 10.0)
	v = DoorVisit.tick(v, 1.0, 10.0)
	v = DoorVisit.tick(v, 0.1, DoorVisit.LEAVE_DIST + 1.0)
	check(float(v["t"]) <= DoorVisit.FADE, "they head back in")
	v = DoorVisit.tick(v, DoorVisit.FADE, DoorVisit.LEAVE_DIST + 1.0)
	check_eq(v["phase"], "done")

func test_invites_and_prompt() -> void:
	check(not DoorVisit.invites(1, false))
	check(DoorVisit.invites(2, false))
	check(not DoorVisit.invites(8, true), "never with a grudge")
	var p := DoorVisit.prompt("{interact}: Pick lock Townhouse 2 (45%) - lights on", "Townhouse 2")
	check_eq(p, "{interact}: Knock at Townhouse 2   {sneak}+{interact}: Pick lock (45%)")
	check_eq(DoorVisit.prompt("Townhouse 2: nothing left", "Townhouse 2"), "{interact}: Knock at Townhouse 2")
	check(not "{" in KeyBinds.fill(p), "both key tokens fill in")

func test_there_is_a_knock_sound() -> void:
	check("knock" in SfxSynth.NAMES)
