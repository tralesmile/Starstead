extends Node2D
## World root: chunk + player + HUD + day/night; passing out advances the day and saves.

var player: Player
var modulate_node: CanvasModulate
var world: World
var hotbar: Hotbar
var toast: Label
var toast_t := 0.0
var _sun_applied := -1.0
var _season_applied := -1
var stall_stolen := 0   # grabs from the stall today (resets at day end)
var highlighted: Sprite2D = null
var shop: ShopView
var dealer: DealerView
var auction: AuctionView
var trade_view: TradeView
var build_view: BuildView
var ambient: AmbientView
var leaf_view: LeafView
var washing: ClotheslineView   # the farmhouse washing line
var npcs: NpcView
var folk: CityFolkView
var commute: CommuteView
var yard_dogs: YardGuardView
var prints: PrintView
var ice_view: IceView
var campfire_view: CampfireView
var vance_pos := Vector2.INF   # Mr. Vance at his yard gate (also the Rocket Yard Tech job spot)
var dialogue: DialogueView
var car: CarView
var car_theft: CarTheftView
var traffic: RoadTrafficView
var city_traffic: CityTrafficView
var police: PoliceView
var smoke: SmokeView
var robbery: RobberyView
var combat: CombatView
var animals: AnimalView
var xc: CrossCountryView
var bow: BowView
var cursor: CursorView
var rod_charging := false
var rod_charge_t := 0.0
var interior: InteriorView
var cave: CaveView
var smelt_view: SmeltView
var forge_view: ForgeView
var butcher_view: ButcherView
var cafe_view: CafeView
var bus_view: BusView
var isle_view: IsleView
var forage_view: WildForageView
var ferry_view: FerryView
var sfx_director: SfxDirector
var bus_stops: BusStopsView
var craft_view: CraftView
var welcome: WelcomeView
var pause_view: PauseView
var jail_view: JailView
var _overlay_was_open := false   # a view that closes itself on Esc must not open the pause menu with the same press
var perk_view: PerkView
var fish_fx: FishingWorldView
var swing_hit := SwingHit.new()
var inv_view: InventoryView
var journal_view: JournalView
var story_view: StoryView
var finale: FinaleView
var ship_site: ShipSite
var ship_view: ShipView
var moon: MoonView
var moon_dest: MoonDestView
var house_view: HomeModuleView
var fest: FestivalView
var fest_game: FestivalGameView
var decor_view: DecorView
var freight_view: FreightView
var freighter_visit: FreighterVisitView
var ending_view: EndingView
var moon_flight: MoonFlightView
var customs: CustomsView
var gift_view: GiftView
var doorstep: DoorVisitView
var street_props: StreetPropsView
var friends_page: NeighboursPage
var map_view: MapView
var hud: Hud
var chest_view: ChestView
var cook_view: CookView
var upgrade_view: UpgradeView
var farm_view: FarmView
var sports: SportsView
var football_view: FootballView
var hoop_view: HoopView
var derby: DerbyView
var bike_view: BikeView
var hangar: HangarView
var bankjob: BankJobView
var hoof_t := 0.0
var garage_view: GarageView
var rooms: RoomsView   # player-built rooms with a purpose
var venues: VenueView   # sports venues you built
var security: HomeSecurityView   # guard dogs and the night thief
var drops_view: DropsView
var tree_fall: TreeFallView
var forestry_view: ForestryView
var float_fx: FloatFx
var mouse_aim := false
var goal_label: Label
var goal_arrow: GoalArrowView
var city_seen := false
var _goal_t := 0.0
var jobs: JobView
var race: RaceView
var town: TownView
var fog_rect: ColorRect
var flash_rect: ColorRect
var storm_t := 0.0
var weather: WeatherView
var storm_due := false   # tomorrow is a storm: see StormFront
var rain_today := 0.0
var rain_day := -1
var prompt: Label
var fishing := Fishing.new(int(Time.get_unix_time_from_system()))
var fish_table: Dictionary = DataDB.load_json("fish")
var fish_events: Dictionary = DataDB.load_json("fish_events")
var event_fish := ""   # today's sighted legendary (FishEvents)
var fish_event_view: FishEventView
var bait_table: Dictionary = DataDB.load_json("bait")
var rod_table: Dictionary = DataDB.load_json("rods")
var axe_table: Dictionary = _merge(_merge(DataDB.load_json("axes"), DataDB.load_json("pickaxes")), _merge(DataDB.load_json("hoes"), DataDB.load_json("cans")))

var demos: DemoFlags

var region_banner: RegionBanner
var gate_keeper: StoryGate.Keeper
static var _skip_title := false
var _title_hidden: Array = []

