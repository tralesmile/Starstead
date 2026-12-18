class_name DemoFlags
extends RefCounted
## Screenshot/QA helpers: command-line flags after `--` (see tools/check.sh and docs/RUNBOOK.md). Kept out of main.gd.
## `m` is the Main node. Flags: --plates-demo[=bare] --carwake-demo --car-demo [--reverse] --bumper-demo[=tail] --race-demo --hut-demo --blueprint-demo --build-demo --security-demo[=home|night|caught|robbed|drag] --palette-demo[=chip|recent] --enter-demo=KIND [--dry-demo] --homeup-demo[=1] --sports-demo=MODE --finale-demo[=launch|tin] --trade-demo[=halden|homestead|gull_isle|highlands][,done|,stand] --hoopmatch-demo[=lobby|result|world] --fish-demo --chop-demo
## --festkids-demo[=play|rest|eve] --farm-demo --fx-demo --journal-demo --pot-demo --chest-demo --garage-demo --rooms-demo[=shop|garage|missing|night|shoppers|crafts|kitchen|smithy] --cook-demo --bag-demo --levelup-demo --requests-demo
## --leaf-demo[=off|spring|summer|whirl|pine|gust] (the air by season, autumn by default; whirl raises a dust devil; pine stands among pines; autumn drops three acorns at your feet)
## --washing-demo[=rain] (at the farmhouse washing line on a blowy day)
## --pebble-demo (sprints along the nearest dirt stretch, kicking stones)
## --day=N --dodge-demo (walkers leap clear of your car; prints a DODGE line)
## --herd-demo (animals scatter from your car; prints a HERD line)
## --commute-demo (residents on their way, tags on; prints COMMUTE lines; use --hour=8|12|16)
## --windowlife-demo (use with --at=174,10 --hour=20) --sapling-demo --perk-demo[=field] --craft-demo --crime-demo (use with --at= in Port Halden) --drops-demo --mouse-demo --swing-demo --pose-demo=axe|pickaxe|club|hoe|can|bow [--pose-phase=0..1 --pose-face=down|left|up|right] --weapon-demo=sword|spear --boar-demo (an angry boar winds up and lunges) --arrowhit-demo (arrows into a deer, a tree and the dirt) --spark-demo (freezes a club hit and an enemy wind-up; outdoors, or in the mine with --cave-demo) (plus --hour=H --season=N --zoom=N --at=x,y --rain --fog --storm in main.gd).

var m

func _init(main) -> void:
	m = main

func on_ready() -> void:
	for a in OS.get_cmdline_user_args():   # screen washing: beside the line, blowy
		if a.begins_with("--washing-demo"):
			_washing_demo.call_deferred()
	WindowLifeView.demo = "--windowlife-demo" in OS.get_cmdline_user_args()   # residents up stand still in their lit windows
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--festival-demo"):
			_festival_demo.call_deferred(a.get_slice("=", 1) if "=" in a else "plaza")
		if a.begins_with("--festkids-demo"):
			_festkids_demo.call_deferred(a.get_slice("=", 1) if "=" in a else "play")
		if a == "--copcar-demo":
			_copcar_demo.call_deferred()
		if a.begins_with("--freighter-demo"):
			_freighter_demo.call_deferred(a.get_slice("=", 1) if "=" in a else "land")
		if a.begins_with("--ship-demo"):
			_ship_setup.call_deferred(a.get_slice("=", 1) if "=" in a else "window")
		if a.begins_with("--customs-demo"):
			_customs_setup.call_deferred(a.get_slice("=", 1) if "=" in a else "ask")
		if a.begins_with("--landing-demo"):
			_landing_setup.call_deferred(a.get_slice("=", 1) if "=" in a else "earth")
		if a.begins_with("--moon-demo"):
			_moon_setup.call_deferred(a.get_slice("=", 1) if "=" in a else "site")
		if a == "--forecast-demo":
			_forecast_demo.call_deferred()
		if a.begins_with("--contracts-demo"):
			_contracts_demo.call_deferred(a.get_slice("=", 1) if "=" in a else "board")
		if a.begins_with("--security-demo"):
			_security_demo.call_deferred(a.get_slice("=", 1) if "=" in a else "home")
		if a.begins_with("--venue-demo"):
			_venue_demo.call_deferred(a.get_slice("=", 1) if "=" in a else "court")
		if a.begins_with("--finale-demo"):
			_finale_setup.call_deferred(a.get_slice("=", 1) if "=" in a else "launch")
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--day="):   # QA: start on a given day (6 and 7 are the weekend)
			GameState.clock.day = int(a.get_slice("=", 1))
			Household.today = GameState.clock.day
	if "--front-demo" in OS.get_cmdline_user_args():   # screen stormfront: the evening before a storm (use --hour=21)
		var eve := 1
		while not StormFront.storm_on(1, eve + 1):
			eve += 1
		GameState.clock.day = eve
		Household.today = eve
	for a in OS.get_cmdline_user_args():   # demos and QA flags want the full toolbelt
		if a.begins_with("--rooms-demo"):
			_rooms_demo.call_deferred(a.get_slice("=", 1) if "=" in a else "")
		if a.ends_with("-demo") or a.begins_with("--sports-demo") or a.begins_with("--enter-demo") or a.begins_with("--arrow-demo") or a == "--allgear":
			GameState.tools_owned = ToolKit.all_tools()
	if "--input-check" in OS.get_cmdline_user_args():   # QA: real key and mouse events through the running game
		InputCheck.start(m)
	for a in OS.get_cmdline_user_args():   # screen bumper: sit in a knocked-about car whose nose (=tail: tail) faces the camera
		if a == "--carwake-demo":   # QA: drive east past the thickest patch of meadow flowers (screen carwake)
			var best := Vector2.ZERO
			var most := 0
			for f in m.world.flower_sprites:
				var near := 0
				for o in m.world.flower_sprites:
					var d: Vector2 = o.position - f.position
					if absf(d.x) < 90.0 and absf(d.y) < 40.0:
						near += 1
				if near > most:
					most = near
					best = f.position
			m.car.position = best + Vector2(-150, 30)
			m.car.heading = 0.0
			m.car.rotation = 0.0
			m.player.position = m.car.position
			m.car.enter()
			Input.action_press("move_up")
			print("CARWAKE flowers=%d at %s" % [most, best])
		if a == "--bumper-demo" or a.begins_with("--bumper-demo="):
			var tail := a.ends_with("=tail")
			m.player.position = m.car.position
			m.car.enter()
			m.car.heading = -PI * 0.5 + 0.55 if tail else PI * 0.5 - 0.55
			m.car.rotation = m.car.heading
			m.car.health = 35.0
			m.car.dents.marks = CarDents.add([], Vector2(-1.0 if tail else 1.0, 0.5), 22.0, 3)
	if "--car-demo" in OS.get_cmdline_user_args():  # screenshot helper: sit in the m.car and floor it
		m.player.position = m.car.position
		m.car.enter()
		if "--battered" in OS.get_cmdline_user_args():   # screenshot helper: a smoking engine
			m.car.health = 18.0
			m.car.dents.marks = CarDents.seeded(18.0, 7)
		if "--reverse" in OS.get_cmdline_user_args():   # screenshot helper: back up (brake to a stop, wait, reverse lamps)
			m.car.heading = -PI * 0.5 - 0.35   # nose up the screen, so the rear lamps face the camera
			m.car.rotation = m.car.heading
			Input.action_press("move_down")
		else:
			Input.action_press("move_up")
			Input.action_press("move_right")
		if "--race-demo" in OS.get_cmdline_user_args():
			m.race.start()
			if "--split-demo" in OS.get_cmdline_user_args():   # screenshot helper: the gap to your best lap on the race HUD
				m.race.split_label.text = "-0.42"
				m.race.split_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.5))
				m.race.split_t = 30.0
	if "--pause-demo" in OS.get_cmdline_user_args():   # screenshot helper: the pause menu (=keys: the controls card)
		m._open_pause.call_deferred()
	if "--pause-demo=keys" in OS.get_cmdline_user_args():
		(func(): m._open_pause(); m.pause_view.show_keys = true; m.pause_view._c.queue_redraw()).call_deferred()
	if "--welcome-demo" in OS.get_cmdline_user_args():   # screenshot helper: the title screen with a save
		m._setup_welcome(true)
	if "--title-demo" in OS.get_cmdline_user_args():   # screenshot helper: the title screen, first launch
		m._setup_welcome(false)
	if "--save-roundtrip" in OS.get_cmdline_user_args():
		save_roundtrip.call_deferred()
	if "--door-demo" in OS.get_cmdline_user_args():   # screenshot helper: two wall runs with doors; you walk up to the right one, the left stays shut
		var base := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))
		for k in 7:
			var c := base + Vector2i(k - 4, -1)
			var pid := "door" if k == 1 or k == 4 else "wall"
			GameState.build.placed[c] = pid
			m.build_view._spawn(c, pid)
		m.player.position = Vector2(base) * 32.0 + Vector2(16, 12)
		m.player.facing = PlayerMath.Facing.UP
	if "--fishevent-demo" in OS.get_cmdline_user_args():   # screenshot helper: today's legendary sighting, camera on its shadow
		GameState.clock.day = 8
		GameState.clock.minutes = 13.0 * 60.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--icefish-demo"):
			_icefish_demo.call_deferred()
	for mode in ["roast", "rest"]:   # screens campfireroast / campfirerest (run 107)
		if "--campfire-demo=" + mode in OS.get_cmdline_user_args():
			_campfire_use_demo.call_deferred(mode)
	if "--campfire-demo" in OS.get_cmdline_user_args() or "--campfire-demo=wet" in OS.get_cmdline_user_args():   # screens campfire / campfirewet: a built campfire beside you (=wet: soaked, drying)
		_campfire_demo.call_deferred("--campfire-demo=wet" in OS.get_cmdline_user_args())
	if "--campfire-demo=tall" in OS.get_cmdline_user_args():   # screen campfiretall: a fire under a tree and beside your car: the smoke climbs over both
		_campfire_tall_demo.call_deferred()
	if "--campfire-demo=out" in OS.get_cmdline_user_args():   # screen campfireout: the rain has put it out (run 108)
		_campfire_out_demo.call_deferred()
	for a in OS.get_cmdline_user_args():   # screen leaves: an autumn noon by the oaks, breezy, leaves already down (=off: no leaves)
		if a == "--leaf-demo" or a.begins_with("--leaf-demo="):
			_leaf_demo.call_deferred(a.get_slice("=", 1) if "=" in a else "")
	if "--forage-demo" in OS.get_cmdline_user_args():   # screen forage: today's wild finds on the home meadow, you a step from one (run 112)
		_forage_demo.call_deferred()
	for a in OS.get_cmdline_user_args():   # screens wild finds in other regions: --forage-wild-demo[=forest|lake|sea] (--season=N)
		if a.begins_with("--forage-wild-demo"):
			_forage_wild_demo.call_deferred(a.get_slice("=", 1) if "=" in a else "forest")
	if "--forage-journal-demo" in OS.get_cmdline_user_args():   # screen journal forage page, part found
		(func():
			for id in ["wild_leek", "dandelion", "chanterelle", "hazelnut", "holly", "morel", "bilberry", "porcini", "watercress", "mussel", "driftwood", "shell", "sea_glass"]:
				GameState.forage.discover(id)
			GameState.money += int(ForageRewards.claim(GameState.forage, GameState.bag)["money"])   # 5 and 10 kinds paid
			m.journal_view.page = 1
			m.journal_view.toggle()).call_deferred()
	if "--pike-demo" in OS.get_cmdline_user_args():   # screen pikeshadow: on the winter shelf, the Glacier Pike's shadow glides past
		_pike_demo.call_deferred()
	if "--ice-demo" in OS.get_cmdline_user_args():   # screenshot helper: winter, standing on the frozen shallows, sliding along the bank
		_ice_demo.call_deferred()
	if "--mud-demo" in OS.get_cmdline_user_args():   # screenshot helper: boots caked in mud
		m.player._mud = 1.0
	if "--fleet-demo" in OS.get_cmdline_user_args():   # screenshot helper: every body style at four headings on a Port Halden street (--at= moves it)
		_fleet_demo.call_deferred()
	if "--fleet-demo=dents" in OS.get_cmdline_user_args():   # screen aidents: AI traffic cars knocked from different sides (dents, scrapes, a cracked screen) plus an old scuffed one
		_aidents_demo.call_deferred()
	if "--overtake-demo" in OS.get_cmdline_user_args() or "--overtake-demo=signal" in OS.get_cmdline_user_args():   # screens overtake/overtakesignal: a car pulls out round a crawling taxi on the spine road (=signal: you stand beside the blinking passer)
		_overtake_demo.call_deferred("--overtake-demo=signal" in OS.get_cmdline_user_args())
	if "--cityovertake-demo" in OS.get_cmdline_user_args():   # screen cityovertake: a quick car swings out round a slow van on the avenue (run 112)
		_city_overtake_demo.call_deferred()
	if "--pass-demo" in OS.get_cmdline_user_args():   # your car left in the northbound avenue lane with a driver coming up behind (--at=189,21)
		_pass_demo.call_deferred()
	if "--citytraffic-demo" in OS.get_cmdline_user_args():   # screenshot helper: city cars may appear close to the camera
		m.city_traffic.spawn_min = 90.0
		m.city_traffic.spawn_cd = 0.0
	if "--traffic-demo" in OS.get_cmdline_user_args():   # screenshot helper: cars and a hiker close to the camera on the open road
		m.traffic.ring = Vector2(70.0, 230.0)
		m.traffic.spawn_cd = 0.0
	for a in OS.get_cmdline_user_args():   # screenshot helper: day-1 tutorial arrow (--arrow-demo=tree or bed)
		if a.begins_with("--arrow-demo"):
			var apc := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))
			GameState.farm.till(apc + Vector2i(2, 1))
			GameState.farm.plant(apc + Vector2i(2, 1), "turnip_seed", 0)
			if a.ends_with("=tree"):
				GameState.tools_owned.erase("watering_can")
	if "--bench-demo" in OS.get_cmdline_user_args() and m.town.bench_cell.x > -9000:   # screenshot helper: stand in front of the carpenter bench
		m.player.position = Vector2(m.town.bench_cell) * 32.0 + Vector2(16, 48)
	if "--fert-demo" in OS.get_cmdline_user_args():   # screenshot helper: a fertilised row beside a plain one
		var pc := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))
		for dx in 4:
			for dy in 2:
				GameState.farm.till(pc + Vector2i(dx + 1, dy + 1))
				if dy == 0:
					GameState.farm.fertilise(pc + Vector2i(dx + 1, dy + 1))
	if "--hut-demo" in OS.get_cmdline_user_args():  # screenshot helper: stamp a hut via the blueprint key path
		GameState.bag.add("wood", 99)
		m.player.position += Vector2(160, 0)
		m.player.facing = PlayerMath.Facing.RIGHT
		m.build_view.stamp_blueprint("hut")
	if "--blueprint-demo" in OS.get_cmdline_user_args():  # screenshot helper: the house and the animal pen side by side
		GameState.bag.add("wood", 400)
		m.player.facing = PlayerMath.Facing.RIGHT
		m.player.position += Vector2(96, -64)
		m.build_view.stamp_blueprint("house")
		m.player.position += Vector2(224, 0)
		m.build_view.stamp_blueprint("pen")
		m.player.position -= Vector2(256, -128)
		var pc := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))
		for dx in [-3, 0, 3]:   # lamp posts along the front (lit after dark)
			if GameState.build.place(pc + Vector2i(dx, 1), "lamp", 3.0, false, GameState.bag) == "":
				m.build_view._spawn(pc + Vector2i(dx, 1), "lamp")
	if "--build-demo" in OS.get_cmdline_user_args():  # screenshot helper: a little house next to the m.player
		GameState.bag.add("wood", 99)
		var o := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0)) + Vector2i(2, -3)
		var bm: BuildModel = GameState.build
		for dx in 4:
			for dy in 3:
				var c := o + Vector2i(dx, dy)
				var pid := "floor"
				if dy == 0 or dx == 0 or dx == 3:
					pid = "wall"
				if dy == 0 and dx == 2:
					pid = "door"
				if dy == 2 and dx > 0 and dx < 3:
					pid = "floor"
				bm.place(c, pid, 9.0, false, GameState.bag)
		for fx in range(5, 10):   # a connected fence run with a corner turning south
			bm.place(o + Vector2i(fx, 1), "fence", 9.0, false, GameState.bag)
		for fy in range(2, 5):
			bm.place(o + Vector2i(9, fy), "fence", 9.0, false, GameState.bag)
		m.build_view.setup(m.world, m.world.gen, m.player)
	for a in OS.get_cmdline_user_args():   # screenshot helper: build mode with the palette open (=chip: shut, the chip showing)
		if a.begins_with("--palette-demo"):
			_palette_demo.call_deferred(a.get_slice("=", 1) if "=" in a else "open")
	for a in OS.get_cmdline_user_args():   # screenshot helper: booked at 3 stars (=pick|watch: working the lock, =out: escaped, =piet: two priors, his tip)
		if a.begins_with("--jail-demo"):
			_jail_demo.call_deferred(a.get_slice("=", 1) if "=" in a else "menu")
	if "--perk-demo" in OS.get_cmdline_user_args():   # screenshot helper: the level-5 farming perk chooser
		GameState.skill_xp["farming"] = SkillModel.THRESHOLDS[PerkModel.UNLOCK_LEVEL]
		m.perk_view.open("farming")
	if "--perk-demo=field" in OS.get_cmdline_user_args():   # screenshot helper: the foraging Field craft chooser
		GameState.skill_xp["foraging"] = SkillModel.THRESHOLDS[PerkModel.unlock_level("field_craft")]
		m.perk_view.open("field_craft")

## --jail-demo[=pick|watch|out|piet]: booked with 3 stars; pick = two pins set, watch = the guard looking in, out = escaped,
## piet = a repeat offender (two priors) who has just asked the cellmate.
func _jail_demo(mode: String) -> void:
	if mode == "piet":
		GameState.jail.record = 2
		GameState.jail.record_day = GameState.clock.day
	m._book(3)
	if mode == "menu":
		return
	if mode == "piet":
		m.jail_view.choose("piet")
		return
	m.jail_view.choose("pick")
	GameState.jail.pins = 2
	if mode == "watch":
		m.jail_view.t = JailModel.AWAY + JailModel.COMING + 0.2
		m.jail_view.msg = "He is looking. Wait."
	elif mode == "pick":
		m.jail_view.t = 0.2
	else:
		m.jail_view.t = JailModel.PIN_AT[2] * JailModel.SWEEP * 0.5
		m.jail_view.press()

## --palette-demo[=chip]: some materials in the bag, so part of the palette is affordable and part is not.
func _palette_demo(mode: String) -> void:
	GameState.bag.add("wood", 18)
	GameState.bag.add("stone", 8)
	GameState.bag.add("fibre", 4)
	m.build_view.active = true
	if mode == "recent":
		for id in ["fence", "wall", "kennel"]:
			m.build_view.palette.recent = BuildPalette.push_recent(m.build_view.palette.recent, id, false)
	if mode != "chip":
		m.build_view.palette.open()

## --security-demo[=home|night|caught|robbed|drag]: a house with a bolted door, a kennel, a strongbox and lamps.
## =home stands by the kennel (the dog bounds over), =night the dog asleep, =caught / =robbed play the night thief's
## visit with and without protection, =drag holds {use_tool} and walks to lay a line of fence.
func _security_demo(mode: String) -> void:
	var bm: BuildModel = GameState.build
	var o := _dry_lot(_clear_patch(Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))))
	for y in range(-5, 8):
		for x in range(-10, 12):
			GameState.nodes.nodes.erase(o + Vector2i(x, y))
	m.world.sync_props(GameState.nodes)
	GameState.bag.add("wood", 180)
	GameState.bag.add("iron_bar", 6)
	GameState.bag.add("raw_meat", 4)
	if bm.stamp("house", o + Vector2i(-5, -4), GameState.bag) != BuildModel.BLUEPRINTS["house"].cells.size():
		printerr("SCRIPT ERROR: security demo could not stamp the house")
	var wants := [["lamp", Vector2i(-6, 0)], ["lamp", Vector2i(1, 0)]]
	if mode != "robbed":
		wants.append_array([["door_bolt", Vector2i(-3, -1)], ["kennel", Vector2i(2, -2)], ["strongbox", Vector2i(-4, -2)]])
	for w in wants:
		var why := bm.place(o + w[1], w[0], 9.0, false, GameState.bag)
		if why != "":
			printerr("SCRIPT ERROR: security demo: %s: %s" % [w[0], why])
	for c in bm.placed:
		m.build_view._spawn(c, bm.placed[c])
	m.mouse_aim = false
	m.car.position = Vector2(o + Vector2i(9, 6)) * 32.0
	m.player.position = Vector2(o + Vector2i(0, 0)) * 32.0 + Vector2(16, 16)
	GameState.clock.minutes = 3.0 * 60.0
	if mode == "night":
		GameState.clock.minutes = 17.0 * 60.0
	if mode == "caught" or mode == "robbed":
		GameState.money = 900
		GameState.clock.minutes = 0.0
		var rng := RandomNumberGenerator.new()
		rng.seed = 1
		var v: Dictionary = m.security.night(GameState.clock.day, rng, true)
		print("SECURITY visit by=", v["by"], " cash=", v["cash"], " reward=", v["reward"], " money=", GameState.money, " prints=", m.security._prints.size())
		if m.security._prints.is_empty():
			printerr("SCRIPT ERROR: security demo: no boot prints")
	if mode == "drag":
		m.player.position = Vector2(o + Vector2i(-6, 3)) * 32.0 + Vector2(16, 16)
		await m.get_tree().physics_frame
		m.player.facing = PlayerMath.Facing.DOWN
		m.build_view.choose("fence", false)
		Input.action_press("use_tool")
		var press := InputEventAction.new()
		press.action = "use_tool"
		press.pressed = true
		m.build_view.handle_key(press)
		m.player.auto_input = Vector2.RIGHT
		await m.get_tree().create_timer(1.6).timeout
		m.player.auto_input = Vector2.ZERO
		var laid := 0
		for c in bm.placed:
			laid += 1 if String(bm.placed[c]) == "fence" else 0
		print("SECURITY drag laid=", laid, " facing_held=", m.player.facing == PlayerMath.Facing.DOWN)
		if laid < 3:
			printerr("SCRIPT ERROR: security demo: the drag laid %d" % laid)

