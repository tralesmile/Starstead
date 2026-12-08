class_name MoonModel
extends RefCounted
## Pure rules of the first Moon site, Crater Marius (Act 3): a fixed walkable basin with the lander, a landing
## dome (both refill suit air), a rift you can only cross with a low-gravity leap, rocks to mine that come back
## each day, grandmother's claim spot beyond the rift, the flight's price and hours, and the suit air.

const W := 44
const H := 30
const RIFT_Y := 14
const LANDER := Vector2i(24, 24)          # the cell the rocket stands on
const ARRIVE := Vector2i(24, 26)          # where you step down
const DOME := Rect2i(11, 21, 6, 3)        # solid footprint; the sprite rises above it
const DOME_DOOR := Vector2i(14, 24)
const CLAIM := Vector2i(33, 5)
const AIR_MAX := 100.0
const AIR_USE := 1.0                      # per second walking: 100 s from full
const AIR_SPRINT := 1.8
const AIR_REFILL := 45.0
const AIR_LOW := 30.0
const REFILL_R := 74.0                    # px from the lander or the dome door
const FALL_AIR := 12.0                    # a scraped suit in the rift
const RESCUE_ENERGY := 25.0
const FUEL_COST := 150                    # per round trip, paid on the way out
const FLIGHT_MINUTES := 120.0             # game minutes each way
const LAST_TAKEOFF := 900.0               # clock minutes from 06:00: no take-off after 21:00
const ORES := {
	"regolith": {"item": "moon_regolith", "hp": 2, "frame": 1, "n": 2},
	"ice": {"item": "lunar_ice", "hp": 3, "frame": 2, "n": 1},
	"ilmenite": {"item": "ilmenite", "hp": 4, "frame": 3, "n": 1},
	"vine": {"item": "vine_fiber", "hp": 2, "frame": 1, "n": 2},
	"amber": {"item": "sun_amber", "hp": 3, "frame": 2, "n": 1},
	"crystal": {"item": "verdant_crystal", "hp": 4, "frame": 3, "n": 1},
	"salt": {"item": "rose_salt", "hp": 2, "frame": 1, "n": 2},
	"glass": {"item": "sun_glass", "hp": 3, "frame": 2, "n": 1},
	"stariron": {"item": "star_iron", "hp": 5, "frame": 3, "n": 1},
}
## how many of each lie south (landing side) and north (beyond the rift) each day
const SOUTH := {"regolith": 9, "ice": 1}
const NORTH := {"regolith": 2, "ice": 5, "ilmenite": 5}

## Site layout, read from data/moon_sites.json (defaults = Crater Marius, whose constants stay for old callers).
var site_id := "marius"
var w := W
var h := H
var rift_y := RIFT_Y
var lander := LANDER
var arrive := ARRIVE
var dome := DOME
var dome_door := DOME_DOOR
var claim := CLAIM
var rock_count := 46
var rock_seed := 1969
var ore_seed := 7919
var fuel_cost := FUEL_COST
var site_name := "Crater Marius"
var tint := Color.WHITE        # ground tint (Tycho's ridge is a little warmer)
var theme := "moon"            # "jungle" = its own ground, props and sky (data "theme")
var air_free := false          # breathable sky: no suit air drain, no gauge (data "air_free")
var boot_grip := 1.0           # walking grip multiplier on this site (data "grip")
var slick := 1.0               # rover grip on this site's ground (Shackleton's ice sheet is slicker)
var shadow_len := 1.0          # cliff shadow length scale (low polar sun)
var flight_minutes := FLIGHT_MINUTES   # game minutes each way (the ice planet is farther)
var aurora := 0                # sky glow bands over the ground (data "aurora")
var glint_n := 0                # ice sparkles on the ground (data "glints")
var gauge := "AIR"             # what the suit gauge counts here: AIR in vacuum, WATER in the desert
var wells: Array[Vector2i] = []  # desert wells: stand by one to refill (data "wells")
var maw_n := 0                 # sand maws under this site (data "maws")
var maw_seed := 1
var maws_beaten: Dictionary = {}   # {day, ids}: maws driven off today
var _maws: SandMaw
var _maws_key := ""
var rays := 0                  # bright ejecta streaks across the ground
var south_ores: Dictionary = SOUTH
var north_ores: Dictionary = NORTH