func _ready() -> void:
	demos = DemoFlags.new(self)
	var loaded := SaveBoot.should_load(OS.get_cmdline_user_args(), FileAccess.file_exists(GameState.SAVE_PATH)) and GameState.load_game()
	y_sort_enabled = true
	world = World.new()
	add_child(world)
	world.build(1)
	farm_view = FarmView.new()
	add_child(farm_view)
	world.add_child(CrabPotView.new())
	world.add_child(SnareView.new())
	town = TownView.new()
	town.setup(world, world.gen, world.stall_cell())
	world.add_child(town)
	for c in world.gen.trees:
		GameState.nodes.add("tree", c)
	for c in world.gen.rocks:
		GameState.nodes.add("rock", c)
	player = Player.new()
	farm_view.walker = player
	player.gen = world.gen
	for lp in world.lily_pads:
		lp.player = player
	world.player_ref = player
	world.nodes_ref = GameState.nodes
	var gate_on := not StoryGate.bypass(OS.get_cmdline_user_args())
	gate_keeper = StoryGate.Keeper.new(StoryGate.load_gates(), gate_on)
	if gate_on:
		world.gates = gate_keeper.gates
		world.gate_done = GameState.story.done
	region_banner = RegionBanner.new()
	add_child(region_banner)
	player.position = Vector2(32.5, 32.5) * 32.0
	if world.gen.dock.size() > 0:  # start at the dock: the first view is the pond
		var d0: Vector2i = world.gen.dock[0]
		var d1: Vector2i = world.gen.dock[1]
		player.position = (Vector2(d0 - (d1 - d0)) + Vector2(0.5, 0.6)) * 32.0
	world.add_child(player)  # same y-sorted parent as props so it can walk behind trees
	modulate_node = CanvasModulate.new()
	add_child(modulate_node)
	var fog_layer := CanvasLayer.new()
	fog_layer.layer = 5
	fog_rect = ColorRect.new()
	fog_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog_rect.color = Color(0.82, 0.86, 0.9, 0.0)
	fog_layer.add_child(fog_rect)
	flash_rect = ColorRect.new()
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.color = Color(0.85, 0.9, 1.0, 0.0)
	fog_layer.add_child(flash_rect)
	add_child(fog_layer)
	hud = Hud.new()
	add_child(hud)
	hotbar = Hotbar.new()
	for cid in GameState.farm.crops:
		hotbar.seed_ids.append(GameState.farm.crops[cid].seed)
	add_child(hotbar)
	toast = Label.new()   # on its own screen layer: as a child of this Node2D it sat at a fixed WORLD spot, so messages were off-screen
	toast.position = Vector2(8, 72)   # below the HUD panel (and the fuel gauge while driving)
	toast.add_theme_font_size_override("font_size", 12)
	toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	toast.add_theme_constant_override("font_outline_size", 3)
	var toast_layer := CanvasLayer.new()
	toast_layer.layer = 3
	toast_layer.add_child(toast)
	TextPlate.attach(toast)
	add_child(toast_layer)
	ambient = AmbientView.new()
	ambient.player = player
	world.add_child(ambient)
	player.footstep.connect(func(): ambient.puff(player.position, AmbientMath.step_puffs(GameState.clock.season(), player.sprinting), 60.0, _step_color()))
	player.skid.connect(func(n: int): ambient.puff(player.position + Vector2(0, 2), n, 120.0))
	var fp := FootprintView.new()
	fp.player = player
	fp.gen = world.gen
	world.add_child(fp)
	var pebbles := PebbleView.new()   # loose stones kicked off dirt paths
	pebbles.player = player
	pebbles.gen = world.gen
	world.add_child(pebbles)
	leaf_view = LeafView.new().setup(world)   # autumn leaves and seeds on the wind
	world.add_child(leaf_view)
	farm_view.leaf = leaf_view
	leaf_view.acorn_taken.connect(func(at: Vector2): if GameState.bag.add("acorn", 1) == 0: float_fx.pickup(at, "acorn", 1))
	weather = WeatherView.new()
	weather.player = player
	weather.gen = world.gen
	world.add_child(weather)
	npcs = NpcView.new()
	npcs.setup(world, world.gen)
	world.add_child(npcs)
	_place_vance()
	folk = CityFolkView.new()   # Port Halden pedestrians + beat cops (E9)
	folk.setup(world, player)
	folk.message.connect(_say)
	world.add_child(folk)
	prints = PrintView.new()   # wet footprints on paved ground in rain
	prints.setup(player)
	world.add_child(prints)
	ice_view = IceView.new()   # thaw cracks + creaks on the winter shelf, skate scrape
	ice_view.setup(player)
	campfire_view = CampfireView.new()   # built campfires: flames, flickering light, embers, heat (run 106)
	campfire_view.weather = weather
	campfire_view.hidden_cb = _indoors
	campfire_view.player = player
	campfire_view.say_cb = _say
	world.add_child(campfire_view)
	ice_view.heat_cb = func() -> int:
		if interior != null and interior.active:
			return interior.heat_level()
		return 0 if _indoors() else campfire_view.heat(player.position)
	world.add_child(ice_view)
	ice_view.holes_changed.connect(world.hide_over_holes)
	ice_view.pike_seen.connect(func(): _say("A long shadow glides under the ice... the Glacier Pike?"))
	ice_view.creak.connect(func(l: float): sfx_director.play("rail_crack", 0.25 + 0.35 * l, IceMath.creak_pitch(l)))
	ice_view.scrape.connect(func(g: float): sfx_director.play("ice_skid", 0.2 + 0.5 * g, 0.9 + 0.3 * g))
	ice_view.fell_in.connect(func(_at: Vector2):
		sfx_director.play("splash", 1.0, 0.7)
		fishing.reset()   # the rod comes out with you; the cast is lost
		GameState.energy.value = maxf(0.0, GameState.energy.value - IceMath.FALL_ENERGY)
		_say("The ice gave way! Soaked and freezing (-%d energy)" % int(IceMath.FALL_ENERGY)))
	yard_dogs = YardGuardView.new()   # Vance yard guard dogs
	yard_dogs.setup(player)
	yard_dogs.message.connect(_say)
	world.add_child(yard_dogs)
	car = CarView.new()
	car.player = player
	car.world = world
	car.position = _car_spot()
	car.toast.connect(func(t: String): _say(KeyBinds.adopt(t)))
	hud.car = car
	_build_washing()
	car.impact.connect(func(at: Vector2, n: int): ambient.puff(at, n, 160.0))
	car.drift_banked.connect(func(p):
		var best: int = int(GameState.sport_best.get("drift", 0))
		GameState.sport_best["drift"] = maxi(best, p)
		var res := DriftBoard.submit(GameState.drift_board, p)
		GameState.drift_board = res["board"]
		_say("Drift +%d%s%s" % [p, "  NEW BEST!" if p > best else "  (best %d)" % best, ("  #%d on the board" % int(res["rank"])) if int(res["rank"]) > 0 else ""]))
	world.add_child(car)
	var puddles := PuddleView.new()   # rain puddles: mirror images + splashes
	puddles.setup(world, player)
	puddles.splashed.connect(func(gain: float, pitch: float): sfx_director.play("splash", gain, pitch))
	car.puddles = puddles
	world.add_child(puddles)
	street_props = StreetPropsView.new().setup(world, player, car)
	add_child(street_props)
	street_props.clattered.connect(func(at: Vector2, kind: String, strength: float):
		if not Sfx.vehicles_hushed:   # a hollow clonk: high for a cone, low for a crate
			sfx_director.play("step_wood", 0.35 + 0.6 * strength, {"cone": 1.5, "bin": 0.9, "crate": 0.6}[kind])
		ambient.puff(at, 2 + int(strength * 6.0), 90.0)
		player.shake(0.6 + 1.6 * strength, 0.1))
	street_props.clinked.connect(func(strength: float):
		if not Sfx.vehicles_hushed:   # spilled cans tinkling on the pavement
			sfx_director.play("step_wood", strength, 2.4))
	folk.props_cb = street_props.obstacles_near
	police = PoliceView.new()
	police.setup(world, player, self, world.gen)
	police.message.connect(_say)
	police.arrested.connect(func(n: int): _book.call_deferred(n))
	jail_view = JailView.new()
	jail_view.left.connect(_jail_left)
	jail_view.sound.connect(func(id: String): sfx_director.play(id))
	add_child(jail_view)
	car.crime.connect(police.commit)
	police.witness_cb = func(at: Vector2) -> bool: return folk.witnessed(at) or (commute != null and commute.witnessed(at))
	police.crime_seen.connect(folk.on_crime)
	police.crime_seen.connect(func(kind: String, at: Vector2):
		if commute != null:
			commute.on_crime(kind, at))
	folk.car = car
	folk.near_miss.connect(_near_miss)
	world.add_child(police)
	robbery = RobberyView.new()
	robbery.setup(town, world, police, player)
	robbery.message.connect(_say)
	add_child(robbery)
	race = RaceView.new()
	race.setup(car, world, world.gen, self)
	race.message.connect(_say)
	car_theft = CarTheftView.new()
	car_theft.car = car
	car_theft.player = player
	car_theft.police = police
	car_theft.folk = folk
	car_theft.toast.connect(func(t: String): _say(KeyBinds.adopt(t)))
	car_theft.crime.connect(police.commit)
	world.add_child(car_theft)
	traffic = RoadTrafficView.new()   # ambient cars + hikers on the open roads (E11)
	traffic.setup(world, player, car, world.stream.roads)
	traffic.open_cb = func(pos: Vector2) -> bool:
		if not gate_keeper.enabled:
			return true
		var rid := String(world.stream.region_at(ChunkGrid.chunk_of_cell(Vector2i(floori(pos.x / 32.0), floori(pos.y / 32.0)))).get("id", ""))
		return StoryGate.lock_message(gate_keeper.gates, rid, GameState.story.done) == ""
	world.add_child(traffic)
	city_traffic = CityTrafficView.new()   # moving cars in the Port Halden streets
	city_traffic.setup(world, player, car, traffic)
	city_traffic.parked_cb = car_theft.parked_positions
	traffic.others_cb = city_traffic.positions
	add_child(city_traffic)
	var traffic_fx := TrafficFx.new()   # AI cars: pass-by engine hum and puddle spray
	traffic_fx.name = "TrafficFx"
	traffic_fx.setup(traffic, city_traffic, player, puddles)
	add_child(traffic_fx)
	race.add_gate(car.position)   # homestead track start line where the car is parked
	race.add_gate(CircuitModel.start_px(), false, false)   # the circuit's own chequered line is already painted
	add_child(race)
	jobs = JobView.new()
	jobs.setup(player, town.buildings, world.stall_cell())
	if vance_pos != Vector2.INF:
		jobs.spots["vance_gate"] = vance_pos
	var cm: Vector2i = world.stream.roads.cave_mouth
	if cm.x != RoadNet.NO_CELL:
		jobs.spots["cave_mouth"] = (Vector2(cm) + Vector2(0.5, 1.8)) * 32.0
	jobs.message.connect(_say)
	jobs.car = car
	jobs.indoor_cb = func() -> String: return String(interior.building.get("id", "")) if interior != null and interior.active else ""
	add_child(jobs)
	animals = AnimalView.new()
	ambient.animals = animals
	ambient.parked_at = func() -> Vector2: return car.position
	ambient.crow_free = func(p: Vector2) -> bool: return world.open_ground(p) and not CrowMath.on_car(p, car.position) and p.distance_to(player.position) > 18.0 and CrowMath.clear_of(p, world.clutter + [_stall_pos()]) and CrowMath.in_view(p, player.position)
	for pc in town.paddock_cells:
		animals.extra_solid[pc] = true
	animals.setup(world, player, world.gen)
	animals.message.connect(_say)
	animals.car = car
	yard_dogs.car = car
	world.add_child(animals)
	xc = CrossCountryView.new()
	xc.setup(world, player, animals, self)
	xc.message.connect(_say)
	xc.sound.connect(func(n: String): sfx_director.play(n))
	add_child(xc)
	animals.hopped.connect(func():
		ambient.puff(player.position + Vector2(0, 4), 5, 70.0)
		sfx_director.play("swing", 0.5, 0.75))
	animals.landed.connect(func():
		ambient.puff(player.position + Vector2(0, 4), 9, 100.0)
		player.shake(1.2, 0.12)
		sfx_director.play("step_grass", 1.0, 0.7))
	world.chunk_built.connect(func(ch: Vector2i) -> void: animals.populate_chunk(ch, String(world.stream.region_at(ch).get("id", "")), world.stream, GameState.clock.day))
	world.chunk_dropped.connect(func(_ch: Vector2i) -> void: animals.drop_far(player.position))
	bow = BowView.new()
	bow.player = player
	bow.animals = animals
	bow.solid_cb = func(c: Vector2i) -> bool: return GameState.nodes.is_solid(c) or (GameState.build.placed.has(c) and GameState.build.defs[GameState.build.placed[c]].solid)
	bow.water_cb = func(at: Vector2) -> bool:
		var c := Vector2i((at / 32.0).floor())
		if _indoors() or c in world.gen.dock or world.gen.has_bridge(c) or IsleModel.is_jetty(c) or HarbourModel.is_quay(c):
			return false   # (rooms and mines lie off the map, where the sdf reads as deep water)
		return BowMath.in_water(at, func(k: Vector2i) -> float: return world.gen.sdf_at(k.x, k.y))
	bow.message.connect(_say)
	world.add_child(bow)
	combat = CombatView.new()
	combat.setup(world, player, npcs, police)
	combat.message.connect(_say)
	combat.car = car
	combat.hunt_cb = animals.hunt
	police.combat = combat
	smoke = SmokeView.new()
	smoke.setup(world, player, weather)
	smoke.message.connect(_say)
	smoke.sound.connect(func(n: String, gain: float, pitch: float): sfx_director.play(n, gain, pitch))
	police.smoke = smoke
	add_child(smoke)
	npcs.combat = combat
	folk.combat = combat
	combat.extra_targets = folk.targets
	add_child(combat)
	add_child(FishingView.new(fishing))
	fish_event_view = FishEventView.new()
	world.add_child(fish_event_view)
	fish_fx = FishingWorldView.new()
	fish_fx.setup(fishing, player)
	fish_fx.water_at = func(c: Vector2i) -> bool: return world.gen.sdf_at(c.x, c.y) < -0.3
	fish_fx.sound_cb = func(n: String): sfx_director.play(n)
	fish_fx.wind_cb = func() -> Vector2: return leaf_view.wind()
	world.add_child(fish_fx)
	build_view = BuildView.new()
	add_child(build_view)
	build_view.setup(world, world.gen, player)
	build_view.message.connect(_say)
	build_view.landed.connect(func(at: Vector2): ambient.puff(at + Vector2(0, -2), 3, 70.0))
	build_view.palette.hidden_cb = func() -> bool: return _indoors() or car.driving or _overlay_open()
	build_view.palette.toggled.connect(func(open: bool): hotbar.locked = open)
	rooms = RoomsView.new()
	add_child(rooms)
	rooms.setup(self)
	shop = ShopView.new()
	shop.closed.connect(func(): player.set_physics_process(true))
	add_child(shop)
	dealer = DealerView.new()
	dealer.police = police
	dealer.closed.connect(func(): player.set_physics_process(true))
	add_child(dealer)
	auction = AuctionView.new()
	auction.closed.connect(func(): player.set_physics_process(true))
	auction.sound.connect(func(n: String, g: float, p: float): sfx_director.play(n, g, p))
	add_child(auction)
	trade_view = TradeView.new()
	trade_view.closed.connect(func(): player.set_physics_process(true))
	trade_view.sound.connect(func(n: String, g: float, p: float): sfx_director.play(n, g, p))
	add_child(trade_view)
	dialogue = DialogueView.new()
	dialogue.gossip_cb = func(n: int) -> String:
		var fair := FestivalModel.chatter(GameState.clock.day, str(n))
		return fair if fair != "" and n % 2 == 0 else Dialogue.gate_gossip(gate_keeper.gates if gate_keeper.enabled else {}, GameState.story.done, n)
	add_child(dialogue)
	inv_view = InventoryView.new()
	inv_view.closed.connect(func(): player.set_physics_process(true))
	inv_view.ate.connect(func(n, g): _say("Ate %s (+%d energy)" % [n, g]))
	add_child(inv_view)
	bus_stops = BusStopsView.new()
	bus_stops.player = player
	bus_stops.stops = BusModel.make_stops(world.stream.roads.cave_mouth, world.stream.roads.hubs, _workshop_door())
	world.add_child(bus_stops)
	bus_view = BusView.new()
	bus_view.closed.connect(func(): player.set_physics_process(true))
	bus_view.ride.connect(_bus_ride)
	add_child(bus_view)
	isle_view = IsleView.new()
	isle_view.player = player
	world.add_child(isle_view)
	isle_view.found.connect(_wild_find)
	forage_view = WildForageView.new()
	forage_view.player = player
	forage_view.world = world
	world.add_child(forage_view)
	forage_view.found.connect(func(id, at): _wild_find(id, at); _skill_gain("foraging"))
	ferry_view = FerryView.new()
	ferry_view.arrived.connect(func(): FerryActions.arrived(self))
	add_child(ferry_view)
	map_view = MapView.new().setup(player, world.gen, _workshop_door())
	map_view.locked_cb = func() -> Dictionary: return MapModel.locked_regions(gate_keeper.gates if gate_keeper.enabled else {}, GameState.story.done)
	add_child(map_view)
	story_view = StoryView.new()
	story_view.top_busy = func() -> bool: return police.heat > 0.0 or (race.label.visible and race.label.text != "")
	story_view.said.connect(func(_t): toast.text = "")   # the banner shows the words; a toast only repeated them off both edges
	story_view.closed.connect(func(): player.set_physics_process(true))
	finale = FinaleView.new().setup(player)
	finale.busy_cb = func() -> bool: return _indoors() or _overlay_open()
	finale.driving_cb = func() -> bool: return car.driving
	finale.wanted_cb = func() -> bool: return police.stars() > 0
	finale.story_event.connect(story_view.event)
	finale.said.connect(_say)
	finale.sound.connect(func(n: String, g: float, p: float): sfx_director.play(n, g, p))
	finale.started.connect(func(): _finale_scene(true))
	finale.ended.connect(func(): _finale_scene(false))
	world.add_child(finale)
	add_child(story_view)
	ship_site = ShipSite.new().setup(player)
	ship_site.story_event.connect(story_view.event)
	ship_site.said.connect(func(t: String):
		_say(t)
		toast_t = 5.0)
	ship_site.sound.connect(func(n: String, g: float, p: float): sfx_director.play(n, g, p))
	ship_site.dust.connect(func(at: Vector2, n: int): ambient.puff(at, n, 130.0))
	ship_site.started.connect(func(): _finale_scene(true))
	ship_site.ended.connect(func(): _finale_scene(false))
	world.add_child(ship_site)
	ship_view = ShipView.new()
	ship_view.closed.connect(func(): player.set_physics_process(true))
	ship_view.sound.connect(func(n: String, g: float, p: float): sfx_director.play(n, g, p))
	ship_view.lift_wanted.connect(func(): ship_site.start_lift(cos(PlayerMath.wind_angle(GameState.clock.day))))
	add_child(ship_view)
	ship_view.fly_wanted.connect(_moon_depart)
	moon = MoonView.new().setup(world, player, GameState.moon)
	moon.message.connect(func(msg: String):
		_say(msg)
		toast_t = 5.0)
	moon.sound.connect(func(n: String, g: float, p: float): sfx_director.play(n, g, p))
	moon.story_event.connect(story_view.event)
	moon.ore_broken.connect(_on_moon_ore)
	moon.trade_wanted.connect(func(id: String):
		player.velocity = Vector2.ZERO
		player.move_v = Vector2.ZERO
		player.set_physics_process(false)
		trade_view.open(id))
	moon.rescued.connect(func(a: float): GameState.energy.value = maxf(0.0, GameState.energy.value - a))
	moon.home_wanted.connect(func():
		player.set_physics_process(false)
		_finale_scene(true)
		moon_flight.start(true))
	add_child(moon)
	moon_dest = MoonDestView.new()
	moon_dest.chosen.connect(_moon_fly)
	moon_dest.closed.connect(func(): player.set_physics_process(true))
	add_child(moon_dest)
	house_view = HomeModuleView.new()
	house_view.hang(world, _home_door())
	house_view.story_event.connect(func(n: String): story_view.event(n))
	house_view.said.connect(func(t: String):
		_say(t)
		toast_t = 5.0)
	house_view.sound.connect(func(n: String, g: float, p: float): sfx_director.play(n, g, p))
	house_view.closed.connect(func(): player.set_physics_process(true))
	house_view.slept.connect(func(): moon.model.air = moon.model.air_cap())
	house_view.chest_wanted.connect(func(): chest_view.open())
	house_view.cook_wanted.connect(func(): cook_view.open())
	moon.house_wanted.connect(func(): _open_house("camp"))
	add_child(house_view)
	_ready_freight()
	fest = FestivalView.new()
	fest.said.connect(func(t: String):
		_say(t)
		toast_t = 5.0)
	fest.sound.connect(func(n: String, g: float, p: float): sfx_director.play(n, g, p))
	fest.closed.connect(func(): player.set_physics_process(true))
	fest.attach(self, world, player, func(): return (0.2 + weather.now) * cos(PlayerMath.wind_angle(GameState.clock.day)))
	fest_game = FestivalGameView.new()
	fest_game.said.connect(func(t: String):
		_say(t)
		toast_t = 5.0)
	fest_game.sound.connect(func(n: String, g: float, p: float): sfx_director.play(n, g, p))
	fest_game.closed.connect(func(): player.set_physics_process(true))
	fest_game.attach(self, world, player)
	fest.ground.game_on_cb = func() -> bool: return fest_game.visible or fest_game.hunting()   # Pip and Wren leave the plaza crowd while the game is on
	moon_flight = MoonFlightView.new()
	moon_flight.sound.connect(func(n: String, g: float, p: float): sfx_director.play(n, g, p))
	moon_flight.arrived.connect(_moon_arrived)
	add_child(moon_flight)
	customs = CustomsView.new()
	customs.settled.connect(_customs_settled)
	customs.closed.connect(func():
		player.set_physics_process(true)
		ship_site.raise_barrier())
	add_child(customs)
	journal_view = JournalView.new()
	journal_view.closed.connect(func(): player.set_physics_process(true))
	add_child(journal_view)
	chest_view = ChestView.new()
	chest_view.closed.connect(func(): player.set_physics_process(true))
	add_child(chest_view)
	cook_view = CookView.new()
	cook_view.closed.connect(func(): player.set_physics_process(true))
	cook_view.cooked.connect(func(n): _say("Cooked " + n))
	add_child(cook_view)
	upgrade_view = UpgradeView.new()
	upgrade_view.closed.connect(func(): player.set_physics_process(true))
	upgrade_view.bought.connect(func(n): _say("Built: " + n))
	add_child(upgrade_view)
	sports = SportsView.new()
	sports.closed.connect(func(): player.set_physics_process(true))
	sports.message.connect(_say)
	add_child(sports)
	venues = VenueView.new()
	add_child(venues)
	venues.setup(self)
	security = HomeSecurityView.new()
	add_child(security)
	security.setup(self)
	football_view = FootballView.new()
	football_view.closed.connect(func(): player.set_physics_process(true))
	football_view.message.connect(_say)
	football_view.sound.connect(func(n: String): sfx_director.play(n))
	add_child(football_view)
	hoop_view = HoopView.new()
	hoop_view.closed.connect(func(): player.set_physics_process(true))
	hoop_view.message.connect(_say)
	hoop_view.sound.connect(func(n: String): sfx_director.play(n))
	add_child(hoop_view)
	hangar = HangarView.new()
	hangar.finished.connect(_hangar_done)
	add_child(hangar)
	bankjob = BankJobView.new()
	bankjob.finished.connect(_bankjob_done)
	add_child(bankjob)
	derby = DerbyView.new()
	derby.closed.connect(func(): player.set_physics_process(true))
	derby.message.connect(_say)
	add_child(derby)
	bike_view = BikeView.new()
	bike_view.closed.connect(func(): player.set_physics_process(true))
	bike_view.message.connect(_say)
	bike_view.sound.connect(func(n: String): sfx_director.play(n))
	add_child(bike_view)
	garage_view = GarageView.new()
	garage_view.car = car
	garage_view.closed.connect(func(): player.set_physics_process(true))
	add_child(garage_view)
	car.sprite.set_paint(GarageModel.PAINTS[GameState.car_paint]["color"])
	interior = InteriorView.new()
	interior.setup(world, player, self)
	interior.message.connect(_say)
	interior.sleep_requested.connect(_sleep)
	decor_view = DecorView.new()
	decor_view.room = interior
	decor_view.rain_cb = func(): return world.wet
	decor_view.sound.connect(func(n: String, vol: float, pitch: float): sfx_director.play(n, vol, pitch))
	add_child(decor_view)
	interior.garage_requested.connect(func():
		player.velocity = Vector2.ZERO
		player.move_v = Vector2.ZERO
		player.set_physics_process(false)
		garage_view.open())
	interior.cook_requested.connect(func():
		player.velocity = Vector2.ZERO
		player.move_v = Vector2.ZERO
		player.set_physics_process(false)
		cook_view.open())
	interior.chest_requested.connect(func():
		player.velocity = Vector2.ZERO
		player.move_v = Vector2.ZERO
		player.set_physics_process(false)
		chest_view.open())
	interior.service_requested.connect(func(a): CityActions.run(self, a))
	interior.loot_requested.connect(func(b):
		_guest_betrays(b)
		robbery.interact(b["door"]))
	interior.safe_requested.connect(func(b):
		_guest_betrays(b)
		robbery.crack_safe(b))
	interior.alarm_requested.connect(func(b):
		_guest_betrays(b)
		robbery.cut_alarm(b))
	interior.till_requested.connect(func(b): robbery.crack_till(b))
	interior.vault_requested.connect(_open_bankjob)
	robbery.alarm_rang.connect(func(_id): interior.ring_alarm())
	interior.extras_cb = func(id: String) -> Dictionary:
		var h: Dictionary = robbery.model.house(id)
		return {"safe": h["safe"], "safe_open": h["safe_open"], "alarm": h["alarm"], "armed": h["alarm_armed"]}
	robbery.indoors_cb = func() -> String:
		if not interior.active or String(interior.building.get("id", "")) in InteriorModel.PUBLIC:
			return ""
		return String(interior.building.get("id", ""))
	var hour_now := func() -> float: return NpcSchedule.hour_of(GameState.clock.minutes)
	robbery.hour_cb = hour_now
	interior.hour_cb = hour_now
	robbery.spotters_cb = func() -> Array: return interior.resident_awake_positions()
	interior.grudge_cb = func(id: String) -> bool: return bool(robbery.model.house(id)["grudge"])
	commute = CommuteView.new()   # named residents walking their daily routines
	commute.setup(world, player)
	commute.grudge_cb = interior.grudge_cb
	commute.props_cb = street_props.obstacles_near
	folk.cars_cb = car_theft.car_rects   # people walk round parked cars (FolkCars)
	commute.cars_cb = car_theft.car_rects
	police.cars_cb = car_theft.car_rects   # officers run round parked cars too
	commute.car = car
	commute.near_miss.connect(_near_miss)
	gift_view = GiftView.new()
	gift_view.message.connect(func(t: String):
		_say(t)
		toast_t = 5.0)
	gift_view.opened.connect(func():
		player.velocity = Vector2.ZERO
		player.move_v = Vector2.ZERO
		player.set_physics_process(false))
	gift_view.closed.connect(func(): player.set_physics_process(true))
	add_child(gift_view)
	commute.gifts = gift_view
	interior.gifts = gift_view
	doorstep = DoorVisitView.new().setup(world, player)
	doorstep.gifts = gift_view
	doorstep.hour_cb = hour_now
	doorstep.grudge_cb = func(id: String) -> bool: return bool(robbery.model.house(id)["grudge"])
	doorstep.message.connect(_say)
	doorstep.sound.connect(func(n: String): sfx_director.play(n))
	robbery.door_cb = doorstep.door_prompt
	add_child(doorstep)
	friends_page = NeighboursPage.new()   # shares the present list's wiring: same toast, same walking lock
	friends_page.opened.connect(func(): gift_view.opened.emit())
	friends_page.closed.connect(func(): gift_view.closed.emit())
	friends_page.message.connect(func(t: String): gift_view.message.emit(t))
	add_child(friends_page)
	commute.message.connect(func(t: String):
		_say(t)
		toast_t = 4.0)
	world.add_child(commute)
	city_traffic.folk = folk
	city_traffic.commute = commute
	interior.woke_cb = func() -> bool: return robbery.model.residents_awake()
	robbery.sneaking_cb = func() -> Array: return [player.velocity.length() > 8.0, player.sprinting, player.sneaking]
	interior.dog_cb = func(id: String) -> bool: return bool(robbery.model.house(id)["dog"])
	interior.bark_cb = func() -> void:
		robbery.active = String(interior.building.get("id", ""))
		robbery.model.add_noise(DogMath.BARK_NOISE)
	var artisan_view := ArtisanView.new()
	artisan_view.setup(world, interior)
	artisan_view.message.connect(_say)
	artisan_view.collected.connect(func(_id): sfx_director.play("pickup"))
	interior.smelt_requested.connect(func():
		player.velocity = Vector2.ZERO
		player.move_v = Vector2.ZERO
		player.set_physics_process(false)
		smelt_view.open())
	interior.butcher_requested.connect(func():
		player.velocity = Vector2.ZERO
		player.move_v = Vector2.ZERO
		player.set_physics_process(false)
		butcher_view.open())
	interior.forge_requested.connect(func():
		player.velocity = Vector2.ZERO
		player.move_v = Vector2.ZERO
		player.set_physics_process(false)
		forge_view.open())
	add_child(interior)
	forge_view = ForgeView.new()
	forge_view.closed.connect(func(): player.set_physics_process(true))
	forge_view.cooked.connect(func(n): _say("Forged " + n))
	add_child(forge_view)
	butcher_view = ButcherView.new()
	butcher_view.closed.connect(func(): player.set_physics_process(true))
	butcher_view.cooked.connect(func(n): _say("Made " + n))
	add_child(butcher_view)
	cafe_view = CafeView.new()
	cafe_view.closed.connect(func(): player.set_physics_process(true))
	cafe_view.message.connect(_say)
	add_child(cafe_view)
	smelt_view = SmeltView.new()
	smelt_view.closed.connect(func(): player.set_physics_process(true))
	smelt_view.cooked.connect(func(n): _say("Smelted " + n))
	add_child(smelt_view)
	_setup_perk_view()
	craft_view = CraftView.new()
	craft_view.closed.connect(func(): player.set_physics_process(true))
	craft_view.cooked.connect(func(n): _say("Crafted " + n))
	add_child(craft_view)
	goal_arrow = GoalArrowView.new()
	goal_arrow.setup(player, world.gen, town)
	goal_arrow.cave_mouth = world.stream.roads.cave_mouth
	add_child(goal_arrow)
	cave = CaveView.new()
	cave.setup(world, player, self)
	cave.floor_changed.connect(finale.on_cave_floor)
	cave.ore_broken.connect(_on_ore_broken)
	cave.bat_down.connect(func(p): drops_view.spawn("bat_wing", 1, p) if randf() < 0.6 else null)
	cave.monster_down.connect(func(k, p):
		var dr := CaveModel.monster_drop(k, randf())
		if not dr.is_empty():
			drops_view.spawn(dr[0], dr[1], p)
		_say("%s down" % String(k).capitalize()))
	cave.bitten.connect(func(a): a = GearModel.soften(GameState.bag, a); GameState.energy.value = maxf(0.0, GameState.energy.value - a); _say("Hurt! -%d energy" % int(a)))
	cave.boss_ready_cb = func() -> int:
		return 0 if BossModel.can_respawn(GameState.warden_day, GameState.clock.day) else BossModel.RESPAWN_DAYS - (GameState.clock.day - GameState.warden_day)
	cave.wide_lamp_cb = func() -> bool: return GameState.bag.count("deep_lamp") > 0
	cave.sound.connect(func(n, g, pi): sfx_director.play(n, g, pi))
	cave.message.connect(func(msg): _say(msg))
	cave.boss_defeated.connect(_on_warden_down)
	cave.bag_cb = func() -> Inventory: return GameState.bag
	cave.cargo.deserialize(GameState.cart_cargo)
	cave.cargo_spilled.connect(func(id, n, p): drops_view.spawn(id, n, p, 1.0))
	add_child(cave)
	drops_view = DropsView.new()
	drops_view.setup(world, player)
	drops_view.claim = cave.scoop
	tree_fall = TreeFallView.new()
	tree_fall.setup(world, drops_view)
	forestry_view = ForestryView.new()
	forestry_view.setup(self)
	add_child(forestry_view)
	float_fx = FloatFx.new()
	world.add_child(float_fx)
	campfire_view.float_fx = float_fx
	drops_view.picked.connect(func(id, n): float_fx.pickup(player.position, id, n))
	sfx_director = SfxDirector.new()
	sfx_director.setup(self)
	build_view.door_moved.connect(func(opening: bool): sfx_director.play("door_open" if opening else "door_close"))
	build_view.thud.connect(func(pitch: float): sfx_director.play("build_thud", 0.8, pitch))
	add_child(sfx_director)
	add_child(drops_view)
	cursor = CursorView.new()
	cursor.z_index = 30
	world.add_child(cursor)
	world.add_child(CropHoverView.new().setup(cursor))
	var leg_layer := CanvasLayer.new()
	goal_label = Label.new()
	goal_label.position = Vector2(8, 72)
	goal_label.add_theme_font_size_override("font_size", 11)
	goal_label.modulate = Color(1.0, 0.92, 0.55)
	goal_label.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.03))
	goal_label.add_theme_constant_override("outline_size", 4)
	leg_layer.add_child(goal_label)
	TextPlate.attach(goal_label)
	add_child(leg_layer)
	prompt = Label.new()   # screen layer, centred above the hotbar (was a world-space child: invisible away from the homestead)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.position = Vector2(0, 276)
	prompt.size = Vector2(640, 16)
	prompt.add_theme_font_size_override("font_size", 12)
	prompt.add_theme_color_override("font_color", Color(1.0, 0.96, 0.8))
	prompt.add_theme_color_override("font_outline_color", Color(0.12, 0.07, 0.03))
	prompt.add_theme_constant_override("outline_size", 4)
	leg_layer.add_child(prompt)
	TextPlate.attach(prompt)
	if not loaded and GameState.bag.count("turnip_seed") == 0:
		GameState.bag.add("turnip_seed", 10)
		GameState.bag.add("turnip", 4)  # treats for taming the first animals
	for a in OS.get_cmdline_user_args():  # screenshot helper: --hour=22 sets the clock
		if a.begins_with("--season="):
			GameState.clock.day = int(a.substr(9)) * GameState.clock.DAYS_PER_SEASON + 1
		if a.begins_with("--hour="):
			GameState.clock.minutes = (float(a.substr(7)) - 6.0) * 60.0
	GameState.before_save.connect(_capture_world)
	pause_view = PauseView.new()
	pause_view.persist_volume = PauseModel.quit_saves(OS.get_cmdline_user_args())
	if pause_view.persist_volume:
		pause_view.volume = PauseModel.load_volume()
		PauseModel.music = PauseModel.load_volume(PauseModel.SETTINGS_PATH, "music", PauseModel.MUSIC_DEFAULT)
		pause_view.apply_volume()
	KeyBinds.persist = pause_view.persist_volume   # QA runs use the default keys and never write them
	KeyBinds.apply(KeyBinds.from_settings(PauseModel.read_settings()) if KeyBinds.persist else KeyBinds.defaults())
	pause_view.chosen.connect(_pause_chosen)
	add_child(pause_view)
	if loaded or (TitleModel.shows(OS.get_cmdline_user_args()) and not _skip_title):
		_setup_welcome(loaded)
	_skip_title = false
	demos.on_ready()
	$HUD.queue_free()