## --venue-demo[=court|pitch|ring|ropes|match|goal|kick|game]: your own court, pitch and ring built through the real placement
## rules. =match holds a match day (crowd in the seats), =goal rolls the ball into your goal, =kick runs into it,
## =ropes leans on the east ring rope, =walkhome ends a match day so the benches empty, =league plays a fixture and
## shows the results card, =trophy shows the cups of won leagues.
func _venue_demo(mode: String) -> void:
	var bm: BuildModel = GameState.build
	var o := _dry_lot(_clear_patch(Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))))
	for y in range(-5, 8):
		for x in range(-10, 12):
			GameState.nodes.nodes.erase(o + Vector2i(x, y))
	m.world.sync_props(GameState.nodes)
	for id in ["wood", "stone", "fibre"]:
		GameState.bag.add(id, 300)
	var at := {"court": o + Vector2i(-8, -3), "pitch": o + Vector2i(-2, -3), "ring": o + Vector2i(5, -3)}
	for name in at:
		if bm.stamp(name, at[name], GameState.bag) != BuildModel.BLUEPRINTS[name].cells.size():
			printerr("SCRIPT ERROR: venue demo could not stamp " + name)
		bm.place(at[name] + Vector2i(-1, 0), "lamp", 9.0, false, GameState.bag)
	for c in bm.placed:
		m.build_view._spawn(c, bm.placed[c])
	m.mouse_aim = false
	m.player.facing = PlayerMath.Facing.UP
	m.car.position = Vector2(o + Vector2i(9, 6)) * 32.0
	var stand: Vector2i = at["pitch"] + Vector2i(2, 1)   # right in front of the goal
	if mode == "court":
		stand = at["court"] + Vector2i(2, 1)
	elif mode == "ring" or mode == "ropes":
		stand = at["ring"] + Vector2i(1, 2)
	elif mode == "kick" or mode == "goal":
		stand = at["pitch"] + Vector2i(3, 5)
	m.player.position = Vector2(stand) * 32.0 + Vector2(16, 20)
	await m.get_tree().create_timer(0.3).timeout
	if mode == "ropes":
		if m.venues._ropes.is_empty():
			printerr("SCRIPT ERROR: venue demo: no ring ropes")
			return
		var ropes: RingRopes = m.venues._ropes[0]
		m.player.position = Vector2(ropes.rect.end.x - 1.0, ropes.rect.position.y + 30.0)   # 10 px into the east rope
		m.player.facing = PlayerMath.Facing.RIGHT
		ropes.pose(RingRopes.EAST, m.player.position, 10.0)
	elif mode == "league":
		GameState.clock.minutes = 6.0 * 60.0
		GameState.venue_league.play("court", 1.0)
		m.player.position = Vector2(at["court"] + Vector2i(2, 1)) * 32.0 + Vector2(16, 20)
		m.venues.interact(at["court"], true)
		m.venues._seat_all()
		m.sports.results = [true, true, true, true, false]
		m.sports._finish()
		m.sports.close()
		if not m.venues.card.visible:
			printerr("SCRIPT ERROR: venue demo: no league card")
	elif mode == "trophy":
		for name in at:
			for i in 3:
				GameState.venue_league.play(name, 1.0)
		m.player.position = Vector2(at["pitch"] + Vector2i(3, 2)) * 32.0 + Vector2(16, 20)
		await m.get_tree().create_timer(0.2).timeout
		if m.venues._trophies.size() != 3:
			printerr("SCRIPT ERROR: venue demo: %d trophies" % m.venues._trophies.size())
	elif mode == "match" or mode == "game":
		GameState.clock.minutes = 6.0 * 60.0
		var used: bool = m.venues.interact(stand + Vector2i(0, -1), true)
		print("VENUE match used=", used, " money=", GameState.money, " seated=", m.venues._crowd.size())
		if not used or m.venues._crowd.is_empty():
			printerr("SCRIPT ERROR: venue demo: no match day")
		if mode == "match":
			m.venues._seat_all()
			m.sports.close()
			m.venues.card.close()
			m.player.position = Vector2(at["pitch"] + Vector2i(3, 3)) * 32.0 + Vector2(16, 20)
	elif mode == "goal":
		for e in m.venues._balls:
			if e.b.kind == 1:
				e.b.reset(Vector2(at["pitch"] + Vector2i(2, 3)) * 32.0 + Vector2(16, 16))
				e.b.vel = Vector2(0, -190)
				e.b.vz = 90.0
	elif mode == "walkhome":
		GameState.clock.minutes = 6.0 * 60.0
		m.player.position = Vector2(at["court"] + Vector2i(2, 1)) * 32.0 + Vector2(16, 20)
		m.venues.interact(at["court"], true)
		m.venues._seat_all()
		m.sports.close()
		m.venues.card.close()
		if m.venues._leavers.is_empty():
			printerr("SCRIPT ERROR: venue demo: nobody set off home")
	elif mode == "walkin":
		GameState.clock.minutes = 6.0 * 60.0
		m.player.position = Vector2(at["court"] + Vector2i(2, 1)) * 32.0 + Vector2(16, 20)
		m.venues.interact(at["court"], true)
		if not m.venues.waiting():
			printerr("SCRIPT ERROR: venue demo: nobody walked over")
	elif mode == "shot" or mode == "meter":
		m.player.position = Vector2(at["court"] + Vector2i(2, 4)) * 32.0 + Vector2(16, 0)
		await m.get_tree().physics_frame
		for e in m.venues._balls:
			if e.b.kind == 0:
				e.b.reset(m.player.position + Vector2(10, -4))
				if not m.venues.charge():
					printerr("SCRIPT ERROR: venue demo: no shot")
				var need := KickBall.need_power(m.venues._hoop_point(e.station).distance_to(e.b.pos))
				m.venues._charge.t = need * KickBall.FILL
				if mode == "shot":
					m.venues.release()
	elif mode == "kick":
		for e in m.venues._balls:
			e.b.vel = Vector2(40 if e.b.kind == 0 else -60, 30)
			e.b.vz = 140.0

## --rooms-demo: a Farm Shop, Bedroom and Garage built through the real placement rules on clear ground.
## =shop opens the counter, =garage the discounted garage menu, =missing shows an unfinished room, =walkin shows the room-name toast, =night sleeps in the built bed.
## =shoppers sends a villager into the stocked shop (inside with the sale bubble by frame 40 at 10 fps);
## =crafts shows a built Kitchen and Smithy, =kitchen / =smithy use the stove / anvil.
func _rooms_demo(mode: String) -> void:
	var bm: BuildModel = GameState.build
	var o := _clear_patch(Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0)))
	if mode in ["shoppers", "crafts", "kitchen", "smithy"]:
		o = _dry_lot(o)   # shoppers and the screenshots need real land all round
	for y in range(-4, 5):   # a roomy lot: clear trees and rocks for the picture
		for x in range(-10, 11):
			var c := o + Vector2i(x, y)
			if GameState.nodes.nodes.has(c):
				GameState.nodes.nodes.erase(c)
	m.world.sync_props(GameState.nodes)
	GameState.bag.add("wood", 400)
	GameState.bag.add("stone", 60)
	var lots := [[-8, ["shop_counter", "shelf", "shelf"]], [-2, ["bed"]], [4, ["workbench", "tool_rack"]]]
	if mode in ["crafts", "kitchen", "smithy"]:
		lots = [[-6, ["stove", "table"]], [1, ["anvil", "quench_tub"]]]
	for lot in lots:
		var a: Vector2i = o + Vector2i(int(lot[0]), -3)
		for y in 4:
			for x in 5:
				var edge := x == 0 or x == 4 or y == 0 or y == 3
				bm.place(a + Vector2i(x, y), ("door" if x == 2 and y == 3 else "wall") if edge else "floor", 9.0, false, GameState.bag)
		var spots := [Vector2i(1, 1), Vector2i(3, 1), Vector2i(2, 1)]
		for i in lot[1].size():
			var why := bm.place(a + spots[i], String(lot[1][i]), 9.0, false, GameState.bag)
			if why != "":
				printerr("SCRIPT ERROR: rooms demo could not place %s: %s" % [lot[1][i], why])
	if mode == "missing":
		bm.remove_piece(o + Vector2i(7, -2), GameState.bag)   # the tool rack goes
	for c in bm.placed:
		m.build_view._spawn(c, bm.placed[c])
	for r in RoomModel.find_rooms(bm.placed, DataDB.load_json("rooms"), bm.defs):
		print("ROOM ", r.name)
	for id in ["turnip", "egg", "milk", "tomato", "pumpkin", "cheese", "perch"]:
		GameState.bag.add(id, 6)
	m.mouse_aim = false
	m.player.facing = PlayerMath.Facing.UP
	var stand := {"shop": Vector2i(-7, -1), "": Vector2i(-2, 1), "night": Vector2i(-1, -1), "garage": Vector2i(5, -1), "missing": Vector2i(5, -1), "walkin": Vector2i(-1, -1), "shoppers": Vector2i(-9, -1), "crafts": Vector2i(-1, -1), "kitchen": Vector2i(-5, -1), "smithy": Vector2i(2, -1)}
	m.player.position = Vector2(o + stand.get(mode, Vector2i(-2, 1))) * 32.0 + Vector2(16, 20)
	m.car.position = Vector2(o + Vector2i(6, 2)) * 32.0
	m.car.health = 55.0
	await m.get_tree().create_timer(0.3).timeout
	var target: Vector2i = o + stand.get(mode, Vector2i.ZERO) + Vector2i(0, -1)
	if mode == "shoppers":
		await _shopper_demo()
	elif mode == "kitchen" or mode == "smithy":
		var view: CanvasLayer = m.cook_view if mode == "kitchen" else m.forge_view
		print("ROOMS ", mode, " used=", m.rooms.interact(target), " open=", view.visible)
		if not view.visible:
			printerr("SCRIPT ERROR: rooms demo: the %s menu did not open" % mode)
	elif mode == "shop" or mode == "night":
		if mode == "night":
			GameState.farm_shop.add(DataDB.load_json("items"), GameState.bag, "turnip", 6, 40)
			GameState.farm_shop.add(DataDB.load_json("items"), GameState.bag, "cheese", 6, 40)
			var had: int = GameState.money
			var day: int = GameState.clock.day
			print("ROOMS bed used=", m.rooms.interact(target), " day +", GameState.clock.day - day, " money +", GameState.money - had)
		else:
			print("ROOMS counter used=", m.rooms.interact(target), " open=", m.rooms.shop_ui.visible)
			m.rooms.shop_ui.transfer(0, 0, true)
			m.rooms.shop_ui.transfer(0, 1, true)
	elif mode == "garage" or mode == "missing":
		print("ROOMS bench used=", m.rooms.interact(target), " garage=", m.garage_view.visible, " mult=", m.garage_view.repair_mult)

func _shopper_demo() -> void:
	var items: Dictionary = DataDB.load_json("items")
	for id in ["turnip", "cheese", "pumpkin"]:
		GameState.bag.add(id, 6)
		GameState.farm_shop.add(items, GameState.bag, id, 6, 40)
	var view: ShopperView = m.rooms.shoppers
	view.rng.seed = 7
	view.sold.connect(func(id, money): print("SHOPPER bought ", id, " for $", money, ", money=", GameState.money, " today=", GameState.farm_shop.day_sold))
	await m.get_tree().create_timer(1.2).timeout
	if not view.start_visit(2):
		printerr("SCRIPT ERROR: rooms demo: no shopper set out (shop closed or no way to the door)")
		return
	while view.active() and view.state == "in" and view.at < view.route.size() - 1:   # skip to the last step indoors
		view._step(0.1)
	if not view.active():
		printerr("SCRIPT ERROR: rooms demo: the shopper never got inside")

## QA: --bankjob-demo[=caught|vault|done|fine].Takes the player's path (night, picked lock, E at the lobby vault door),
## checks the weekly cooldown survives a save, then poses the room (=done walks out with the bags and prints the take).
func _bankjob_demo(frame: int) -> void:
	var view: BankJobView = m.bankjob
	if frame == 3:
		GameState.clock.minutes = 17.0 * 60.0   # 23:00
		ShopHours.mark(GameState.after_hours, "city_bank", "in", GameState.clock.day)
		for b in m.town.buildings:
			if String(b["id"]) == "city_bank":
				m.interior.enter(b)
	if frame == 14:
		m.player.position = InteriorView.ORIGIN + Vector2(8.5, 1.5) * 32.0
	if frame == 16:
		m.interior.interact()
		var other: Node = (GameState.get_script() as GDScript).new()
		other.from_dict(JSON.parse_string(JSON.stringify(GameState.to_dict())))
		print("BANKJOB open=%s saved_day=%d loaded_day=%d" % [view.visible, GameState.vault_day, other.vault_day])
		if not view.visible or other.vault_day != GameState.clock.day:
			printerr("SCRIPT ERROR: bank job did not open or its cooldown was not saved")
		other.free()
	if frame == 17 and view.visible:
		var j: BankJob = view.job
		view.frozen = true
		j.t = 1.0
		j.has_card = true
		j.pos = Vector2(10.6, 8.4) * 32.0
		j.hold = 0.7
		j.hold_id = "fuse"
		if "--bankjob-demo=vault" in OS.get_cmdline_user_args():
			j.cams_on = false
			j.vault_open = true
			j.taken = [2, 3]
			j.pos = Vector2(14.4, 2.2) * 32.0
			j.g_pos = Vector2(344, 150)
			j.g_face = 0.0
			j.g_state = BankJob.Guard.SUSPICIOUS
			j.meter = 0.4
		elif "--bankjob-demo=caught" in OS.get_cmdline_user_args():
			j.pos = j.g_pos + Vector2(-50, 10)
			j.meter = 1.0
			j.result = "caught"
		elif "--bankjob-demo=done" in OS.get_cmdline_user_args():
			j.taken = [0, 1]
			var before: int = GameState.money
			j.result = "out"
			view._finish()
			print("BANKJOB done money +%d heat %d" % [GameState.money - before, int(m.police.heat)])
		elif "--bankjob-demo=fine" in OS.get_cmdline_user_args():
			j.taken = [0, 1]
			var had: int = GameState.money
			j.result = "caught"
			view._finish()
			print("BANKJOB caught money %d (had %d) heat %d" % [GameState.money, had, int(m.police.heat)])
	if frame > 17 and view.job.result == "caught":
		view.end_t = 0.2

func _hoopmatch_demo() -> void:
	## Screenshot helper: --hoopmatch-demo (live play, your shot meter up) | =lobby | =result | =world (stand at the hoop, press nothing)
	var args := OS.get_cmdline_user_args()
	if "--hoopmatch-demo=world" in args:
		m.player.position = Vector2(CircuitModel.HOOP_CELL) * 32.0 + Vector2(16, 48)
		m.player.facing = PlayerMath.Facing.UP
		m.mouse_aim = false
		return
	var hv: HoopView = m.hoop_view
	m.player.set_physics_process(false)
	GameState.money = maxi(GameState.money, 100)
	hv.open()
	if "--hoopmatch-demo=lobby" in args:
		hv.block_reason = ""
		return
	hv.tip_off(7)
	var g := hv.game
	g.auto = true
	if "--hoopmatch-demo=result" in args:
		while not g.finished:
			g.update(0.2)
			g.events.clear()
		return
	if "--hoopmatch-demo=replay" in args:   # first bucket, replay rolling half way
		while not g.finished and not (g.events.has("score0") or g.events.has("score1")):
			g.events.clear()
			g.update(HoopMatch.TICK)
			hv.replay.record_hoop(g)
		hv._drain_events()
		hv.replay.advance(HoopReplay.LEAD + 0.55 * (hv.replay.newest() - hv.replay.start_time()) / HoopReplay.SPEED)
		return
	var warm := 0.0   # play on until some points are up and your side is about to shoot
	while not g.finished and (warm < 25.0 or not (g.owner >= 0 and g.owner < 3 and float(g.players[g.owner]["meter"]) > 0.1) or g.pause > 0.0):
		g.update(HoopMatch.TICK)
		g.events.clear()
		warm += HoopMatch.TICK
	g.auto = false   # the shooter is now yours: the meter keeps filling on screen
	g.selected = int(g.players[maxi(g.owner, 0)]["role"])
	hv.banner_t = 0.0

## Nearest lot of open dry land (no buildings) big enough for two rooms and their front yards.
func _dry_lot(from: Vector2i) -> Vector2i:
	for r in range(0, 40):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := from + Vector2i(dx, dy)
				var ok := true
				for y in range(-4, 4):
					for x in range(-9, 7):
						var p := c + Vector2i(x, y)
						ok = ok and m.world.gen.sdf_at(p.x, p.y) >= 1.2 and m.rooms.shoppers._ground(p)
				if ok:
					return c
	return from

## Nearest 7x4 patch of free grass around `from` (for demos that need room).
func _overtake_demo(beside: bool) -> void:
	var tv: RoadTrafficView = m.traffic
	await m.get_tree().process_frame
	tv.clear()
	tv.spawn_cd = 1.0e9   # only the two drivers in shot
	var ri := tv.roads.size() - 1   # the spine
	var pts: PackedVector2Array = tv.roads[ri]
	var d0 := 400.0
	var best := INF
	var dd := 400.0
	while dd < RoadTraffic.length(pts) - 1200.0:   # the straightest open stretch of the spine
		var at: Vector2 = RoadTraffic.sample(pts, dd)["pos"]
		var b := RoadTraffic.bend_ahead(pts, dd - 200.0, true, 1000.0) + absf(at.x / 32.0 - 120.0) * 0.0005
		if b < best and tv._allowed(at) and absf(at.x / 32.0) < 260.0:
			best = b
			d0 = dd
		dd += 96.0
	for i in 2:
		var d := d0 + (60.0 if i == 0 else -110.0)
		var lp := RoadTraffic.lane_point(pts, d, true)
		tv._serial += 1 if i == 0 else 2   # a crawling lead, then a quick driver behind it
		tv._add_car(ri, d, true, lp)
		var v: Dictionary = tv.cars[tv.cars.size() - 1]
		v["cruise"] = 34.0 if i == 0 else 118.0
		v["speed"] = v["cruise"]
	var mid := RoadTraffic.lane_point(pts, d0 + (-40.0 if beside else 260.0), true, 52.0 if beside else 80.0)   # on the near verge ahead of them, clear of both lanes
	m.player.position = mid["pos"]
	m.player.camera.reset_smoothing()

func _pass_demo() -> void:
	var placed := false
	for a in OS.get_cmdline_user_args():
		placed = placed or a.begins_with("--at=")
	if not placed:
		m.player.position = Vector2(189.5, 21.0) * 32.0
	var tv: CityTrafficView = m.city_traffic
	await m.get_tree().process_frame
	tv.clear()
	tv._was_active = true   # no random town traffic: just the one driver
	tv.spawn_cd = 1.0e9
	m.car.restore(Vector2(CityTraffic.AVE_NORTH_X, CityTraffic.AVE_BOTTOM - 215.0), -PI * 0.5, VehicleMath.FUEL_MAX, VehicleMath.HEALTH_MAX)
	tv.place(tv.sim.route_index("ave_north"), 20.0)

func _city_overtake_demo() -> void:
	m.player.position = Vector2(CityTraffic.AVE_NORTH_X + 60.0, CityTraffic.AVE_BOTTOM - 230.0)
	var tv: CityTrafficView = m.city_traffic
	await m.get_tree().process_frame
	tv.clear()
	tv._was_active = true
	tv.spawn_cd = 1.0e9
	var ri := tv.sim.route_index("ave_north")
	tv.place(ri, 12.0)
	tv.place(ri, 250.0)
	if tv.sim.cars.size() < 2:
		return
	var fast: Dictionary = tv.sim.cars[0]
	var slow: Dictionary = tv.sim.cars[1]
	for pair in [[fast, 76.0, 130.0, 70.0], [slow, 166.0, 58.0, 58.0]]:
		var c: Dictionary = pair[0]
		c["s"] = pair[1]
		c["cruise"] = pair[2]
		c["speed"] = pair[3]
		var p := tv.sim.pose(ri, float(pair[1]))
		c["pos"] = p["pos"]
		c["heading"] = p["heading"]