static func site_data(id: String) -> Dictionary:
	var f := FileAccess.open("res://data/moon_sites.json", FileAccess.READ)
	if f == null:
		return {}
	var all = JSON.parse_string(f.get_as_text())
	if typeof(all) != TYPE_DICTIONARY:
		return {}
	return all.get("sites", {}).get(id, {})

static func site_ids() -> Array:
	var f := FileAccess.open("res://data/moon_sites.json", FileAccess.READ)
	var all = JSON.parse_string(f.get_as_text()) if f != null else null
	return all.get("sites", {}).keys() if typeof(all) == TYPE_DICTIONARY else ["marius"]

func _apply_site(id: String) -> void:
	var d := site_data(id)
	if d.is_empty():
		return
	site_id = id
	site_name = String(d.get("name", site_name))
	w = int(d.get("w", w))
	h = int(d.get("h", h))
	rift_y = int(d.get("rift_y", rift_y))
	lander = _v(d.get("lander"), lander)
	arrive = _v(d.get("arrive"), arrive)
	dome_door = _v(d.get("dome_door"), dome_door)
	claim = _v(d.get("claim"), claim)
	var r: Array = d.get("dome", [])
	if r.size() == 4:
		dome = Rect2i(int(r[0]), int(r[1]), int(r[2]), int(r[3]))
	rock_count = int(d.get("rocks", rock_count))
	rock_seed = int(d.get("seed", rock_seed))
	ore_seed = int(d.get("ore_seed", ore_seed))
	fuel_cost = int(d.get("fuel", fuel_cost))
	south_ores = d.get("south", south_ores)
	north_ores = d.get("north", north_ores)
	var t = d.get("tint", [1, 1, 1])
	tint = Color(float(t[0]), float(t[1]), float(t[2])) if t is Array and t.size() == 3 else Color.WHITE
	rays = int(d.get("rays", 0))
	theme = String(d.get("theme", "moon"))
	air_free = int(d.get("air_free", 0)) > 0
	boot_grip = clampf(float(d.get("grip", 1.0)), 0.5, 3.0)
	gauge = String(d.get("gauge", "AIR"))
	wells.clear()
	for wl in d.get("wells", []):
		wells.append(_v(wl, Vector2i(-1, -1)))
	var mw: Dictionary = d.get("maws", {})
	maw_n = int(mw.get("count", 0))
	maw_seed = int(mw.get("seed", 1))
	var sk: Dictionary = d.get("stalkers", {})
	stalker_n = int(sk.get("count", 0))
	stalker_seed = int(sk.get("seed", 1))
	glint_n = int(d.get("glints", 0))
	aurora = int(d.get("aurora", 0))
	no_earth = int(d.get("no_earth", 0)) > 0
	flight_minutes = float(d.get("flight", FLIGHT_MINUTES))
	slick = clampf(float(d.get("slick", 1.0)), 0.5, 1.0)
	shadow_len = clampf(float(d.get("shadow", 1.0)), 1.0, 3.0)
	mast_cell = _v(d.get("mast"), Vector2i(-1, -1))
	mast_art = str(d.get("mast_art", "tycho_mast"))
	mast_event = str(d.get("mast_event", "tycho_mast"))
	story_prefix = str(d.get("story", ""))
	var ml = d.get("mast_light", [1.0, 0.25, 0.2])
	mast_light = Color(float(ml[0]), float(ml[1]), float(ml[2]))
	rover_pad = _v(d.get("rover_pad"), MoonTrial.BUGGY_PAD)
	if not _trials.has(id):
		var nt := MoonTrial.new()
		nt.configure(d.get("trial", {}))
		_trials[id] = nt
	trial = _trials[id]
	cliffs.clear()
	for cl in d.get("cliffs", []):
		cliffs.append(_v(cl, Vector2i(-1, -1)))
	var fa: Dictionary = d.get("fauna", {})
	fauna_n = int(fa.get("count", 0))
	fauna_seed = int(fa.get("seed", 1))
	fauna_species = String(fa.get("species", "hopper"))
	var pr: Array = fa.get("pen", [])
	pen_rect = Rect2i(int(pr[0]), int(pr[1]), int(pr[2]), int(pr[3])) if pr.size() == 4 else Rect2i()
	var fd: Dictionary = d.get("fence", {})
	fence_cell = _v(fd.get("cell"), MoonFence.CELL)
	fence_premium = fd.get("premium", MoonFence.PREMIUM)
	var bd: Dictionary = d.get("board", {})
	board_cell = _v(bd.get("cell"), MoonPost.BOARD)
	board_market = str(bd.get("market", "crater_marius"))
	_apply_post(id, d)