func _ready_freight() -> void:
	freight_view = FreightView.new()
	freight_view.story_event.connect(func(n: String): story_view.event(n))
	freight_view.sound.connect(func(n: String, g: float, p: float): sfx_director.play(n, g, p))
	freight_view.closed.connect(func(): player.set_physics_process(true))
	freight_view.outpost_built.connect(func(): moon.raise_depot())
	freight_view.works_changed.connect(func(): moon.refresh_depot())
	freight_view.route_set.connect(func(source: String):
		if moon.active and source == moon.model.site_id:
			moon.launch_freighter())
	house_view.freight_wanted.connect(_open_freight)
	add_child(freight_view)
	ending_view = EndingView.new()
	ending_view.finished.connect(func():
		player.set_physics_process(true)
		story_view.event("ending"))
	add_child(ending_view)
	freighter_visit = FreighterVisitView.new().setup(player, world, town, func() -> bool: return _indoors() or _overlay_open() or ship_site.running)
	freighter_visit.said.connect(func(t: String):
		_say(t)
		toast_t = 5.0)
	freighter_visit.sound.connect(func(n: String, g: float, p: float): sfx_director.play(n, g, p))
	freighter_visit.dust.connect(func(at: Vector2, dir: Vector2, n: int): ambient.billow(at, dir, n))
	world.add_child(freighter_visit)

func _open_freight() -> void:
	player.velocity = Vector2.ZERO
	player.move_v = Vector2.ZERO
	player.set_physics_process(false)
	freight_view.open(moon.model.site_id if moon.active else "")

## E under the lantern: the fit panel, then the freight ledger, and at the very end the ending.
func _use_lantern() -> void:
	if not GameState.module.fitted:
		_open_house("fit")
	elif house_view.ending_ready():
		player.velocity = Vector2.ZERO
		player.set_physics_process(false)
		ending_view.start({"days": GameState.clock.day, "honest": GameState.rep_honest, "street": GameState.rep_street,
			"outposts": GameState.freight.outpost_count(), "freight": GameState.freight.earned})
	else:
		_open_freight()

func _open_house(mode: String) -> void:
	player.velocity = Vector2.ZERO
	player.move_v = Vector2.ZERO
	player.set_physics_process(false)
	house_view.open(mode)

func _overlay_open() -> bool:
	for v in [shop, dealer, auction, trade_view, ship_view, dialogue, inv_view, craft_view, chest_view, cook_view, bus_view, moon_dest, house_view, freight_view, ending_view, ferry_view, forge_view, butcher_view, cafe_view, smelt_view, upgrade_view, garage_view, journal_view, gift_view, friends_page, rooms.shop_ui if rooms != null else null, bike_view, football_view, hoop_view, sports, derby, hangar, bankjob, fest, fest_game, decor_view, jobs.game_view if jobs != null else null, build_view.palette if build_view != null else null, jail_view]:
		if v != null and v.visible:
			return true
	return map_view.is_open() or story_view.log_open() or (finale != null and finale.running) or (ship_site != null and ship_site.running) or (moon_flight != null and moon_flight.running) or (customs != null and customs.running) or perk_view.visible or (welcome != null and welcome.active)

## Menus that read mouse clicks themselves; while one is open a click must not become a tool swing or "use".
func _click_menu_open() -> bool:
	for v in [inv_view, chest_view, cook_view, garage_view, bus_view, moon_dest, house_view, freight_view, ending_view, upgrade_view, auction, trade_view, ship_view, build_view.palette, fest, fest_game, decor_view, jail_view]:
		if v != null and v.visible:
			return true
	return story_view.log_open()   # the journal's page arrows

## Clears the screen for the launch scene (HUD layers off, guard dogs wait) and puts it back after.
var _hidden_layers: Array = []

func _finale_scene(on: bool) -> void:
	yard_dogs.process_mode = Node.PROCESS_MODE_DISABLED if on else Node.PROCESS_MODE_INHERIT   # no biting while you watch
	if on:
		for n in get_children():
			if n is CanvasLayer and n.visible and n != story_view:
				_hidden_layers.append(n)
				n.visible = false
	else:
		for n in _hidden_layers:
			n.visible = true
		_hidden_layers.clear()

## The pad's fly button: check the rules, pay the fuel and play the flight out.
func _moon_depart() -> void:
	var opts := MoonDestView.options(GameState.moon.trips, GameState.money, moon.model.site_id, GameState.bag)
	if opts.size() > 1 and not moon_dest.visible:
		player.velocity = Vector2.ZERO
		player.move_v = Vector2.ZERO
		player.set_physics_process(false)
		moon_dest.open(opts)
		return
	_moon_fly(moon.model.site_id)

## Pays the site's fuel and plays the flight out (the model switches to the chosen site first).
func _moon_fly(site: String) -> void:
	var fuel := int(MoonModel.site_data(site).get("fuel", MoonModel.FUEL_COST))
	var why := MoonModel.why_not(GameState.ship.complete(), GameState.money, GameState.clock.minutes, police.stars() > 0, fuel)
	if why != "":
		player.set_physics_process(true)
		_say(why)
		toast_t = 4.0
		return
	moon.model.switch_site(site)
	moon_flight.place = moon.model.site_name
	moon_flight.verdant = moon.model.theme == "jungle"
	moon_flight.arid = moon.model.theme == "desert"
	GameState.money -= fuel
	player.set_physics_process(false)
	player.velocity = Vector2.ZERO
	_finale_scene(true)
	moon_flight.start(false)

func _moon_arrived(home: bool) -> void:
	_finale_scene(false)
	GameState.clock.minutes += moon.model.flight_minutes
	if home:
		var from_site := moon.model.site_id
		moon.leave_site()
		GameState.moon.trips += 1
		story_view.event(MoonModel.site_data(from_site).get("story", "moon") + "_home")
		if customs.begin(GameState.bag, GameState.clock.day, moon.model.fence.suspicion()):
			player.set_physics_process(false)
	else:
		moon.enter(GameState.clock.day, ShipModel.base_px() + Vector2(0, 52))
		story_view.event(moon.model.story_prefix_or_moon() + "_land")
		var ring := LandingMath.ring_points(14, 40.0)
		for p in ring:
			moon.kick(player.position + p, 2, p.normalized(), 34.0)   # vacuum throws the dust far and low
	if home:
		for p in LandingMath.ring_points(10, 56.0):
			ambient.billow(ShipModel.base_px() + Vector2(0, 40) + p * 0.3, p.normalized(), 4)   # the exhaust blows a ring of dust across the pad
	var sh := LandingMath.arrival_shake(not home)
	player.shake(float(sh["amp"]), float(sh["secs"]))
	player.set_physics_process(true)
	_goal_t = 0.0

func _customs_settled(r: Dictionary) -> void:
	GameState.money -= int(r["pay"])
	for id in r["seize"]:
		GameState.bag.remove(String(id), int(r["seize"][id]))
	GameState.rep_street += int(r["rep"])
	if float(r["heat"]) > 0.0:
		police.add_heat(float(r["heat"]))
	sfx_director.play("coin" if r["seize"].is_empty() else "error", 0.6, 1.0)

func _on_moon_ore(id: String, n: int, pos: Vector2) -> void:
	var rock: bool = id in MoonPost.MOON_GOODS   # greenhouse harvests come through here too
	drops_view.low_g = true   # tosses float in the low gravity
	drops_view.spawn(id, n + (PerkModel.ore_extra(GameState.perks, randf()) if rock else 0), pos)
	drops_view.low_g = false
	if rock and _skill_gain("mining"):
		_say("Mining level %d!" % SkillModel.level(int(GameState.skill_xp["mining"])))

func _moon_tool() -> void:
	if (moon.desert() or moon.model.stalker_n > 0) and hotbar.current() in HAND_WEAPONS:   # maws can be struck while they are out of the sand
		if not swing_hit.busy() and not moon.walk.airborne:
			player.held_tool = hotbar.current()
			player.swing()
			swing_hit.queue(PoseMath.strike_delay(hotbar.current()), _moon_maw_blow)
		return
	if hotbar.current() != "pickaxe":
		_say("Use the pickaxe on moon rock" if moon.model.theme == "moon" else "Cut and dig with the pickaxe")
		return
	if not GameState.energy.can_use("pickaxe"):
		_say("Too tired to mine")
		return
	if swing_hit.busy() or moon.walk.airborne:
		return
	player.held_tool = "pickaxe"
	player.swing()
	swing_hit.queue(PoseMath.strike_delay("pickaxe"), _moon_strike)

func _moon_maw_blow() -> bool:
	var at := moon.local() + CombatModel.facing_vec(player.facing) * 20.0
	return moon.active and (moon.stalker_view.strike(at) if moon.model.stalker_n > 0 else moon.desert_view.strike(at))

