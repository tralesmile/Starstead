class_name RegionForage
extends RefCounted
## Pure rules for seasonal wild finds away from the home meadow (WildForage): under the trees of wooded regions
## (data/regions.json biome "trees") and on lake and sea shores. A few per chunk per day, the same for (day, chunk);
## WildForageView shows them as chunks load.

const HABITATS := ["forest", "lake", "sea"]
const COUNT := {"forest": 4, "lake": 3, "sea": 4}   # finds per chunk per day
const RAIN_EXTRA := 1         # one more forest find after a wet day
const SPACING := 5            # cells between two finds
const FOREST_TREES := 2.0     # biome tree density from which a region counts as forest
const SHORE_MIN := 0.7        # sdf (tiles) from the water: clear of the shore collision
const LAKE_MAX := 2.2
const SEA_MAX := 2.6
const WORLD_EDGE := 6         # cells: the world's rim is sea too
const ISLET_MAX := 200        # cells: a smaller piece of land cut off by water cannot be walked to
## habitat -> season (0 spring .. 3 winter) -> [[item, cumulative chance]]
const TABLE := {
	"forest": {
		0: [["morel", 0.45], ["fiddlehead", 1.0]],
		1: [["bilberry", 0.6], ["wood_sorrel", 1.0]],
		2: [["porcini", 0.5], ["pine_nut", 1.0]],
		3: [["velvet_shank", 0.55], ["pine_resin", 1.0]],
	},
	"lake": {
		0: [["watercress", 0.6], ["mussel", 1.0]],
		1: [["water_mint", 0.6], ["mussel", 1.0]],
		2: [["water_chestnut", 0.6], ["driftwood", 1.0]],
		3: [["mussel", 0.5], ["driftwood", 1.0]],
	},
	"sea": {
		0: [["shell", 0.4], ["driftwood", 0.65], ["samphire", 1.0]],
		1: [["samphire", 0.35], ["shell", 0.65], ["sea_glass", 0.8], ["driftwood", 1.0]],
		2: [["cockle", 0.4], ["driftwood", 0.65], ["shell", 1.0]],
		3: [["driftwood", 0.35], ["shell", 0.65], ["cockle", 1.0]],
	},
}

static func all_items() -> Array:
	var out: Array = []
	for h in TABLE:
		for s in TABLE[h]:
			for e in TABLE[h][s]:
				if not out.has(e[0]):
					out.append(e[0])
	return out

static func item_for(habitat: String, season: int, roll: float) -> String:
	var rows: Array = TABLE[habitat][posmod(season, 4)]
	for e in rows:
		if roll < float(e[1]):
			return String(e[0])
	return String(rows[rows.size() - 1][0])

static func is_forest(biome: Dictionary) -> bool:
	return float(biome.get("trees", 1.0)) >= FOREST_TREES

static func is_sea_coast(c: Vector2i) -> bool:
	## Shore cells by the harbour sea or along the rim of the world.
	if c.x >= HarbourModel.SEA_X0 - 2 and c.y >= HarbourModel.shore_y(c.x) - 5:
		return true
	var lo := ChunkGrid.origin_cell(Vector2i.ZERO)
	var hi := lo + Vector2i.ONE * (ChunkGrid.GRID * ChunkGrid.CELLS - 1)
	return mini(mini(c.x - lo.x, c.y - lo.y), mini(hi.x - c.x, hi.y - c.y)) < WORLD_EDGE

static func built_over(c: Vector2i) -> bool:
	## Towns, yards and Gull Isle (it has its own beach finds).
	return CityModel.in_rect(c) or HarbourModel.is_quay(c) or VanceYard.in_rect(c) or CircuitModel.in_rect(c) or IsleModel.is_island(c)