## Greenhouse beds, counter and tank rack of this site (data "post"); Crater Marius keeps the MoonPost constants.
func _apply_post(id: String, d: Dictionary) -> void:
	var pd: Dictionary = d.get("post", {})
	has_post = is_home_site() or not pd.is_empty()
	post_beds.clear()
	if pd.is_empty():
		post_beds.assign(MoonPost.BEDS)
		counter_cell = MoonPost.COUNTER
		locker_cell = MoonPost.LOCKER
		post_area = Rect2i(3, 25, 18, 4)
	else:
		for b in pd.get("beds", []):
			post_beds.append(_v(b, Vector2i(-1, -1)))
		counter_cell = _v(pd.get("counter"), Vector2i(-1, -1))
		locker_cell = _v(pd.get("locker"), Vector2i(-1, -1))
		var lo := counter_cell
		var hi := counter_cell + Vector2i(1, 0)
		var all: Array = post_beds.duplicate()
		all.append(locker_cell)
		all.append(board_cell)
		for c in all:
			lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
			hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
		post_area = Rect2i(lo, hi - lo + Vector2i(1, 1))
	farm_mult = float(pd.get("farm_mult", MoonPost.FARM_MULT))
	if not _posts.has(id):
		var np := MoonPost.new(post_beds.size())
		np.farm_mult = farm_mult
		_posts[id] = np
	post = _posts[id]

## True for the cells of this site's greenhouse, counter and tank rack (plus Marius's rover bay).
func post_solid(c: Vector2i) -> bool:
	if not has_post:
		return false
	if is_home_site():
		return MoonPost.solid_cell(c)
	return c in post_beds or c == counter_cell or c == counter_cell + Vector2i(1, 0) or c == locker_cell

## A cliff face covers its cell and the one to its right.
func is_cliff(c: Vector2i) -> bool:
	for cl in cliffs:
		if c == cl or c == cl + Vector2i(1, 0):
			return true
	return false

static func _v(a, fallback: Vector2i) -> Vector2i:
	return Vector2i(int(a[0]), int(a[1])) if a is Array and a.size() == 2 else fallback

var has_post := true                   # greenhouse, counter and tank rack stand here (data "post"; always at Marius)
var post_beds: Array[Vector2i] = []
var counter_cell := MoonPost.COUNTER
var locker_cell := MoonPost.LOCKER
var post_area := Rect2i(3, 25, 18, 4)  # kept clear of rocks and ore
var farm_mult := MoonPost.FARM_MULT
var _posts: Dictionary = {}            # site id -> MoonPost (each greenhouse and counter has its own state)
var board_cell := MoonPost.BOARD       # this site's export board (data "board")
var board_market := "crater_marius"    # its market id in data/trade.json
var rover_pad := MoonTrial.BUGGY_PAD   # where this site's rover bay waits (data "rover_pad")
var cliffs: Array[Vector2i] = []        # Tycho ridge outcrops: left cell of a 2-cell-wide solid rock face (data "cliffs")
var mast_art := "tycho_mast"          # landmark sprite (2 frames, beacon dark/lit)
var mast_event := "tycho_mast"        # story event fired when you walk up to it
var story_prefix := ""                # "tycho", "shackle": land/home story events are <prefix>_land / <prefix>_home
var mast_light := Color(1.0, 0.25, 0.2)
var no_earth := false                 # far worlds: no Earth in the sky, a small hard sun instead (data "no_earth")
func story_prefix_or_moon() -> String:
	return story_prefix if story_prefix != "" else "moon"