func _moon_strike() -> void:
	if not moon.active or _moon_maw_blow():
		return
	var msg := moon.use_pickaxe(ToolUse.axe_power(GameState.bag, axe_table, "pickaxe"))
	if msg != "":
		GameState.energy.spend("pickaxe")
		_hit_feedback(moon.target_cell() + MoonView.CELL_OFFSET, "pickaxe", msg.begins_with("Got"))
		_say(msg)

func _open_pause() -> void:
	var place := "mine" if cave.active else ("building" if interior.active else "")
	pause_view.open(place, sfx_director.sfx.muted)

func _pause_chosen(id: String) -> void:
	match id:
		"save":
			pause_view.note = "Game saved" if GameState.save_game() else "Could not save!"
		"sound":
			pause_view.muted = sfx_director.sfx.toggle_mute()
		"leave":
			if cave.active:
				cave.leave()
			elif interior.active:
				interior.leave()
		"quit":
			if PauseModel.quit_saves(OS.get_cmdline_user_args()):
				GameState.save_game()
			get_tree().quit()

## Closing the window keeps the day: the game used to save only at bedtime and on the ferry.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and pause_view != null and not (welcome != null and welcome.active) and PauseModel.quit_saves(OS.get_cmdline_user_args()):
		GameState.save_game()

func _setup_welcome(has_save: bool) -> void:
	## The title screen. A loaded save first puts you, the car and the neighbours' memories back.
	if has_save:
		player.position = (Vector2(_home_door()) + Vector2(0.5, 1.6)) * 32.0   # old saves: your own door
		_restore_world()
	welcome = WelcomeView.new()
	add_child(welcome)
	welcome.volume = pause_view.volume
	welcome.muted = sfx_director.sfx.muted
	welcome.continued.connect(func():
		_welcome_lock(false)
		if GameState.jail.held():
			_open_cell())   # you cannot quit your way out of the cells
	welcome.new_game.connect(func():
		GameState.reset_new()
		_skip_title = true   # the new farm starts straight away
		get_tree().reload_current_scene())
	welcome.sound_toggled.connect(func(): welcome.muted = sfx_director.sfx.toggle_mute())
	welcome.volume_nudged.connect(func(dir: int):
		pause_view._nudge(dir)
		welcome.volume = pause_view.volume)
	welcome.music_nudged.connect(pause_view.nudge_music)
	welcome.quit_game.connect(func(): get_tree().quit())
	welcome.open(SaveBoot.summary(GameState.clock.day, GameState.clock.season(), GameState.money) if has_save else "")
	_welcome_lock(true)

func _capture_world() -> void:
	GameState.cart_cargo = cave.cargo.serialize()
	var at := player.position
	if interior.active:
		at = interior.outside_pos   # rooms live far off the map: remember the doorstep
	elif cave.active:
		at = cave.outside_pos
	elif moon.active:
		at = moon.outside_pos
	elif car.driving:
		at = car.position + VehicleMath.forward(car.heading).orthogonal() * 24.0
	GameState.world_state = WorldState.pack(at, player.facing, car.position, car.heading, car.fuel, car.health, robbery.model.serialize(), police.heat)
	GameState.world_state["car"]["bumper"] = car.bumper.code

func _restore_world() -> void:
	var bounds := Rect2(ChunkGrid.world_rect_px())
	var p := WorldState.player_of(GameState.world_state, bounds)
	if not p.is_empty():
		player.position = p["pos"]
		player.facing = p["facing"]
	var c := WorldState.car_of(GameState.world_state, bounds)
	if not c.is_empty():
		car.restore(c["pos"], c["heading"], c["fuel"], c["health"])
		car.bumper.load_code(BumperMath.saved_code(GameState.world_state, car.bumper.code, c["health"]))
	var r := WorldState.robbery_of(GameState.world_state)
	if not r.is_empty():
		robbery.model.deserialize(r)
	police.heat = WorldState.heat_of(GameState.world_state)

func _home_door() -> Vector2i:
	for b in town.buildings:
		if String(b["id"]) == "farmhouse":
			return b["door"]
	return Vector2i(32, 34)

func _welcome_lock(on: bool) -> void:
	player.velocity = Vector2.ZERO
	player.move_v = Vector2.ZERO
	player.set_physics_process(not on)
	hotbar.locked = on
	jobs.set_process_unhandled_input(not on)
	_title_hud(on)

## A clean title: the HUD, hotbar and key legend are put away until you start.
func _title_hud(hide_it: bool) -> void:
	if hide_it:
		for n in find_children("*", "CanvasLayer", true, false):
			if n != welcome and n.visible and n.layer >= 0 and n.layer < welcome.layer and not (n is ParallaxBackground):
				n.visible = false
				_title_hidden.append(n)
	else:
		for n in _title_hidden:
			if is_instance_valid(n):
				n.visible = true
		_title_hidden.clear()

func _process(delta: float) -> void:
	_overlay_was_open = _overlay_open()
	if Household.today != GameState.clock.day:
		Household.today = GameState.clock.day
		if Household.is_weekend(Household.today):
			_say("%s: Port Halden has the day off." % ("Saturday" if Household.day_name(Household.today) == "Sat" else "Sunday"))
	swing_hit.tick(delta)
	FishShadow.walker = Vector2(-99999, -99999) if player.indoors else player.position
	FishShadow.walker_speed = player.velocity.length()
	FishShadow.walker_sneaking = player.sneaking
	car_theft.refresh(GameState.clock.day)
	if rod_charging:
		rod_charge_t += delta
	fish_fx.charge = CastMath.power(rod_charge_t) if rod_charging else -1.0
	fish_fx.day = GameState.clock.day
	fish_fx.wind = WeatherMath.tree_wind(weather.now, PlayerMath.wind_angle(GameState.clock.day)).x * 140.0
	demos.on_process()
	if bus_view.visible:
		_refresh_bus()
	_goal_t -= delta
	if _goal_t <= 0.0:
		_goal_t = 0.5
		if CityModel.RECT.has_point(Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))):
			city_seen = true
		story_view.poll(GameState.farm.crops_planted())
		world.refresh_gate_props()
		if VanceYard.gate_open(GameState.story.done):
			get_tree().call_group("vance_gate", "queue_free")   # Act 2 seat earned: the yard gate rolls away
		var arrow := GoalArrow.kind(GameState.farm.soil.size(), GameState.farm.crops_planted(), GameState.clock.day, "watering_can" in GameState.tools_owned)
		goal_arrow.set_kind(arrow if arrow != "" or finale.running or ship_site.running else GoalArrow.story_kind(finale.step_id()))
		goal_label.text = HudText.wrap(GameState.story.goal_text(), 60) if moon.active else "" if _indoors() else HudText.wrap(GoalText.current(GameState.farm.soil.size(), GameState.farm.crops_planted(), GameState.clock.day, GameState.money, city_seen, GameState.bank_balance, GameState.story.goal_text(), "watering_can" in GameState.tools_owned, GameState.story.due_day, GameState.story.debt_left(GameState.debt_paid)), 60)
	if GameState.clock.advance(0.0 if (welcome != null and welcome.active) or bankjob.visible or jail_view.visible else delta):
		_pass_out("late", true)
	elif PassOut.exhausted(GameState.energy.value) and not _passing_out and not jail_view.visible:
		_pass_out("exhausted", false)
	else:
		_late_warning()
	var storm := OutpostFx.evening_warning(GameState.freight, GameState.clock.day, NpcSchedule.hour_of(GameState.clock.minutes))
	if storm != "":
		_say(storm)
		toast_t = 6.0
	if rain_day != GameState.clock.day:
		rain_day = GameState.clock.day
		rain_today = WeatherMath.rain_for_day(1, rain_day, GameState.clock.season())
		if "--rain" in OS.get_cmdline_user_args():
			rain_today = 1.0
			weather.forced = true
		if "--steam" in OS.get_cmdline_user_args():   # rainy day that has just cleared (use with --hour=18.4)
			rain_today = 1.0
		weather.intensity = rain_today
		farm_view.rain = rain_today
		_start_fish_event()
		storm_due = StormFront.storm_on(1, rain_day + 1)
	var front_warn := StormFront.warning(storm_due, rain_day, GameState.clock.minutes, int(GameState.stats.get("storm_warned", 0)))
	if front_warn != "" and storm == "" and not _indoors():
		GameState.stats["storm_warned"] = rain_day
		_say(front_warn)
		toast_t = 6.0
	if event_fish != "":
		fish_event_view.active = FishEvents.in_hours(fish_table[event_fish], fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0))
	var fog := WeatherMath.fog_now(WeatherMath.fog_for_day(1, rain_day, GameState.clock.season(), rain_today), GameState.clock.minutes)
	if "--fog" in OS.get_cmdline_user_args():
		fog = 0.6
	fog_rect.color = Color(0.82, 0.86, 0.9, fog * 0.75)
	storm_t += delta
	player.rain = weather.now
	campfire_view.rain = weather.now
	ambient.rain = maxf(weather.now, fog * 0.8)
	world.set_wet(weather.ground)
	ambient.wet = weather.ground
	ambient.air = StormFront.wind_rain(weather.now, StormFront.level(storm_due, GameState.clock.minutes), storm_t)
	world.set_wind(WeatherMath.tree_wind(ambient.air, PlayerMath.wind_angle(GameState.clock.day)))
	fog_rect.size = get_viewport_rect().size  # CanvasLayer parent has no size: anchors alone leave it 0x0
	flash_rect.size = fog_rect.size
	var fl := WeatherMath.lightning_flash(1, rain_day, storm_t, weather.now)
	if "--storm" in OS.get_cmdline_user_args():
		fl = 0.8
	flash_rect.color = Color(0.85, 0.9, 1.0, fl * 0.55)
	modulate_node.color = DayNight.tint(GameState.clock.minutes) * WeatherMath.darken(weather.now)
	if interior.active:
		modulate_node.color = Color(1.0, 0.95, 0.86)  # warm lamp-lit room
	if cave.active:
		modulate_node.color = CaveView.DARK  # torches and the miner's lamp do the lighting
	if moon.active:
		modulate_node.color = moon.light()   # off-world: the site's own steady daylight

	_update_fishing(delta)
	_update_bow()
	isle_view.rain = weather.now
	forage_view.wind = weather.now
	isle_view.haze = maxf(weather.now, fog)
	isle_view.lamp = 0.0 if _indoors() else DayNight.lamp_strength(GameState.clock.minutes)
	world.set_lamps(DayNight.lamp_strength(GameState.clock.minutes))
	car.night = 0.0 if _indoors() else DayNight.lamp_strength(GameState.clock.minutes)
	traffic.night = car.night
	traffic.rain = weather.now
	traffic.fog = fog
	if GameState.clock.season() != _season_applied:
		_season_applied = GameState.clock.season()
		world.set_season(_season_applied)
	if absf(GameState.clock.minutes - _sun_applied) >= 6.0 or _sun_applied < 0.0:
		_sun_applied = GameState.clock.minutes
		World.apply_sun(get_tree(), _sun_applied)
	var lamp_k := 0.0 if _indoors() else DayNight.lamp_strength(GameState.clock.minutes)
	town.set_night(lamp_k, NpcSchedule.hour_of(GameState.clock.minutes))
	town.set_smoke(GameState.clock.day, GameState.clock.season(), NpcSchedule.hour_of(GameState.clock.minutes), weather.now)
	for l in get_tree().get_nodes_in_group("night_lights"):   # streamed-chunk lights (Vance yard floodlights)
		(l as PointLight2D).energy = 1.3 * lamp_k * float(l.get_meta("dim", 1.0))
		(l as PointLight2D).visible = lamp_k > 0.01
	leaf_view.air = ambient.air
	leaf_view.sync(GameState.clock.season(), GameState.clock.day, weather.now, _indoors(), player.position, car.vel if car.driving else player.velocity, car.driving)
	player.gust_push = PlayerMath.gust_shove(weather.now, PlayerMath.wind_angle(GameState.clock.day), GustMath.peak(leaf_view.clock, player.position, leaf_view.wind()) * GustMath.windiness(leaf_view.wind()) if not car.driving else 0.0, GameState.bag.fill_fraction(), player.sneaking)
	world.part_reeds(player.position, delta, car.vel if car.driving else (player.velocity if animals.riding != null else Vector2.ZERO))
	region_banner.suppressed = _indoors() or story_view.log_open() or trade_view.visible or ship_view.visible
	if not _indoors():
		world.stream_update(player.position)
		var reg: Dictionary = world.region_now(player.position)
		if ChunkGrid.region_changed(world.region_id, String(reg.id)):
			region_banner.show_region("Gull Isle" if IsleModel.RECT.has_point(Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))) else String(reg.name))
			story_view.event("region_" + String(reg.id))
		world.region_id = String(reg.id)
		var gr := gate_keeper.step(player.position, String(reg.id), GameState.story.done, delta)
		if gr["bounce"]:
			_gate_bounce(gr)
	var near := world.interactables.near(player.position, _target_cell())
	var npc_near := npcs.near(player.position + Vector2(0, -8))
	prompt.text = "" if shop.visible or dealer.visible or auction.visible or trade_view.visible or ship_view.visible else String(near.get("prompt", ""))
	if prompt.text == "" and not shop.visible and not npc_near.is_empty():
		prompt.text = "{interact}: Talk to " + String(npc_near["name"])
		var jp := jobs.prompt()   # Vance's gate is also a workplace (Rocket Yard Tech)
		if jp != "":
			prompt.text += "    " + jp
	if moon.active:
		prompt.text = moon.prompt()
	elif _indoors():
		prompt.text = ("" if decor_view.visible else JobModel.join_prompt(interior.prompt(), "B: Decorate" if decor_view.in_farmhouse() and interior.prompt() == "" and interior.rel().y > 150.0 else ("" if interior.busy else jobs.prompt()))) if interior.active else cave.prompt()
	elif prompt.text == "" and not shop.visible:
		prompt.text = jobs.prompt()
	elif near.get("kind", "") == "door" and npc_near.is_empty() and not shop.visible:
		prompt.text = JobModel.join_prompt(prompt.text, jobs.prompt())   # J works on the doorstep, E goes in
	if not _indoors() and not shop.visible and not car.driving and near.is_empty() and npc_near.is_empty() and commute.prompt() != "":
		prompt.text = KeyBinds.adopt(commute.prompt())
	if not _indoors() and not shop.visible and not car.driving and doorstep.prompt() != "":
		prompt.text = doorstep.prompt()
	if prompt.text == "" and not _indoors() and not car.driving and player.position.distance_to(_stall_pos()) < StallTheft.REACH:
		prompt.text = "T: Swipe something (risky)"
	var an_near := animals.near(player.position)
	if prompt.text == "" and not shop.visible and not an_near.is_empty():
		prompt.text = animals.prompt_for(an_near)
	if animals.riding != null:
		prompt.text = "{interact}: Dismount    Space: Jump"
	if xc.prompt() != "" and not _indoors() and not car.driving:
		prompt.text = xc.prompt()
	if prompt.text == "" and not _indoors() and not shop.visible and not car.driving and animals.riding == null:
		prompt.text = WorldHints.text(self)
	if prompt.text == "" and not _indoors() and not shop.visible:
		prompt.text = KeyBinds.adopt(car_theft.prompt())
	if prompt.text == "" and not _indoors() and not car.driving and animals.riding == null and not shop.visible and not bus_stops.near().is_empty():
		prompt.text = BusModel.prompt(String(bus_stops.near()["id"]), GameState.clock.minutes)
	if car.can_enter() and prompt.text == "":
		prompt.text = "{interact}: Drive"
	elif car.driving and _near_chop():
		prompt.text = "{interact}: Sell this stolen car to the chop shop"
	elif car.driving:
		prompt.text = "Fuel %d%%  {interact}: exit" % int(100.0 * car.fuel / VehicleMath.FUEL_MAX) + car_theft.plate_tag()
	if not _indoors() and finale.prompt() != "":
		prompt.text = finale.prompt()
	if not _indoors() and not car.driving and animals.riding == null and not ship_view.visible and ship_site.prompt() != "":
		prompt.text = ship_site.prompt()
	if not _indoors() and not car.driving and animals.riding == null and fest.prompt(player.position) != "":
		prompt.text = fest.prompt(player.position)
	if not _indoors() and not car.driving and animals.riding == null and fest_game.prompt(player.position) != "":
		prompt.text = fest_game.prompt(player.position)
	if not _indoors() and not car.driving and animals.riding == null and house_view.prompt(player.position) != "":
		prompt.text = house_view.prompt(player.position)
	prompt.text = KeyBinds.fill(prompt.text)
	prompt.text = venues.prompt_or(rooms.prompt_or(prompt.text, _target_cell()), _target_cell())
	if not _indoors() and not car.driving and animals.riding == null:
		prompt.text = campfire_view.prompt_or(prompt.text, player.position)
	player.indoors = _indoors()
	hud.legend_mode = KeyLegend.mode_for(car.driving, animals.riding != null, _indoors())
	_hoof_dust(delta)
	player.zoom_bias = -1 if moon.active else (0 if _indoors() else -1 if (car.driving or animals.riding != null) else 0)
	weather.visible = not _indoors()
	ambient.visible = not _indoors()
	fog_rect.visible = not _indoors()
	flash_rect.visible = not _indoors()
	_update_cursor()
	_update_highlight()
	_update_fade(delta)
	get_tree().call_group("harbour_crate", "set_visible", HarbourActions.crate_visible(self))
	toast_t -= delta
	if toast_t <= 0.0:
		toast.text = ""
	goal_label.visible = GoalText.shown(toast.text, story_view.banner_t, race.running)   # both live at (8,72): a message or a story banner hides the goal line