func _fleet_demo() -> void:
	var args := OS.get_cmdline_user_args()
	var placed := false
	var zoomed := false
	for a in args:
		placed = placed or a.begins_with("--at=")
		zoomed = zoomed or a.begins_with("--zoom=")
	if not placed:
		m.player.position = Vector2(182.0, 3.0) * 32.0
	if not zoomed:
		m.player.zoom_step = TargetMath.step_for_zoom(1.0)   # the whole line-up fits at 1x
		m.player.zoom_bias = 0
		m.player.camera.zoom = Vector2.ONE
		m.player._base_zoom = 1.0
	m.traffic.set_process(false)   # only the line-up in shot
	m.traffic.clear()
	m.car_theft.visible = false
	var headings := [0.0, PI * 0.25, PI * 0.5, PI * 1.25]
	var rows := [-112.0, -46.0, 34.0, 112.0]
	var columns := [-220.0, -128.0, -40.0, 64.0, 164.0]   # the player stands between van and taxi
	for layer in m.find_children("*", "CanvasLayer", true, false):   # nothing over the line-up
		layer.visible = false
	for col in VehicleStyles.ORDER.size():
		var style: String = VehicleStyles.ORDER[col]
		for row in headings.size():
			var n := Node2D.new()
			n.position = (m.player.position + Vector2(columns[col], rows[row])).round()
			n.rotation = headings[row]
			var sp := CarSprite.new()
			sp.set_style(style)
			var paint: Color = GarageModel.PAINTS[(col * 2) % GarageModel.PAINTS.size()]["color"]
			sp.set_paint(VehicleStyles.body_color(style, paint * Color(0.92, 0.92, 0.92), 3))
			n.add_child(sp)
			var lamps := CarLamps.new()   # lamp spots checked on every body and heading
			lamps.style = style
			lamps.braking = row % 2 == 0
			lamps.blinker = 2 if col == 3 else 0
			n.add_child(lamps)
			m.world.add_child(n)

func _aidents_demo() -> void:
	## Real AI car bodies (RoadTrafficView.make_car) at six headings; each takes knocks as a traffic car would.
	var placed := false
	for a in OS.get_cmdline_user_args():
		placed = placed or a.begins_with("--at=")
	if not placed:
		m.player.position = Vector2(182.0, 3.0) * 32.0
	m.traffic.set_process(false)
	m.traffic.clear()
	m.city_traffic.set_process(false)
	m.city_traffic.clear()
	m.car_theft.visible = false
	m.player.visible = false   # nothing in front of the line-up
	for layer in m.find_children("*", "CanvasLayer", true, false):
		layer.visible = false
	# [offset, heading, [[world dir the striker came FROM, impact px/s], ...]]
	var line := [
		[Vector2(-105, -48), 0.0, [[Vector2(0, 1), 190.0], [Vector2(1, 0), 160.0]]],
		[Vector2(0, -52), PI * 0.5, [[Vector2(1, 0), 210.0]]],
		[Vector2(105, -48), PI, [[Vector2(0, 1), 150.0], [Vector2(-1, 0.3), 260.0], [Vector2(0.2, 1), 330.0]]],
		[Vector2(-105, 52), -PI * 0.5 - 0.3, [[Vector2(1, 0.2), 200.0]]],
		[Vector2(0, 56), PI * 0.25, [[Vector2(0, 1), 70.0]]],   # a nudge: stays clean
		[Vector2(105, 52), PI * 1.25, []],   # an old scuffed car straight from the depot
	]
	for i in line.size():
		var e: Array = line[i]
		var v := RoadTrafficView.make_car(3 + i * 2, (m.player.position + e[0]).round(), e[1])
		m.world.add_child(v["node"])
		if not v.has("dents"):
			continue
		var d: CarDents = v["dents"]
		if (e[2] as Array).is_empty():
			var sn := AiDents.first_worn(40)
			while not AiDents.old_marks(sn).any(func(mk): return CarDents.shows(mk["at"], float(e[1]))):
				sn = AiDents.first_worn(sn + 1)   # one whose old scrape faces the camera
			d.marks = AiDents.old_marks(sn)
		for k in e[2]:
			RoadTrafficView.knock(v, -(k[0] as Vector2), float(k[1]))

func _forage_demo() -> void:
	await m.get_tree().process_frame
	await m.get_tree().process_frame
	var fv: WildForageView = m.forage_view
	if fv.finds.is_empty():
		return
	m.player.position = WildForageView.spot_px(fv.finds[0]["cell"]) + Vector2(-40, -4)
	m.player.facing = PlayerMath.Facing.RIGHT

## Stands you one step from a find of the asked habitat: walk the chunks in turn until one has a find.
func _forage_wild_demo(habitat: String) -> void:
	var tree: SceneTree = m.get_tree()
	var fv: WildForageView = m.forage_view
	var tries: Array = {"forest": [Vector2i(1, 3), Vector2i(1, 2), Vector2i(0, 3)], "lake": [ChunkGrid.HOME, Vector2i(2, 3), Vector2i(1, 4)], "sea": [Vector2i(6, 5), Vector2i(7, 5), Vector2i(7, 4)]}.get(habitat, [ChunkGrid.HOME])
	await tree.process_frame
	for ch in tries:
		m.player.position = Vector2(ChunkGrid.origin_cell(ch) + Vector2i(32, 36 if habitat == "sea" else 32)) * 32.0
		for i in 12:
			await tree.process_frame
			if fv.region_finds.has(ch):
				break
		var here: Array = (fv.region_finds.get(ch, []) as Array).filter(func(f): return f["habitat"] == habitat)
		if not here.is_empty():
			if habitat != "forest":   # the one nearest the water shows the shore
				here.sort_custom(func(x, y): return m.world.stream.sdf_at(x["cell"]) < m.world.stream.sdf_at(y["cell"]))
			var at := WildForageView.spot_px(here[0]["cell"])
			m.player.position = at + Vector2(-40, -4)
			m.player.facing = PlayerMath.Facing.RIGHT
			print("FORAGE demo %s %s %s" % [habitat, here[0]["item"], here[0]["cell"]])
			return
	print("FORAGE demo %s: no find" % habitat)

func _clear_patch(from: Vector2i) -> Vector2i:
	for r in range(0, 28):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var c := from + Vector2i(dx, dy)
				var ok := true
				for y in range(-2, 3):
					for x in range(-3, 4):
						ok = ok and m.forestry_view._free_ground(c + Vector2i(x, y))
				if ok:
					return c
	return from

func save_roundtrip() -> void:
	## QA (--save-roundtrip): play a little, save, start over, load, and compare the whole save dictionary.
	var g := GameState
	var path := "user://qa_roundtrip.json"
	var pc := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))
	g.money = 1234
	g.energy.value = 37.0
	g.clock.day = 12
	g.farm.till(pc + Vector2i(2, 1))
	g.farm.plant(pc + Vector2i(2, 1), "turnip_seed", 1)
	g.bag.add("wood", 40)
	g.chest.add("stone", 7)
	g.build.place(pc + Vector2i(3, 0), "wall", 9.0, false, g.bag)
	g.build.place(pc + Vector2i(4, 0), "door", 9.0, false, g.bag)
	g.journal.record("carp", 44)
	g.skill_xp = {"fishing": 1100}
	g.choose_perk("fishing", String(PerkModel.options("fishing")[0]["id"]))
	g.nodes.hit(m.world.gen.trees[0], "axe")
	g.forestry.plant(pc + Vector2i(2, 3), "acorn")
	g.forestry.grown[pc + Vector2i(4, 3)] = "pine"
	g.forestry.register(g.nodes)
	g.nodes.hit(pc + Vector2i(4, 3), "axe")
	g.hoops.record(21, 12, 11)
	g.requests.accept(11)
	g.venue_days = {"court": 9}
	g.build.place(pc + Vector2i(5, 0), "floor", 9.0, false, g.bag)
	g.bag.add("wood", 40)
	g.build.place(pc + Vector2i(5, 0), "bed", 9.0, false, g.bag)
	g.bag.add("turnip", 3)
	g.farm_shop.add(DataDB.load_json("items"), g.bag, "turnip", 3, 40)
	m.car.fuel = 21.0
	m.car.health = 66.0
	m.robbery.model.house("city_house1")["grudge"] = true
	g.before_save.emit()
	var before: Dictionary = g.to_dict()
	var before_text := JSON.stringify(before)
	g.save_game(path)
	g.reset_new("")
	var wiped := g.money != 1234 and g.farm.soil.is_empty() and g.build.placed.is_empty()
	var ok := g.load_game(path)
	var bad := SaveBoot.diff_keys(JSON.parse_string(before_text), g.to_dict())
	# the live half: wreck the car and forget the grudge, then restore from the loaded save
	m.car.restore(m.car.position + Vector2(300, 0), 1.0, 1.0, 1.0)
	m.robbery.model.houses.clear()
	m._restore_world()
	if not (is_equal_approx(m.car.fuel, 21.0) and is_equal_approx(m.car.health, 66.0) and m.robbery.model.house("city_house1")["grudge"]):
		bad.append("live world")
	DirAccess.remove_absolute(path)
	if ok and wiped and bad.is_empty():
		print("save roundtrip ok (%d keys)" % before.size())
	else:
		print("SCRIPT save roundtrip failed: loaded=%s wiped=%s differing=%s" % [ok, wiped, bad])

func _requests_demo(frame: int) -> void:
	## --requests-demo: yesterday's job accepted (half gathered), today's on offer, some hearts and tastes, the page open.
	if frame != 6:
		return
	var day: int = maxi(GameState.clock.day, 2)
	GameState.clock.day = day
	GameState.requests.accept(day - 1)
	for r in GameState.requests.accepted:
		GameState.bag.add(String(r["item"]), int(r["n"]) / 2)
	var f := GameState.friendship
	f.add("Dev Rao", 330)
	f.add("Mrs. Okafor", 150)
	f.add("Ife Okafor", 60)
	f.greet("Dev Rao", day)
	f.give("Dev Rao", "kale", day)
	f.known["Dev Rao"] = {"kale": "liked", "kale_soup": "loved", "jerky": "disliked", "sardine": "liked"}
	f.known["Mrs. Okafor"] = {"jam": "loved", "egg": "liked"}
	m.friends_page.open()

func _door_demo(frame: int, mode: String) -> void:
	## --knock-door-demo[=friend|prompt]: stand at Mrs. Lindqvist's door and knock (friend: three hearts, so she asks you in).
	for b in m.town.buildings:
		if b["id"] != "city_house2":
			continue
		if frame == 4:
			if mode == "friend":
				GameState.friendship.add("Mrs. Lindqvist", 300)
			m.player.position = (Vector2(b["door"]) + Vector2(0.5, 1.55)) * 32.0
			m.player.facing = PlayerMath.Facing.UP
		elif frame == 8 and mode != "prompt":
			print("DOOR knock: ", m.doorstep.knock(b, false))
		elif frame == 38 and mode != "prompt":
			print("DOOR answered: ", m.doorstep.who, " ", m.doorstep.visit.get("phase", "gone"), " guest=", m.doorstep.is_guest("city_house2"))

func _gift_demo(frame: int) -> void:
	## --gift-demo: say hello to Dev Rao, then open the present list with a few things in the bag.
	if frame != 6:
		return
	for pair in [["kale_soup", 2], ["kale_gold", 3], ["jerky", 4], ["wood", 20], ["egg", 6], ["strawberry", 5], ["shell", 2], ["gold_bar", 1], ["milk", 2], ["fibre", 9], ["coal", 3]]:
		GameState.bag.add(pair[0], pair[1])
	GameState.friendship.add("Dev Rao", 260)
	GameState.friendship.known["Dev Rao"] = {"kale_soup": "loved", "jerky": "disliked", "kale": "liked"}
	m.gift_view.open("Dev Rao", false)

func _dodge_demo(frame: int) -> void:
	## Drive east along a Port Halden street at two walkers standing in the lane; print whether they got clear.
	var at := Vector2(176 * 32, 16)
	if frame == 4:
		m.player.position = at
		m.car.restore(at, 0.0, VehicleMath.FUEL_MAX, VehicleMath.HEALTH_MAX)
		m.car.enter()
	if frame == 10:
		m.car.restore(at, 0.0, VehicleMath.FUEL_MAX, VehicleMath.HEALTH_MAX)
		m.car.vel = Vector2(150, 0)
		m.car.sprite.settle(m.car.vel)
		Input.action_press("move_up")
		for i in mini(2, m.folk.walkers.size()):
			var w: Dictionary = m.folk.walkers[i]
			(w["node"] as Node2D).position = at + Vector2(135 + 26 * i, -8 + 20 * i)
			w["wait"] = 30.0
	if frame == 40:
		var down := 0
		var offs: Array = []
		for i in mini(2, m.folk.walkers.size()):
			var node: Node2D = m.folk.walkers[i]["node"]
			down += 1 if m.combat.is_down(node) else 0
			offs.append(int(node.position.y - at.y))
		print("DODGE knocked down: ", down, "  ended off the line by ", offs, " px  scares: ", GameState.city_memory.misses.size())
		Input.action_release("move_up")

## --props-demo: drive east through the roadworks cones; a bin on the plaza edge is knocked over and spills litter, and
## a pedestrian walks round a standing crate (dots mark the way they went); freezes mid-tumble and prints PROPS and SIDESTEP lines.
var _pd_walker: Dictionary = {}
var _pd_bin := -1
var _pd_prop := Vector2.ZERO
var _pd_trail: Line2D
var _pd_start := Vector2.ZERO
var _pd_near := INF
var _pd_off := 0.0

func _props_demo(frame: int) -> void:
	var at := Vector2(197 * 32 - 70, 2 * 32 + 12)
	var sp: StreetPropsView = m.street_props
	if frame == 4:
		m.player.position = at
		m.car.restore(at, 0.0, VehicleMath.FUEL_MAX, VehicleMath.HEALTH_MAX)
		m.car.enter()
		var bins: Array = []
		var crates: Array = []
		for i in sp.states.size():
			if sp.states[i]["kind"] == "bin":
				bins.append(i)
			elif sp.states[i]["kind"] == "crate":
				crates.append(i)
		_pd_prop = Vector2(197 * 32 + 20, 3 * 32 + 15)
		_pd_bin = bins[0]
		for pair in [[_pd_bin, Vector2(at.x + 150, 3 * 32 + 22)], [crates[0], _pd_prop]]:
			sp.states[pair[0]] = PropPhysics.rest(sp.states[pair[0]]["kind"], pair[1])
			sp._show(pair[0])
	if frame == 10:
		sp.knock(_pd_bin, Vector2(95, 30))
	if frame == 4:
		m.folk.car = null   # this walker is here to show the sidestep, not the leap from the car
	if frame == 5 and not m.folk.walkers.is_empty():
		for w in m.folk.walkers:
			if not bool(w["cop"]):
				_pd_walker = w
				break
		for w in m.folk.walkers:   # nobody else crowding the demo walker (separation would nudge its line about)
			var other: Node2D = w["node"]
			if w != _pd_walker and other.position.distance_to(_pd_prop) < 90.0:
				other.position += Vector2(0, 260)
				w["wait"] = 30.0
		_pd_start = Vector2(_pd_prop.x - 25.0, 3.55 * 32.0)
		(_pd_walker["node"] as Node2D).position = _pd_start
		_pd_walker["lane"] = 0.0
		_pd_walker["wait"] = 0.0
		_pd_walker["off"] = Vector2.ZERO
		_pd_walker["side"] = 0
		var path: Array[Vector2i] = []
		for x in range(197, 207):
			path.append(Vector2i(x, 3))
		_pd_walker["path"] = path
		_pd_walker["kind"] = "plaza"
		_pd_trail = Line2D.new()
		_pd_trail.width = 1.0
		_pd_trail.default_color = Color(1.0, 0.95, 0.4, 0.9)
		_pd_trail.z_index = 5
		m.world.add_child(_pd_trail)
	if frame > 5 and frame <= 17 and not _pd_walker.is_empty() and is_instance_valid(_pd_walker["node"]):
		var pos: Vector2 = (_pd_walker["node"] as Node2D).position
		_pd_trail.add_point(pos)
		_pd_near = minf(_pd_near, pos.distance_to(_pd_prop))
		_pd_off = maxf(_pd_off, (_pd_walker.get("off", Vector2.ZERO) as Vector2).length())
	if frame == 8:
		m.car.restore(at, 0.0, VehicleMath.FUEL_MAX, VehicleMath.HEALTH_MAX)
		m.car.vel = Vector2(170, 0)
		m.car.sprite.settle(m.car.vel)
		Input.action_press("move_up")
	if frame == 15:
		Input.action_release("move_up")
		var flying := 0
		var moved := 0
		for s in sp.states:
			flying += 1 if float(s["z"]) > 0.0 else 0
			moved += 1 if (s["pos"] as Vector2).distance_to(s["home"]) > 4.0 else 0
		print("PROPS moved: ", moved, "  in the air: ", flying, "  car speed: ", int(m.car.vel.length()), "  litter bits: ", sp.litter_count())
		sp.hold = true
		m.car.set_physics_process(false)
	if frame == 17 and not _pd_walker.is_empty() and is_instance_valid(_pd_walker["node"]):
		var end: Vector2 = (_pd_walker["node"] as Node2D).position
		var past := end.x > _pd_prop.x and _pd_start.x < _pd_prop.x
		var round_it := past and _pd_off > 6.0 and _pd_near > float(PropPhysics.KINDS["crate"]["radius"])
		print("SIDESTEP walker went round the crate: ", round_it, "  max sidestep ", int(round(_pd_off)), " px  closest ", int(round(_pd_near)), " px  now ", int(end.x - _pd_prop.x), " px past it")

var _herd: Array = []        # --herd-demo: the animals in the car's way
var _herd_at := Vector2.ZERO
var _herd_under: Dictionary = {}
var _herd_off_land := 0
var _herd_top: Dictionary = {}

## Fish brought up by the bank, then somebody runs past: they dart off leaving rings.
func _startle_demo(frame: int) -> void:
	if frame < 3 or frame > 9:
		return
	var water: Vector2 = m.player.position + Vector2(10, 46)
	var n := 0
	for f in m.world.fish:
		if n >= 4:
			break
		if frame < 6:
			f.position = water + Vector2(n * 44 - 66, (n % 2) * 26)
			f.target = f.position
		elif frame == 6:
			f.startle(m.player.position)
			print("STARTLE fish ", n, " dart ", f.dart_v.round())
		n += 1

func _herd_demo(frame: int) -> void:
	## Drive east through a mixed herd on open grass; print who scattered and whether anyone stayed under the car.
	if frame == 3:
		m.car.collision_mask = 0   # this demo is about the animals: a prop in a late-built chunk must not wreck the car
		var pc := Vector2i((m.player.position / 32.0).floor())
		var best := Vector2i.MAX
		for dy in range(-40, 41):
			for dx in range(-50, 51):
				var c := pc + Vector2i(dx, dy)
				if best != Vector2i.MAX and (c - pc).length_squared() >= (best - pc).length_squared():
					continue
				var open := true
				for x in range(-2, 14):
					for y in range(-2, 3):
						var cell := c + Vector2i(x, y)
						if open and not (m.animals._land(cell) and AnimalModel.wild_ok(cell)):
							open = false
				if open:
					best = c
		if best == Vector2i.MAX:
			print("HERD no open strip found")
			return
		_herd_at = Vector2(best) * 32.0 + Vector2(16, 16)
		for c in m.animals.critters.duplicate():   # clear the stage of the roaming wild ones
			if c["wild"] and (c["node"] as Node2D).position.distance_to(_herd_at + Vector2(240, 0)) < 450.0:
				(c["node"] as Node2D).queue_free()
				m.animals.critters.erase(c)
		m.player.position = _herd_at
		m.car.restore(_herd_at, 0.0, VehicleMath.FUEL_MAX, VehicleMath.HEALTH_MAX)
		m.car.enter()
		var line := [["rabbit", 120, -7], ["chicken", 140, 9], ["deer", 175, -5], ["sheep", 190, 10], ["cow", 220, -9], ["chicken", 235, 8], ["rabbit", 260, 4], ["boar", 285, -4]]
		for a in line:
			m.animals._spawn(a[0], _herd_at + Vector2(a[1], a[2]), null)
			m.animals.critters[-1]["t"] = 30.0
			_herd.append(m.animals.critters[-1])
		m.animals.scares.clear()
	if _herd.is_empty():
		return
	if frame >= 8 and frame < 28:
		m.car.vel = Vector2(170, 0)
		Input.action_press("move_up")
	for i in _herd.size():
		var c: Dictionary = _herd[i]
		var pos: Vector2 = (c["node"] as Node2D).position
		var lift: float = -(c["sprite"] as Sprite2D).offset.y - float(AnimalView.LOOK[c["id"]]["y"])
		_herd_top[c["id"]] = maxf(float(_herd_top.get(c["id"], 0.0)), lift)
		if not m.animals._land(Vector2i((pos / 32.0).floor())):
			_herd_off_land += 1
		if lift < 3.0 and CarBody.in_footprint(pos - m.car.position, m.car.heading, -4.0):
			_herd_under[i] = true
	if frame == 28:
		var off: Array = []
		for c in _herd:
			off.append("%s %d" % [c["id"], int(absf((c["node"] as Node2D).position.y - _herd_at.y))])
		var tops: Array = []
		for id in _herd_top:
			tops.append("%s %d" % [id, int(_herd_top[id])])
		print("HERD spawned %d scattered %s feathers %d under_car %d off_land %d car_drove %d px  car_health %d  highest %s  ended off the line %s" % [_herd.size(), m.animals.scares, m.animals.feathers_shed, _herd_under.size(), _herd_off_land, int(m.car.position.x - _herd_at.x), int(m.car.health), tops, off])
		Input.action_release("move_up")