var mast_cell := Vector2i(-1, -1)      # Tycho Ridge radio mast (data "mast"), (-1,-1) = none
var fence_cell := MoonFence.CELL       # where this site's fence dealer stands (data/moon_sites.json "fence")
var fence_premium: Dictionary = MoonFence.PREMIUM   # id -> price multiplier at this site
var rocks: Dictionary = {}     # cell -> frame (0 boulder, 4 spire): solid, never mined
var craters: Array = []        # [{pos: px top-left, frame}]
var ores: Dictionary = {}      # cell -> {kind, hp}
var mined: Dictionary = {}     # cell -> true, today
var day := -1
var flag_planted := false
var trips := 0
var air := AIR_MAX
var tanks := 0                 # oxygen tanks bought (each adds MoonPost.TANK_AIR to the suit)
var post := MoonPost.new()     # the active site's greenhouse beds and trading counter
var fauna_n := 0                # wild hoppers at this site (data "fauna")
var fauna_seed := 1
var fauna_species := "hopper"
var pen_rect := Rect2i()        # cells of the hopper pen (data fauna.pen); empty at sites without one
var _faunas: Dictionary = {}    # site id -> MoonFauna, built on first visit
var _fauna_saved: Dictionary = {}   # site id -> saved tamed list, applied when built
var fence := MoonFence.new()   # the no-questions buyer of moon goods
var rover := MoonRover.new()   # rover bolt-ons and ore hold
var trial := MoonTrial.new()   # the active site's buggy time trial: best lap and the day's purse
var _trials: Dictionary = {}   # site id -> MoonTrial (each site keeps its own best lap and purse day)

var stalker_n := 0              # fern stalkers at this site (data "stalkers")
var stalker_seed := 1
var stalkers_beaten: Dictionary = {}   # {day, ids}: driven off today
var _stalkers: FernStalker
var _stalkers_key := ""
var carried := false            # the farmhouse module rides along (HomeModule)
var module_rect := Rect2i()     # where it stands on this site (empty = not carried)
const DEPOT_SIZE := Vector2i(5, 2)     # the outpost works (3 cells) and its freighter's pad (2)
var depot_rect := Rect2i()      # the ground kept for your outpost (FreightModel); empty until the house flies
var depot_built := false        # the outpost stands there (solid)

## Sets the carried house down by the lander and sweeps rocks and ore from under it.
func place_module() -> void:
	module_rect = Rect2i()
	if not carried:
		return
	var at := HomeModule.spot(self)
	if at.x < 0:
		return
	module_rect = Rect2i(at, HomeModule.SIZE)
	_sweep(Rect2i(at, HomeModule.SIZE + Vector2i(0, 1)).grow(1))

## The outpost plot is kept clear from the day the house flies, built or not.
func place_depot() -> void:
	depot_rect = Rect2i()
	if not carried or not module_rect.has_area():
		return
	var at := HomeModule.spot(self, DEPOT_SIZE, module_rect)
	if at.x < 0:
		return
	depot_rect = Rect2i(at, DEPOT_SIZE)
	_sweep(Rect2i(at, DEPOT_SIZE + Vector2i(0, 1)).grow(1))

## The loading hatch of the outpost, site-local px.
func depot_door_px() -> Vector2:
	return Vector2(depot_rect.position.x + 1.5, depot_rect.end.y) * 32.0 + Vector2(0, 8)

func _sweep(sweep: Rect2i) -> void:
	for c in rocks.keys():
		if sweep.has_point(c):
			rocks.erase(c)
	for c in ores.keys():
		if sweep.has_point(c):
			ores.erase(c)

## The doorstep of the module, site-local px.
func module_door_px() -> Vector2:
	return Vector2(module_rect.position.x + 1.5, module_rect.end.y) * 32.0 + Vector2(0, 8)

