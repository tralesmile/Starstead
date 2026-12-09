class_name NameTagMath
extends RefCounted
## Pure layout of the townsfolk's name tags: they fade with distance, the nearest person wins the space,
## and a tag that would cover another climbs above it (or stays hidden in a real crowd).

const FULL := 70.0     # px from you: fully shown
const GONE := 140.0    # px from you: not shown
const CLOSE := 46.0    # px: only the person this close shows what they are up to
const GAP := 1.0
const CLIMB := 2       # how many rows a tag may climb before it gives up

static func alpha(dist: float) -> float:
	return clampf((GONE - dist) / (GONE - FULL), 0.0, 1.0)

## items: [{anchor: Vector2 (bottom centre), size: Vector2, dist: float, shout: bool}] ->
## [{rect: Rect2, alpha: float}] in the same order. A shout is always fully shown and placed first.
static func layout(items: Array) -> Array:
	var order: Array = range(items.size())
	order.sort_custom(func(a: int, b: int) -> bool:
		var sa: bool = items[a].get("shout", false)
		var sb: bool = items[b].get("shout", false)
		if sa != sb:
			return sa
		return items[a]["dist"] < items[b]["dist"] if items[a]["dist"] != items[b]["dist"] else a < b)
	var out: Array = []
	out.resize(items.size())
	var taken: Array[Rect2] = []
	for i in order:
		var it: Dictionary = items[i]
		var size: Vector2 = it["size"]
		var base := Rect2((it["anchor"] as Vector2) - Vector2(size.x * 0.5, size.y), size)
		var a := 1.0 if it.get("shout", false) else alpha(it["dist"])
		var rect := base
		var free := false
		if a > 0.0:
			for row in CLIMB + 1:
				rect = Rect2(base.position - Vector2(0, row * (size.y + GAP)), size)
				if not taken.any(func(r: Rect2) -> bool: return r.intersects(rect)):
					free = true
					break
		if free:
			taken.append(rect)
		out[i] = {"rect": rect, "alpha": a if free else 0.0}
	return out