func on_process() -> void:
	if "--stream-bench" in OS.get_cmdline_user_args():
		_stream_bench()
	if "--startle-demo" in OS.get_cmdline_user_args():
		_startle_demo(Engine.get_process_frames())
	if "--herd-demo" in OS.get_cmdline_user_args():
		_herd_demo(Engine.get_process_frames())
	if "--requests-demo" in OS.get_cmdline_user_args():
		_requests_demo(Engine.get_process_frames())
	if "--gift-demo" in OS.get_cmdline_user_args():
		_gift_demo(Engine.get_process_frames())
	for ka in OS.get_cmdline_user_args():
		if ka == "--knock-door-demo" or ka.begins_with("--knock-door-demo="):
			_door_demo(Engine.get_process_frames(), ka.get_slice("=", 1) if ka.contains("=") else "")
	if "--props-demo" in OS.get_cmdline_user_args():
		_props_demo(Engine.get_process_frames())
	if "--dodge-demo" in OS.get_cmdline_user_args():
		_dodge_demo(Engine.get_process_frames())
	if "--spark-demo" in OS.get_cmdline_user_args():
		_spark_demo(Engine.get_process_frames())
	if "--boar-demo" in OS.get_cmdline_user_args():
		_boar_demo(Engine.get_process_frames())
	if "--arrowhit-demo" in OS.get_cmdline_user_args():
		_arrowhit_demo(Engine.get_process_frames())
	if "--arrowsplash-demo" in OS.get_cmdline_user_args():
		_arrowsplash_demo(Engine.get_process_frames())
	for ca in OS.get_cmdline_user_args():   # QA (--commute-demo=greet|grudge): walk up to a resident and press E
		if ca == "--commute-demo=greet" or ca == "--commute-demo=grudge":
			if Engine.get_process_frames() == 20 and not m.commute.bodies.is_empty():
				var who: String = m.commute.bodies.keys()[0]
				if ca.ends_with("grudge"):
					m.robbery.model.house(String(m.commute.bodies[who]["info"]["home"]))["grudge"] = true
				m.player.position = (m.commute.bodies[who]["node"] as Node2D).position + Vector2(26, 2)
			if Engine.get_process_frames() == 22:
				var ev := InputEventAction.new()
				ev.action = "interact"
				ev.pressed = true
				m._unhandled_input(ev)
				print("COMMUTE greet: ", m.toast.text)
	if Array(OS.get_cmdline_user_args()).any(func(a: String): return a.begins_with("--commute-demo")) and Engine.get_process_frames() == 3:   # screenshot helper: stand where most residents are walking
		var hr: float = NpcSchedule.hour_of(GameState.clock.minutes)
		if absf(hr - roundf(hr)) < 0.05:   # a whole --hour: nudge on so they have stepped out
			GameState.clock.minutes += 18.0
		var out := Commute.outside(NpcSchedule.hour_of(GameState.clock.minutes))
		var best: Array = []
		for a in out:
			var group: Array = out.filter(func(b): return absf(b["pos"].x - a["pos"].x) < 180.0 and absf(b["pos"].y - a["pos"].y) < 90.0)
			if group.size() > best.size():
				best = group
		if not best.is_empty():
			var mid := Vector2.ZERO
			for g in best:
				mid += g["pos"] / best.size()
			m.player.position = mid + Vector2(0, 8)
		for a in out:
			print("COMMUTE ", Commute.tag(a), " at ", Vector2i((a["pos"] / 32.0).floor()))
	for fa in OS.get_cmdline_user_args():   # screenshot helper (--sealegend-demo=<fish id>): its sighting, seen from the pier head in its hours
		if fa.begins_with("--sealegend-demo=") and Engine.get_process_frames() == 3 and m.fish_table.has(fa.get_slice("=", 1)):
			m.event_fish = fa.get_slice("=", 1)
			GameState.clock.minutes = (float(m.fish_table[m.event_fish]["hours"][0]) + 0.5 - 6.0) * 60.0
			var at := FishEvents.spot_for(m.fish_table[m.event_fish], m.world.gen.dock, func(c: Vector2i) -> float: return m.world.gen.sdf_at(c.x, c.y))
			m.fish_event_view.show_at(at)
			m.player.position = (Vector2(at.x, HarbourModel.HEAD.end.y - 1) + Vector2(0.5, 0.6)) * 32.0
			m.player.facing = PlayerMath.Facing.DOWN
			m.hud.legend_on = false
			m._say(String(m.fish_events["events"][m.event_fish]))
			m.toast_t = 8.0
			print("sea legend ", m.event_fish, " at ", at)
	if "--fishevent-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:
		if m.event_fish != "" and bool(m.fish_table[m.event_fish].get("sea", false)):   # this screen is the lake one (--sealegend-demo= for the sea)
			m.event_fish = "river_king"
			m.fish_event_view.show_at(FishEvents.spot_for(m.fish_table[m.event_fish], m.world.gen.dock, func(c: Vector2i) -> float: return m.world.gen.sdf_at(c.x, c.y)))
		var s: Vector2i = m.fish_event_view.spot
		print("fish event ", m.event_fish, " at ", s)
		if s.x >= 0:
			m.player.position = Vector2(s) * 32.0 + Vector2(60, -14)
	if "--citytraffic-debug" in OS.get_cmdline_user_args() and Engine.get_process_frames() % 40 == 0:
		print("CITYTRAFFIC ", m.player.position, " sprays=", (m.get_node("TrafficFx") as TrafficFx).sprays, "\n", m.city_traffic.debug_text())
	if "--traffic-debug" in OS.get_cmdline_user_args() and Engine.get_process_frames() % 40 == 0:
		print("TRAFFIC ", m.player.position, "\n", m.traffic.debug_text())
	if "--treasure-demo" in OS.get_cmdline_user_args() and m.fishing.state == Fishing.State.REELING and not m.fishing.treasure_on:  # screenshot helper: a chest in the reel track
		m.fishing.treasure_on = true
		m.fishing.treasure_pos = 0.75
		m.fishing.treasure_prog = 0.45
	if "--leap-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 20:  # screenshot helper: a carp leaps from the water into your arms
		m.fish_fx.target = m.player.position + Vector2(70, 80)
		m.fish_fx.leap("carp")
	if "--knock-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 30:  # screenshot helper: the nearest pedestrian is knocked out
		var best: Array = []
		for t in m.folk.targets():
			if best.is_empty() or (t[0] as Node2D).position.distance_to(m.player.position) < (best[0] as Node2D).position.distance_to(m.player.position):
				best = t
		if not best.is_empty():
			m.combat._hurt(best[0], m.combat._state(best[0], best[1]), 999.0, 1.0, m.player.position)
	if "--crime-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 30:  # screenshot helper: a theft in Port Halden; pedestrians flee
		m.police.commit("theft", m.player.position)
	if "--map-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:  # screenshot helper: world map open
		m.map_view.toggle()
	if m._arg_prefix("--story-demo") and Engine.get_process_frames() == 3:  # screenshot helper: quest journal with a few beats done (=N: show page N; --story-late: one step left)
		GameState.story.notify("enter_farmhouse")
		GameState.debt_paid = 500
		m.story_view.poll(2)
		if "--story-late" in OS.get_cmdline_user_args():
			var ids := []
			for q in GameState.story.quests:
				for s in q["steps"]:
					ids.append(str(s["id"]))
			GameState.story.from_array(ids.slice(0, -1))
			GameState.debt_paid = 2500
			GameState.rep_honest = 100
			GameState.rep_street = 100
		m.story_view.toggle_log()
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--story-demo="):
				m.story_view.turn(int(a.get_slice("=", 1)) - 1 - m.story_view.page)
	if "--hunt-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:  # screenshot helper: wildlife around the player, a deer and a rabbit right in front of the club
		GameState.bag.add("club", 1)
		for id in ["deer", "rabbit", "boar"]:
			m.animals._spawn(id, m.player.position + Vector2(40 + 26 * ["deer", "rabbit", "boar"].find(id), -6), null)
		m.animals._spawn("deer", m.player.position + Vector2(-60, 30), null)
	if "--hunt-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 12:
		m.animals.hunt(m.player.position, Vector2.RIGHT, CombatModel.weapon("club"))
		m.animals.hunt(m.player.position, Vector2.RIGHT, CombatModel.weapon("club"))
	if "--bow-demo" in OS.get_cmdline_user_args():   # screenshot helper: two arrows stuck, one in flight, the third drawn at a deer
		var fr := Engine.get_process_frames()
		if fr == 3:
			GameState.bag.add("arrow", 12)
			if not "bow" in GameState.tools_owned:
				GameState.tools_owned.append("bow")
			m.hotbar.selected = ToolUse.TOOLS.find("club")
			m.hotbar.melee_idx = 1
			m.player.facing = PlayerMath.Facing.RIGHT
			m.animals._spawn("deer", m.player.position + Vector2(150, 4), null)
			m.bow.stuck.append({"pos": m.player.position + Vector2(70, 34), "angle": 0.25, "t": 40.0})
			m.bow.stuck.append({"pos": m.player.position + Vector2(104, -26), "angle": -0.15, "t": 40.0})
		if fr == 5:
			m.bow.aim = Vector2(1.0, 0.45)
			m.bow.loose(1.0)
		if fr >= 6 and not m.bow.drawing:
			m.bow.cd = 0.0
			m.bow.press()
		if fr >= 6:
			m.mouse_aim = false
			m.player.facing = PlayerMath.Facing.RIGHT
	if "--ferry-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:   # screenshot helper: stand by the pier-head ferry post
		GameState.money = maxi(GameState.money, 100)
		m.player.position = (Vector2(FerryModel.HARBOUR_LANDING) + Vector2(0.5, 0.6)) * 32.0
	if "--ferry-demo" in OS.get_cmdline_user_args() and "--crossing" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 8:   # ... and board
		FerryActions.run(m, true)
	if "--isle-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:   # screenshot helper: on Gull Isle's beach beside today's first find
		var spot: Vector2i = IsleModel.forage(GameState.clock.day, false)[0]["cell"]
		var inland := Vector2(IsleModel.CENTER - Vector2(spot)).normalized() * 2.2
		m.player.position = (Vector2(spot) + Vector2(0.5, 0.6) + inland) * 32.0
	for a in OS.get_cmdline_user_args():   # QA: --sfx-log=N prints the sounds played by frame N, with no scripted input
		if a.begins_with("--sfx-log=") and Engine.get_process_frames() == int(a.get_slice("=", 1)):
			print("SFX ", m.sfx_director.sfx.play_counts)
	if "--sfx-log" in OS.get_cmdline_user_args():   # QA: walk, shoot, spend money; print which sounds played and the ambience mix
		var f := Engine.get_process_frames()
		if f == 3:
			Input.action_press("move_left")
		if f == 30:
			Input.action_release("move_left")
			GameState.money += 5
			GameState.bag.add("arrow", 3)
			GameState.tools_owned = ToolKit.all_tools()
			GameState.tools_owned.append("bow")
			m.hotbar.selected = ToolUse.TOOLS.find("club")
			m.hotbar.melee_idx = 1
			m.bow.cd = 0.0
			m.bow.press()
		if f == 34:
			m.bow.held_t = BowMath.DRAW_TIME
			m.bow.release()
		if f == 38:
			m.inv_view.visible = true
		if f == 55:
			print("SFX ", m.sfx_director.sfx.play_counts, " ambience ", m.sfx_director.sfx.ambience, " music ", m.sfx_director.music.starts, " gain ", m.sfx_director.music.gain)
	if "--perfect-demo" in OS.get_cmdline_user_args() and m.bow.drawing:   # with --bow-demo: hold the string inside the perfect window
		m.bow.held_t = BowMath.DRAW_TIME + 0.05
	if "--shop-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:  # screenshot helper: the stall with a glut of turnips already sold
		GameState.bag.add("turnip", 12)
		GameState.bag.add("carp", 2)
		GameState.market.record("turnip", 10)
		m.shop.open()
	if "--shop-city" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 4:   # with --shop-demo: the General store's BUY list, at the city-only goods
		m.shop.open(true)
		m.shop.menu.switch_tab()
		m.shop.menu.cursor = 4
	if "--shop-buy" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 4:   # with --shop-demo: the long BUY list, scrolled
		m.shop.menu.switch_tab()
		m.shop.menu.cursor = 14
	if "--craft-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:   # screenshot helper: the craft menu with wood, new-game toolbelt
		GameState.tools_owned = ToolKit.start()
		GameState.bag.add("wood", 5)
		m.craft_view.open()
	if "--smelt-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:  # screenshot helper: the furnace menu with ore in the bag
		GameState.bag.add("copper_ore", 4)
		GameState.bag.add("coal", 2)
		GameState.bag.add("iron_ore", 1)
		m.smelt_view.open()
	for a in OS.get_cmdline_user_args():   # screenshot helper: --shift-demo=timing|sequence|balance opens the job mini-game mid-play
		if a.begins_with("--shift-demo=") and Engine.get_process_frames() == 3:
			var k := a.get_slice("=", 1)
			m.jobs.game_view.open("farmhand", k, 1, 40, 7)
		if a.begins_with("--shift-demo=") and Engine.get_process_frames() == 14 and m.jobs.game_view.visible:
			var g: ShiftGame = m.jobs.game_view.game
			if g.kind == "timing":
				g.t = 0.9 / ShiftGame.timing_speed(0) * 1.0
				g.press_action()
			elif g.kind == "sequence":
				g.press_dir(g.seq[0])
				g.press_dir(g.seq[1])
	if "--crow-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 2:   # screenshot helper: ripe turnips with crows 5 tiles away (use --hour=9)
		var pc2 := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))
		for dx in 3:
			var cell := pc2 + Vector2i(dx + 3, -2)
			GameState.farm.till(cell)
			GameState.farm.soil[cell].crop = "turnip"
			GameState.farm.soil[cell].age = 99
	if "--forge-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:  # screenshot helper: the anvil menu with bars in the bag
		GameState.bag.add("iron_bar", 6)
		GameState.bag.add("copper_bar", 4)
		GameState.bag.add("hide", 3)
		m.forge_view.open()
	if "--bus-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:  # screenshot helper: the bus stop menu at the homestead stop
		GameState.money = maxi(GameState.money, 60)
		var st: Dictionary = m.bus_stops.stops[0]
		m.player.position = BusModel.arrive_pos(st["cell"])
	if "--bus-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 8:
		m._open_bus(m.bus_stops.near())
	if "--bus-demo=ride" in OS.get_cmdline_user_args():   # QA: take the first listed bus from the homestead through the real menu path
		if Engine.get_process_frames() == 3:
			GameState.money = 100
			m.player.position = BusModel.arrive_pos(m.bus_stops.stops[0]["cell"])
		elif Engine.get_process_frames() == 8:
			m._open_bus(m.bus_stops.near())
		elif Engine.get_process_frames() == 11:
			m.bus_view._try(0)
			print("BUS RIDE money=%d time=%s at=%s menu=%s" % [GameState.money, GameState.clock.time_string(), m.player.position / 32.0, m.bus_view.visible])
	if "--butcher-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:  # screenshot helper: the butcher block menu with game in the bag
		GameState.bag.add("raw_meat", 4)
		GameState.bag.add("hide", 5)
		GameState.bag.add("feather", 2)
		GameState.bag.add("leather", 3)
		m.butcher_view.open()
	if "--cafe-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:  # screenshot helper: the cafe manager's desk, level 2 with a cook
		GameState.money = 4000
		GameState.business.buy(9999, 9)
		GameState.business.buy(9999, 9)
		GameState.business.hire("cook")
		GameState.business.set_menu("coffee")
		GameState.business.till = 240
		m.cafe_view.open()
		m.cafe_view.cursor = 2
	if "--cave-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:  # screenshot helper: stand inside the mine with a pickaxe
		GameState.energy.value = 100.0
		m.cave.enter(GameState.clock.day)
	if "--cave-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 40 and m.cave.active and not ("--cart-demo" in OS.get_cmdline_user_args()):
		var ore: Vector2i = m.cave.model.ores.keys()[0]
		m.player.position = m.cave.px(ore) + Vector2(16, 48)
		if "--cave-walls" in OS.get_cmdline_user_args():   # stand beside a torch and a wall edge
			m.player.position = m.cave.px(m.cave.model.torches[1]) + Vector2(16, 48)
	if m._arg_prefix("--cave-floor") and Engine.get_process_frames() == 40 and m.cave.active:   # screenshot helper: --cave-floor=3 goes down the ladders
		var fl := 3
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--cave-floor="):
				fl = int(a.substr(13))
		m.cave.busy = false
		m.cave._do_change_floor(fl, true)
	if m._arg_prefix("--cave-floor") and Engine.get_process_frames() == 60 and m.cave.active:
		var spots: Array = m.cave.model.crab_spawns + m.cave.model.slime_spawns
		if not spots.is_empty():
			m.player.position = m.cave.px(spots[0]) + Vector2(16, 90)
		if "--cave-ladder" in OS.get_cmdline_user_args() and m.cave.model.has_ladder_down():
			m.player.position = m.cave.px(m.cave.model.ladder_down) + Vector2(16, -40)
	if "--boss-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 62 and m.cave.active and m.cave.boss != null:   # with --cave-demo --cave-floor=6: the Warden mid-slam, enraged
		m.player.position = m.cave.boss.model.pos + Vector2(52, 40)
		m.player.facing = PlayerMath.Facing.UP
		GameState.warden_day = -1
		m.cave.boss.model.take_hit(400.0 * 0.9)
	if "--boulder-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 62 and m.cave.active and m.cave.boss != null:   # with --cave-demo --cave-floor=6: the Warden aims a boulder (thrown about 22 frames later at 10 fps)
		m.player.position = m.cave.boss.model.pos + Vector2(136, 46)
		m.player.facing = PlayerMath.Facing.LEFT
		GameState.warden_day = -1
		m.cave.boss.model.start_aim(m.player.position)
	if "--prop-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 62 and m.cave.active and m.cave.boss != null:   # with --cave-demo --cave-floor=6: a boulder thrown at a standing pillar
		var bm: BossModel = m.cave.boss.model
		var centre: Vector2 = CaveView.ORIGIN + Vector2(CaveModel.HALL_CENTRE) * 32.0
		for prop in bm.props:
			var mid: Vector2 = (prop["rect"] as Rect2).get_center()
			if prop["kind"] == "pillar" and mid.x < centre.x:
				var inward := (centre - mid).normalized()
				bm.pos = mid + inward * 150.0
				m.player.position = mid + inward * 44.0 + inward.orthogonal() * 90.0
				GameState.warden_day = -1
				bm.start_aim(mid)
				bm.aim_dir = (mid - bm.pos).normalized()
				bm.set_meta("demo_aim", mid)
				break
	if "--prop-demo" in OS.get_cmdline_user_args() and m.cave.active and m.cave.boss != null and m.cave.boss.model.state == "aim" and m.cave.boss.model.has_meta("demo_aim"):
		m.cave.boss.model.aim_dir = ((m.cave.boss.model.get_meta("demo_aim") as Vector2) - m.cave.boss.model.pos).normalized()
	if "--cart-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 44 and m.cave.active:   # with --cave-demo: ride the mine cart down the track
		var at := CartMath.pos_at(m.cave.cart_pts, 0.0)
		m.player.position = at + Vector2(0, 20)
		if "--cart-haul" in OS.get_cmdline_user_args():   # with --cart-demo: a mixed load of ore goes from the bag into the cart
			for id in CartCargo.ORES:
				GameState.bag.add(id, 9)
			m.cave.board()
			m.cave.load_cargo()
		else:
			m.cave.board()
	if m._arg_prefix("--sports-demo") and Engine.get_process_frames() == 3:   # screenshot helper: --sports-demo=hoops|penalty|boxing
		var mode := "hoops"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--sports-demo="):
				mode = a.substr(14)
		GameState.money = maxi(GameState.money, 100)
		m.sports.open(mode)
		if mode == "boxing":
			m.sports.tele = 1
			m.sports.tele_t = 0.2
	if "--pebble-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:
		_pebble_demo()
	if m._arg_prefix("--ride-demo") and Engine.get_process_frames() == 3:   # screenshot helper: gallop a tamed horse (=cow: a cow; --ride-face=up|left|right; --ride-gear)
		var kind := "cow" if "--ride-demo=cow" in OS.get_cmdline_user_args() else "horse"
		var way := "down"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--ride-face="):
				way = a.get_slice("=", 1)
		var worn := {"coat": "fur_coat", "saddle": "saddle", "armour": "armour"} if "--ride-gear" in OS.get_cmdline_user_args() else {}
		var st := {"id": kind, "trust": 100.0, "hunger": 0.0, "gear": worn, "bond": 80}
		GameState.animals.append(st)
		m.animals._spawn(kind, m.player.position, st)
		m.animals._mount(m.animals.critters[m.animals.critters.size() - 1])
		Input.action_press("move_" + way)
		Input.action_press("sprint")
	if m._arg_prefix("--hangar-demo") and Engine.get_process_frames() == 3:   # --hangar-demo | =card | =lift | =glimpse
		var mode := "card" if "--hangar-demo=card" in OS.get_cmdline_user_args() else ""
		m.hangar.open(mode == "card")
		m.hangar.demo_pos = Vector2(6.5 * 32.0, 6.5 * 32.0)
		m.hangar.opened = [2]
		if mode == "card":   # through the open partition door, beside the richest case
			m.hangar.opened = []
			m.hangar.run.door_open = true
			m.hangar.demo_pos = Vector2(48, 78)
		if "--hangar-demo=lift" in OS.get_cmdline_user_args():   # sneaking behind the guard, holding interact
			Input.action_press("sneak")
			m.hangar.demo_lift = true
	if "--hangar-demo=glimpse" in OS.get_cmdline_user_args():   # steps into the guard's cone, then hides: he comes to look
		if Engine.get_process_frames() == 3:
			m.hangar.run.t = 1.0
			m.hangar.demo_pos = Vector2(HangarGuard.state(1.0)["pos"]) + Vector2(62, 10)
		elif Engine.get_process_frames() == 9:
			m.hangar.demo_pos = Vector2(20, 250)
	if m._arg_prefix("--xc-demo"):   # meadow cross-country on a tamed horse; =ride steers and jumps by itself
		_xc_demo(Engine.get_process_frames())
	if m._arg_prefix("--bankjob-demo"):
		_bankjob_demo(Engine.get_process_frames())
	if m._arg_prefix("--hoopmatch-demo") and Engine.get_process_frames() == 3:
		_hoopmatch_demo()
	if "--hoopmatch-demo=world" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 10:   # the real path: press E at the hoop
		var press := InputEventAction.new()
		press.action = "interact"
		press.pressed = true
		Input.parse_input_event(press)
	if m._arg_prefix("--football-demo") and Engine.get_process_frames() == 3:
		# screenshot helper: --football-demo=lobby|play|goal|replay|result (with --rain for a wet pitch)
		var fv: FootballView = m.football_view
		fv.rain = m.rain_today
		fv.open()
		var args := OS.get_cmdline_user_args()
		if not ("--football-demo=lobby" in args):
			GameState.money = maxi(GameState.money, 100)
			fv.kick_off(7)
			fv.game.auto = true
			var warm := 9.0
			if "--football-demo=goal" in args:
				while int(fv.game.score[0]) + int(fv.game.score[1]) == 0 and not fv.game.finished:
					fv.game.update(FootballMatch.TICK)
				fv.game.events = ["goal0" if int(fv.game.score[0]) > 0 else "goal1"]
			elif "--football-demo=replay" in args:   # play on to a goal, recording, then roll to just before it
				while not fv.replay.playing and not fv.game.finished:
					fv.game.update(FootballMatch.TICK)
					fv.replay.record(fv.game)
					fv._drain_events()
				fv.replay.lead = 0.0
				fv.replay.head = fv.replay.newest() - 0.7
				fv.banner_t = 0.0
				fv.confetti = []
			elif "--football-demo=result" in args:
				while not fv.game.finished:
					fv.game.update(0.2)
			else:
				while warm > 0.0:
					fv.game.update(0.1)
					warm -= 0.1
				fv.game.events = []
				fv.banner_t = 0.0
	if "--bike-demo=world" in OS.get_cmdline_user_args():   # the real path: stand at the rack, face it, press E
		if Engine.get_process_frames() == 3:
			m.player.position = Vector2(CircuitModel.BIKE_CELL) * 32.0 + Vector2(16, 48)
			m.player.facing = PlayerMath.Facing.UP
			m.mouse_aim = false
		if Engine.get_process_frames() == 10:
			var press := InputEventAction.new()
			press.action = "interact"
			press.pressed = true
			m._unhandled_input(press)
	elif m._arg_prefix("--bike-demo") and Engine.get_process_frames() == 3:
		# screenshot helper (add --rain for a wet road; --bike-demo=grid|result): mid-race, you on a wheel heading into a
		# bend, and the last rival forced to take it far too fast so the slide, skid and spray paths all draw
		GameState.money = maxi(GameState.money, 100)
		m.player.set_physics_process(false)
		var bv: BikeView = m.bike_view
		bv.rain = m.rain_today
		bv.open(5)
		if not ("--bike-demo=grid" in OS.get_cmdline_user_args()):
			bv.auto_pilot = true
			bv._start()
			bv.banner_t = 0.0
			while not bv.finished and bv.t < 55.0:
				bv._tick(bv._player_input())
				var s := float(bv.riders[0]["s"])
				if bv.t > 22.0 and float(bv.riders[0]["draft"]) > 0.5 and BikeModel.radius(s + 16.0) < 24.0 and not ("--bike-demo=result" in OS.get_cmdline_user_args()):
					break
			if "--bike-demo=result" in OS.get_cmdline_user_args():
				while not bv.finished:
					bv._tick(bv._player_input())
			else:
				var last := 1
				for i in range(1, BikeModel.RIDERS):
					if float(bv.riders[i]["s"]) < float(bv.riders[last]["s"]):
						last = i
				var rr: Dictionary = bv.riders[last]
				rr["v"] = BikeModel.corner_limit(float(rr["s"]), float(rr["l"]), bv.wet) * 1.4
				rr["safe"] = 0.0
				bv._tick(bv._player_input())
	if "--derby-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:
		GameState.money = maxi(GameState.money, 300)
		m.derby.open()
		m.derby.countdown = 0.0
		m.derby.bet = 50
		m.derby.force_gallop = true
	if m._arg_prefix("--homeup-demo") and Engine.get_process_frames() == 2:   # screen homeup: farmhouse upgrades built (=1 first tier)
		var tiers := 1 if "--homeup-demo=1" in OS.get_cmdline_user_args() else 2
		for id in GameState.home.ids():
			GameState.home.levels[id] = tiers
	if m._arg_prefix("--enter-demo") and Engine.get_process_frames() == 3:
		var kind := "farmhouse"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--enter-demo="):
				kind = a.substr(13)
		if "--dog-demo" in OS.get_cmdline_user_args():   # screenshot helper: this house keeps a guard dog
			m.robbery.model.house(kind)["dog"] = true
		if "--safe-demo" in OS.get_cmdline_user_args():   # screenshot helper: this house has a safe and an armed alarm
			var hh: Dictionary = m.robbery.model.house(kind)
			hh["locked"] = false
			hh["safe"] = true
			hh["alarm"] = true
			hh["alarm_armed"] = true
		for b in m.town.buildings:
			if b["id"] == kind:
				m.player.position = TownModel.sprite_bottom_center(b) + Vector2(0, 40)
				m.interior.enter(b)
	if "--dry-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 40 and m.interior.active:   # screen drystove (with --enter-demo=farmhouse): soaked, steaming beside the stove
		m.player.position = InteriorView.ORIGIN + Vector2(4.5, 1.7) * 32.0
		m.player.facing = PlayerMath.Facing.UP
		m.player.chill = IceMath.CHILL_T * 0.9
	if "--steal-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 10 and not m.car_theft.slots.is_empty():   # screenshot helper: stand beside the first parked car and hot-wire it
		var sl: Dictionary = m.car_theft.slots[0]
		m.player.position = (Vector2(sl["cell"]) + Vector2(0.5, 1.5)) * 32.0
	if "--steal-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 14:
		GameState.rep_street = 200   # odds 90%
		m.car_theft.try_steal(0, 12.0)
	var plates_args := OS.get_cmdline_user_args()
	if "--plates-demo" in plates_args or "--plates-demo=bare" in plates_args:   # QA: hot-wire a car, a beat officer stays beside it; =bare has no plates
		var pf := Engine.get_process_frames()
		if pf == 10 and not m.car_theft.slots.is_empty():
			m.player.position = (Vector2(m.car_theft.slots[0]["cell"]) + Vector2(0.5, 1.5)) * 32.0
			if "--plates-demo" in plates_args:
				GameState.bag.add(HotPlates.ID, 1)
		if pf == 14:
			GameState.rep_street = 200
			for i in 20:
				if m.car_theft.hot.is_empty():
					m.car_theft.try_steal(0, 12.0)
		if pf == 16:
			m.police.clear_heat()
		for w in m.folk.walkers:
			if pf > 16 and bool(w["cop"]):
				(w["node"] as Node2D).position = m.car.position + Vector2(70, 30)
				break
		if pf > 16 and pf % 10 == 0:
			print("PLATESDEMO f=%d hot=%s fitted=%s bag=%d heat=%.1f watched=%s%s" % [pf, not m.car_theft.hot.is_empty(), GameState.plates_fitted, GameState.bag.count(HotPlates.ID), m.police.heat, m.police.watched, m.car_theft.plate_tag()])
	for aa in OS.get_cmdline_user_args():   # screenshot helper: the quay fish auction (--auction-demo, =bid, =sold)
		if aa == "--auction-demo" or aa.begins_with("--auction-demo="):
			_auction_demo(aa.get_slice("=", 1) if "=" in aa else "pick")
	for ta in OS.get_cmdline_user_args():   # screenshot helper: a price board (--trade-demo, =done, =stand, =homestead, =gull_isle, =highlands; ,stand shows the board in the world)
		if ta == "--trade-demo" or ta.begins_with("--trade-demo="):
			_trade_demo(ta.get_slice("=", 1) if "=" in ta else "halden")
	var dealer_known := "--dealer-demo=known" in OS.get_cmdline_user_args()   # one tier lower: the smoke row is still locked
	if (dealer_known or "--dealer-demo" in OS.get_cmdline_user_args()) and Engine.get_process_frames() == 6:   # screenshot helper: the alley dealer window with a street name
		GameState.rep_street = 15 if dealer_known else 35
		GameState.rep_honest = 32
		GameState.money = 400
		m.police.add_heat(50.0)
		m.player.position = (Vector2(HarbourModel.DEALER_CELL) + Vector2(0.5, 1.6)) * 32.0
	if (dealer_known or "--dealer-demo" in OS.get_cmdline_user_args()) and Engine.get_process_frames() == 12:
		m.dealer.open()
	if "--smoke-demo" in OS.get_cmdline_user_args():
		_smoke_demo()
	if "--alarm-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 20:   # siren flash in the room
		m.robbery.model.add_noise(50.0)
	if "--till-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 14 and m.interior.active:   # stand at the counter of a closed shop
		for f in m.interior.layout["furniture"]:
			if String(f["action"]) in ShopHours.TILL_ACTIONS:
				m.player.position = InteriorView.ORIGIN + (Vector2(f["cell"]) + Vector2(0.5, float(f["size"].y) + 0.5)) * 32.0
				break
	if "--passout-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 8:   # collapse far from home
		GameState.money = 900
		GameState.energy.value = 0.0
	if "--wake-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 14:   # residents wake and shove
		m.robbery.model.add_noise(100.0)
	if "--fish-demo" in OS.get_cmdline_user_args():
		var f := Engine.get_process_frames()
		m.hotbar.selected = 6
		m.player.facing = PlayerMath.Facing.DOWN
		if f == 3:
			var ev := InputEventAction.new()
			ev.action = "use_tool"
			ev.pressed = true
			m._unhandled_input(ev)
		if f == 9:
			m._rod_released()
		if f == 14:
			m.fishing.timer = 0.0
		if f == 24 and m.fishing.state == Fishing.State.BITE and not "--wait-only" in OS.get_cmdline_user_args():
			m.fishing.fish_id = "perch"
			m.fishing.hook()
	if "--hotspot-demo" in OS.get_cmdline_user_args():   # screenshot helper: hold a cast and see the day's hot water ripple
		var f2 := Engine.get_process_frames()
		m.hotbar.selected = 6
		m.player.facing = PlayerMath.Facing.DOWN
		if f2 == 2:
			var pc2 := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))
			var best := 1
			for d in range(1, 60):
				if FishSpots.hot_blocks_near(pc2, d).size() > FishSpots.hot_blocks_near(pc2, best).size():
					best = d
			GameState.clock.day = best
		if f2 == 3:
			var ev2 := InputEventAction.new()
			ev2.action = "use_tool"
			ev2.pressed = true
			m._unhandled_input(ev2)
	if "--chop-demo" in OS.get_cmdline_user_args():
		var f := Engine.get_process_frames()
		m.hotbar.selected = 4
		m.player.facing = PlayerMath.Facing.UP
		if f == 2:  # stand just below the nearest grass tree so the chops land on it
			var best := Vector2i.ZERO
			var bd := 1e9
			for tc in m.world.gen.trees:
				var dd: float = Vector2(tc).distance_to(Vector2(TargetMath.cell_of(m.player.position)))
				if dd < bd and m.world.gen.sdf_at(tc.x, tc.y + 1) > 3.0:
					bd = dd
					best = tc
			m.player.position = TargetMath.center_of(best + Vector2i(0, 1))
		if f > 3 and f % 5 == 0 and f <= 45:
			var ev := InputEventAction.new()
			ev.action = "use_tool"
			ev.pressed = true
			m._unhandled_input(ev)
	if "--farm-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 2:
		var o := TargetMath.cell_of(m.player.position) + Vector2i(2, -2)
		for dx in 5:
			for dy in 3:
				var c := o + Vector2i(dx, dy)
				GameState.farm.till(c)
				GameState.farm.soil[c].watered = (dx + dy) % 2 == 0
				GameState.farm.soil[c].crop = ("pumpkin" if dx == 4 else "tomato" if dx == 3 else "turnip") if dy < 2 else ""
				GameState.farm.soil[c].age = dx
				if dy == 2 and dx % 2 == 1:
					GameState.farm.weeds[c] = 0
		GameState.farm.sprinklers[o + Vector2i(-1, 1)] = true
		GameState.farm.scarecrows[o + Vector2i(-1, 3)] = true
	if "--fx-demo" in OS.get_cmdline_user_args():  # screenshot helper: pickup floaters + level-up burst
		var fr := Engine.get_process_frames()
		if fr == 5:
			m.float_fx.pickup(m.player.position, "wood", 2)
		if fr == 8:
			m.float_fx.pickup(m.player.position, "stone", 1)
		if fr == 10:
			m.float_fx.pickup(m.player.position, "turnip", 3)
	if "--journal-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:
		GameState.journal.record("minnow", 14)
		GameState.journal.record("carp", 38)
		GameState.journal.record("carp", 44)
		m.journal_view.toggle()
	if "--sapling-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:   # screenshot helper: saplings at three ages, a planted tree, a hardwood stump and a fallen log
		var fc := _clear_patch(TargetMath.cell_of(m.player.position))
		m.player.position = TargetMath.center_of(fc)
		var f := GameState.forestry
		for i in 3:
			for row in 2:
				var c := fc + Vector2i(i - 3, row - 1)
				f.plant(c, "acorn" if row == 0 else "pine_cone")
				if f.saplings.has(c):
					f.saplings[c].age = i * 2
		f.grown[fc + Vector2i(3, 0)] = "oak"
		m.forestry_view.spawn_stump(fc + Vector2i(1, 0), 0)
		m.forestry_view.spawn_stump(fc + Vector2i(1, -1), 1)
		m.player.facing = PlayerMath.Facing.RIGHT
		GameState.bag.add("acorn", 3)
		m.hotbar.selected = 9
		m.hotbar.place_idx = Hotbar.PLACEABLES.find("acorn")
		f.rev += 1
		m.forestry_view.use("acorn", fc + Vector2i(0, 1))   # the real hotbar planting path, then one night's growth
		m.forestry_view.new_day()
		var oak := fc + Vector2i(3, 0)
		m.forestry_view.sync()
		GameState.nodes.hit(oak, "axe", 99)
		print("sapling demo: %d saplings, %d acorns left, felled oak sheds %s" % [f.saplings.size(), GameState.bag.count("acorn"), m.forestry_view.fell_drops(oak)])
		GameState.nodes.nodes[oak].stump_days = 0
		GameState.nodes.nodes[oak].hp = ResourceNodes.HP["tree"]
		m.world.sync_props(GameState.nodes)
	if "--pot-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:
		var pc := TargetMath.cell_of(m.player.position)
		for dx in range(-3, 0):
			var c := pc + Vector2i(dx, 1)
			if GameState.pots.place(c, m.world.gen.sdf_at(c.x, c.y)):
				GameState.pots.pots[c]["ready"] = ["crab"] if dx == -2 else []
	if "--snare-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:
		var sc := TargetMath.cell_of(m.player.position)
		for dx in range(1, 4):
			var c := sc + Vector2i(dx, 0)
			if GameState.snares.place(c, 4.0, "meadow"):
				GameState.snares.snares[c]["ready"] = ["raw_meat"] if dx == 2 else []
	if "--artisan-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:   # screenshot helper (with --enter-demo=barn): two machines ready, two working
		GameState.artisan.slots = {"press": {"out": "cheese", "days_left": 0}, "jar1": {"out": "jam", "days_left": 2}, "jar2": {"out": "pickles", "days_left": 0}, "loom": {"out": "cloth", "days_left": 1}}
		GameState.bag.add("milk", 2)
	if "--artisan-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 14 and m.interior.active:
		m.player.position = InteriorView.ORIGIN + Vector2(2.5 * 32.0, 1.6 * 32.0)
		m.player.facing = PlayerMath.Facing.UP
	if "--gear-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:   # screenshot helper: tamed animals in their gear beside the player
		var worn := {"horse": {"coat": "fur_coat", "saddle": "saddle", "armour": "armour"}, "cow": {"coat": "fur_coat", "saddle": "saddle"}, "goat": {"coat": "fur_coat"}, "sheep": {"armour": "armour"}, "chicken": {"armour": "armour"}}
		var i := 0
		for id in worn:
			var at: Vector2 = m.player.position + Vector2(-96.0 + 48.0 * i, 30.0 + 14.0 * (i % 2))
			var st := {"id": id, "trust": 100.0, "hunger": 0.0, "gear": worn[id], "bond": 0, "stay": true, "hx": at.x, "hy": at.y}
			m.animals._spawn(id, at, st)
			i += 1
	if m._arg_prefix("--decor-demo"):
		_decor_demo(m)
	if "--chest-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:
		GameState.chest.add("wood", 30)
		GameState.chest.add("egg", 6)
		GameState.bag.add("stone", 12)
		m.chest_view.open()
	if "--garage-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:
		m.car.health = 60.0
		m.car.fuel = 12.0
		m.garage_view.open()
	if "--kits-demo" in OS.get_cmdline_user_args() or "--kits-demo=menu" in OS.get_cmdline_user_args():   # =menu: the kit page; plain: your fitted car parked beside you
		_kits_demo(m)
	if "--cook-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:
		for id in ["potato", "egg", "turnip", "tomato", "pumpkin", "milk"]:
			GameState.bag.add(id, 2)
		m.cook_view.open()
	if "--upgrade-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:
		GameState.money = 1200
		GameState.home.buy("kitchen", 9999)
		m.upgrade_view.open()
	if "--bag-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:
		for id in ["wood", "stone", "egg", "milk", "minnow", "perch", "golden_koi", "wool", "worm_bait", "pike", "axe_copper"]:
			GameState.bag.add(id, 7)
		m.inv_view.toggle()
		m.inv_view.picked = 2
		GameState.skill_xp = {"farming": 190, "mining": 40, "fishing": 700}
	if "--bag-demo" in OS.get_cmdline_user_args():
		m.get_viewport().warp_mouse(Vector2(140 + 28 * 3 + 10, 96 + 28 + 8))
	if "--levelup-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 3:
		GameState.skill_xp["farming"] = 95
		m._skill_gain("farming")
	if "--drops-demo" in OS.get_cmdline_user_args() and Engine.get_process_frames() == 2:
		var ids := ["wood", "stone", "turnip", "egg", "minnow", "milk", "golden_koi", "wool"]
		for i in ids.size():
			m.drops_view.spawn(ids[i], 1, m.player.position + Vector2(70 + (i % 4) * 26, -20 + (i / 4) * 26))
	if "--mouse-demo" in OS.get_cmdline_user_args():  # screenshot helper: mouse hovering 2 tiles right of the m.player
		m.mouse_aim = true
		m.get_viewport().warp_mouse(Vector2(320 + 2 * 64 + 20, 180 - 10))
	for a in OS.get_cmdline_user_args():   # screenshot helper: freeze a tool swing (--pose-demo=axe|hoe|can|bow --pose-phase=0..1 --pose-face=down|left|up|right)
		if a.begins_with("--pose-demo="):
			_pose_demo(a.substr(12))
	for a in OS.get_cmdline_user_args():   # screenshot helper: a real sword or spear blow into officers, frozen on the strike (--weapon-demo=sword|spear [--pose-face=])
		if a.begins_with("--weapon-demo="):
			_weapon_demo(a.substr(14), Engine.get_process_frames())
	if "--swing-demo" in OS.get_cmdline_user_args():  # screenshot helper: hold the axe mid-swing
		m.player.held_tool = "axe"
		m.player.facing = PlayerMath.Facing.RIGHT
		m.player.tool_t = 0.14