## Camp ground no hunter comes into: the air points and the module's doorstep.
func near_camp(at: Vector2) -> bool:
	if module_rect.has_area() and at.distance_to(module_door_px()) <= REFILL_R:
		return true
	return near_air(at)

## Today's stalkers (null where there are none).
func stalkers_here() -> FernStalker:
	if stalker_n <= 0:
		return null
	var key := "%s:%d" % [site_id, day]
	if _stalkers == null or _stalkers_key != key:
		_stalkers = FernStalker.new()
		_stalkers_key = key
		_stalkers.setup(stalker_n, stalker_seed, w, h, func(c: Vector2i): return solid(c) or rift(c) or _kept_clear(c) or absi(c.y - lander.y) < 8 and absi(c.x - lander.x) < 18)
		if int(stalkers_beaten.get("day", -9)) == day:
			_stalkers.banish(stalkers_beaten.get("ids", []))
	return _stalkers

func strike_stalker(at: Vector2) -> bool:
	var st := stalkers_here()
	if st == null:
		return false
	var id := st.strike(at)
	if id < 0:
		return false
	if int(stalkers_beaten.get("day", -9)) != day:
		stalkers_beaten = {"day": day, "ids": []}
	stalkers_beaten["ids"].append(id)
	return true

func thirsty() -> bool:
	return gauge == "WATER"

## Tonight's maws (null where there are none): rebuilt on a new day or another site.
func maws_here() -> SandMaw:
	if maw_n <= 0:
		return null
	var key := "%s:%d" % [site_id, day]
	if _maws == null or _maws_key != key:
		_maws = SandMaw.new()
		_maws_key = key
		_maws.setup(maw_n, maw_seed, w, h, func(c: Vector2i): return solid(c) or rift(c) or _kept_clear(c) or absi(c.y - lander.y) < 7 and absi(c.x - lander.x) < 12)
		if int(maws_beaten.get("day", -9)) == day:
			_maws.banish(maws_beaten.get("ids", []))
	return _maws

## A blow at the site-local px spot. True when a maw was driven off (it drops a fang).
func strike_maw(at: Vector2) -> bool:
	var m := maws_here()
	if m == null:
		return false
	var id := m.strike(at)
	if id < 0:
		return false
	if int(maws_beaten.get("day", -9)) != day:
		maws_beaten = {"day": day, "ids": []}
	maws_beaten["ids"].append(id)
	return true

func air_cap() -> float:
	return AIR_MAX + MoonPost.TANK_AIR * tanks

static func why_not(complete: bool, money: int, minutes: float, wanted: bool, fuel: int = FUEL_COST) -> String:
	## "" = cleared for take-off.
	if not complete:
		return "The rocket is not finished"
	if wanted:
		return "Not with officers after you"
	if minutes > LAST_TAKEOFF:
		return "Too late to fly today (take off before 21:00)"
	if money < fuel:
		return "Fuel costs $%d" % fuel
	return ""

static func cell_px(c: Vector2i) -> Vector2:
	return Vector2(c) * 32.0 + Vector2(16, 16)

static func in_bounds(c: Vector2i) -> bool:
	return c.x >= 1 and c.y >= 1 and c.x < W - 1 and c.y < H - 1

func bounds(c: Vector2i) -> bool:
	return c.x >= 1 and c.y >= 1 and c.x < w - 1 and c.y < h - 1

func rift(c: Vector2i) -> bool:
	return c.y == rift_y

static func is_rift(c: Vector2i) -> bool:
	return c.y == RIFT_Y

func _kept_clear(c: Vector2i) -> bool:
	## The landing ground, the dome apron, both lips of the rift and the claim spot stay open.
	if Rect2i(lander - Vector2i(3, 4), Vector2i(7, 8)).has_point(c):
		return true
	for wl in wells:
		if Rect2i(wl - Vector2i(1, 1), Vector2i(3, 3)).has_point(c):
			return true
	if post_area.has_point(c) or pen_rect.has_point(c):   # greenhouse beds and the counter, hopper pen
		return true
	if dome.grow(2).has_point(c) or near_trial_cell(c) or c == fence_cell or c == mast_cell or c == board_cell or is_cliff(c) or (not is_home_site() and (c == rover_pad or c == rover_pad + Vector2i(1, 0))):
		return true
	if absi(c.y - rift_y) <= 2:
		return true
	return Rect2i(claim - Vector2i(2, 2), Vector2i(5, 5)).has_point(c)

