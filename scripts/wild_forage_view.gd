class_name WildForageView
extends Node2D
## Today's wild finds: on the home meadow (WildForage) and, chunk by chunk as they load, in the forests and on the
## shores (RegionForage). A small icon on a soft shadow and a pale ground glow, a glint so they read from a few tiles
## away, a stalk sway in the wind and a springy lean away from you as you walk up. Walk over one to take it (no
## energy). A child of World; taken today and ever found are kept in GameState.forage.

signal found(item: String, at: Vector2)

var player: Node2D
var world: World
var wind := 0.0
var finds: Array = []     # the meadow's {cell, item, a, v}
var region_finds: Dictionary = {}   # chunk -> [{cell, item, habitat, a, v}] for the chunks now loaded
var _habitats: Dictionary = {}      # chunk -> RegionForage.habitat_cells
var _seen: Dictionary = {}          # chunk -> physics frame it was first seen (its bodies must be registered)
var _day := -1
var _t := 0.0
var _tex: Texture2D = load("res://assets/sprites/items.png")
var _icons: Dictionary = DataDB.load_json("item_icons")

func _ready() -> void:
	z_index = -2

func refresh(day: int) -> void:
	_day = day
	if world == null:
		return
	var wet := WeatherMath.rain_for_day(1, day - 1, GameState.clock.season()) >= 0.5
	var spots := WildForage.spots(day, GameState.clock.season(), _open_cells(), world.covered, wet)
	finds = []
	for f in GameState.forage.remaining(day, spots):
		finds.append({"cell": f["cell"], "item": f["item"], "a": 0.0, "v": 0.0})
	region_finds.clear()
	queue_redraw()

## Keeps region_finds in step with the loaded chunks; fills at most one new chunk per call.
func _sync_chunks() -> void:
	var loaded: Array = [ChunkGrid.HOME] + world.chunk_views.keys()
	for ch in _seen.keys():
		if not (ch in loaded):
			_seen.erase(ch)
			_habitats.erase(ch)
			region_finds.erase(ch)
	var now := Engine.get_physics_frames()
	for ch in loaded:
		if region_finds.has(ch):
			continue
		if not _seen.has(ch):
			_seen[ch] = now
		elif now - int(_seen[ch]) >= 2:
			region_finds[ch] = _chunk_finds(ch)
			return

func _chunk_finds(ch: Vector2i) -> Array:
	if not _habitats.has(ch):
		var forest := RegionForage.is_forest(world.stream.region_at(ch).get("biome", {}))
		_habitats[ch] = RegionForage.habitat_cells(world.stream.gen_for(ch), forest)
	var season := GameState.clock.season()
	var wet := WeatherMath.rain_for_day(1, _day - 1, season) >= 0.5
	var spots := RegionForage.spots(_day, season, ch, _habitats[ch], world.covered, wet)
	var out: Array = []
	for f in GameState.forage.remaining(_day, spots):
		if _clear_at(f["cell"]):
			out.append({"cell": f["cell"], "item": f["item"], "habitat": f["habitat"], "a": 0.0, "v": 0.0})
	return out

## Nothing solid on the cell (a tree, a stall, a signpost, a parked car, the shore band).
func _clear_at(c: Vector2i) -> bool:
	var space := get_world_2d().direct_space_state
	var q := PhysicsPointQueryParameters2D.new()
	q.collide_with_areas = false
	if player is CollisionObject2D:
		q.exclude = [(player as CollisionObject2D).get_rid()]
	for off in [Vector2(16, 20), Vector2(4, 8), Vector2(28, 8), Vector2(4, 30), Vector2(28, 30)]:
		q.position = Vector2(c) * 32.0 + off
		if not space.intersect_point(q, 1).is_empty():
			return false
	return true

## A region the story has not opened yet: its finds stay out of reach and out of sight.
func _locked(ch: Vector2i) -> bool:
	return not world.gates.is_empty() and StoryGate.lock_message(world.gates, str(world.stream.region_at(ch).get("id", "")), world.gate_done) != ""

var _open: Array = []