## Left of the player an enemy is mid wind-up; right of the player a real club blow lands. Both are then frozen.
func _spark_demo(frame: int) -> void:
	var in_mine := "--cave-demo" in OS.get_cmdline_user_args()
	if in_mine and frame == 3 and not m.cave.active:
		return
	if frame == 3 and not in_mine:
		m.police.add_heat(30.0)
	if frame != (55 if in_mine else 20):
		return
	HitSparkFx.hold = 0.04
	m.player.facing = PlayerMath.Facing.RIGHT
	m.player.held_tool = "club"
	m.player.pose_hold = 0.6
	var p: Vector2 = m.player.position
	if in_mine:
		m.cave.set_process(false)
		for b in m.cave.bats:
			b["node"].visible = false
			b["data"]["pos"] = p + Vector2(0, 500)
		var spots := {"crab": p + Vector2(30, 0), "slime": p + Vector2(-34, 2)}
		for kind in spots:
			m.cave._make_crawler(spots[kind], kind)
		var hit: Dictionary = m.cave.bats[-2]
		var wind: Dictionary = m.cave.bats[-1]
		wind["data"]["wind"] = 0.34
		m.cave.show_windup(wind)
		m.cave.melee_swing({"dmg": 1.0, "range": 48.0, "force": 0.0})
		(hit["sprite"] as Sprite2D).modulate = Color.WHITE
		return
	m.police.set_process(false)
	m.yard_dogs.set_process(false)
	var dog: Dictionary = m.yard_dogs.dogs[0]
	dog["node"].position = p + Vector2(-34, 4)
	dog["sprite"].flip_h = false
	dog["wind"] = 0.34
	m.yard_dogs.show_windup(dog)
	var cop: Node2D = m.police.cops[0]
	for other in m.police.cops:
		other.position = p + Vector2(0, 600)
	cop.position = p + Vector2(30, 0)
	m.combat.combo = 2   # the finisher
	m.combat.since_hit = 0.0
	m.combat.cd = 0.0
	m.combat.attack("club")

## --boar-demo: an angry boar appears two cells right of the player on a cleared stage and winds up at once.
var _boar: Dictionary = {}

func _boar_demo(frame: int) -> void:
	if frame == 3:
		var o := _clear_patch(Vector2i((m.player.position / 32.0).floor()))
		m.player.position = (Vector2(o) + Vector2(-0.5, 0.6)) * 32.0
		m.hud.legend_on = false
	if frame == 20:
		for c in m.animals.critters.duplicate():
			if c["wild"] and (c["node"] as Node2D).position.distance_to(m.player.position) < 400.0:
				(c["node"] as Node2D).queue_free()
				m.animals.critters.erase(c)
		m.animals._spawn("boar", m.player.position + Vector2(54, 4), null)
		_boar = m.animals.critters[-1]
		_boar["rage"] = 60.0
		(_boar["sprite"] as Sprite2D).flip_h = true