func _init(id: String = "marius") -> void:
	_apply_site(id)
	_layout()

func _layout() -> void:
	rocks = {}
	craters = []
	var rng := RandomNumberGenerator.new()
	rng.seed = rock_seed
	var tries := 0
	while rocks.size() < rock_count and tries < 600:
		tries += 1
		var c := Vector2i(rng.randi_range(1, w - 2), rng.randi_range(1, h - 2))
		if not _kept_clear(c) and not rocks.has(c):
			rocks[c] = 4 if rng.randf() < 0.3 else 0
	for spot in [[3, 2, 0], [17, 7, 1], [36, 8, 2], [5, 17, 1], [31, 18, 0], [14, 1, 2], [26, 2, 1], [37, 24, 2], [2, 25, 1], [18, 18, 2]]:
		craters.append({"pos": Vector2(spot[0], spot[1]) * 32.0, "frame": spot[2]})
	craters = craters.filter(func(c): return c["pos"].x < w * 32.0 - 128 and c["pos"].y < h * 32.0 - 96)

var _stash: Dictionary = {}   # site id -> {day, cells}: what was mined there today

## Changes the active site (the destination menu): keeps each site's mined cells for the day.
func switch_site(id: String) -> void:
	if id == site_id or site_data(id).is_empty():
		return
	_stash[site_id] = {"day": day, "mined": mined}
	_apply_site(id)
	_layout()
	ores = {}
	var back: Dictionary = _stash.get(id, {})
	day = int(back.get("day", -1))
	mined = back.get("mined", {})

## Sites you can choose from the pad: Tycho Ridge opens after the first trip home.
static func sites_open(trips: int, bag = null) -> Array:
	var out := []
	for id in site_ids():
		if id == "marius" or site_unlocked(id, trips, bag):
			out.append(id)
	return out

## A site opens after its trip count and, when data "needs_item" names one, only while that item is in the bag.
static func site_unlocked(id: String, trips: int, bag = null) -> bool:
	var d := site_data(id)
	if trips < int(d.get("trips", 1)):
		return false
	var need := String(d.get("needs_item", ""))
	return need == "" or (bag != null and bag.count(need) > 0)

## Gate posts and the start pad of this site's time trial stay clear of rocks, ore and the like.
func near_trial_cell(c: Vector2i) -> bool:
	if is_home_site():
		return MoonTrial.near_gate_cell(c)
	return trial.near_gate(c)

func is_home_site() -> bool:
	return site_id == "marius"

## Lays out today's ore. A new day forgets what was mined.
func set_day(d: int) -> void:
	for id in _posts:
		_posts[id].new_day(d)
	fence.new_day(d)
	if d != day:
		mined = {}
		day = d
	ores = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = ore_seed * d + 31
	for band in [[south_ores, rift_y + 2, h - 2], [north_ores, 2, rift_y - 2]]:
		var want: Dictionary = band[0]
		for kind in want:
			var placed := 0
			var tries := 0
			while placed < int(want[kind]) and tries < 400:
				tries += 1
				var c := Vector2i(rng.randi_range(2, w - 3), rng.randi_range(band[1], band[2]))
				if ores.has(c) or rocks.has(c) or near_trial_cell(c) or dome.grow(2).has_point(c) or c == claim or post_solid(c) or c == fence_cell or c == mast_cell or c == board_cell or (not is_home_site() and c == rover_pad) or is_cliff(c) or post_area.has_point(c) or pen_rect.has_point(c) or Rect2i(lander - Vector2i(2, 3), Vector2i(5, 6)).has_point(c):
					continue
				if not _has_open_side(c) or wells.any(func(wl): return Rect2i(wl - Vector2i(1, 1), Vector2i(3, 3)).has_point(c)):
					continue
				ores[c] = {"kind": kind, "hp": int(ORES[kind]["hp"])}
				placed += 1
	for c in mined:
		ores.erase(c)
	place_module()
	place_depot()