func _update_bow() -> void:
	bow.rain = weather.now
	bow.day = GameState.clock.day
	if not bow.drawing:
		return
	if _indoors() or car.driving or hotbar.current() != "bow" or not player.is_physics_processing():
		bow.cancel()   # a menu, door or another tool lowers the bow without loosing
		return
	var to_mouse := get_global_mouse_position() - player.position
	bow.aim = to_mouse if mouse_aim and to_mouse.length() > 8.0 else CombatModel.facing_vec(player.facing)

func _hoof_dust(delta: float) -> void:
	## A galloping mount kicks up ground-coloured dust behind it (rate by speed, MountMath.dust_rate).
	var rate := MountMath.dust_rate(player.velocity.length()) if animals.riding != null and not _indoors() else 0.0
	if rate <= 0.0:
		hoof_t = 0.0
		return
	hoof_t += delta * rate
	if hoof_t >= 1.0:
		hoof_t = 0.0
		var tile: int = world.gen.tile_at(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
		var back := -player.velocity.normalized() * 8.0
		ambient.puff(player.position + back + Vector2(0, 4), 4, 70.0, AmbientMath.step_dust_color(tile, GameState.clock.season()))

func _unhandled_input(e: InputEvent) -> void:
	if jail_view.visible:   # in the cells nothing else listens; Esc still pauses
		if not jail_view.handle(e) and e.is_action_pressed("pause"):
			_open_pause()
		get_viewport().set_input_as_handled()
		return
	if venues.card.visible:   # league results: nothing else listens until it is closed
		venues.card.handle(e)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F1:
		hud.fold.toggle()
	if e.is_action_released("use_tool") or (e is InputEventMouseButton and not e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		_rod_released()
		bow.release()
		venues.release()
	if venues.waiting():   # neighbours walking in on match day
		venues.handle_wait(e)
		get_viewport().set_input_as_handled()
		return
	if build_view.palette.visible:   # the build palette takes every key and click (WASD, E, C, Esc stay in it)
		build_view.palette.handle(e)
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("pause") and not _overlay_was_open and not _overlay_open():
		_open_pause()
		get_viewport().set_input_as_handled()
		return
	if fest_game.visible:   # a festival game takes every key, its releases too (hold to wind up a throw)
		fest_game.handle(e)
		get_viewport().set_input_as_handled()
		return
	if ending_view.running:   # the ending and the freight ledger sit above every other key (C collects, it does not craft)
		ending_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if decor_view.visible:   # decorating the farmhouse takes every key and click
		decor_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_B and decor_view.in_farmhouse() and not _overlay_open() and decor_view.open():
		get_viewport().set_input_as_handled()
		return
	if freight_view.visible:
		freight_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if rooms.shop_ui.visible:   # your Farm Shop window: above the map, story, journal, bag and the click-to-action rewrite
		rooms.shop_ui.handle(e)
		get_viewport().set_input_as_handled()
		return
	if gift_view != null and gift_view.visible:   # a click here picks a present, never swings a tool
		gift_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if friends_page.route(e, func() -> bool: return not _overlay_open() and not car.driving and not cave.active and not interior.busy and fishing.state == Fishing.State.IDLE):
		get_viewport().set_input_as_handled()
		return
	if perk_view.handle_key(e):   # perk chooser grabs input above every other menu
		get_viewport().set_input_as_handled()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_P and not car.driving and not shop.visible and not dealer.visible and not auction.visible and not dialogue.visible and fishing.state == Fishing.State.IDLE and _open_pending_perk():
		get_viewport().set_input_as_handled()
		return
	if finale.handle(e) or ship_site.handle(e) or moon_flight.handle(e) or customs.handle(e):   # a scene takes every press; {interact} or Esc skips it
		get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion:
		mouse_aim = true
	elif e is InputEventKey and e.pressed and not e.echo and (e.is_action_pressed("move_up") or e.is_action_pressed("move_down") or e.is_action_pressed("move_left") or e.is_action_pressed("move_right")):
		mouse_aim = false  # walking with the keyboard goes back to the tile in front of you
	if e is InputEventMouseButton and e.pressed and not shop.visible and not _click_menu_open():   # menus that take clicks get the raw mouse event
		if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var dir := -1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			if e.ctrl_pressed:
				player.zoom_step = TargetMath.zoom_step(player.zoom_step, -dir)
			else:
				hotbar.selected = TargetMath.cycle(hotbar.selected, dir, ToolUse.TOOLS.size())
			return
		if e.button_index == MOUSE_BUTTON_LEFT or e.button_index == MOUSE_BUTTON_RIGHT:
			mouse_aim = true
			var act := "use_tool" if e.button_index == MOUSE_BUTTON_LEFT else "interact"
			var ev := InputEventAction.new()
			ev.action = act
			ev.pressed = true
			_unhandled_input(ev)
			return
	if e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_EQUAL or e.keycode == KEY_KP_ADD):
		player.zoom_step = TargetMath.zoom_step(player.zoom_step, 1)
	elif e is InputEventKey and e.pressed and not e.echo and (e.keycode == KEY_MINUS or e.keycode == KEY_KP_SUBTRACT):
		player.zoom_step = TargetMath.zoom_step(player.zoom_step, -1)
	if bankjob.visible:   # above the map, story log, journal and bag
		get_viewport().set_input_as_handled()
		return
	if bike_view.visible:
		bike_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if hoop_view.visible:
		hoop_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if football_view.visible:
		football_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if not shop.visible and not dialogue.visible and not inv_view.visible and not story_view.log_open() and map_view.handle(e):
		if not car.driving:
			player.velocity = Vector2.ZERO
			player.move_v = Vector2.ZERO
			player.set_physics_process(not map_view.is_open())
		get_viewport().set_input_as_handled()
		return
	if not shop.visible and not car.driving and not dialogue.visible and not inv_view.visible and not journal_view.visible and story_view.handle(e):
		if story_view.log_open():
			player.velocity = Vector2.ZERO
			player.move_v = Vector2.ZERO
			player.set_physics_process(false)
		get_viewport().set_input_as_handled()
		return
	if not shop.visible and not car.driving and not dialogue.visible and not inv_view.visible and journal_view.handle(e):
		if journal_view.visible:
			player.velocity = Vector2.ZERO
			player.move_v = Vector2.ZERO
			player.set_physics_process(false)
		get_viewport().set_input_as_handled()
		return
	if not shop.visible and not car.driving and not dialogue.visible and inv_view.handle(e):
		if inv_view.visible:
			player.velocity = Vector2.ZERO
			player.move_v = Vector2.ZERO
			player.set_physics_process(false)
		get_viewport().set_input_as_handled()
		return
	if garage_view.visible:
		garage_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if forge_view.visible:
		forge_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if ferry_view.visible:
		ferry_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if moon_dest.visible:
		moon_dest.handle(e)
		get_viewport().set_input_as_handled()
		return
	if bus_view.visible:
		bus_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if cafe_view.visible:
		cafe_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if butcher_view.visible:
		butcher_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if smelt_view.visible:
		smelt_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if craft_view.visible or (e is InputEventKey and e.is_action_pressed("craft") and not car.driving and not shop.visible and not dialogue.visible and not inv_view.visible and not journal_view.visible and not interior.active):
		if not craft_view.visible:
			_open_craft()
		else:
			craft_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if sports.visible:
		sports.handle(e)
		get_viewport().set_input_as_handled()
		return
	if hangar.visible:
		get_viewport().set_input_as_handled()
		return
	if derby.visible:
		derby.handle(e)
		get_viewport().set_input_as_handled()
		return
	if upgrade_view.visible:
		upgrade_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if fest.visible:
		fest.handle(e)
		get_viewport().set_input_as_handled()
		return
	if house_view.visible:
		house_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if cook_view.visible:
		cook_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if chest_view.visible:
		chest_view.handle(e)
		get_viewport().set_input_as_handled()
		return
	if moon.active:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE:
			moon.leap()   # Space leaps ({interact} still works the lander and the flag)
			get_viewport().set_input_as_handled()
		elif e.is_action_pressed("interact"):
			moon.interact()
		elif e.is_action_pressed("use_tool"):
			_moon_tool()
		return
	if cave.active:
		if cave.busy:
			return
		if e.is_action_pressed("interact"):
			cave.interact()
		elif e.is_action_pressed("use_tool"):
			_cave_tool()
		elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_G:
			cave.load_cargo()
		elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_X:
			cave.unload_cargo()
		return
	if interior.active:
		if interior.busy:
			return
		if e.is_action_pressed("interact"):
			interior.interact()
		return
	if dialogue.handle(e):
		get_viewport().set_input_as_handled()
		return
	if shop.visible or dealer.visible or auction.visible or trade_view.visible or ship_view.visible:
		return
	if build_view.handle_key(e):
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_G and not car.driving and not shop.visible and not _indoors():
		animals.gear_action()
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_T and not car.driving and not shop.visible and not _indoors():
		_steal_from_stall()
		return
	if e.is_action_pressed("interact") and car.driving and _near_chop():
		car_theft.sell()
		return
	if e.is_action_pressed("interact") and not car.driving and not _indoors() and car_theft.near_slot() != {} and not car.can_enter():
		car_theft.try_steal(_folk_near(player.position), fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0))
		return
	if e.is_action_pressed("interact") and car.driving:
		if car.leave() and _near_workshop(car.position):
			var m := car.repair(GameState.bag)
			if m != "":
				_say(m)
		return
	if e.is_action_pressed("interact") and not _indoors() and not car.driving and animals.riding == null and campfire_view.interact(player.position, e is InputEventKey and e.shift_pressed):   # roast / rest (run 107)
		return
	if e.is_action_pressed("interact") and not _indoors() and animals.riding == null and rooms.interact(_target_cell()):   # a bed, counter or workbench you built
		return
	if e.is_action_pressed("interact") and not _indoors() and animals.riding == null and venues.interact(_target_cell(), e is InputEventKey and e.shift_pressed):
		return
	if e.is_action_pressed("interact") and car.can_enter():
		car.enter()
		return
	if car.driving:
		return  # hands on the wheel: no tools
	if animals.riding != null and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_SPACE:
		animals.hop()   # Space jumps in the saddle ({interact} still dismounts)
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("interact") and animals.riding != null:
		if not xc.interact():
			animals.dismount()
		return
	if e.is_action_pressed("interact") and not _indoors() and not car.driving and animals.riding == null and not bus_stops.near().is_empty():
		_open_bus(bus_stops.near())
		return
	if e.is_action_pressed("interact") and not _indoors() and finale.try_interact():
		return
	if e.is_action_pressed("interact") and not _indoors() and not car.driving and animals.riding == null and fest.interact(player.position):
		if fest.visible:
			player.velocity = Vector2.ZERO
			player.move_v = Vector2.ZERO
			player.set_physics_process(false)
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("interact") and not _indoors() and not car.driving and animals.riding == null and fest_game.interact(player.position):
		player.velocity = Vector2.ZERO
		player.move_v = Vector2.ZERO
		player.set_physics_process(false)
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("interact") and not _indoors() and house_view.at_lantern(player.position):
		_use_lantern()
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("interact") and not _indoors() and ship_site.prompt() != "":
		player.set_physics_process(false)
		player.velocity = Vector2.ZERO
		ship_view.open()
		story_view.event("ship_open")
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed("interact"):
		var it := world.interactables.near(player.position, _target_cell())
		var nn := npcs.near(player.position + Vector2(0, -8))
		if it.is_empty() and not nn.is_empty():
			dialogue.open(nn["npc"], nn["activity"])
			if String(nn.get("id", "")) == "vance":
				story_view.event("vance_talk")
			return
		if doorstep.talk():
			return
		if it.is_empty() and not _indoors() and commute.greet():
			return
		var an := animals.near(player.position)
		if it.is_empty() and not an.is_empty():
			animals.interact(an)
			return
		if it.get("kind", "") == "door":
			var fc := _target_cell()
			var pc := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
			var dcell := fc if not robbery.building_at(fc).is_empty() else pc
			var bb := robbery.building_at(dcell)
			if not bb.is_empty() and String(bb["id"]) in InteriorModel.PUBLIC and robbery.is_closed(bb):
				if robbery.break_in(bb):
					interior.enter(bb)
					story_view.event("enter_" + String(bb["id"]))
			elif not bb.is_empty() and doorstep.is_guest(String(bb["id"])) and doorstep.home != String(bb["id"]):
				robbery.guest = String(bb["id"])
				interior.enter(bb)
			elif not bb.is_empty() and doorstep.knock(bb, player.sneaking or Input.is_action_pressed("sneak")):
				pass
			elif not bb.is_empty() and (String(bb["id"]) in InteriorModel.PUBLIC or not robbery.model.house(String(bb["id"]))["locked"]):
				interior.enter(bb)
				story_view.event("enter_" + String(bb["id"]))
			else:
				robbery.interact(dcell)
			return
		if it.get("kind", "") == "cave":
			cave.enter(GameState.clock.day)
			GameState.bump("cave_visits")
			story_view.event("enter_cave")
			return
		if it.get("kind", "") == "pitch" or it.get("kind", "") == "league" or it.get("kind", "") == "bike" or it.get("kind", "") == "streethoop":
			CityActions.run(self, String(it["kind"]))
			return
		if it.get("kind", "") == "driftboard":
			_say(DriftBoard.lines(GameState.drift_board))
			toast_t = 6.0
			return
		if it.get("kind", "") == "yardcrate":
			var yi := YardHeist.nearest(player.position)
			var yd: int = GameState.clock.day
			if yi < 0:
				return
			if not YardHeist.ready(GameState.yard_looted, yi, yd):
				_say("Already stripped. Restocked in %d days" % YardHeist.days_left(GameState.yard_looted, yi, yd))
				toast_t = 3.0
				return
			var yl := YardHeist.loot(yi, yd)
			GameState.yard_looted[yi] = yd
			GameState.money += int(yl["cash"])
			if String(yl["item"]) != "":
				GameState.bag.add(String(yl["item"]), int(yl["n"]))
			GameState.rep_street += YardHeist.REP
			police.add_heat(WantedMath.crime_heat("theft"))
			_say("You lift Vance stock: $%d%s. Quiet!" % [int(yl["cash"]), (" + %d %s" % [int(yl["n"]), String(yl["item"]).replace("_", " ")]) if String(yl["item"]) != "" else ""])
			toast_t = 4.0
			return
		if it.get("kind", "") == "hangar":
			var hd: int = GameState.clock.day
			if not HangarHeist.ready(GameState.hangar_day, hd):
				_say("The hangar is locked down. Security resets in %d days" % HangarHeist.days_left(GameState.hangar_day, hd))
				toast_t = 3.0
				return
			player.velocity = Vector2.ZERO
			player.move_v = Vector2.ZERO
			player.set_physics_process(false)
			GameState.hangar_day = hd
			hangar.open(GameState.story.done.has(VanceYard.OPEN_STEP))   # the story keycard opens the partition
			return
		if it.get("kind", "") == "rocket":
			_say("Your seat on the Vance rocket is waiting. The Moon (Act 3) is not built yet." if VanceYard.gate_open(GameState.story.done) else "Half-built, white and red, scaffolding up one side. Grandmother beat this to the Moon?")
			toast_t = 4.0
			return
		if it.get("kind", "") in ["board", "crate", "fence"]:
			HarbourActions.run(self, String(it["kind"]))
			return
		if it.get("kind", "") == "ferry":
			FerryActions.run(self, bool(it["outbound"]))
			return
		if it.get("kind", "") == "cairn":
			FerryActions.cairn(self)
			return
		if it.get("kind", "") == "sign":
			_say(String(it.get("text", "")))
			toast_t = 4.0
			return
		if it.get("kind", "") == "bench":
			_open_craft()
			return
		if it.get("kind", "") == "auction":
			var no := auction.refusal(GameState.clock.day, HarbourActions.hour_now())
			if no != "":
				_say(no)
				toast_t = 4.0
				return
			player.velocity = Vector2.ZERO
			player.move_v = Vector2.ZERO
			player.set_physics_process(false)
			auction.open()
			return
		if it.get("kind", "") == "trade":
			player.velocity = Vector2.ZERO
			player.move_v = Vector2.ZERO
			player.set_physics_process(false)
			trade_view.open(String(it["market"]))
			return
		if it.get("kind", "") == "dealer":
			player.velocity = Vector2.ZERO
			player.move_v = Vector2.ZERO
			player.set_physics_process(false)
			dealer.open()
			return
		if it.get("kind", "") == "shop":
			player.velocity = Vector2.ZERO
			player.move_v = Vector2.ZERO
			player.set_physics_process(false)
			shop.open()
			return
		var rc := ContextAction.ripe_cell(GameState.farm, _target_cell(), Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0)))
		if it.is_empty() and rc != ContextAction.NONE:
			_context_harvest(rc)  # E on a ripe crop: pick it with any tool in hand
			return
	if e.is_action_pressed("use_tool") and not _indoors() and venues.charge():   # a loose ball at your feet
		return
	if e.is_action_pressed("use_tool") and not ToolKit.owns(GameState.tools_owned, hotbar.current()):
		_say("You have no %s yet - press {craft} to craft it from wood" % hotbar.current().replace("_", " "))
	elif e.is_action_pressed("use_tool") and hotbar.current() == SmokeView.ID:
		smoke.throw_bomb()
	elif e.is_action_pressed("use_tool") and hotbar.current() == "rod":
		_rod_pressed()
	elif e.is_action_pressed("use_tool") and hotbar.current() == "bow":
		bow.press()
	elif e.is_action_pressed("use_tool") and hotbar.current() in HAND_WEAPONS:
		var blade := hotbar.current()
		if GameState.energy.can_use(blade) and combat.cd <= 0.0 and not swing_hit.busy():
			GameState.energy.spend(blade)
			player.held_tool = blade
			player.swing()
			sfx_director.play("swing", 1.0, WeaponMath.swing_pitch(blade))
			swing_hit.queue(PoseMath.strike_delay(blade), _club_strike.bind(blade))
	elif e.is_action_pressed("use_tool") and not swing_hit.busy():
		var held := hotbar.current()
		player.held_tool = held
		player.swing()
		swing_hit.queue(PoseMath.strike_delay(held), _apply_tool.bind(held, _target_cell()))