## --arrowsplash-demo: stands on a bank with open water to the east and looses three real arrows into it.
func _arrowsplash_demo(frame: int) -> void:
	if frame == 3:
		m.hud.legend_on = false
		var from := TargetMath.cell_of(m.player.position)
		var wet := func(c: Vector2i) -> bool: return m.world.gen.sdf_at(c.x, c.y) < -0.3 and not (c in m.world.gen.dock) and not m.world.gen.has_bridge(c)
		for r in range(1, 40):
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var c := from + Vector2i(dx, dy)
					if m.world.gen.sdf_at(c.x, c.y) >= 0.6 and range(3, 8).all(func(i: int) -> bool: return wet.call(c + Vector2i(i, 0)) and wet.call(c + Vector2i(i, 1)) and wet.call(c + Vector2i(i, -1))):
						m.player.position = (Vector2(c) + Vector2(0.5, 0.5)) * 32.0
						m.player.facing = PlayerMath.Facing.RIGHT
						print("ARROWSPLASH from ", c)
						return
	if frame == 20:
		m.animals.set_process(false)
		for shot in [[Vector2(1, -0.3), 128.0], [Vector2(1, 0.02), 146.0], [Vector2(1, 0.34), 122.0]]:
			m.bow.aim = (shot[0] as Vector2).normalized()
			m.bow.loose(0.7)
			m.bow.flying[-1]["reach"] = float(shot[1])

## --arrowhit-demo: three real arrows (a deer, a tree, the dirt) with their contact effects frozen.
var _struck: Dictionary = {}

func _arrowhit_demo(frame: int) -> void:
	if frame == 3:
		m.hud.legend_on = false
		var from := TargetMath.cell_of(m.player.position)
		for r in range(2, 30):   # a solid node (tree or rock) with five clear cells to its left
			for dy in range(-r, r + 1):
				for dx in range(-r, r + 1):
					var c := from + Vector2i(dx, dy)
					if GameState.nodes.is_solid(c) and range(0, 4).all(func(j: int) -> bool: return range(1, 6).all(func(i: int) -> bool: return m.forestry_view._free_ground(c + Vector2i(-i, j)))):
						m.player.position = (Vector2(c - Vector2i(2, 0)) + Vector2(0.5, 0.5)) * 32.0
						return
	if frame == 20:
		HitSparkFx.hold = 0.05
		PuffFx.hold = 0.09
		m.animals._spawn("deer", m.player.position + Vector2(-62, 6), null)
		_struck = m.animals.critters[-1]
		m.animals.set_process("--arrowhit-free" in OS.get_cmdline_user_args())   # the deer stays put for the picture (unless free)
		for shot in [Vector2(-1, 0), Vector2(1, 0), Vector2(0.6, 0.8)]:
			m.bow.aim = shot.normalized()
			m.bow.loose(1.0 if shot.y == 0.0 else 0.4)
		m.bow.flying[-1]["reach"] = 40.0

	if "--arrowhit-free" in OS.get_cmdline_user_args():   # QA: the shove plays out; log the deer and its spark
		if frame >= 20 and frame <= 28 and not _struck.is_empty():
			var deer: Node2D = _struck["node"]
			for f in deer.get_parent().get_children():
				if f is HitSparkFx and f.follow == deer:
					print("ARROWPUSH f=", frame, " deer=", deer.position - m.player.position, " spark_off=", f.position - deer.position, " pushing=", _struck.has("push"))
		return
	if frame > 20 and not _struck.is_empty():   # shown where it was struck, before the knockback carried it off
		(_struck["node"] as Node2D).position = m.player.position + Vector2(-62, 6)

## --smoke-demo: three stars, a real use_tool throw eastwards, then the officers charge into the cloud.
func _smoke_demo() -> void:
	var f := Engine.get_process_frames()
	if f == 6:
		m.hud.legend_on = false
		GameState.bag.add(SmokeView.ID, 3)
		m.hotbar.selected = ToolUse.TOOLS.find("sprinkler")
		m.hotbar.place_idx = Hotbar.PLACEABLES.find(SmokeView.ID)
		m.police.add_heat(50.0)
		for c in m.police.cops:
			(c as Node2D).position = m.player.position + Vector2(0, 700)
	if f == 8:
		m.player.facing = PlayerMath.Facing.RIGHT
		var ev := InputEventAction.new()
		ev.action = "use_tool"
		ev.pressed = true
		m._unhandled_input(ev)
	if f > 8 and f < 22:   # keep them waiting off screen while the pot is in the air
		for c in m.police.cops:
			(c as Node2D).position = m.player.position + Vector2(0, 700)
	if f == 22:
		m.police.heat = 50.0
		m.police.add_heat(0.0)
		var spots := [Vector2(235, 2), Vector2(262, -34), Vector2(255, 40), Vector2(300, 12)]
		for i in m.police.cops.size():
			(m.police.cops[i] as Node2D).position = m.player.position + spots[i % spots.size()]
	if f == 30:
		var blind := 0
		for c in m.police.cops:
			blind += 1 if bool((c as Node2D).get_meta("memo", {}).get("lost", false)) else 0
		print("SMOKEDEMO clouds=%d cops=%d blind=%d bombs=%d" % [m.smoke.clouds.size(), m.police.cops.size(), blind, GameState.bag.count(SmokeView.ID)])

func _weapon_demo(kind: String, frame: int) -> void:
	if frame == 3:
		m.police.add_heat(60.0)
		if not kind in GameState.tools_owned:
			GameState.tools_owned.append(kind)
		m.hotbar.selected = ToolUse.TOOLS.find("club")
		m.hotbar.melee_idx = ToolKit.MELEE.filter(func(t: String) -> bool: return t in GameState.tools_owned).find(kind)
	if frame < 20:
		return
	var face: int = PlayerMath.Facing.RIGHT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pose-face="):
			face = maxi(["down", "left", "up", "right"].find(a.substr(12)), 0)
	m.player.facing = face
	m.player.held_tool = kind
	m.player.pose_hold = 0.5
	if frame != 20:
		return
	m.police.set_process(false)
	WeaponFx.hold = 0.04
	HitSparkFx.hold = 0.04
	var f := CombatModel.facing_vec(face)
	var side := f.orthogonal()
	var spots := [f * 52.0, f * 30.0 + side * 24.0, f * 30.0 - side * 24.0] if kind == "sword" else [f * 54.0, f * 33.0 + side * 3.0, f * 30.0 + side * 40.0]
	for i in m.police.cops.size():
		(m.police.cops[i] as Node2D).position = m.player.position + (spots[i] if i < spots.size() else Vector2(0, 600))
	m.combat.cd = 0.0
	var hits: int = m.combat.attack(kind)
	for c in m.police.cops:
		var spr: Sprite2D = (c as Node2D).get_child(0) as Sprite2D
		if m.combat.foes.has(c):
			m.combat.foes[c]["flash"] = 0.0
			m.combat.foes[c]["kv"] = Vector2.ZERO
		spr.modulate = Color.WHITE
	Engine.time_scale = 1.0
	print("WEAPONDEMO %s hits=%d cops=%d" % [kind, hits, m.police.cops.size()])

func _pose_demo(kind: String) -> void:
	var phase := 0.15
	var face: int = PlayerMath.Facing.RIGHT
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pose-phase="):
			phase = clampf(float(a.substr(13)), 0.0, 0.99)
		elif a.begins_with("--pose-face="):
			face = maxi(["down", "left", "up", "right"].find(a.substr(12)), 0)
	m.player.held_tool = "watering_can" if kind == "can" else kind
	m.player.facing = face
	if kind == "bow":   # a half-drawn bow aimed the way the player faces
		GameState.tools_owned = ToolKit.all_tools()
		if not "bow" in GameState.tools_owned:
			GameState.tools_owned.append("bow")
		m.hotbar.selected = ToolUse.TOOLS.find("club")
		m.hotbar.melee_idx = 1   # main lowers the bow unless it is the selected hotbar item
		m.bow.aim = CombatModel.facing_vec(face)
		m.bow.drawing = true
		m.bow.held_t = phase
		return
	m.player.pose_hold = phase
	if kind == "can" and "--pour-demo" in OS.get_cmdline_user_args():   # freeze the water mid-air over three watered tiles
		var cells: Array = []
		var ahead := PlayerMath.facing_tile(m.player.position, face)
		var step := ahead - TargetMath.cell_of(m.player.position)
		for i in 3:
			var c := ahead + step * i
			GameState.farm.till(c)
			if GameState.farm.soil.has(c):
				GameState.farm.soil[c].watered = true
			cells.append(c)
		var at: Array[Vector2] = []
		for c in cells:
			at.append(TargetMath.center_of(c))
		var v := PourView.make(m.player.position + PourMath.spout(face) * m.player.sprite.scale, at)
		v.hold = 0.27
		for a in OS.get_cmdline_user_args():   # --soak-demo=SECONDS: freeze the soil that long into the pour
			if a.begins_with("--soak-demo="):
				v.hold = a.substr(12).to_float()
				m.farm_view.soak_hold = v.hold
				m.farm_view.soak(cells)
		m.world.add_child(v)

## --stream-bench (headless, add --ungate --fresh --fixed-fps 60): carries the player along the whole Earth gate
## route (GateRoute) at 10 px a frame (2x the car's top speed) and prints one STREAM line, then quits.
var _sb_pts := PackedVector2Array()
var _sb_i := 0
var _sb_last := 0
var _sb_chunk: Array[float] = []
var _sb_frame: Array[float] = []
var _sb_parts: Dictionary = {}   # label -> {n, sum, worst, frame}: work inside stream_update and the whole frame it ran in

func _stream_bench() -> void:
	var f := Engine.get_process_frames()
	if f < 10:
		return
	var now := Time.get_ticks_usec()
	if _sb_pts.is_empty():
		for l in GateRoute.legs(m.world.stream.roads):
			_sb_pts.append_array(l["pts"])
		m.player.set_physics_process(false)
		m.player.position = _sb_pts[0]
		_sb_i = 1
	elif _sb_i <= _sb_pts.size():
		_sb_frame.append((now - _sb_last) / 1000.0)
		if m.world.stream_ms > 1.0:
			_sb_chunk.append(m.world.stream_ms)
		for part in m.world.stream_parts:
			var st: Dictionary = _sb_parts.get_or_add(part[0], {"n": 0, "sum": 0.0, "worst": 0.0, "frame": 0.0})
			st.n += 1
			st.sum += part[1]
			st.worst = maxf(st.worst, part[1])
			st.frame = maxf(st.frame, _sb_frame[-1])
		m.world.stream_parts.clear()   # indoors / paused frames must not count the same work twice
		if _sb_i == _sb_pts.size():
			var sum := 0.0
			for v in _sb_chunk:
				sum += v
			var fr := _sb_frame.duplicate()
			fr.sort()
			print("STREAM frames=%d chunk_frames=%d chunk_mean_ms=%.1f chunk_worst_ms=%.1f chunk_over_50=%d frame_median_ms=%.1f frame_p99_ms=%.1f frame_worst_ms=%.1f sync=%d" % [fr.size(), _sb_chunk.size(), sum / maxf(_sb_chunk.size(), 1), _sb_chunk.max() if not _sb_chunk.is_empty() else 0.0, _sb_chunk.filter(func(v): return v > 50.0).size(), fr[fr.size() / 2], fr[fr.size() * 99 / 100], fr[-1], m.world.stream_sync])
			var labels := _sb_parts.keys()
			labels.sort()
			for k in labels:
				var st: Dictionary = _sb_parts[k]
				print("STREAMSTEP %s n=%d mean_ms=%.1f worst_ms=%.1f worst_frame_ms=%.1f" % [k, st.n, st.sum / st.n, st.worst, st.frame])
			m.get_tree().quit()
			_sb_i += 1
			return
		m.player.position = m.player.position.move_toward(_sb_pts[_sb_i], 10.0)
		if m.player.position == _sb_pts[_sb_i]:
			_sb_i += 1
	_sb_last = now

static func _kits_demo(m: Node) -> void:
	var f := Engine.get_process_frames()
	if f == 3:
		GameState.car_kits = {"bull_bar": true, "spoiler": true, "roof_rack": true, "stripes": true}
		GameState.money = 900
		m.car.restore(m.player.position + Vector2(70, 10), 0.6, VehicleMath.FUEL_MAX, VehicleMath.HEALTH_MAX)
	if f == 4 and "--kits-demo=menu" in OS.get_cmdline_user_args():
		GameState.car_kits = {"bull_bar": true, "stripes": false}
		GameState.bag.add("wood", 9)
		GameState.bag.add("iron_bar", 1)
		m.garage_view.open()
		m.garage_view.handle(_key(KEY_4))
		m.garage_view.handle(_key(KEY_3))

static func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = true
	return e

func _xc_demo(f: int) -> void:
	if f == 2:
		m.player.position = CrossCountry.start_pos() + Vector2(-24, 6)
		m.player.cam_focus = m.player.position
	if f == 3:
		var st := {"id": "horse", "trust": 100.0, "hunger": 0.0, "gear": {}, "bond": 80}
		GameState.animals.append(st)
		m.animals._spawn("horse", m.player.position, st)
		m.animals._mount(m.animals.critters[m.animals.critters.size() - 1])
	var crash := "--xc-demo=crash" in OS.get_cmdline_user_args()
	if f == 5 and (crash or "--xc-demo=ride" in OS.get_cmdline_user_args()):
		m.xc.no_hops = crash
		m.xc.start()
		m.xc.countdown = 0.1
		m.xc.autopilot = true
	if "--xc-demo=rivalcrash" in OS.get_cmdline_user_args():
		_xc_rival_crash(f)
	if "--xc-demo=bump" in OS.get_cmdline_user_args():
		_xc_bump(f)
	if m.xc.autopilot and f % 10 == 0:
		print("XCDEMO f=%d t=%.1f gate=%d hop=%.1f pos=%s" % [f, m.xc.t, m.xc.next_gate, m.player.hop_h, m.player.position.round()])

## --xc-demo=bump (shoot frame 100): you ride beside Petra on the top straight and lean your horse into hers.
func _xc_bump(f: int) -> void:
	if f == 5:
		PuffFx.hold = 0.1   # bump puffs stay for the picture
		m.xc.start()
		m.xc.countdown = 0.1
	if m.xc.riders.is_empty():
		return
	var petra: Dictionary = m.xc.riders[1]
	if f == 94:
		m.xc.t = 4.0   # past the standing start
		var at := [30.0, 130.0, 70.0]   # race distance of Old Bram, Petra, Juno
		for i in 3:
			m.xc.riders[i]["dist"] = at[i]
	if f == 96:   # level with her, a little inside, cutting across
		var axes := RiderBump.frame(petra, m.xc.lap_len)
		m.player.position = CrossCountry.rider_pos(petra, m.xc.lap_len) + axes[0] * 30.0 - axes[1] * 26.0
		m.player.move_v = axes[0] * 150.0 + axes[1] * 100.0
		m.player.cam_focus = m.player.position
	if f >= 96:
		var axes := RiderBump.frame(petra, m.xc.lap_len)
		m.player.auto_input = (axes[0] + axes[1] * 0.7).normalized()
		print("XCBUMP f=%d thuds=%d bumps=%d you=%s petra=%s offs=%s knock=%.0f" % [f, m.sfx_director.sfx.play_counts.get("ball_kick", 0), m.xc.bumps, m.player.position.round(),
			CrossCountry.rider_pos(petra, m.xc.lap_len).round(), m.xc.riders.map(func(r): return roundf(r["off"])), m.player.knock.length()])

## --xc-demo=rivalcrash (about frames 13-20 show it): you wait beside the first fence while Old Bram rides into it.
func _xc_rival_crash(f: int) -> void:
	if f == 5:
		var day := 1
		while not CrossCountry.rival_clips(day, 0, 0):   # a day on which his first jump goes wrong
			day += 1
		GameState.clock.day = day
		m.xc.start()
		m.xc.countdown = 0.1
	if f == 8:
		m.player.position = CrossCountry.rival_fence_point(0, 0) + Vector2(-58, 22)
		m.player.cam_focus = m.player.position
		m.xc.t = 3.0   # past the standing start
		m.xc.riders[0]["dist"] = CrossCountry.fence_dist(0, m.xc.lap_len) - 70.0
		for i in [1, 2]:
			m.xc.riders[i]["dist"] = -200.0 * i
	if f > 8 and not m.xc.riders.is_empty() and f % 2 == 0:
		print("XCRIVAL f=%d stumble=%.1f broken=%s" % [f, m.xc.riders[0]["stumble"], m.xc._broken.keys()])

## Modes (comma separated): a market id (default halden), done = the order delivered, stand = the board only, not opened.
func _trade_demo(mode: String) -> void:
	var f := Engine.get_process_frames()
	var parts := mode.split(",")
	var id := "halden"
	for part in parts:
		if not TradeModel.market(part).is_empty():
			id = part
	if f == 4:
		var o := TradeModel.order(id, GameState.clock.day)
		if not o.is_empty():
			GameState.bag.add(o["item"], int(o["n"]) + 2)
		for pair in [["carp", 3], ["milk", 2], ["pumpkin", 4], ["jam", 2]]:
			GameState.bag.add(pair[0], pair[1])
		var cell := Vector2i(RoadNet.NO_CELL, 0)
		var spec: Dictionary = TradeModel.market(id)["board"]
		if spec.has("at"):
			cell = Vector2i(int(spec["at"][0]), int(spec["at"][1]))
		elif spec["near"] == "stall":   # already standing in the world (village paths are painted after it was placed)
			for c in m.world.interactables.cells:
				if String(m.world.interactables.cells[c].get("market", "")) == id:
					cell = c
		else:
			var mouth: Vector2i = m.world.stream.roads.cave_mouth
			cell = TradeBoards.free_spot(m.world.stream.gen_for(ChunkGrid.chunk_of_cell(mouth)), ChunkGrid.origin_cell(ChunkGrid.chunk_of_cell(mouth)), mouth, spec["offsets"])
		m.player.position = (Vector2(cell) + Vector2(0.5, 1.9)) * 32.0
		m.player.facing = PlayerMath.Facing.UP
		print("TRADEDEMO ", id, " board=", cell)
	if f == 10 and not "stand" in parts:
		var found: Dictionary = m.world.interactables.near(m.player.position, m._target_cell())
		print("TRADEDEMO facing=", found.get("kind", "nothing"), " ", found.get("market", ""))
		m.trade_view.open(id)
		if "done" in parts:
			m.trade_view.cursor = 0
			m.trade_view.act()
			print("TRADEDEMO ", m.trade_view.msg, " money=", GameState.money)

func _auction_demo(mode: String) -> void:
	var f := Engine.get_process_frames()
	if f == 4:
		GameState.clock.minutes = 11.0 * 60.0   # 17:00
		for pair in [["tuna", 3], ["mackerel", 6], ["carp", 2], ["sardine", 9]]:
			GameState.bag.add(pair[0], pair[1])
		m.player.position = (Vector2(AuctionModel.CELL) + Vector2(0.5, 1.9)) * 32.0
		m.player.facing = PlayerMath.Facing.UP
	if f == 8 and mode != "stand":
		m.auction.open()
	if f == 10 and mode in ["bid", "sold"]:
		m.auction.put_up()
		var heard := ""   # run the room on to "going once", or all the way to the hammer
		for i in 600:
			heard = m.auction.model.tick(0.1)
			m.auction._event(heard)
			if (mode == "bid" and heard == "once") or heard == "sold":
				break
		print("AUCTIONDEMO ", mode, " price=", m.auction.model.price, " value=", m.auction.model.value, " money=", GameState.money)

## Moon rocket QA: --ship-demo=window|lift|building|done|pile[,PARTS] stands you at the pad with PARTS parts already on.
func _ship_setup(mode: String) -> void:
	var bits := mode.split(",")
	var n := int(bits[1]) if bits.size() > 1 else 2
	for q in GameState.story.quests:
		if q["id"] != "moon_rocket":
			for st in q["steps"]:
				GameState.story.done[str(st["id"])] = true
	GameState.ship.from_dict({"installed": 5 if bits[0] == "done" else n})
	GameState.money = 5000
	m.player.position = ShipModel.base_px() + Vector2(74, -14)
	m.player.cam_focus = m.player.position
	if bits[0] == "pile":   # =pile[,PARTS[,SHARE]]: that share of the current part's materials is on the pile
		var share := float(bits[2]) if bits.size() > 2 else 0.85
		for id in GameState.ship.current().get("items", {}):
			GameState.ship.stock[str(id)] = int(GameState.ship.need(str(id)) * share)
	elif bits[0] == "window":
		var want: Dictionary = GameState.ship.current().get("items", {})
		var first := true
		for id in want:
			GameState.bag.add(String(id), int(want[id]) if first else 1)
			first = false
		m.ship_view.open()
	elif bits[0] == "lift" or bits[0] == "building":
		GameState.ship.ready_day = GameState.clock.day if bits[0] == "lift" else GameState.clock.day + 2
		if bits[0] == "lift":
			await m.get_tree().create_timer(0.5).timeout
			m.ship_site.start_lift(0.6)
	print("SHIPDEMO ", mode, " installed=", GameState.ship.installed, " state=", GameState.ship.state(GameState.clock.day))