func _has_open_side(c: Vector2i) -> bool:
	for dir in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
		var n: Vector2i = c + dir
		if bounds(n) and not rocks.has(n) and not rift(n):
			return true
	return false

## This site's wildlife (null when it has none); built on demand with the saved tamed ones restored.
func fauna_here() -> MoonFauna:
	if fauna_n <= 0:
		return null
	if not _faunas.has(site_id):
		var f := MoonFauna.new()
		f.species = fauna_species
		f.setup(fauna_n, fauna_seed, w, h, func(c: Vector2i): return solid(c) or rift(c) or _kept_clear(c) or c.y < 3)
		f.from_dict(_fauna_saved.get(site_id, {}))
		_faunas[site_id] = f
	return _faunas[site_id]

## The pen in site-local px (zero-area when this site has none).
func pen_px() -> Rect2:
	return Rect2(Vector2(pen_rect.position) * 32.0, Vector2(pen_rect.size) * 32.0)

func fauna_save() -> Dictionary:
	var o := _fauna_saved.duplicate(true)
	for id in _faunas:
		o[id] = _faunas[id].to_dict()
	return o

func solid(c: Vector2i) -> bool:
	return not bounds(c) or module_rect.has_point(c) or (depot_built and depot_rect.has_point(c)) or rocks.has(c) or ores.has(c) or dome.has_point(c) or c == lander or post_solid(c) or c == fence_cell or c == mast_cell or c == board_cell or is_cliff(c)

## The rover scoops a whole deposit at once (no pickaxe). {} when nothing is there.
func scoop_ore(c: Vector2i) -> Dictionary:
	if not ores.has(c):
		return {}
	var spec: Dictionary = ORES[ores[c]["kind"]]
	var got := rover.scoop(String(spec["item"]), int(spec["n"]))
	if got <= 0:
		return {}
	ores.erase(c)
	mined[c] = true
	return {"id": spec["item"], "n": got}

## A pickaxe blow. {} = nothing there; {hit} = cracked; {id, n, kind} = broken.
func hit_ore(c: Vector2i, power: int) -> Dictionary:
	if not ores.has(c):
		return {}
	var o: Dictionary = ores[c]
	o["hp"] = int(o["hp"]) - maxi(1, power)
	if int(o["hp"]) > 0:
		return {"hit": true}
	var spec: Dictionary = ORES[o["kind"]]
	ores.erase(c)
	mined[c] = true
	return {"id": spec["item"], "n": int(spec["n"]), "kind": o["kind"]}

func near_air(at: Vector2) -> bool:
	## `at` is relative to the site's top-left corner.
	for wl in wells:
		if at.distance_to(cell_px(wl)) <= REFILL_R * 0.75:
			return true
	return at.distance_to(cell_px(lander) + Vector2(0, 24)) <= REFILL_R or at.distance_to(cell_px(dome_door)) <= REFILL_R

## Suit air for one frame. Returns "" , "low" (just crossed the warning line) or "out".
func breathe(delta: float, at: Vector2, sprinting: bool, heat: float = 1.0) -> String:
	if air_free:
		air = air_cap()
		return ""
	if near_air(at):
		air = minf(air_cap(), air + AIR_REFILL * delta)
		return ""
	var before := air
	var use := AIR_SPRINT if sprinting else AIR_USE
	if thirsty():
		use *= heat * (DesertMath.SHADE if shaded(at) else 1.0)
	air = maxf(0.0, air - delta * use)
	if air <= 0.0:
		return "out"
	return "low" if before > AIR_LOW and air <= AIR_LOW else ""

## In the desert, the ground just north of a mesa or beside a boulder is shade.
func shaded(at: Vector2) -> bool:
	var c := Vector2i(floori(at.x / 32.0), floori(at.y / 32.0))
	for d in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(1, 1)]:
		if is_cliff(c + d) or rocks.has(c + d):
			return true
	return false

## Lose water to a bite.
func drain(amount: float) -> void:
	air = maxf(1.0, air - amount)