## A hand weapon lands on the strike frame: step into the blow, then hit. The cooldown counts from the press.
const HAND_WEAPONS := ["club", "sword", "spear"]

func _club_strike(blade: String) -> void:
	if car.driving or cave.active:
		return
	player.lunge(CombatModel.chain_len(combat.combo, combat.since_hit))
	combat.attack(blade)
	combat.cd = maxf(combat.cd - PoseMath.strike_delay(blade), 0.0)

## Bare fists on small game, a few frames after the press.
func _fist_strike() -> void:
	if car.driving or _indoors() or combat.cd > 0.0:
		return
	if animals.hunt(player.position + Vector2(0, -8), CombatModel.facing_vec(player.facing), CombatModel.weapon("fist")) > 0:
		combat.cd = CombatModel.cooldown("fist") - PoseMath.FIST_DELAY
		GameState.energy.spend("club")

## The tool's work on a tile. Posed tools call this on the strike frame of the swing (SwingHit), with the tool
## and tile picked at the button press, so changing the hotbar mid-swing can not change the blow.
func _ground_covered(cell: Vector2i) -> bool:
	var solid := {}
	if world.props.has(cell) and (world.props[cell] as Node2D).visible:
		solid[cell] = true
	var q := PhysicsPointQueryParameters2D.new()   # buildings, the stall, signposts: anything solid on the tile
	q.collide_with_areas = false
	q.exclude = [player.get_rid()]
	for off in [Vector2(16, 16), Vector2(16, 24)]:
		q.position = Vector2(cell) * 32.0 + off
		if not world.get_world_2d().direct_space_state.intersect_point(q, 1).is_empty():
			solid[cell] = true
	return GroundBlock.covered(cell, car.position, world.clutter, solid)

func _apply_tool(tool: String, cell: Vector2i) -> void:
	if ship_site.blocks(cell) and not _indoors():
		_say("The rocket pad takes this ground.")
		return
	if car.driving or interior.active or cave.active or moon.active:
		return
	var dl: Array = []
	if forestry_view.use(tool, cell):
		return
	if tool == "crab_pot":
		if GameState.bag.count("crab_pot") < 1:
			_say("No crab pots - buy them at the shop")
		elif GameState.pots.place(cell, world.gen.sdf_at(cell.x, cell.y)):
			GameState.bag.remove("crab_pot", 1)
			_splash_fx(cell)
			_say("Crab pot placed - check it tomorrow")
		else:
			_say("Needs open water, half a tile out")
		return
	if tool == "snare" and GameState.snares.snares.has(cell):
		if GameState.snares.is_ready(cell):
			_say("Empty it first (hand)")
		elif GameState.bag.count("snare_bait") < 1:
			_say("No bait - make it at the butcher block in the workshop")
		elif GameState.snares.bait(cell):
			GameState.bag.remove("snare_bait", 1)
			_say("Baited - a better catch tomorrow")
		else:
			_say("Already baited")
		return
	if tool == "snare":
		if GameState.bag.count("snare") < 1:
			_say("No snares - buy them at the shop")
		elif GameState.snares.place(cell, world.gen.sdf_at(cell.x, cell.y), Snares.habitat_for(ChunkGrid.chunk_of_cell(cell))):
			GameState.bag.remove("snare", 1)
			_say("Snare set - check it tomorrow (rain spoils the scent)")
		else:
			_say("Set snares on dry ground away from the water")
		return
	if tool == "hand" and GameState.snares.snares.has(cell):
		if GameState.snares.is_ready(cell):
			var worn := GameState.snares.worn(cell)
			var loot: Array = GameState.snares.collect(cell)
			for id in loot:
				drops_view.spawn(id, 1, TargetMath.center_of(cell) + Vector2(0, 6))
			_say("The snare caught game (%d)%s" % [loot.size(), " - it frayed and broke" if not GameState.snares.snares.has(cell) else ""])
		else:
			GameState.snares.pick_up(cell)
			GameState.bag.add("snare", 1)
			_say("Picked up the snare")
		return
	if tool == "hand" and GameState.pots.pots.has(cell):
		var got: Array = GameState.pots.collect(cell)
		if got.is_empty():
			GameState.pots.pick_up(cell)
			GameState.bag.add("crab_pot", 1)
			_say("Picked up the crab pot")
		else:
			for id in got:
				drops_view.spawn(id, 1, TargetMath.center_of(cell) + Vector2(0, 6))
			_say("Emptied the crab pot (%d)" % got.size())
		return
	if tool == "watering_can":
		GameState.can.set_capacity(LineMath.capacity_for(20, GameState.bag, axe_table))
		if world.gen.sdf_at(cell.x, cell.y) < 0.0:
			var added := GameState.can.refill()
			_say("Refilled the can" if added > 0 else "The can is full")
			_splash_fx(cell)
			return
		if GameState.can.is_empty():
			_say("The can is empty - face the water and use it to refill")
			return
	if tool in ["hoe", "sprinkler", "scarecrow"] and _ground_covered(cell):
		_say("Something is in the way")
		return
	tree_fall.model.bonus_wood = int(PerkModel.value(GameState.perks, "wood_bonus"))
	if tool == "axe" and tree_fall.hit_log(cell, player.position):
		return  # chopping a fallen trunk into logs
	var was_wet := {}   # soil already dark before this swing (only dry soil soaks in on screen)
	if tool == "watering_can":
		for c in GameState.farm.soil:
			if GameState.farm.soil[c].watered:
				was_wet[c] = true
	var msg := ToolUse.apply(tool, cell, GameState.farm, GameState.bag, GameState.clock.season(), world.gen, GameState.nodes, GameState.energy, dl, axe_table)
	if msg == "" and tool == "hand" and combat.cd <= 0.0 and GameState.energy.can_use("club"):   # bare fists on small game
		swing_hit.queue(PoseMath.FIST_DELAY, _fist_strike)   # nothing else to do with an empty hand: throw a punch
	if msg == "Too tired" and not forage_view.finds.is_empty():
		msg = "Too tired - wild finds on the meadow cost no energy"
	if msg == "" and tool == "scythe" and world.cut_tuft(cell):   # wild grass -> hay (feeds cows, sheep, horses)
		dl.append({"id": "hay", "n": 1})
		msg = "Cut grass"
		_hay_fx(cell)
	var line_cells: Array = [cell]
	if msg != "" and (tool == "hoe" or tool == "watering_can"):
		var extra: Array = LineMath.cells(cell, player.facing, ToolUse.axe_power(GameState.bag, axe_table, tool))
		for i in range(1, extra.size()):
			if tool == "watering_can" and GameState.can.level <= 1:
				break  # keep a unit for the first tile's use below
			if GameState.forestry.saplings.has(extra[i]) or (tool == "hoe" and _ground_covered(extra[i])):
				continue
			var m2 := ToolUse.apply(tool, extra[i], GameState.farm, GameState.bag, GameState.clock.season(), world.gen, GameState.nodes, null, dl, axe_table)
			if m2 != "":
				line_cells.append(extra[i])
				if tool == "watering_can":
					GameState.can.use()
	if msg.begins_with("Harvested"):
		_quality_pass(dl, GameState.farm.fert_bonus(cell))
	if tool == "axe" and msg.begins_with("Got") and world.is_tree(cell):
		dl.clear()  # the felled tree is chopped into logs later (TreeFallView)
	if tool == "axe" and msg.begins_with("Got"):
		dl.append_array(forestry_view.fell_drops(cell))
	if tool == "pickaxe" and msg.begins_with("Got") and not dl.is_empty() and PerkModel.ore_extra(GameState.perks, randf()) > 0:
		dl[0]["n"] = int(dl[0]["n"]) + 1
		msg += " +1 bonus"
	for d in dl:
		drops_view.spawn(d["id"], int(d["n"]), TargetMath.center_of(cell) + Vector2(0, 6))
	if tool == "axe" and world.props.has(cell) and world.is_tree(cell):
		var tspr := world.prop_sprite(cell)
		if msg.begins_with("Got"):
			var tb := (world.props[cell] as Node2D).position
			tree_fall.fell(cell, tspr, tb, ChopFx.fall_dir(player.position.x, tb.x))
		elif msg == "Hit":
			ChopFx.wobble(tspr, tspr)
			ChopFx.leaves(world, (world.props[cell] as Node2D).position + Vector2(0, -34), 5)
	var sk := ""
	if msg.begins_with("Harvested"):
		sk = "farming"

		if PerkModel.crop_bonus(GameState.perks, SkillModel.level(int(GameState.skill_xp.get("farming", 0))), randf()) > 0 and not dl.is_empty():
			drops_view.spawn(dl[0]["id"], 1, TargetMath.center_of(cell) + Vector2(8, 10))
			msg += " +1 bonus"
	elif msg.begins_with("Got") and tool == "axe":
		sk = "foraging"
	elif msg.begins_with("Got") and tool == "pickaxe":
		sk = "mining"
	if sk != "" and _skill_gain(sk):
		msg = "%s level %d!" % [sk.capitalize(), SkillModel.level(int(GameState.skill_xp[sk]))]
	world.sync_props(GameState.nodes)
	if msg != "":
		sfx_director.tool_result(tool, msg)
	if msg == "Tilled":
		for lc in line_cells:
			_dirt_puff(lc)
	if msg == "Watered":
		GameState.can.use()
		_pour_fx(line_cells)
		farm_view.soak(line_cells.filter(func(c: Vector2i) -> bool: return not was_wet.has(c)))
	if msg != "" and (tool == "axe" or tool == "pickaxe"):
		_hit_feedback(cell, tool, msg.begins_with("Got"))
	if msg != "":
		toast.text = msg
		toast_t = 1.5

func _update_highlight() -> void:
	## Yellow outline on the tree/rock the player faces (the interact target).
	var cell := _target_cell()
	var s: Sprite2D = null
	if GameState.nodes.is_solid(cell):
		s = world.prop_sprite(cell)
	if s != highlighted:
		if highlighted != null:
			Outline.set_enabled(highlighted, false)
		if s != null:
			Outline.set_enabled(s, true)
		highlighted = s

func _update_fade(delta: float) -> void:
	## Trees/bushes the player walks behind turn see-through (keeps the player visible).
	var pc := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	for dy in range(0, 4):
		for dx in range(-2, 3):
			var c := pc + Vector2i(dx, dy)
			var s := world.prop_sprite(c)
			if s == null:
				continue
			var body: Node2D = s.get_parent()
			var behind := WorldFade.is_behind(player.position, body.position, s.texture.get_size(), s.offset)
			var target := 0.5 if behind else 1.0
			s.modulate.a = move_toward(s.modulate.a, target, delta * 4.0)

func _ice_cell() -> Vector2i:
	## Standing on the frozen shallows: a cast drills a hole through the ice beside your boots (IceMath).
	var pc := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	if IceMath.hole(GameState.clock.season(), world.gen.sdf_at(pc.x, pc.y)):
		return pc
	return Vector2i(-1, -1)

func _cast_cell(want: int) -> Vector2i:
	var ic := _ice_cell()
	return ic if ic.x >= 0 else _water_cell_ahead(want)

func _water_cell_ahead(want: int = 4) -> Vector2i:
	## Water cell along the facing line: the farthest within `want` tiles, else the nearest within 7, or (-1,-1).
	var pc := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	var dir := PlayerMath.facing_tile(player.position, player.facing) - pc
	var line: Array = []
	for k in range(1, CastMath.MAX_TILES + 1):
		var c := pc + dir * k
		line.append(world.gen.sdf_at(c.x, c.y) < 0.0)
	var i := CastMath.choose(line, want)
	if i < 0:
		return Vector2i(-1, -1)
	return pc + dir * (i + 1)

func _stall_pos() -> Vector2:
	return (Vector2(world.stall_cell()) + Vector2(1.0, 0.5)) * 32.0

func _steal_from_stall() -> void:
	var d := player.position.distance_to(_stall_pos())
	if d > 96.0:
		return
	if not StallTheft.can_steal(stall_stolen, d):
		_say("Too far from the goods" if d > StallTheft.REACH else "The stall is picked clean today")
		return
	var id := StallTheft.loot_for(randf())
	stall_stolen += 1
	drops_view.spawn(id, 1, _stall_pos() + Vector2(0, 28))
	GameState.rep_street += 1
	GameState.rep_honest = maxi(0, GameState.rep_honest - 1)
	var hour := fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0)
	var crowd := 0
	for n in npcs.actors:
		if (n["node"] as Node2D).position.distance_to(_stall_pos()) < 140.0:
			crowd += 1
	if StallTheft.vendor_sees(crowd, hour, randf()):
		police.commit("theft", player.position)
		_say("The vendor shouts: thief!")
	else:
		_say("You swipe a %s unseen" % id)

func _quality_pass(dl: Array, fert: float = 0.0) -> void:
	## Harvested crops roll silver/gold by farming level (QualityMath).
	var flvl := SkillModel.level(int(GameState.skill_xp.get("farming", 0)))
	for d in dl:
		if GameState.farm.crops.has(d["id"]):
			d["id"] = QualityMath.variant(String(d["id"]), QualityMath.roll(flvl, randf(), fert))

func _start_fish_event() -> void:
	## A new day: maybe a legendary is sighted, in the lake by the home dock or off the harbour pier.
	var caught: Array = []
	for id in GameState.journal.entries:
		if int(GameState.journal.entries[id].count) > 0:
			caught.append(id)
	event_fish = FishEvents.for_day(fish_events, fish_table, GameState.clock.day, GameState.clock.season(), caught)
	var spot := Vector2i(-1, -1)
	if event_fish != "":
		spot = FishEvents.spot_for(fish_table[event_fish], world.gen.dock, func(c: Vector2i) -> float: return world.gen.sdf_at(c.x, c.y))
		_say(String(fish_events["events"][event_fish]))
		toast_t = 8.0
	fish_event_view.show_at(spot)

