extends BaseTest
## Player-visible text must follow the rebound keys: tokens like {interact}, filled by KeyBinds.fill().

## Developer-only scripts, the binding rules themselves, and scripts whose default-key text goes through KeyBinds.adopt().
const SKIP := ["demo_flags.gd", "input_check.gd", "key_binds.gd", "car_view.gd", "car_theft_view.gd", "commute_view.gd", "city_folk.gd"]
## Ways a default key of a rebindable action has been spelled out in text.
const HARDCODED := [
	"(?<![\\w{])E(?=: | / | to | at | exit| off| buy| confirm| skip| hops|\\))",
	"(?<![\\w{])F(?= / Click| handbrake| place)",
	"(?i:\\b(hold|press)) (E|F|C|M|J|K|Tab|Shift)\\b",
	"Click / F\\b",
	"\\((C|M|J|K|Tab|Shift)\\)",
	"(?<![\\w{])(C|J|K|M)(?= / Esc| or Esc)",
	"(?<![\\w{])J: ",
	"(?<![\\w{])M map\\b",
	"(craft it:|with) C\\b",
	"(?<![\\w{])Tab(?!\\w)",
	"(?<![\\w+{])Shift(: brake| brakes)",
	"WASD|W/S\\b|A/D\\b|(?<![\\w{])[AD]: |S:? brake",
]

func _bad(text: String) -> String:
	for p in HARDCODED:
		var m := RegEx.create_from_string(p).search(text)
		if m != null:
			return m.get_string()
	return ""

func _swapped() -> Dictionary:
	var c := KeyBinds.defaults()
	for pair in [["interact", KEY_V], ["use_tool", KEY_U], ["craft", KEY_O], ["map", KEY_Y], ["journal", KEY_Z], ["quests", KEY_BRACKETLEFT], ["inventory", KEY_BRACKETRIGHT], ["sprint", KEY_CTRL]]:
		c = KeyBinds.rebind(c, pair[0], pair[1])["binds"]
	return c

## [file, literal] for every string in the player-visible scripts and data files.
func _literals() -> Array:
	var out := []
	var quoted := RegEx.create_from_string("\"(?:\\\\.|[^\"\\\\])*\"")
	for dir in ["res://scripts", "res://data"]:
		for file in DirAccess.get_files_at(dir):
			if file in SKIP or not (file.ends_with(".gd") or file.ends_with(".json")):
				continue
			for line in FileAccess.get_file_as_string(dir + "/" + file).split("\n"):
				if line.strip_edges().begins_with("#"):
					continue
				for m in quoted.search_all(line):
					out.append([file, m.get_string()])
	return out

func test_fill_names_every_action_and_is_safe_to_repeat() -> void:
	KeyBinds.apply(KeyBinds.defaults())
	check_eq(KeyBinds.fill("{interact} {use_tool} {inventory} {craft} {map} {journal} {quests} {sprint} {sneak}"), "E F Tab C M J K Shift Ctrl")
	check_eq(KeyBinds.fill("{move}: {move_up}{move_left}{move_down}{move_right}"), "WASD: WASD")
	check_eq(KeyBinds.fill("{unknown} E.'"), "{unknown} E.'")
	var c: Dictionary = KeyBinds.rebind(KeyBinds.defaults(), "interact", KEY_F)["binds"]   # E and F swap
	KeyBinds.apply(c)
	var once := KeyBinds.fill("{interact}: go, {use_tool}: dig")
	check_eq(once, "F: go, E: dig")
	check_eq(KeyBinds.fill(once), once, "a second pass changes nothing")
	KeyBinds.apply(KeyBinds.defaults())

func test_goals_story_and_hints_follow_the_keys() -> void:
	KeyBinds.apply(_swapped())
	check(GoalText.current(5, 5, 1, 0, false, 0, "", false).contains("press O to craft"))
	check(GoalText.current(5, 5, 1, 0, false).ends_with("bed (V)"))
	check_eq(HintModel.for_context({"ripe_name": "turnip"}), "V: Harvest turnip")
	check(HintModel.for_context({"water": true, "has_rod": false}).contains("(O)"))
	check(HintModel.for_context({"weed": true, "held": "scythe"}).begins_with("U / Click"))
	check(HintModel.for_context({"drop_name": "log", "bag_full": true}).contains("(])"))
	var story := StoryModel.new(DataDB.load_json("story"))
	var log := "\n".join(story.log_lines(0))
	check(log.contains("press Z at a workplace") and not log.contains("{"), log)
	for q in story.quests:
		for s in q["steps"]:
			if String(s["text"]).contains("{journal}"):
				check(StoryModel.new({"quests": [{"title": "t", "steps": [s]}]}).goal_text().contains("press Z"))
	var rooms: Dictionary = DataDB.load_json("rooms")
	for id in rooms:
		check(KeyBinds.fill(String(rooms[id]["use"])).begins_with("V at "), id)
	KeyBinds.apply(KeyBinds.defaults())

func test_adopt_converts_text_from_scripts_that_spell_default_keys() -> void:
	KeyBinds.apply(_swapped())
	check_eq(KeyBinds.adopt("E: Greet Ana"), "V: Greet Ana")
	check_eq(KeyBinds.adopt("Driving: arrows steer, F handbrake, E exit. Fuel 90%"), "Driving: arrows steer, U handbrake, V exit. Fuel 90%")
	check_eq(KeyBinds.adopt("E: Enter Halden Bank", false), "{interact}: Enter Halden Bank")
	check_eq(KeyBinds.adopt(""), "")
	KeyBinds.apply(KeyBinds.defaults())

func test_tokens_are_all_known() -> void:
	var token := RegEx.create_from_string("\\{[a-z_]+\\}")
	var known := ["{move}"]
	for row in KeyBinds.LIST:
		known.append("{%s}" % row[0])
	for pair in _literals():
		for m in token.search_all(pair[1]):
			check(m.get_string() in known, "%s: %s" % pair)

func test_no_default_key_is_spelled_out_in_player_text() -> void:
	for sample in ["E: Drive", "sleep (E)", "Hold F to cast", "press C to craft", "BITE!  Click / F", "(Tab)", "J or Esc to close", "(M map)", "Shift: brake", "W/S move  E buy", "A: move in", "E at the bed"]:
		check(_bad(sample) != "", "the guard misses " + sample)
	for ok in ["{interact}: Drive", "Shift+{interact}: upgrade", "Shift+click", "S: sort   X: trash", "R: start race (L: change)", "grandmother? 'E.'"]:
		check_eq(_bad(ok), "", ok)
	var seen := _literals()
	check(seen.size() > 1000, "the scan reads the sources")
	for pair in seen:
		check_eq(_bad(pair[1]), "", "%s: %s" % pair)