## Moves the day's mined cells and the claim into a save.
func to_dict() -> Dictionary:
	var cells := []
	for c in mined:
		cells.append([c.x, c.y])
	var other := {}
	for id in _stash:
		if id == site_id:
			continue
		var cs := []
		for c in _stash[id]["mined"]:
			cs.append([c.x, c.y])
		other[id] = {"day": _stash[id]["day"], "mined": cs}
	var out := {"site": site_id, "other": other, "day": day, "mined": cells, "flag": flag_planted, "trips": trips, "tanks": tanks, "post": _posts["marius"].to_dict() if _posts.has("marius") else {}, "posts": post_others(), "trial": _trials["marius"].to_dict() if _trials.has("marius") else {}, "trials": trial_others(), "rover": rover.to_dict(), "fence": fence.to_dict(), "fauna": fauna_save()}
	if not maws_beaten.is_empty():
		out["maws"] = {"day": maws_beaten["day"], "ids": maws_beaten["ids"].duplicate()}
	if not stalkers_beaten.is_empty():
		out["stalkers"] = {"day": stalkers_beaten["day"], "ids": stalkers_beaten["ids"].duplicate()}
	return out

## Greenhouse and counter state of every site but Crater Marius (that one keeps its old "post" key).
func post_others() -> Dictionary:
	var o := {}
	for id in _posts:
		if id != "marius" and not _posts[id].is_blank():
			o[id] = _posts[id].to_dict()
	return o

## Best laps and purse days of every site but Crater Marius (that one keeps its old "trial" key).
func trial_others() -> Dictionary:
	var o := {}
	for id in _trials:
		var t: MoonTrial = _trials[id]
		if id != "marius" and (t.best > 0.0 or t.paid_day != -1):
			o[id] = t.to_dict()
	return o

func from_dict(d: Dictionary) -> void:
	_stash = {}
	for id in d.get("other", {}):
		var m := {}
		for p in d["other"][id].get("mined", []):
			m[Vector2i(int(p[0]), int(p[1]))] = true
		_stash[String(id)] = {"day": int(d["other"][id].get("day", -1)), "mined": m}
	var want := String(d.get("site", "marius"))
	if want != site_id:
		_apply_site(want)
		_layout()
	day = int(d.get("day", -1))
	mined = {}
	for p in d.get("mined", []):
		mined[Vector2i(int(p[0]), int(p[1]))] = true
	flag_planted = bool(d.get("flag", false))
	trips = int(d.get("trips", 0))
	tanks = int(d.get("tanks", 0))
	_posts = {}
	for id in site_ids():
		var pd: Dictionary = site_data(id).get("post", {})
		var np := MoonPost.new(pd.get("beds", MoonPost.BEDS).size())
		np.farm_mult = float(pd.get("farm_mult", MoonPost.FARM_MULT))
		np.from_dict(d.get("post", {}) if id == "marius" else d.get("posts", {}).get(id, {}))
		_posts[id] = np
	post = _posts[site_id]
	_trials = {}
	for id in site_ids():
		var nt := MoonTrial.new()
		nt.configure(site_data(id).get("trial", {}))
		nt.from_dict(d.get("trial", {}) if id == "marius" else d.get("trials", {}).get(id, {}))
		_trials[id] = nt
	trial = _trials[site_id]
	rover = MoonRover.new()
	rover.from_dict(d.get("rover", {}))
	fence = MoonFence.new()
	fence.from_dict(d.get("fence", {}))
	maws_beaten = {}
	var mb: Dictionary = d.get("maws", {})
	if not mb.is_empty():
		maws_beaten = {"day": int(mb.get("day", -1)), "ids": mb.get("ids", []).map(func(i): return int(i))}
	_maws = null
	stalkers_beaten = {}
	var sb: Dictionary = d.get("stalkers", {})
	if not sb.is_empty():
		stalkers_beaten = {"day": int(sb.get("day", -1)), "ids": sb.get("ids", []).map(func(i): return int(i))}
	_stalkers = null
	_faunas = {}
	_fauna_saved = d.get("fauna", {}).duplicate(true)
	ores = {}
	air = air_cap()