## Moon QA: --moon-demo=buggy (drives east from the pad)|trial (mid-lap HUD)|site|leap|north|dome|mine|claim|rift|go|coast|descent|back stands you on the Moon (or in a flight).
func _moon_setup(mode: String) -> void:
	for q in GameState.story.quests:
		if q["id"] != "moon_claim_stand":
			for st in q["steps"]:
				GameState.story.done[str(st["id"])] = true
	GameState.ship.from_dict({"installed": 5})
	GameState.money = 5000
	GameState.bag.add("pickaxe_iron", 1)
	m.player.position = ShipModel.base_px() + Vector2(0, 52)
	if mode.begins_with("desert"):
		_desert_setup(mode)
		return
	if mode.begins_with("freight") or mode.begins_with("ending"):
		_freight_setup(mode)
		return
	if mode.begins_with("home") or mode == "stalker" or mode == "stalkerwinded":
		_act5_setup(mode)
		return
	if mode in ["go", "coast", "descent", "back", "touch", "touchhome"]:
		m._finale_scene(true)
		m.moon_flight.start(mode in ["back", "touchhome"])
		m.moon_flight.t = {"go": 1.6, "coast": FlightMath.LIFT + 1.4, "descent": FlightMath.LIFT + FlightMath.COAST + 2.4, "back": FlightMath.LIFT + 1.4, "touch": FlightMath.LIFT + FlightMath.COAST + FlightMath.DESCENT + 0.3, "touchhome": FlightMath.LIFT + FlightMath.COAST + FlightMath.DESCENT + 0.3}[mode]
		print("MOONDEMO flight ", mode)
		return
	if mode == "destall":   # every world open: the longest launch board
		GameState.moon.trips = 7
		GameState.bag.add("deep_booster", 1)
		m._moon_depart()
		print("MOONDEMO destall rows=", m.moon_dest.rows.size())
		return
	if mode == "junglefly":   # landing on the jungle planet
		m._finale_scene(true)
		m.moon_flight.verdant = true
		m.moon_flight.start(false)
		m.moon_flight.t = FlightMath.LIFT + FlightMath.COAST + 2.4
		return
	if mode == "dest":   # the destination board (Tycho opens after one trip home)
		GameState.moon.trips = 1
		m._moon_depart()
		print("MOONDEMO dest rows=", m.moon_dest.rows.size())
		return
	if mode.begins_with("tycho"):
		m.moon.model.switch_site("tycho")
	elif mode.begins_with("kryos"):
		GameState.moon.trips = 5
		m.moon.model.switch_site("kryos")
	elif mode.begins_with("jungle"):
		GameState.moon.trips = 6
		m.moon.model.switch_site("verdance")
	elif mode.begins_with("shack"):
		GameState.moon.trips = 3
		m.moon.model.switch_site("shackleton")
	if mode.begins_with("jungle"):   # the story up to the jungle is told, so its own banner shows
		for q in GameState.story.quests:
			for st in q["steps"]:
				if q["id"] == "verdance":
					GameState.story.done.erase(str(st["id"]))
				else:
					GameState.story.done[str(st["id"])] = true
	m.moon.enter(GameState.clock.day, m.player.position)
	m.story_view.event(m.moon.model.story_prefix_or_moon() + "_land" if mode.begins_with("jungle") else "moon_land")
	var at := MoonModel.cell_px(m.moon.model.arrive)
	match mode:
		"tychonorth":
			at = MoonModel.cell_px(m.moon.model.claim) + Vector2(-44, 34)
		"tychomast":
			at = MoonModel.cell_px(m.moon.model.mast_cell) + Vector2(-40, 10)
		"tychocliff":
			at = MoonModel.cell_px(m.moon.model.cliffs[1]) + Vector2(-90, 40)
		"tychorover":
			at = MoonModel.cell_px(m.moon.model.rover_pad) + Vector2(36, 8)
		"tychotrial":
			at = MoonModel.cell_px(m.moon.model.rover_pad) + Vector2(36, 8)
		"tychopost":   # Tycho's own greenhouse: beds in stages, goods in the bag
			var tp: MoonPost = m.moon.model.post
			tp.plant(0, "pumpkin", 8)
			tp.plant(1, "turnip", 4)
			tp.plant(2, "radish", 3)
			tp.water(1)
			tp.water(2)
			tp.beds[2]["days"] = 3
			m.moon.post_view.refresh()
			GameState.bag.add("turnip", 8)
			GameState.bag.add("egg", 4)
			var pc: Vector2i = m.moon.model.post_beds[1]
			at = MoonModel.cell_px(pc) + Vector2(40, 38)
		"jungle", "junglewild", "jungleride", "junglegallop", "junglerideup", "junglerideaway", "junglepen":   # Verdance Basin: striders by the landing ground
			var sf: MoonFauna = m.moon.model.fauna_here()
			var base := MoonModel.cell_px(m.moon.model.arrive)
			if mode != "junglewild":
				sf.creatures[0]["pos"] = base + Vector2(-34, -6)
				sf.creatures[0]["tamed"] = true
				sf.creatures[0]["face"] = 1
			sf.creatures[1]["pos"] = base + Vector2(92, -52)
			sf.creatures[1]["home"] = base + Vector2(92, -52)
			sf.creatures[1]["face"] = -1
			GameState.bag.add("jerky", 3)
			if mode == "junglepen":   # the paddock with two penned striders
				for i in 3:
					sf.creatures[i]["tamed"] = true
					sf.creatures[i]["penned"] = i > 0
					if i > 0:
						sf.creatures[i]["pos"] = m.moon.model.pen_px().get_center() + Vector2(i * 50 - 80, 0)
				sf.creatures[0]["tamed"] = false
				at = Vector2(m.moon.model.pen_px().get_center().x, m.moon.model.pen_px().end.y + 20.0)
			if mode in ["jungleride", "junglegallop", "junglerideup", "junglerideaway"]:
				m.moon.player.position = MoonView.ORIGIN + base + Vector2(-34, -6)
				m.moon.fauna_view.mount()
				if mode == "junglegallop":
					m.player.auto_input = Vector2(-1.0, -0.12)
				elif mode == "junglerideup":
					m.player.auto_input = Vector2(0.05, -1.0)
				elif mode == "junglerideaway":   # sitting facing the camera
					m.moon.fauna_view._ride.heading = Vector2.DOWN
				at = base + Vector2(-34, -6)
		"junglesky":   # the north rim: tree wall, ringed neighbour world and canopy ridges
			at = Vector2(MoonModel.cell_px(m.moon.model.arrive).x + 110.0, 70.0)
		"junglegorge":
			at = Vector2(MoonModel.cell_px(m.moon.model.arrive).x, m.moon.model.rift_y * 32.0 + 96.0)
		"junglerig", "shackrig", "kryosrig":
			at = MoonModel.cell_px(m.moon.model.mast_cell) + Vector2(-40, 10)
		"kryoshoppers":   # Kryos Flats frost hoppers: two tamed ones beside you, a wild one nearby, jerky in the bag
			var hf: MoonFauna = m.moon.model.fauna_here()
			if hf != null:
				hf.creatures[0]["pos"] = MoonModel.cell_px(m.moon.model.arrive) + Vector2(-50, -40)
				hf.creatures[0]["tamed"] = true
				hf.creatures[1]["pos"] = MoonModel.cell_px(m.moon.model.arrive) + Vector2(60, -30)
				hf.creatures[1]["tamed"] = true
				hf.creatures[2]["pos"] = MoonModel.cell_px(m.moon.model.arrive) + Vector2(90, -80)
				hf.creatures[2]["home"] = hf.creatures[2]["pos"]
			GameState.bag.add("jerky", 3)
			at = MoonModel.cell_px(m.moon.model.arrive) + Vector2(0, -20)
		"kryospen":   # the hopper pen: two tamed hoppers already inside, a third by the gate, fleece waiting
			var pf: MoonFauna = m.moon.model.fauna_here()
			var pr: Rect2 = m.moon.model.pen_px()
			if pf != null:
				for k in 3:
					pf.creatures[k]["tamed"] = true
					pf.creatures[k]["fleece_day"] = m.moon.model.day - 3
				for k in 2:
					pf.creatures[k]["penned"] = true
					pf.creatures[k]["pos"] = pr.get_center() + Vector2(-50 + 90 * k, -6 + 14 * k)
				pf.creatures[2]["pos"] = pr.get_center() + Vector2(10, 90)
			at = pr.get_center() + Vector2(30, 60)
		"kryosaurora":   # the ice planet's northern sky: look at the rim with the glow above
			at = Vector2(m.moon.model.mast_cell.x * 32.0, 40.0)
		"shackcliff":
			at = MoonModel.cell_px(m.moon.model.cliffs[2]) + Vector2(-90, 50)
		"shackrover":   # the slick ice sheet: drive and look at the cool dust
			at = MoonModel.cell_px(m.moon.model.rover_pad) + Vector2(36, 8)
		"tychofence":
			GameState.bag.add("ilmenite", 6)
			at = MoonModel.cell_px(m.moon.model.fence_cell) + Vector2(20, 44)
		"north", "claim":
			at = MoonModel.cell_px(MoonModel.CLAIM) + Vector2(-44, 34)
		"dome":
			at = MoonModel.cell_px(MoonModel.DOME_DOOR) + Vector2(10, 40)
		"post", "counter":
			# a greenhouse in three stages, goods in the bag and the counter in reach
			var post: MoonPost = m.moon.model.post
			post.plant(0, "pumpkin", 8)
			post.plant(1, "turnip", 4)
			post.plant(2, "radish", 3)
			post.plant(3, "kale", 5)
			post.water(1)
			post.water(2)
			for i in 3:
				post.beds[2]["days"] = 3
			m.moon.model.tanks = 1
			m.moon.post_view.refresh()
			GameState.bag.add("turnip", 8)
			GameState.bag.add("egg", 4)
			at = MoonPost.COUNTER.x * 32.0 * Vector2.RIGHT + MoonModel.cell_px(MoonPost.COUNTER) * Vector2.DOWN + Vector2(0, 40) if mode == "counter" else MoonModel.cell_px(MoonPost.BEDS[1]) + Vector2(0, 38)
		"board", "boardview":
			GameState.bag.add("grilled_fish", 6)
			GameState.bag.add("hunters_stew", 3)
			at = MoonModel.cell_px(MoonPost.BOARD) + Vector2(0, 40)
		"fence":
			GameState.bag.add("ilmenite", 5)
			GameState.bag.add("lunar_ice", 2)
			at = MoonModel.cell_px(MoonFence.CELL) + Vector2(0, 40)
		"leap", "rift":
			at = Vector2(MoonModel.cell_px(MoonModel.LANDER).x, (MoonModel.RIFT_Y + 1) * 32.0 + (34.0 if mode == "leap" else 20.0))
	if mode == "mine":
		for c in m.moon.model.ores:
			var below: Vector2i = c + Vector2i(0, 1)
			if c.y > MoonModel.RIFT_Y and not m.moon.model.solid(below):
				at = MoonModel.cell_px(below) + Vector2(0, 10)
				m.player.facing = PlayerMath.Facing.UP
				print("MOONDEMO ore ", c, " at ", at)
				break
	if mode in ["bay", "haul"]:
		var rv: MoonRover = m.moon.model.rover
		rv.owned = ["rack", "tyres"]
		GameState.money = 2000
		if mode == "bay":
			rv.owned = ["rack"]
			at = MoonModel.cell_px(MoonPost.BAY) + Vector2(0, 40)
		else:
			rv.hold = {"moon_regolith": 6, "lunar_ice": 3}
			m.moon.buggy.refresh_rig()
	if mode in ["pad", "buggy", "trial", "haul"]:
		at = Vector2(MoonTrial.BUGGY_PAD) * 32.0 + Vector2(16, 30) + Vector2(34, 8)
	m.player.position = MoonView.ORIGIN + at
	m.player.cam_focus = m.player.position
	if mode in ["tychorover", "shackrover"]:
		await m.get_tree().create_timer(0.3).timeout
		m.moon.interact()
		m.player.auto_input = Vector2(-1, 0)
		await m.get_tree().create_timer(0.8).timeout
		print("MOONDEMO tychorover driving=", m.moon.buggy.driving)
	if mode == "boardview":
		await m.get_tree().create_timer(0.3).timeout
		m.moon.interact()
	if mode in ["buggy", "trial", "haul", "tychotrial"]:
		await m.get_tree().create_timer(0.3).timeout
		m.moon.interact()
		if mode in ["trial", "tychotrial"]:
			m.player.position = MoonView.ORIGIN + m.moon.model.trial.gpx(2) + (Vector2(-70, 40) if mode == "tychotrial" else Vector2(-60, 20))
			m.player.cam_focus = m.player.position
			var tr: MoonTrial = m.moon.model.trial
			tr.running = true
			tr.next = 2 if mode == "tychotrial" else 3
			tr.time = 14.2
			m.moon.buggy._tint_gates()
		m.player.auto_input = Vector2.ZERO if mode == "tychotrial" else (Vector2(1, 0.15) if mode in ["buggy", "haul"] else Vector2(-1, -0.5))
		await m.get_tree().create_timer(1.2).timeout
		if mode == "buggy":
			m.moon.leap()
		print("MOONDEMO buggy driving=", m.moon.buggy.driving, " v=", m.player.move_v)
	if mode == "claim":
		m.player.position = MoonView.ORIGIN + MoonModel.cell_px(MoonModel.CLAIM) + Vector2(0, 22)
		m.moon.interact()
	if mode == "leap" or mode == "rift":   # a running leap north over the rift (=rift: too short, drops in)
		m.player.facing = PlayerMath.Facing.UP
		await m.get_tree().create_timer(0.6).timeout
		m.player.auto_input = Vector2(0, -1) if mode == "leap" else Vector2.ZERO
		m.moon.leap()
		if mode == "leap":
			await m.get_tree().create_timer(2.0).timeout
			m.player.auto_input = Vector2.ZERO
			print("MOONDEMO leap landed north=", m.moon.local().y < MoonModel.RIFT_Y * 32.0)
	if mode == "mine":
		await m.get_tree().create_timer(1.0).timeout
		print("MOONDEMO mine stands ", m.moon.local(), " target ", m.moon.target_cell(), " is ore ", m.moon.model.ores.has(m.moon.target_cell()))
	print("MOONDEMO ", mode, " ores=", m.moon.model.ores.size(), " air=", m.moon.model.air)

## Desert QA: --moon-demo=desert (arrival)|desertwell|desertwind (mid-gust)|desertmaw (a maw bursting)|desertcamp|desertfly.
func _desert_setup(mode: String) -> void:
	for q in GameState.story.quests:
		for st in q["steps"]:
			if q["id"] == "sirocco":
				GameState.story.done.erase(str(st["id"]))
			else:
				GameState.story.done[str(st["id"])] = true
	GameState.moon.trips = 7
	GameState.bag.add("deep_booster", 1)
	m.moon.model.switch_site("sirocco")
	GameState.clock.minutes = 360.0   # noon, the heat at its worst
	if mode == "desertfly":
		m._finale_scene(true)
		m.moon_flight.arid = true
		m.moon_flight.start(false)
		m.moon_flight.t = FlightMath.LIFT + FlightMath.COAST + 2.4
		return
	m.moon.enter(GameState.clock.day, m.player.position)
	m.story_view.event("sirocco_land")
	var model: MoonModel = m.moon.model
	var at := MoonModel.cell_px(model.arrive)
	match mode:
		"desertwell":
			at = MoonModel.cell_px(model.wells[0]) + Vector2(-44, 18)
		"desertwind", "desertmaw":
			at = MoonModel.cell_px(Vector2i(25, 27))
		"desertcamp":
			at = MoonModel.cell_px(model.mast_cell) + Vector2(-40, 14)
		"desertsky":
			at = Vector2(MoonModel.cell_px(model.arrive).x + 90.0, 70.0)
	m.player.position = MoonView.ORIGIN + at
	m.player.cam_focus = m.player.position
	if mode == "desertwind":
		m.moon.desert_view.t = 7.0
	elif mode == "desertmaw":
		var maws := model.maws_here()
		maws.list[0]["pos"] = at + Vector2(34, 6)
		maws.list[0]["home"] = at + Vector2(34, 6)
		maws.list[0]["state"] = "boil"
		maws.list[0]["t"] = 0.0
	print("MOONDEMO ", mode, " ores=", model.ores.size(), " water=", model.air)

## Act 5 QA: --moon-demo=homelantern|homefit (at the farmhouse)|homejungle|homedesert|homemoon (module by the lander)|
## homemenu (its menu)|stalker (one coiled)|stalkerwinded.
func _act5_setup(mode: String) -> void:
	for q in GameState.story.quests:
		for st in q["steps"]:
			if q["id"] != "carry_home":
				GameState.story.done[str(st["id"])] = true
	GameState.moon.trips = 7
	GameState.bag.add("deep_booster", 1)
	if mode == "homelantern" or mode == "homefit":
		m.player.position = HomeModuleView.lantern_base(m._home_door()) + Vector2(8, 16)
		m.player.cam_focus = m.player.position
		for id in HomeModule.COST:
			GameState.bag.add(id, int(HomeModule.COST[id]) - (2 if id == "iron_bar" else 0))
		if mode == "homefit":
			m._open_house("fit")
		return
	GameState.module.fitted = not mode.begins_with("stalker")
	var site := "verdance"
	if mode == "homedesert":
		site = "sirocco"
	elif mode == "homemoon":
		site = "marius"
	m.moon.model.switch_site(site)
	m.moon.enter(GameState.clock.day, m.player.position)
	var model: MoonModel = m.moon.model
	var at := model.module_door_px() + Vector2(-54, 20)
	if mode.begins_with("stalker"):
		at = MoonModel.cell_px(model.arrive) + Vector2(-190, -40)
	m.player.position = MoonView.ORIGIN + at
	m.player.cam_focus = m.player.position
	if mode == "homemenu":
		m._open_house("camp")
	elif mode.begins_with("stalker"):
		var st := model.stalkers_here()
		st.list[0]["pos"] = at + Vector2(76, 4)
		st.list[0]["home"] = at + Vector2(76, 4)
		st.list[0]["face"] = -1
		st.list[0]["state"] = "coil" if mode == "stalker" else "winded"
		st.list[0]["t"] = -3.0 if mode == "stalker" else -30.0
		st.list[1]["pos"] = at + Vector2(-120, -50)
		st.list[1]["home"] = at + Vector2(-120, -50)
		m.player.facing = PlayerMath.Facing.RIGHT
	print("MOONDEMO ", mode, " site=", site, " module=", model.module_rect)

## Storm warning QA: --forecast-demo (18:00, the ledger with storms due: one free to brace here, one by fee, one braced).
func _forecast_demo() -> void:
	var f: FreightModel = GameState.freight
	for s in FreightModel.outpost_ids():
		f.build(s, 999999)
		f.calm[s] = 20
	while f.forecast().size() < 3:
		f.nights += 1
	var due := f.forecast()
	f.brace(due[2], 999999, false)
	GameState.money = 5000
	GameState.clock.minutes = (OutpostFx.WARN_HOUR - 6.0) * 60.0
	m._open_freight()
	m.freight_view.here = String(due[0])
	m.freight_view.cursor = FreightModel.source_ids().find(due[0])
	print("FORECASTDEMO due=", f.forecast(), " braced=", f.braced.keys())

## Contract board QA: --contracts-demo (three offers, one part-filled order)|ledger (the ledger with its T button).
func _contracts_demo(mode: String) -> void:
	for q in GameState.story.quests:   # post-game: every page turned
		for st in q["steps"]:
			GameState.story.done[str(st["id"])] = true
	GameState.module.fitted = true
	for s in ["marius", "kryos", "verdance"]:
		GameState.freight.build(s, 99999)
	GameState.freight.day_tick(GameState.chest)
	GameState.chest.add("turnip", 12)
	GameState.contracts.points = 3
	m._open_freight()
	if mode == "ledger":
		return
	m.freight_view.open_contracts()
	var book: FreightContracts = GameState.contracts
	var list: Array = m.freight_view.board.offers()
	book.accept(list[0], GameState.clock.day)
	GameState.bag.add(list[0]["good"], maxi(1, int(list[0]["n"]) / 2))
	var stash := FreightContracts.stock(list[0]["good"], GameState.bag, GameState.chest, GameState.freight.crates)
	if stash >= int(list[0]["n"]):   # keep it part-filled for the picture
		book.active[0]["n"] = stash + 6
	m.freight_view.board.act(list.size())
	m.freight_view.board.cursor = 1
	print("CONTRACTSDEMO offers=", list, " active=", book.active)

## Police QA: --copcar-demo (with --at= in Port Halden): you stand behind a parked car, an officer comes the other side.
func _copcar_demo() -> void:
	for i in 8:
		await m.get_tree().process_frame
	var best: Vector2 = Vector2.INF
	for r: Rect2 in m.car_theft.car_rects():
		if r.size.x > r.size.y and r.get_center().distance_to(m.player.position) < best.distance_to(m.player.position):
			best = r.get_center()
	if best == Vector2.INF:
		print("COPCARDEMO no car")
		return
	m.player.position = best + Vector2(64, 6)
	m.player.cam_focus = best
	m.police.add_heat(20.0)
	var cop: Node2D = m.police.cops[0]
	cop.position = best + Vector2(-70, 6)
	for i in 8:
		await m.get_tree().process_frame
	print("COPCARDEMO cop-car=", (cop.position - best).round(), " stars=", m.police.stars(), " inside=", FolkCars.inside(cop.position, m.car_theft.car_rects()))

