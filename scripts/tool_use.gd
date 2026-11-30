class_name ToolUse
extends RefCounted
## Pure tool application on a target cell. Returns a short message (empty = nothing happened).

const TOO_TOUGH := "Too tough - needs a copper axe (forge)"
const TOOLS := ["hoe", "watering_can", "turnip_seed", "hand", "axe", "pickaxe", "rod", "club", "scythe", "sprinkler"]

static func held_frame(tool: String) -> int:
	## Frame in assets/sprites/held_tools.png, -1 = nothing in hand (seeds, bare hands).
	return {"hoe": 0, "watering_can": 1, "axe": 2, "pickaxe": 3, "rod": 4, "club": 5, "scythe": 7, "bow": 8, "sword": 9, "spear": 10}.get(tool, -1)

static func apply(tool: String, cell: Vector2i, farm: FarmModel, inv: Inventory, season: int, gen: WorldGen = null, nodes: ResourceNodes = null, energy: Energy = null, drops = null, axes: Dictionary = {}) -> String:
	if energy != null and not energy.can_use(tool):
		return "Too tired"
	var msg := _apply(tool, cell, farm, inv, season, gen, nodes, drops, axes)
	if msg != "" and msg != TOO_TOUGH and energy != null:
		energy.spend(tool)
	return msg

static func _apply(tool: String, cell: Vector2i, farm: FarmModel, inv: Inventory, season: int, gen: WorldGen, nodes: ResourceNodes, drops = null, axes: Dictionary = {}) -> String:
	match tool:
		"axe", "pickaxe":
			if nodes == null:
				return ""
			var r := nodes.hit(cell, tool, axe_power(inv, axes, tool))
			if r.is_empty():
				return ""
			if r.has("blocked"):
				return TOO_TOUGH
			if r.has("id"):
				_give(inv, drops, r.id, r.n)
				return "Got %d %s" % [r.n, r.id]
			return "Hit"
		"hoe":
			if gen != null and gen.tile_at(cell.x, cell.y) >= WorldGen.PATH:
				return ""  # cannot till paths or water
			if not farm.till(cell):
				return ""
			var find := FarmModel.dig_find(cell)
			if find != "":
				_give(inv, drops, find, 1)
				return "Tilled: dug up %s" % find.replace("_", " ")
			return "Tilled"
		"sprinkler":
			if inv.count("sprinkler") < 1:
				return "No sprinklers"
			if gen != null and gen.tile_at(cell.x, cell.y) >= WorldGen.PATH:
				return ""
			if farm.place_sprinkler(cell):
				inv.remove("sprinkler", 1)
				return "Placed sprinkler"
			return ""
		"scarecrow":
			if inv.count("scarecrow") < 1:
				return KeyBinds.fill("No scarecrow (craft it: {craft})")
			if gen != null and gen.tile_at(cell.x, cell.y) >= WorldGen.PATH:
				return ""
			if farm.place_scarecrow(cell):
				inv.remove("scarecrow", 1)
				return "Scarecrow keeps crows off the crops"
			return ""
		"fertiliser":
			if inv.count("fertiliser") < 1:
				return KeyBinds.fill("No fertiliser (craft it: {craft})")
			if farm.fertilise(cell):
				inv.remove("fertiliser", 1)
				return "Fertilised"
			return "" if not farm.soil.has(cell) else "Already fertilised"
		"scythe":
			if farm.cut_weed(cell):
				_give(inv, drops, "fibre", 1 + (1 if FarmModel.weed_roll(cell, 7) > 0.6 else 0))
				return "Cut weeds"
			return ""
		"watering_can":
			return "Watered" if farm.water(cell) else ""
		"hand":
			if farm.pick_up_scarecrow(cell):
				_give(inv, drops, "scarecrow", 1)
				return "Picked up scarecrow"
			if farm.pick_up_sprinkler(cell):
				_give(inv, drops, "sprinkler", 1)
				return "Picked up sprinkler"
			var h := farm.harvest(cell)
			if h.is_empty():
				return ""
			_give(inv, drops, h.id, h.n)
			return "Harvested " + h.id
		_:
			if tool.ends_with("_seed"):
				if inv.count(tool) < 1:
					return "No seeds"
				var cid := farm.crop_for_seed(tool)
				if cid != "" and farm.soil.has(cell) and farm.soil[cell].crop == "" and not farm.weeds.has(cell) and not farm.in_season(cid, season):
					return "Wrong season for " + cid
				if farm.plant(cell, tool, season):
					inv.remove(tool, 1)
					return "Planted"
	return ""

## Items go to the bag directly, or into `drops` ([{id, n}]) when the caller wants them lying in the world.
static func _give(inv: Inventory, drops, id: String, n: int) -> void:
	if drops == null:
		inv.add(id, n)
	else:
		drops.append({"id": id, "n": n})

static func axe_power(inv: Inventory, axes: Dictionary, tool: String = "axe") -> int:
	## Best axe upgrade in the bag decides chop power (1 = starter axe).
	var best := 1
	for id in axes:
		if String(id).begins_with(tool + "_") and inv.count(id) > 0:
			best = maxi(best, int(axes[id].power))
	return best