## The cells of a generated chunk where a find may lie, per habitat (world cells). Never water, road, a prop's cell, or
## a cell hidden behind a tree crown or bush (finds are drawn under the y-sorted props).
static func habitat_cells(g: WorldGen, forest: bool) -> Dictionary:
	var out := {"forest": [], "lake": [], "sea": []}
	var origin := ChunkGrid.origin_cell(g.chunk)
	var trees := {}
	for p in g.trees:
		trees[p] = true
	var taken := trees.duplicate()
	for p in g.rocks:
		taken[p] = true
	for p in g.bushes:
		taken[p] = true
		taken[p + Vector2i(0, -1)] = true
	for p in g.dock:
		taken[p] = true
	for p in g.bridge:
		taken[p] = true
	for p in trees:   # the crown covers three columns and three cells up from the trunk
		for dy in range(0, 4):
			for dx in range(-1, 2):
				taken[p - Vector2i(dx, dy)] = true
	var dry := {}
	for y in WorldGen.SIZE:
		for x in WorldGen.SIZE:
			var t := g.tile_at(x, y)
			if not WorldGen.is_water(t) or g.bridge.has(Vector2i(x, y)) or g.dock.has(Vector2i(x, y)):
				dry[Vector2i(x, y)] = true
	var reach := walkable(dry, WorldGen.SIZE, ISLET_MAX)
	for y in range(1, WorldGen.SIZE - 1):
		for x in range(1, WorldGen.SIZE - 1):
			var c := Vector2i(x, y)
			if not reach.has(c):
				continue
			var sd := g.sdf_at(x, y)
			if sd < SHORE_MIN or (sd > SEA_MAX and not forest) or taken.has(c):
				continue
			var t := g.tile_at(x, y)
			if WorldGen.is_water(t) or WorldGen.is_road(t):
				continue
			var w := origin + c
			if built_over(w):
				continue
			var sea := is_sea_coast(w)
			if sea and sd <= SEA_MAX:
				out["sea"].append(w)
			elif not sea and sd <= LAKE_MAX:
				out["lake"].append(w)
			elif forest and sd > LAKE_MAX and _near(trees, c):
				out["forest"].append(w)
	return out

## The cells of `dry` (local, in a size x size chunk) you can get to: every connected piece that runs off the
## chunk's edge (the land goes on) or is bigger than `islet_max`. What is left are islets in lakes.
static func walkable(dry: Dictionary, size: int, islet_max: int) -> Dictionary:
	var out := {}
	var seen := {}
	for start in dry:
		if seen.has(start):
			continue
		seen[start] = true
		var piece: Array = [start]
		var edge := false
		var i := 0
		while i < piece.size():
			var c: Vector2i = piece[i]
			i += 1
			if c.x <= 0 or c.y <= 0 or c.x >= size - 1 or c.y >= size - 1:
				edge = true
			for n in [c + Vector2i.LEFT, c + Vector2i.RIGHT, c + Vector2i.UP, c + Vector2i.DOWN]:
				if dry.has(n) and not seen.has(n):
					seen[n] = true
					piece.append(n)
		if edge or piece.size() > islet_max:
			for c in piece:
				out[c] = true
	return out

static func _near(trees: Dictionary, c: Vector2i) -> bool:
	for dy in range(-2, 3):
		for dx in range(-2, 3):
			if trees.has(c + Vector2i(dx, dy)):
				return true
	return false

## Today's finds of one chunk: [{cell, item, habitat}], deterministic for (day, chunk, season). `blocked` cells
## (tilled soil, built pieces) are dropped after the draw, so covering one never moves the others.
static func spots(day: int, season: int, chunk: Vector2i, cells: Dictionary, blocked: Dictionary = {}, wet: bool = false) -> Array:
	var chosen: Array = []
	for hi in HABITATS.size():
		var habitat: String = HABITATS[hi]
		var pool: Array = (cells.get(habitat, []) as Array).duplicate()
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([day, chunk.x, chunk.y, hi])
		var want: int = COUNT[habitat] + (RAIN_EXTRA if wet and habitat == "forest" else 0)
		var got := 0
		var tries := 0
		while got < want and not pool.is_empty() and tries < 200:
			tries += 1
			var j := rng.randi_range(0, pool.size() - 1)
			var c: Vector2i = pool[j]
			pool[j] = pool[pool.size() - 1]
			pool.pop_back()
			var far := true
			for o in chosen:
				var d: Vector2i = (o["cell"] as Vector2i) - c
				if maxi(absi(d.x), absi(d.y)) < SPACING:
					far = false
					break
			if far:
				chosen.append({"cell": c, "item": item_for(habitat, season, rng.randf()), "habitat": habitat})
				got += 1
	return chosen.filter(func(s): return not blocked.has(s["cell"]))