## Freighter QA: --freighter-demo (the morning call at the home pad, from the first moment)|=crates (landed and unloaded).
## Only sets the state: the view's own trigger has to start the visit.
func _freighter_demo(mode: String) -> void:
	for q in GameState.story.quests:
		for st in q["steps"]:
			GameState.story.done[str(st["id"])] = true
	GameState.ship.from_dict({"installed": 5})
	GameState.moon.trips = 1
	GameState.freight.last_night = 1860
	GameState.freight.account = 1860
	m.player.position = ShipModel.base_px() + Vector2(-70, 44)
	m.player.cam_focus = m.player.position
	while not m.freighter_visit.running():
		await m.get_tree().process_frame
		if Engine.get_process_frames() > 30:
			print("FREIGHTERDEMO no visit")
			return
	if mode == "crates":
		while m.freighter_visit.t < FreighterVisit.LEAVE_AT - 3.0:
			m.freighter_visit.advance(0.1)
	print("FREIGHTERDEMO ", mode, " foot=", m.freighter_visit.foot, " crates=", FreighterVisit.crate_count(m.freighter_visit.earned))

## Freight QA: --moon-demo=freightsite[-<world>] (your outpost on that world)|freightledger (the ledger there)|
## freightlaunch (the freighter lifting)|freighthome (the ledger at the lantern)|ending[=title] (the last pages).
func _freight_setup(mode: String) -> void:
	for q in GameState.story.quests:
		for st in q["steps"]:
			if q["id"] in ["freight", "starstead"]:   # _moon_setup marked everything done
				GameState.story.done.erase(str(st["id"]))
			else:
				GameState.story.done[str(st["id"])] = true
	GameState.moon.trips = 7
	GameState.money = 20000
	GameState.module.fitted = true
	GameState.chest.add("turnip", 30)
	GameState.chest.add("jam", 6)
	var site := "verdance"
	if mode.begins_with("freightsite-"):
		site = mode.trim_prefix("freightsite-")
	if mode.begins_with("freightfull") or mode.begins_with("freightdown"):
		site = "tycho"
	for s in [site, "marius", "kryos"]:
		GameState.freight.build(s, 99999)
	GameState.freight.day_tick(GameState.chest)
	if mode.begins_with("freightfull"):
		for i in 3:
			GameState.freight.upgrade(site, 99999)
	if mode.begins_with("freightdown"):
		GameState.freight.upgrade(site, 99999)
	GameState.freight.cycle_route("marius", 99999)
	GameState.freight.cycle_route(FreightModel.HOME, 99999)
	GameState.freight.day_tick(GameState.chest)
	if mode.begins_with("freightdown"):
		GameState.freight.down[site] = true
		GameState.freight.down["kryos"] = true
	m.freight_view.sync_stats()
	if mode == "freighthome" or mode.begins_with("ending"):
		m.player.position = HomeModuleView.lantern_base(m._home_door()) + Vector2(8, 16)
		m.player.cam_focus = m.player.position
		if mode == "freighthome":
			m._use_lantern()
			return
		for id in ["freight_outpost", "freight_route", "freight_network"]:
			GameState.story.done[id] = true
		m._use_lantern()
		m.ending_view.t = EndingView.FADE
		if mode == "endingtitle":
			m.ending_view.page = m.ending_view.pages.size() - 1
		print("MOONDEMO ", mode, " running=", m.ending_view.running)
		return
	m.moon.model.switch_site(site)
	m.moon.enter(GameState.clock.day, m.player.position)
	var model: MoonModel = m.moon.model
	m.player.position = MoonView.ORIGIN + model.depot_door_px() + Vector2(40, 44)
	m.player.cam_focus = m.player.position
	if mode in ["freightledger", "freightdownledger"]:
		m._open_freight()
	elif mode == "freightlaunch":
		await m.get_tree().create_timer(0.3).timeout
		m.moon.launch_freighter()
	print("MOONDEMO ", mode, " site=", site, " plot=", model.depot_rect)

## Act 2 finale QA: =tin stands you by grandmother's tin at the lighthouse; =launch puts you at the yard gate at night.
func _finale_setup(mode: String) -> void:
	var target := FinaleSpots.LIGHT_STEP if mode == "tin" else FinaleSpots.LAUNCH_STEP
	for q in GameState.story.quests:
		for st in q["steps"]:
			if str(st["id"]) == target:
				var cell := FinaleSpots.LIGHT_CELL + Vector2i(-1, 0) if mode == "tin" else FinaleSpots.WATCH_CENTRE
				GameState.clock.minutes = ((19.0 if mode == "tin" else 22.0) - 6.0) * 60.0
				m.player.position = FinaleSpots.cell_centre(cell)
				m.player.cam_focus = m.player.position
				print("FINALEDEMO ", mode, " step=", m.finale.step_id())
				return
			GameState.story.done[str(st["id"])] = true


## Customs QA: --customs-demo=ask|done|seized|booth stands you at the pad with taxable moon goods; ask opens the desk,
## done declares, seized slips through with a seed that is searched, booth just shows the checkpoint with its arm up.
func _customs_setup(mode: String) -> void:
	for q in GameState.story.quests:
		for st in q["steps"]:
			GameState.story.done[str(st["id"])] = true
	GameState.ship.from_dict({"installed": 5})
	GameState.moon.trips = 1
	GameState.money = 800
	GameState.bag.add("ilmenite", 3)
	GameState.bag.add("lunar_ice", 4)
	GameState.bag.add("moon_regolith", 2)
	m.player.position = ShipModel.base_px() + Vector2(80, 36)
	if mode == "booth":
		m.ship_site.raise_barrier()
		return
	m.customs.begin(GameState.bag, GameState.clock.day)
	if mode == "done":
		m.customs.choose(0)
	elif mode == "seized":
		var s := 0
		while not CustomsModel.searched(m.customs.prices, m.customs.goods, GameState.rep_street, GameState.clock.day, s):
			s += 1
		m.customs.seed_n = s
		m.customs.choose(1)


## Touchdown QA: --landing-demo=earth|moon runs the arrival handler (dust ring on the pad or at the lander, camera shake).
func _landing_setup(mode: String) -> void:
	for q in GameState.story.quests:
		for st in q["steps"]:
			GameState.story.done[str(st["id"])] = true
	GameState.ship.from_dict({"installed": 5})
	m.player.position = ShipModel.base_px() + Vector2(90, 30)
	await m.get_tree().create_timer(0.4).timeout
	m._moon_arrived(mode == "earth")

## --decor-demo[=room|rock]: a furnished farmhouse with the decorating strip open; "room" leaves it closed,
## "rock" brushes past the fern so it leans. Add --hour=N to see the window light.
static func _decor_demo(m: Node) -> void:
	var f := Engine.get_process_frames()
	if f == 3:
		GameState.money = 2000
		GameState.festival.best = {"seed_fair": 6, "lantern_night": 2, "harvest_fair": 40}
		GameState.decor.from_dict({"placed": [{"id": "rug_runner", "x": 6, "y": 3}, {"id": "sofa", "x": 6, "y": 2}, {"id": "plant", "x": 2, "y": 4},
			{"id": "lamp", "x": 8, "y": 2}, {"id": "aquarium", "x": 0, "y": 5}, {"id": "catbed", "x": 6, "y": 4}, {"id": "flowers", "x": 8, "y": 5},
			{"id": "bookcase", "x": 1, "y": 0}, {"id": "painting", "x": 3, "y": -1}, {"id": "clock", "x": 5, "y": -1}, {"id": "fish", "x": 7, "y": -1}, {"id": "trophy_shelf", "x": 1, "y": -1}], "owned": {"armchair": 1}})
		GameState.energy.rested = float(GameState.decor.rested_bonus())
		for b in m.town.buildings:
			if b["id"] == "farmhouse":
				m.player.position = TownModel.sprite_bottom_center(b) + Vector2(0, 40)
				m.interior.enter(b)
	if f == 16 and "--decor-demo" in OS.get_cmdline_user_args():
		m.decor_view.open()
		m.decor_view.choose(m.decor_view.ids().find("armchair"))
		m.decor_view.cursor = Vector2i(2, 2)
		m.decor_view.move(Vector2i.ZERO)
	if f == 16 and "--decor-demo=room" in OS.get_cmdline_user_args():
		m.player.position = InteriorView.ORIGIN + Vector2(4 * 32 + 20, 2 * 32 + 14)
	if f == 16 and "--decor-demo=rock" in OS.get_cmdline_user_args():
		m.player.position = InteriorView.ORIGIN + Vector2(3 * 32 + 6, 4 * 32 + 20)
	if f == 18 and "--decor-demo=rock" in OS.get_cmdline_user_args():
		for wb in m.decor_view.wobbles:
			wb["spring"].kick(90.0, 1.0, wb["mass"])

## --pebble-demo: find the nearest open east-west run of dirt or path and sprint along it.
func _pebble_demo() -> void:
	var from := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))
	var best := from
	var best_d := INF
	for y in range(-30, 31):
		for x in range(-30, 31):
			var c := from + Vector2i(x, y)
			var d := Vector2(x, y).length()
			if d < best_d and range(10).all(func(k: int) -> bool:
					var q := c + Vector2i(k, 0)
					return PebbleMath.loose(m.world.gen.tile_at(q.x, q.y), 0) and m.world.open_ground(Vector2(q) * 32.0 + Vector2(16, 18))):
				best = c
				best_d = d
	m.player.position = Vector2(best) * 32.0 + Vector2(16, 18)
	Input.action_press("move_right")
	Input.action_press("sprint")


## --festival-demo[=plaza|window|result|night] (use with --day=13|41|69|97): the dressed Halden plaza.
func _festival_demo(mode: String) -> void:
	if FestivalModel.on(GameState.clock.day).is_empty():
		GameState.clock.day = 69
	GameState.clock.minutes = 900.0 if mode == "night" else 360.0
	m.player.position = FestivalGround.TABLE + Vector2(0, 30)
	m.car.position = FestivalGround.TABLE + Vector2(-420, 20)
	GameState.bag.add("pumpkin_gold", 1)
	GameState.bag.add("tomato_silver", 2)
	GameState.bag.add("turnip", 5)
	if mode == "calendar":
		GameState.clock.day -= 2
		m.story_view.toggle_log()
		m.story_view.turn(99)
		return
	if mode.begins_with("game"):
		_festival_game_demo(mode.trim_prefix("game"))
		return
	if mode == "window" or mode == "result":
		m.fest.open()
		m.player.set_physics_process(false)
		if mode == "result":
			m.fest.enter_selected()

## --festkids-demo[=play|rest|eve] (use with --day=13): Pip and Wren chasing round the centrepiece in the festival
## crowd at noon; =rest catches their breather; =eve is 19:00, when they have gone home (none should show).
func _festkids_demo(mode: String) -> void:
	if FestivalModel.on(GameState.clock.day).is_empty():
		GameState.clock.day = 13
	GameState.clock.minutes = 780.0 if mode == "eve" else 360.0
	m.player.position = FestKids.CENTRE + Vector2(12, -36)
	m.car.position = FestivalGround.TABLE + Vector2(-420, 20)
	m.fest.ground.t = FestKids.RUN - 2.5 if mode == "rest" else -2.4   # 3 s of frames later: resting, or 0.6 s into a run

## --festival-demo=game|gameplay|gamedone: the day's festival game, its card, a round in progress, or its result.
func _festival_game_demo(stage: String) -> void:
	await m.get_tree().process_frame
	m.player.position = FestivalGameView.SPOT
	var g: FestivalGameView = m.fest_game
	g.open()
	m.player.set_physics_process(false)
	if stage == "":
		return
	await m.get_tree().physics_frame
	for who in TugGame.TEAM:   # the neighbours who like you join the rope
		GameState.friendship.add(who, 200)
	g.start()
	if g.kind == "egg_hunt":
		m.player.position = (g.egg.eggs[0]["pos"] as Vector2) + Vector2(34, 6)
		g.egg.step(14.0)
		var guard := 0
		while g.egg.runners.is_empty() and guard < 4000:   # catch a neighbour mid-dash
			g.egg.step_at(0.01, m.player.position)
			guard += 1
		g.egg.step_at(0.55, m.player.position)
		guard = 0
		while not g.egg.runners.any(func(r): return r.get("kid", false)) and guard < 6000 and not g.egg.over:   # and a child toddling after one
			g.egg.step_at(0.01, m.player.position)
			guard += 1
		g.egg.step_at(0.5, m.player.position)
		if stage == "done":
			for e in g.egg.eggs:
				if e["taken"] == "":
					e["taken"] = "you"
			g.egg.over = true
		return
	match g.kind:
		"tug":
			for i in 5:
				g.tug.step((1.0 - g.tug.beat()) * g.tug._period)
				g.tug.heave()
		"snowballs":
			g.snow.angle = 0.62
			g.snow._kid_next = 1.9   # a child's lob is in the air when the shot is taken
			g.snow.start_charge()
			g.snow.step(0.62)
			g.snow.release()
			g.snow.step(0.35)
		"lanterns":
			for i in 2:
				g.pond.aim = -0.35 + 0.5 * i
				g.pond.start_charge()
				g.pond.step(0.6 + 0.2 * i)
				g.pond.release()
				g.pond.step(8.0 if i == 0 else 0.8)
	if stage == "done":
		g._model().over = true


func _ice_demo() -> void:
	## Finds a cell of the guaranteed winter ice shelf near the start, stands there and pushes along the bank.
	var c0 := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))
	var best := Vector2i(-99999, -99999)
	var bd := 1.0e9
	for dy in range(-40, 41):
		for dx in range(-40, 41):
			var c := c0 + Vector2i(dx, dy)
			if PlayerMath.on_ice(3, m.world.gen.sdf_at(c.x, c.y)) and float(dx * dx + dy * dy) < bd and dx * dx + dy * dy > 150 and not (c in m.world.gen.dock):
				bd = float(dx * dx + dy * dy)
				best = c
	if best.x == -99999:
		print("ICEDEMO no ice cell found")
		return
	m.player.position = (Vector2(best) + Vector2(0.5, 0.5)) * 32.0
	m.player.auto_input = Vector2.RIGHT
	print("ICEDEMO at ", best)

func _icefish_demo() -> void:
	## Winter, on the frozen shallows facing the lake, a cast drilled through the ice (screen icefish); pass =crack to show the thaw warning.
	var c0 := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))
	var best := Vector2i(-99999, -99999)
	var bd := 1.0e9
	for dy in range(-40, 41):
		for dx in range(-40, 41):
			var c := c0 + Vector2i(dx, dy)
			var d2 := float(dx * dx + dy * dy)
			if PlayerMath.on_ice(3, m.world.gen.sdf_at(c.x, c.y)) and d2 < bd and d2 > 150 and not (c in m.world.gen.dock):
				bd = d2
				best = c
	if best.x == -99999:
		print("ICEFISH no ice cell found")
		return
	m.player.position = (Vector2(best) + Vector2(0.5, 0.5)) * 32.0
	m.hotbar.selected = 6
	# face the open water: the neighbour with the lowest sdf
	var low := 99.0
	for f in [[PlayerMath.Facing.UP, Vector2i(0, -1)], [PlayerMath.Facing.DOWN, Vector2i(0, 1)], [PlayerMath.Facing.LEFT, Vector2i(-1, 0)], [PlayerMath.Facing.RIGHT, Vector2i(1, 0)]]:
		var s: float = m.world.gen.sdf_at(best.x + f[1].x, best.y + f[1].y)
		if s < low:
			low = s
			m.player.facing = f[0]
	if "--icefish-demo=break" in OS.get_cmdline_user_args() or "--icefish-demo=hole" in OS.get_cmdline_user_args():   # screens icebreak / icehole: the shelf gives way
		m.ice_view._break(best)
		return
	if "crack" in OS.get_cmdline_user_args() or "--icefish-demo=crack" in OS.get_cmdline_user_args():
		m.ice_view.force_level = 0.9
		return
	await m.get_tree().create_timer(0.4).timeout
	m._rod_pressed()
	await m.get_tree().create_timer(0.3).timeout
	m._rod_released()

func _campfire_demo(wet: bool) -> void:
	## Builds a campfire two cells right of where you stand and faces it.
	var c := Vector2i(floori(m.player.position.x / 32.0) + 2, floori(m.player.position.y / 32.0) - 1)
	GameState.build.placed[c] = "campfire"
	m.build_view._spawn(c, "campfire")
	m.player.facing = PlayerMath.Facing.RIGHT
	if wet:
		m.player.position = CampfireMath.fire_pos(c) + Vector2(-30, 14)
		m.player.chill = IceMath.CHILL_T * 0.9
	print("CAMPFIRE at ", c)

func _campfire_tall_demo() -> void:
	## A fire two cells south of the nearest tree, so the column climbs into its crown; you stand beside it.
	var here := Vector2i(floori(m.player.position.x / 32.0), floori(m.player.position.y / 32.0))
	var tree := here
	var best := 1e9
	for t in m.world.gen.trees:
		var d := Vector2(t - here).length()
		if d < best and not m.world.gen.sdf_at(t.x, t.y + 2) < 1.0:
			best = d
			tree = t
	var c: Vector2i = tree + Vector2i(0, 2)
	GameState.build.placed[c] = "campfire"
	m.build_view._spawn(c, "campfire")
	m.player.position = CampfireMath.fire_pos(c) + Vector2(56, 10)
	m.player.facing = PlayerMath.Facing.LEFT
	print("CAMPFIRE TALL at ", c)

func _campfire_out_demo() -> void:
	## A built campfire the rain has just put out: cold wet logs, no light, a thin grey wisp.
	_campfire_demo(false)
	var c := Vector2i(floori(m.player.position.x / 32.0) + 2, floori(m.player.position.y / 32.0) - 1)
	m.player.position = CampfireMath.fire_pos(c) + Vector2(-30, 14)
	m.campfire_view.douse(c)
	print("CAMPFIRE OUT at ", c, " doused ", GameState.build.doused.has(c))

func _campfire_use_demo(mode: String) -> void:
	## roast: raw meat on the skewer over the fire; rest: sat down, the warm fade mid-way.
	_campfire_demo(false)
	var c := Vector2i(floori(m.player.position.x / 32.0) + 2, floori(m.player.position.y / 32.0) - 1)
	m.player.position = CampfireMath.fire_pos(c) + Vector2(-28, 10)
	GameState.bag.add("raw_meat", 1)
	if mode == "rest":
		GameState.energy.value = 40.0
	m.campfire_view.interact(m.player.position, mode == "rest")
	print("CAMPFIRE USE ", mode, " energy ", GameState.energy.value)

func _pike_demo() -> void:
	_ice_demo()
	m.player.auto_input = Vector2.ZERO
	m.ice_view.force_pike = true
	m.ice_view._pike_cd = 0.0

func _leaf_demo(mode: String) -> void:
	var season := 0 if mode.begins_with("spring") else (1 if mode.begins_with("summer") else 2)
	GameState.clock.day = season * GameState.clock.DAYS_PER_SEASON + 4   # a dry day whose wind blows across the screen
	GameState.clock.minutes = 6.0 * 60.0
	Household.today = GameState.clock.day
	var oaks: Array[Vector2] = []
	for cell in m.world.props:
		var s: Sprite2D = m.world.prop_sprite(cell)
		if SeasonMath.kind_of(s.texture.resource_path) == ("pine" if mode == "pine" else "oak"):
			oaks.append(m.world.props[cell].position)
	var best: Vector2 = m.player.position
	var most := 0.0
	for o in oaks:   # open ground just south of the thickest oaks, near home
		var at := o + Vector2(40, 40)
		var near := 0.0
		for q in oaks:
			var d := q - at
			if absf(d.x) < 150.0 and d.y < 30.0 and d.y > -90.0:
				near += 1.0
		near -= at.distance_to(m.player.position) / 2000.0
		if near > most and m.world.open_ground(at):
			most = near
			best = at
	m.player.position = best
	if mode.ends_with("gustwater"):   # screen gustwater: the same gust over the nearest lake, the camera on open water
		var water := best
		var bd := 1e9
		for dx in range(-40, 41):
			for dy in range(-40, 41):
				var wc := Vector2i(floori(best.x / 32.0) + dx, floori(best.y / 32.0) + dy)
				if m.world.gen.sdf_at(wc.x, wc.y) < -2.0 and Vector2(dx, dy).length() < bd:
					bd = Vector2(dx, dy).length()
					water = Vector2(wc) * 32.0 + Vector2(16, 16)
		m.player.position = water
	await m.get_tree().create_timer(0.3).timeout
	m.leaf_view.season = season
	m.leaf_view.enabled = not mode.ends_with("off")
	m.leaf_view.breeze = 1.4
	if not mode.ends_with("off"):
		m.leaf_view.prewarm(14.0)
		if season == 2:
			for k in 3:
				m.leaf_view.drop_acorn(m.player.position + Vector2(-34 + 30 * k, 26 + 5 * (k % 2)), 30.0 + 8.0 * k)
			m.leaf_view.prewarm(2.5)
		if mode.ends_with("gust") or mode.ends_with("gustwater"):   # screen gust: a windy day, the clock set to the heart of a gust over the player
			m.leaf_view.breeze = 2.4
			m.leaf_view.focus = m.player.position
			m.leaf_view.clock = 1.745 - 0.3 + m.player.position.dot(m.leaf_view.wind().normalized()) / 130.0
		if mode.ends_with("whirl"):
			m.leaf_view.raise_whirl(m.player.position + Vector2(-40, 26))
			m.leaf_view.prewarm(0.6)
	print("LEAVES oaks=%d at %s pool=%d" % [int(most), best, m.leaf_view.leaves.size()])

func _washing_demo() -> void:
	if m.washing == null:
		print("WASHING: no spot")
		return
	m.player.position = m.washing.position + Vector2(48, 26)
	m.leaf_view.breeze = 3.0
	m.leaf_view.clock = 1.6
	for i in 90:
		m.leaf_view.clock += 1.0 / 30.0
		m.washing.advance(1.0 / 30.0)
	print("WASHING at ", m.washing.position, " door ", m._home_door() * 32, " angles ", m.washing.cloths.map(func(g): return snappedf(g["a"], 0.01)), " car ", m.car.position)