func _fish_ctx() -> Dictionary:
	var caught: Array = []
	for id in GameState.journal.entries:
		if int(GameState.journal.entries[id].count) > 0:
			caught.append(id)
	var cc := _cast_cell(CastMath.distance_tiles(CastMath.power(rod_charge_t)))
	var hour := fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0)
	var sighted := ""
	if event_fish != "" and cc.x >= 0 and FishEvents.hits(fish_events, fish_table[event_fish], cc, fish_event_view.spot, hour):
		sighted = event_fish
	return {"event_fish": sighted, "event_boost": float(fish_events.get("boost", 0.4)), "rain": rain_today, "hour": fposmod(6.0 + GameState.clock.minutes / 60.0, 24.0), "caught": caught, "caught_count": GameState.journal.total_caught(), "sea": cc.x >= 0 and HarbourModel.in_sea_area(cc), "hot": cc.x >= 0 and FishSpots.is_hot(cc, GameState.clock.day), "perk_bar": PerkModel.value(GameState.perks, "reel_bar_bonus"), "spooked": cc.x >= 0 and FishStartle.nervous(TargetMath.center_of(cc), FishStartle.now()), "ice": cc.x >= 0 and IceMath.hole(GameState.clock.season(), world.gen.sdf_at(cc.x, cc.y)), "open_hole": cc.x >= 0 and IceMath.near_open_hole(cc, ice_view.holes)}

func _rod_pressed() -> void:
	if fishing.state == Fishing.State.IDLE:
		rod_charging = true
		rod_charge_t = 0.0
	elif fishing.state == Fishing.State.WAITING:
		fishing.hook()
		_say("Too early!")
	elif fishing.state == Fishing.State.BITE:
		fishing.hook()

func _rod_released() -> void:
	if not rod_charging:
		return
	rod_charging = false
	if fishing.state == Fishing.State.IDLE:
		var c := _cast_cell(CastMath.distance_tiles(CastMath.power(rod_charge_t)))
		if c.x < 0:
			_say("Face the water to cast")
		elif not GameState.energy.can_use("rod"):
			_say("Too tired")
		else:
			var bait_id := Fishing.pick_bait(bait_table, GameState.bag)
			if not fishing.cast(world.gen.sdf_at(c.x, c.y), fish_table, GameState.clock.season(), Fishing.combine(rod_table.get(Fishing.pick_rod(rod_table, GameState.bag), {}), bait_table.get(bait_id, {})), _fish_ctx()):
				return
			if fishing.fish_id != "" and bool(fish_table[fishing.fish_id].get("legendary", false)):
				_say("Something huge stirs below...")
			if bait_id != "":
				GameState.bag.remove(bait_id, 1)
				_say("Used " + bait_id.replace("_", " "))
			GameState.energy.spend("rod")
			fish_fx.ice_hole = _ice_cell().x >= 0
			fish_fx.start_cast((player.position + CombatModel.facing_vec(player.facing) * 14.0 + Vector2(0, 8)) if fish_fx.ice_hole else TargetMath.center_of(c))
			if fish_fx.ice_hole:
				_say("Fishing through the ice...")
			if FishStartle.nervous(TargetMath.center_of(c), FishStartle.now()):
				_say("The fish are skittish here...")
			sfx_director.play("swing")
			player.held_tool = "rod"
			player.swing()

func _update_fishing(delta: float) -> void:
	fishing.tick(delta, Input.is_action_pressed("use_tool") or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if fishing.state == Fishing.State.CAUGHT:
		GameState.bag.add(fishing.fish_id, 1)
		sfx_director.play("splash")
		fish_fx.leap(fishing.fish_id)
		var treasure_txt := ""
		if fishing.treasure_got:   # opened the chest in the reel and landed the fish: the loot comes too
			var loot := Fishing.treasure_loot(randf(), randf())
			var lid := String(loot["id"])
			if lid == "$":
				GameState.money += int(loot["n"])
				treasure_txt = "  + TREASURE $%d" % int(loot["n"])
			else:
				GameState.bag.add(lid, int(loot["n"]))
				float_fx.pickup(player.position + Vector2(0, -30), lid, int(loot["n"]))
				treasure_txt = "  + TREASURE %d %s" % [int(loot["n"]), lid.replace("_", " ")]
		var sz := FishJournal.size_cm(float(fish_table[fishing.fish_id].difficulty), randf())
		var rec := GameState.journal.record(fishing.fish_id, sz)
		_skill_gain("fishing")
		if bool(fish_table[fishing.fish_id].get("sea", false)) and GameState.harbour.add_catch(GameState.clock.day, HarbourActions.hour_now(), sz):
			_say("Caught a %s! %d cm. Contest total %d cm%s" % [fish_table[fishing.fish_id].name, sz, GameState.harbour.score, treasure_txt])
		else:
			_say(("LEGENDARY! " if bool(fish_table[fishing.fish_id].get("legendary", false)) else "") + "Caught a %s! %d cm%s  (%s)%s" % [fish_table[fishing.fish_id].name, sz, " NEW!" if rec else "", GameState.journal.summary(fish_table), treasure_txt])
		fishing.reset()
	elif fishing.state == Fishing.State.LOST:
		_say("It got away")
		fishing.reset()

func _gate_bounce(gr: Dictionary) -> void:
	## Story gate: the road is closed, so the mover is pushed back to the last open spot.
	var to: Vector2 = gr["to"]
	if car.driving:
		car.vel = StoryGate.bounce_velocity(car.vel, to, car.position)
		car.position = to
	player.position = to
	player.shake(1.5, 0.2)
	if str(gr["msg"]) != "":
		_say(str(gr["msg"]))
		toast_t = 4.0

func _place_vance() -> void:
	## Act 2: Mr. Vance waits beside the road end at his yard (RoadNet hub "vance").
	var st: ChunkStream = world.gen.stream_ref
	var npc: Dictionary = DataDB.load_json("story").get("vance_npc", {})
	if st == null or npc.is_empty() or not st.roads.hubs.has("vance"):
		return
	var hub: Vector2i = st.roads.hubs["vance"]
	vance_pos = (Vector2(hub) + Vector2(1.5, 0.6)) * 32.0
	npcs.add_static(npc, vance_pos)

func _hay_fx(cell: Vector2i) -> void:
	## A puff of cut grass blades.
	var p := CPUParticles2D.new()
	p.position = TargetMath.center_of(cell) + Vector2(0, 8)
	p.emitting = true
	p.one_shot = true
	p.amount = 10
	p.lifetime = 0.5
	p.explosiveness = 0.9
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 55.0
	p.gravity = Vector2(0, 140)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color(0.62, 0.78, 0.3)
	world.add_child(p)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)

func _wild_find(id: String, at: Vector2) -> void:
	var r := ForageRewards.pickup(GameState.forage, GameState.bag, id, GameState.clock.day, Vector2i((at / 32.0).floor()), PerkModel.value(GameState.perks, "find_double_chance"))
	GameState.money += int(r["money"])
	float_fx.pickup(at, id, int(r["n"]))
	if r["message"] != "":
		toast.text = r["message"]   # one short line per milestone (an old save can pay several at once)
		toast_t = 6.0

func _say(msg: String) -> void:
	toast.text = HudText.wrap(KeyBinds.fill(msg), 92)   # long lines wrap instead of leaving the screen
	toast_t = 1.5

func _hit_feedback(cell: Vector2i, tool: String, broke: bool) -> void:
	## Wood chips / stone sparks, 1px shake and a tiny freeze so chops feel weighty.
	var p := CPUParticles2D.new()
	p.position = Vector2(cell) * 32.0 + Vector2(16, 20)
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 14 if broke else 6
	p.lifetime = 0.45
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 90.0
	p.gravity = Vector2(0, 260)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color(0.72, 0.5, 0.28) if tool == "axe" else Color(0.85, 0.85, 0.8)
	world.add_child(p)
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)
	player.shake(1.0 if not broke else 2.0, 0.12)
	var force := 1.5 if broke else 0.8
	Engine.time_scale = 0.1
	get_tree().create_timer(HitMath.hitstop(force), true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)

func _build_washing() -> void:
	## Beside the farmhouse, clear of buildings, the farm ground and the parked car.
	var taken := {}
	for b in town.buildings:
		for c in TownModel.footprint_cells(b):
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					taken[c + Vector2i(dx, dy)] = true
	for c in town.paddock_cells:
		taken[c] = true
	taken[town.bench_cell] = true
	var cc := Vector2i((car.position / 32.0).floor())
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			taken[cc + Vector2i(dx, dy)] = true
	var cell := ClotheslineMath.find_spot(_home_door(), ClotheslineView.free_cell.bind(world.gen, world, taken))
	if cell.x < 0:
		return
	washing = ClotheslineView.new().setup(world, cell)
	washing.walker = player
	washing.leaf = leaf_view
	washing.car = car
	world.add_child(washing)

func _car_spot() -> Vector2:
	## Dry, empty cell 5-10 tiles (so the first view is not filled by the car) from the player start, parked on open ground.
	var pc := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	for r in range(5, 11):
		for dx in range(-r, r + 1):
			for dy in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := pc + Vector2i(dx, dy)
				var clear := true
				for ox in range(-1, 2):
					for oy in range(-1, 2):
						var q := c + Vector2i(ox, oy)
						if world.gen.sdf_at(q.x, q.y) < 2.0 or q in world.gen.trees or q in world.gen.rocks or q in world.gen.bushes or world.interactables.at(q).size() > 0:
							clear = false
				if clear:
					return (Vector2(c) + Vector2(0.5, 0.6)) * 32.0
	return player.position + Vector2(64, 0)

func _near_miss(who: String, _at: Vector2) -> void:
	GameState.friendship.add(who, int(Friendship.cfg()["scare_points"]))
	if GameState.city_memory.near_miss(GameState.clock.day, GameState.clock.minutes, who):
		police.add_heat(CityMemory.REPORT_HEAT)
		_say("Someone rang the police about your driving!")

func _folk_near(p: Vector2) -> int:
	var n := 0
	for a in npcs.actors:
		if (a["node"] as Node2D).position.distance_to(p) < 200.0:
			n += 1
	return n

func _near_chop() -> bool:
	if not car_theft.can_sell():
		return false
	for b in CityModel.buildings():
		if b["kind"] == "garage":
			return car.position.distance_to((Vector2(b["door"]) + Vector2(0.5, 0.5)) * 32.0) < 110.0
	return false

func _open_craft() -> void:
	player.velocity = Vector2.ZERO
	player.move_v = Vector2.ZERO
	player.set_physics_process(false)
	craft_view.open()

func _near_workshop(p: Vector2) -> bool:
	for b in town.buildings:
		if b["id"] == "workshop" and p.distance_to(TownModel.sprite_bottom_center(b)) < 160.0:
			return true
	return false

func _guest_betrays(b: Dictionary) -> void:
	if robbery.guest == String(b["id"]):
		doorstep.uninvite(robbery.guest)
		robbery.betray()

func _indoors() -> bool:
	return interior.active or cave.active or (moon != null and moon.active)

func _cave_tool() -> void:
	var tool := hotbar.current()
	if tool in HAND_WEAPONS:
		if GameState.energy.can_use(tool) and combat.cd <= 0.0 and not swing_hit.busy():
			GameState.energy.spend(tool)
			player.held_tool = tool
			player.swing()
			combat.cd = CombatModel.cooldown(tool)
			swing_hit.queue(PoseMath.strike_delay(tool), _mine_club_strike.bind(tool))
		return
	if tool != "pickaxe":
		_say("Use the pickaxe on ore, a weapon on monsters")
		return
	if not GameState.energy.can_use("pickaxe"):
		_say("Too tired to mine")
		return
	if swing_hit.busy():
		return
	player.held_tool = tool
	player.swing()
	swing_hit.queue(PoseMath.strike_delay(tool), _mine_strike)

func _mine_club_strike(blade: String) -> void:
	if not cave.active or cave.busy:
		return
	player.lunge(0)
	var w := CombatModel.carried(blade, GameState.bag, DataDB.load_json("clubs"))
	w["range"] = float(w["range"]) + 10.0   # monsters are drawn larger than their feet
	cave.melee_swing(w)

func _mine_strike() -> void:
	if not cave.active or cave.busy:
		return
	var msg := cave.use_tool("pickaxe", ToolUse.axe_power(GameState.bag, axe_table, "pickaxe"))
	if msg != "":
		GameState.energy.spend("pickaxe")
		_hit_feedback(cave.target_cell() + CaveView.CELL_OFFSET, "pickaxe", msg.begins_with("Got"))
		_say(msg)

func _on_ore_broken(id: String, n: int, pos: Vector2, _kind: String) -> void:
	drops_view.spawn(id, n + PerkModel.ore_extra(GameState.perks, randf()), pos)
	var sk := "mining"
	if _skill_gain(sk):
		_say("Mining level %d!" % SkillModel.level(int(GameState.skill_xp[sk])))

func _on_warden_down(pos: Vector2) -> void:
	GameState.warden_day = GameState.clock.day
	GameState.bump("wardens")
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var i := 0
	for l in BossModel.loot(rng):
		drops_view.spawn(String(l[0]), int(l[1]), pos + Vector2(-28 + 28 * i, 12))
		i += 1
	_say("The Stone Warden falls! Take its core to the anvil")
	toast_t = 5.0

func _target_cell() -> Vector2i:
	## Mouse tile when aiming with the mouse and in reach, otherwise the tile in front of the player.
	if mouse_aim:
		var c := TargetMath.cell_of(get_global_mouse_position())
		if TargetMath.in_reach(player.position, c):
			return c
	return PlayerMath.facing_tile(player.position, player.facing)

func _update_cursor() -> void:
	var c := TargetMath.cell_of(get_global_mouse_position())
	cursor.active = mouse_aim and not car.driving and not shop.visible
	cursor.cell = c
	cursor.reach = TargetMath.in_reach(player.position, c)
	if mouse_aim and cursor.reach and not car.driving:
		player.facing = TargetMath.facing_toward(player.position, c, player.facing)

func _context_harvest(cell: Vector2i) -> void:
	var dl: Array = []
	var msg := ToolUse.apply("hand", cell, GameState.farm, GameState.bag, GameState.clock.season(), world.gen, GameState.nodes, GameState.energy, dl, axe_table)
	if msg == "":
		return
	player.held_tool = "hand"
	player.swing()
	if msg.begins_with("Harvested"):
		_quality_pass(dl, GameState.farm.fert_bonus(cell))
	for d in dl:
		drops_view.spawn(d["id"], int(d["n"]), TargetMath.center_of(cell) + Vector2(0, 6))
	if PerkModel.crop_bonus(GameState.perks, SkillModel.level(int(GameState.skill_xp.get("farming", 0))), randf()) > 0 and not dl.is_empty():
		drops_view.spawn(dl[0]["id"], 1, TargetMath.center_of(cell) + Vector2(8, 10))
		msg += " +1 bonus"
	if _skill_gain("farming"):
		msg = "Farming level %d!" % SkillModel.level(int(GameState.skill_xp["farming"]))
	toast.text = msg
	toast_t = 1.5

func _skill_gain(sk: String) -> bool:
	## Adds skill xp; on a level-up plays the sparkle + banner fanfare at the player.
	var up := SkillModel.gain(GameState.skill_xp, sk)
	if up:
		LevelFx.spawn(world, player.position, sk, SkillModel.level(int(GameState.skill_xp[sk])))
		player.shake(0.6, 0.1)
		for t in PerkModel.pending(GameState.skill_xp, GameState.perks):
			if PerkModel.skill_of(t) == sk:
				perk_view.open_later(t, SkillModel.level(int(GameState.skill_xp[sk])))
				break
		if sk == "foraging" and SkillModel.level(int(GameState.skill_xp[sk])) == QualityMath.BOTANIST_LEVEL:
			_say("Botanist! Your wild finds are never plain now: silver or gold.")
			toast_t = 5.0
	return up

