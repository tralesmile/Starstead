class_name TradeBoards
extends RefCounted
## Puts the physical price boards into the world. Where each stands is data (data/trade.json "board"): a fixed
## cell ("at"), or the first free spot beside the market stall or the Highlands cave mouth ("near" + offsets).

const SPRITE := "res://assets/sprites/trade_board.png"
const PROMPT := "{interact}: Price board"

static func free_spot(gen: WorldGen, origin: Vector2i, anchor: Vector2i, offsets: Array) -> Vector2i:
	## First offset whose cell is dry, off the road and clear of trees, rocks and bushes; else the first offset.
	for o in offsets:
		var c := anchor + Vector2i(int(o[0]), int(o[1]))
		var l := c - origin
		if l.x < 0 or l.y < 0 or l.x >= WorldGen.SIZE or l.y >= WorldGen.SIZE:
			continue
		var t := gen.tile_at(l.x, l.y)
		if not (WorldGen.is_water(t) or WorldGen.is_road(t) or l in gen.trees or l in gen.rocks or l in gen.bushes):
			return c
	return anchor + Vector2i(int(offsets[0][0]), int(offsets[0][1]))

static func _place(world: World, id: String, cell: Vector2i) -> StaticBody2D:
	var b := world.make_prop(SPRITE, cell, Vector2(30, 8), Vector2(0, -22))
	world.interactables.add(cell, "trade", PROMPT, {"market": id})
	return b

## The homestead chunk (built by World itself): the board beside the market stall.
static func add_home(world: World, stall: Vector2i) -> void:
	for id in TradeModel.market_ids():
		var spec: Dictionary = TradeModel.market(id)["board"]
		if String(spec.get("near", "")) == "stall":
			var b := _place(world, id, free_spot(world.gen, Vector2i.ZERO, stall, spec["offsets"]))
			world.clutter.append(b.position)

## A streamed chunk: returns [{node, cell}] for ChunkView to free again on unload.
static func add_chunk(world: World, gen: WorldGen, chunk: Vector2i) -> Array:
	var out: Array = []
	for id in TradeModel.market_ids():
		var spec: Dictionary = TradeModel.market(id)["board"]
		var cell := Vector2i(RoadNet.NO_CELL, 0)
		if spec.has("at"):
			cell = Vector2i(int(spec["at"][0]), int(spec["at"][1]))
		elif String(spec.get("near", "")) == "cave" and world.stream != null:
			var mouth: Vector2i = world.stream.roads.cave_mouth
			if mouth.x != RoadNet.NO_CELL and ChunkGrid.chunk_of_cell(mouth) == chunk:
				cell = free_spot(gen, ChunkGrid.origin_cell(chunk), mouth, spec["offsets"])
		if cell.x != RoadNet.NO_CELL and ChunkGrid.chunk_of_cell(cell) == chunk:
			out.append({"node": _place(world, id, cell), "cell": cell})
	return out