## Meadow cells with nothing solid on them (the farm stall, the barn, a parked car): checked once against physics.
func _open_cells() -> Array:
	if not _open.is_empty():
		return _open
	var stall := Vector2(world.stall_cell())
	for c in world.forage_cells():
		if _clear_at(c) and stall.distance_to(Vector2(c)) > 2.5:
			_open.append(c)
	return _open

static func spot_px(c: Vector2i) -> Vector2:
	return Vector2(c) * 32.0 + Vector2(16, 20)

func _process(delta: float) -> void:
	_t += delta
	if _day != GameState.clock.day:
		refresh(GameState.clock.day)
	if world == null or player == null:
		return
	if world.stream != null:
		_sync_chunks()
	_walk(finds, delta)
	for ch in region_finds:
		if not _locked(ch):
			_walk(region_finds[ch], delta)
	queue_redraw()

## Pickup and lean for one list of finds.
func _walk(list: Array, delta: float) -> void:
	var walker := player.position
	for i in range(list.size() - 1, -1, -1):
		var f: Dictionary = list[i]
		var at := spot_px(f["cell"])
		if walker.distance_squared_to(at) > 640.0 * 640.0:
			continue
		if walker.distance_to(at) < WildForage.REACH and player.visible and not world.covered.has(f["cell"]):
			var base := String(f["item"])
			var level := SkillModel.level(int(GameState.skill_xp.get("foraging", 0)))
			var item := QualityMath.variant(base, QualityMath.forage_roll(level, _day, f["cell"], int(PerkModel.value(GameState.perks, "find_quality_levels"))))
			if GameState.bag.add(item, 1) == 0:
				GameState.forage.pick(_day, f["cell"])
				GameState.forage.discover(base)   # the journal lists kinds, not qualities
				list.remove_at(i)
				found.emit(item, at)
			continue
		var r := WildForage.lean_step(float(f["a"]), float(f["v"]), WildForage.lean_from(at, walker), delta)
		f["a"] = r[0]
		f["v"] = r[1]

func _draw() -> void:
	for f in finds:
		_draw_find(f)
	for ch in region_finds:
		if not _locked(ch):
			for f in region_finds[ch]:
				_draw_find(f)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_find(f: Dictionary) -> void:
	var c: Vector2i = f["cell"]
	var at := spot_px(c)
	if player != null and player.position.distance_squared_to(at) > 640.0 * 640.0 or world.covered.has(c):
		return
	var frames := maxi(1, _tex.get_width() / 16)
	draw_set_transform(at + Vector2(0, -3), 0.0, Vector2(1.0, 0.62))
	draw_circle(Vector2.ZERO, 12.0, Color(1.0, 0.95, 0.66, 0.2))   # a pale patch: dark finds read on forest floor
	draw_circle(Vector2.ZERO, 8.0, Color(1.0, 0.96, 0.72, 0.24))
	draw_set_transform(at, 0.0, Vector2(1.0, 0.55))
	draw_circle(Vector2(0, 2), 6.0, Color(0.05, 0.08, 0.03, 0.34))   # contact shadow
	var rot := float(f["a"]) + WildForage.sway(_t, c, wind)
	draw_set_transform(at, rot, Vector2.ONE)   # pivot at the base: the plant bends at the ground
	var fr := int(_icons.get(String(f["item"]), 0)) % frames
	draw_texture_rect_region(_tex, Rect2(Vector2(-8, -15), Vector2(16, 16)), Rect2(16.0 * fr, 0, 16, 16))
	draw_set_transform(at, 0.0, Vector2.ONE)
	var tw := fposmod(_t * 0.6 + float(c.x * 13 + c.y * 7) * 0.31, 2.4)
	if tw < 0.35:   # a glint so finds read from a few tiles away
		var s := sin(tw / 0.35 * PI) * 3.5
		var g := Vector2(5, -12)
		draw_line(g - Vector2(s, 0), g + Vector2(s, 0), Color(1, 1, 0.9, 0.9), 1.0)
		draw_line(g - Vector2(0, s), g + Vector2(0, s), Color(1, 1, 0.9, 0.9), 1.0)