func _setup_perk_view() -> void:
	perk_view = PerkView.new()
	perk_view.blocked = func() -> bool: return shop.visible or dealer.visible or dialogue.visible or car.driving
	var was_free := [true]   # restore the player's state: a bag or cutscene may still hold them under the chooser
	perk_view.opened.connect(func():
		was_free[0] = player.is_physics_processing()
		player.velocity = Vector2.ZERO
		player.move_v = Vector2.ZERO
		player.set_physics_process(false)
		hotbar.locked = true
		jobs.set_process_unhandled_input(false))
	perk_view.closed.connect(func():
		player.set_physics_process(was_free[0])
		hotbar.locked = false
		jobs.set_process_unhandled_input(true))
	perk_view.picked.connect(func(sk: String, id: String):
		if not GameState.choose_perk(sk, id):
			return
		sfx_director.play("pickup")
		_say("New perk: %s" % PerkModel.option(sk, id)["name"])
		if not _open_pending_perk():
			perk_view.close())
	add_child(perk_view)

func _open_pending_perk() -> bool:
	var waiting := PerkModel.pending(GameState.skill_xp, GameState.perks)
	if waiting.is_empty():
		return false
	perk_view.open(waiting[0], SkillModel.level(int(GameState.skill_xp.get(PerkModel.skill_of(waiting[0]), 0))))
	return true

func _pour_fx(cells: Array) -> void:
	var at: Array[Vector2] = []
	for c in cells:
		at.append(TargetMath.center_of(c))
	world.add_child(PourView.make(player.position + PourMath.spout(player.facing) * player.sprite.scale, at))

func _dirt_puff(cell: Vector2i) -> void:
	var fd: Vector2 = TargetMath.center_of(cell) - player.position
	for i in 5:   # soil clods flicked away from the hoe in a fan
		var clod := CPUParticles2D.new()
		clod.position = TargetMath.center_of(cell) + Vector2(0, 4)
		clod.emitting = true
		clod.one_shot = true
		clod.explosiveness = 1.0
		clod.amount = 1
		clod.lifetime = 0.45
		var v := HitMath.clod_velocity(i, 5, fd)
		clod.direction = v.normalized()
		clod.spread = 4.0
		clod.initial_velocity_min = v.length()
		clod.initial_velocity_max = v.length()
		clod.gravity = Vector2(0, 260)
		clod.scale_amount_min = 2.0
		clod.scale_amount_max = 3.0
		clod.color = Color(0.36, 0.23, 0.13) if i % 2 == 0 else Color(0.5, 0.34, 0.2)
		world.add_child(clod)
		get_tree().create_timer(0.9).timeout.connect(clod.queue_free)
	var p := CPUParticles2D.new()
	p.position = TargetMath.center_of(cell) + Vector2(0, 6)
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 9
	p.lifetime = 0.4
	p.direction = Vector2(0, -1)
	p.spread = 80.0
	p.initial_velocity_min = 25.0
	p.initial_velocity_max = 60.0
	p.gravity = Vector2(0, 220)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = Color(0.45, 0.3, 0.18)
	world.add_child(p)
	get_tree().create_timer(0.8).timeout.connect(p.queue_free)

var _passing_out := false
var _warn_level := 0

func _late_warning() -> void:
	var lv := PassOut.warning_level(GameState.clock.minutes)
	if lv != _warn_level:
		_warn_level = lv
		if lv > 0:
			_say(PassOut.warning(GameState.clock.minutes))
			toast_t = 3.0

func _pass_out(cause: String, clock_rolled: bool) -> void:
	## Collapse (zero energy or 2am): lose some cash, wake at the farmhouse or the Port Halden hospital.
	_passing_out = true
	_warn_level = 0
	var cell := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	if interior.active:
		interior._do_leave()
		interior.busy = false
		interior._freeze(false)
	if cave.active:
		cave._do_leave()
		cave.busy = false
		cave._freeze(false)
	if moon.active:
		moon.leave_site()
	if car.driving:
		car.vel = Vector2.ZERO
		car.leave()   # steps out properly: otherwise the walker stays hidden and frozen
	var home_door := _home_door()
	var hosp_door := Vector2i(198, -2)
	for b in CityModel.buildings():
		if String(b["id"]) == "city_hospital":
			hosp_door = b["door"]
	var spot := PassOut.wake_spot(cell, home_door, hosp_door)
	var loss := PassOut.money_loss(GameState.money)
	GameState.money -= loss
	var fee := PassOut.bill(spot, GameState.money)
	GameState.money -= fee
	if not clock_rolled:
		GameState.clock.new_day()
	_end_day()
	GameState.energy.value = PassOut.wake_energy(cause)
	var door: Vector2i = home_door if spot == "home" else hosp_door
	player.position = (Vector2(door) + Vector2(0.5, 1.6)) * 32.0
	player.facing = PlayerMath.Facing.DOWN
	GameState.stats["pass_outs"] = int(GameState.stats.get("pass_outs", 0)) + 1
	_say(PassOut.summary(cause, loss, spot, fee))
	toast_t = 5.0
	_pass_out_fade()
	GameState.save_game()
	_passing_out = false

func _bus_open_cb(cell: Vector2i) -> bool:
	if not gate_keeper.enabled:
		return true
	var rid := String(world.stream.region_at(ChunkGrid.chunk_of_cell(cell)).get("id", ""))
	return StoryGate.lock_message(gate_keeper.gates, rid, GameState.story.done) == ""

func _open_bus(stop: Dictionary) -> void:
	var why := BusModel.closed_message(String(stop["id"]), GameState.clock.minutes)
	if why != "":
		_say(why)
		return
	player.velocity = Vector2.ZERO
	player.move_v = Vector2.ZERO
	player.set_physics_process(false)
	var nx := BusModel.next_departure(GameState.clock.minutes)
	bus_view.open(stop, BusModel.options(bus_stops.stops, String(stop["id"]), GameState.money, _bus_open_cb, nx["night"]), nx["wait"], nx["night"])

func _refresh_bus() -> void:
	## The clock runs while the menu is open: count down, switch to the night timetable, close after the last bus.
	var nx := BusModel.next_departure(GameState.clock.minutes)
	var why := BusModel.closed_message(bus_view.here_id, GameState.clock.minutes)
	if why != "":
		bus_view.close()
		_say(why)
		return
	if bool(nx["night"]) != bus_view.night:
		bus_view.night = nx["night"]
		bus_view.rows = BusModel.options(bus_stops.stops, bus_view.here_id, GameState.money, _bus_open_cb, nx["night"])
		bus_view.msg = ""
	bus_view.wait_min = nx["wait"]

func _bus_ride(stop: Dictionary, _fare: int, _minutes: int) -> void:
	var t := BusModel.quote(bus_stops.stops, bus_view.here_id, String(stop["id"]), GameState.money, _bus_open_cb, GameState.clock.minutes)
	if t.is_empty() or not bool(t["ok"]):
		_say("That bus is no longer running")
		return
	var fare := int(t["fare"])
	var minutes := int(ceil(float(t["arrive"]) - GameState.clock.minutes))
	GameState.money -= fare
	GameState.clock.minutes = float(t["arrive"])   # the last night bus lands long before 02:00, so nothing is skipped or clamped
	player.position = BusModel.arrive_pos(stop["cell"])
	player.facing = PlayerMath.Facing.DOWN
	GameState.stats["bus_rides"] = int(GameState.stats.get("bus_rides", 0)) + 1
	_say("Bus to %s: $%d, %d min. Arrived %s" % [stop["name"], fare, minutes, GameState.clock.time_string()])
	toast_t = 4.0
	_pass_out_fade()

## A grab at 2+ stars: out of whatever you were in, the stolen car impounded, and into the cells.
func _book(stars: int) -> void:
	if interior.active:
		interior._do_leave()
		interior.busy = false
		interior._freeze(false)
	if car.driving:
		car.vel = Vector2.ZERO
		car.leave()
	car_theft.impound()
	if animals.riding != null:
		animals.dismount()
	venues.release()
	build_view.active = false
	GameState.jail.book(stars, GameState.clock.day)
	GameState.stats["arrests"] = int(GameState.stats.get("arrests", 0)) + 1
	_open_cell()
	GameState.save_game()

func _open_cell() -> void:
	player.position = _station_door()
	player.facing = PlayerMath.Facing.DOWN
	player.velocity = Vector2.ZERO
	player.move_v = Vector2.ZERO
	player.set_physics_process(false)
	police.set_process(false)
	sfx_director.play("door_close")
	jail_view.open()

func _station_door() -> Vector2:
	for b in CityModel.buildings():
		if String(b["id"]) == "city_police":
			return (Vector2(b["door"]) + Vector2(0.5, 1.6)) * 32.0
	return player.position

func _jail_left(how: String) -> void:
	var j: JailModel = GameState.jail
	var msg := "Bail paid. The sergeant slides your things across the desk."
	if how == "served":
		var s := j.serve(GameState.clock.minutes)
		if bool(s["next_day"]):
			GameState.clock.new_day()
			_end_day()
		GameState.clock.minutes = float(s["minutes"])
		msg = "Time served. It stays on your record for a while."
	j.release()
	jail_view.close()
	player.position = _station_door()
	player.set_physics_process(true)
	police.set_process(true)
	if how == "escaped":
		GameState.rep_street += JailModel.ESCAPE_STREET
		GameState.rep_honest = maxi(GameState.rep_honest - JailModel.ESCAPE_HONEST, 0)
		GameState.stats["jail_breaks"] = int(GameState.stats.get("jail_breaks", 0)) + 1
		police.add_heat(JailModel.ESCAPE_STARS * WantedMath.STAR_STEP)
		msg = "You are out through the yard. Run!"
	_say(msg)
	toast_t = 4.0
	_pass_out_fade()
	GameState.save_game()

func _pass_out_fade() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, 1)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(r)
	add_child(layer)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(r, "color:a", 0.0, 1.4)
	tw.tween_callback(layer.queue_free)

func _end_day() -> void:
	## Bedtime / pass-out / sleeping in a bed: crops grow, rain waters, energy refills, autosave.
	if rain_today > 0.0:
		GameState.farm.rain_water()  # it rained today: crops are watered
		_say("Rain watered the crops")
	var sprinkled := GameState.farm.sprinkle()
	if sprinkled > 0:
		_say("Sprinklers watered %d tiles" % sprinkled)
	var crows := GameState.farm.crow_raid(GameState.clock.day)
	if crows > 0:
		_say("Crows ate %d crops (a scarecrow keeps them off)" % crows)
	GameState.farm.next_day()
	stall_stolen = 0
	var rngp := RandomNumberGenerator.new()
	rngp.seed = GameState.clock.day * 31 + 5
	var snared := GameState.snares.night_tick(rngp, rain_today > 0.0)
	if snared > 0:
		_say("Something is caught in your snares")
	var caught := GameState.pots.day_tick(rngp)
	if caught > 0:
		_say("Your crab pots caught something")
	GameState.farm.spawn_weeds(GameState.clock.day)
	GameState.nodes.next_day()
	forestry_view.new_day()
	rooms.night()   # Farm Shop takings (before the market forgets today's glut)
	GameState.market.new_day()
	if GameState.artisan.day_tick() > 0:
		_say("Something is ready in the barn")
	var cafe_add := GameState.business.day_tick(GameState.clock.day, rain_today > 0.0)
	if cafe_add > 0:
		_say("Your cafe took $%d last night" % cafe_add)
	var freight_add := GameState.freight.day_tick(GameState.chest)
	if freight_add > 0:
		GameState.stats["freight"] = GameState.freight.earned
		_say("Your freighters earned $%d overnight" % freight_add)
	if not GameState.freight.struck.is_empty():
		_say(OutpostFx.news(GameState.freight.struck))
	var late := GameState.contracts.night(GameState.clock.day, GameState.freight)
	if late != "":
		_say(late)
	if FestivalModel.notice(GameState.clock.day) != "":
		_say(FestivalModel.notice(GameState.clock.day))
	animals.day_tick()
	security.night(GameState.clock.day)
	GameState.ranger.new_day()
	var interest := CityServices.daily_interest(GameState.bank_balance, GameState.rep_honest)
	GameState.bank_balance += interest
	if interest > 0 and ReputationModel.bank_pct(GameState.rep_honest) > ReputationModel.bank_pct(0):   # the perk is worth hearing about
		_say("Halden Bank paid $%d interest (%s)" % [interest, CityServices.rate_note(GameState.rep_honest)])
	GameState.energy.new_day(false)
	world.sync_props(GameState.nodes)
	GameState.save_game()

func _open_bankjob() -> void:
	var hr := NpcSchedule.hour_of(GameState.clock.minutes)
	var day: int = GameState.clock.day
	var block := BankJob.entry_block(ShopHours.is_open("city_bank", hr), ShopHours.broken_in(GameState.after_hours, "city_bank", day), hr, GameState.vault_day, day)
	if block != "":
		_say(block)
		toast_t = 4.0
		return
	player.velocity = Vector2.ZERO
	player.move_v = Vector2.ZERO
	player.set_physics_process(false)
	police.set_process(false)   # no arrest can reach you while the overlay has the controls
	GameState.vault_day = day   # one try a week, win or lose
	bankjob.open()

func _bankjob_done(r: Dictionary) -> void:
	player.set_physics_process(true)
	police.set_process(true)
	if bool(r["caught"]):
		var fine := BankJob.fine_for(GameState.money)
		GameState.money -= fine
		police.add_heat(WantedMath.crime_heat("robbery"))
		_say("Caught in the vault wing! $%d fine, and the bags stay behind." % fine)
		toast_t = 5.0
		return
	if int(r["bags"]) == 0:
		_say("You slip back out of the vault wing with nothing.")
		toast_t = 3.0
		return
	GameState.money += int(r["cash"])
	GameState.rep_street += 2 * int(r["bags"])
	GameState.bump("vault_jobs")
	police.add_heat(WantedMath.crime_heat("theft"))
	_say("Vault job: $%d in %d bag(s). Clean getaway!" % [int(r["cash"]), int(r["bags"])])
	toast_t = 5.0

func _hangar_done(r: Dictionary) -> void:
	player.set_physics_process(true)
	if bool(r["alarm"]):
		police.add_heat(WantedMath.crime_heat("robbery"))
		_say("The hangar alarm trips! Vance security throws you out.")
		toast_t = 4.0
		return
	var opened: Array = r["opened"]
	if opened.is_empty():
		_say("You slip out of the hangar with nothing.")
		toast_t = 3.0
		return
	GameState.money += int(r["cash"])
	for it in r["items"]:
		GameState.bag.add(String(it["item"]), int(it["n"]))
	for i in opened:
		GameState.rep_street += int(HangarHeist.CASES[int(i)]["rep"])
	GameState.stats["hangar_heists"] = int(GameState.stats.get("hangar_heists", 0)) + 1
	police.add_heat(WantedMath.crime_heat("theft"))
	_say("Hangar raid: $%d from %d case(s). Clean getaway!" % [int(r["cash"]), opened.size()])
	toast_t = 5.0

func _sleep() -> void:
	GameState.clock.new_day()
	_end_day()
	if GameState.story.done.has("shackle_home"):
		story_view.event("signal_heard")   # Act 4 teaser: the core hums once, the first night after Shackleton
	GameState.energy.rested = float(GameState.decor.rested_bonus())
	if GameState.energy.rested > 0.0:
		GameState.save_game()
	var bonus := GameState.decor.rested_bonus()
	_say("Slept well in a %s home: +%d rested energy" % [GameState.decor.tier_name().to_lower(), bonus] if bonus > 0 else "Slept well. A new day begins (saved)")

func _arg_prefix(prefix: String) -> bool:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return true
	return false

func _splash_fx(cell: Vector2i, soil_drops := false) -> void:
	if not soil_drops:
		sfx_director.play("splash")
	var p := CPUParticles2D.new()
	p.position = TargetMath.center_of(cell) + Vector2(0, 4)
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 8
	p.lifetime = 0.45
	p.direction = Vector2(0, -1)
	p.spread = 70.0
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 50.0
	p.gravity = Vector2(0, 180)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.8
	p.color = Color(0.6, 0.8, 1.0, 0.9) if not soil_drops else Color(0.5, 0.7, 0.95, 0.8)
	world.add_child(p)
	get_tree().create_timer(0.9).timeout.connect(p.queue_free)

func _merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var o := a.duplicate()
	o.merge(b)
	return o

func _workshop_door() -> Vector2i:
	for b in town.buildings:
		if b.get("id", "") == "workshop":
			return b["door"]
	return Vector2i(20, 30)

func _step_color() -> Color:
	var c := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	if PlayerMath.on_ice(GameState.clock.season(), world.gen.sdf_at(c.x, c.y)):
		return AmbientMath.ice_dust_color()
	return AmbientMath.step_dust_color(world.gen.tile_at(c.x, c.y), GameState.clock.season())
