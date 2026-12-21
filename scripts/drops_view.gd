class_name DropsView
extends Node2D
## Items lying in the world: pop out of trees/rocks/crops, bob, fly to you when you are near and go into the bag.
## A full bag leaves the item on the ground.

signal picked(id: String, n: int)

var player: Node2D
var world: Node2D
var drops: Array = []  # {id, n, node, spr, pos, age, phase}
var icons: Dictionary = DataDB.load_json("item_icons")
var tex: Texture2D = load("res://assets/sprites/items.png")
var frames := 19
var claim: Callable   # (id, n, pos) -> pieces something else takes first (the mine cart scooping ore)

func setup(w: Node2D, p: Node2D) -> void:
	world = w
	player = p
	frames = maxi(1, tex.get_width() / 16)

var low_g := false   # set while on the Moon: tosses float

func spawn(id: String, n: int, pos: Vector2, hold: float = 0.0) -> void:
	## hold: extra seconds before anything may pick it up (ore thrown from the cart).
	var parts := DropMath.pieces(n)
	for i in parts.size():
		var node := Node2D.new()
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.hframes = frames
		spr.frame = int(icons.get(id, 0))
		spr.offset = Vector2(0, -6)
		node.add_child(spr)
		var sh := World.make_shadow(10)
		sh.scale = Vector2(0.35, 0.5)
		node.add_child(sh)
		var target := pos + DropMath.scatter(i, parts.size())
		node.position = target
		world.add_child(node)
		drops.append({"id": id, "n": int(parts[i]), "node": node, "spr": spr, "age": 0.0, "hold": hold, "phase": randf() * TAU, "start": pos, "end": target, "dur": DropMath.MOON_POP[0] if low_g else DropMath.POP_TIME, "apex": DropMath.MOON_POP[1] if low_g else 14.0})

func _process(delta: float) -> void:
	var keep: Array = []
	for d in drops:
		var node: Node2D = d["node"]
		d["age"] = float(d["age"]) + delta
		var age: float = d["age"]
		var spr: Sprite2D = d["spr"]
		var dur: float = d["dur"]
		var apex: float = d["apex"]
		if age < dur:
			node.position = (d["start"] as Vector2).lerp(d["end"], age / dur)
		if age < dur + float(d["hold"]):
			spr.offset.y = -6.0 - DropMath.pop_height(age, dur, apex) - DropMath.rebound_height(age, dur, apex) - DropMath.bob(age, float(d["phase"]), dur)
			keep.append(d)
			continue
		if claim.is_valid():
			var took := int(claim.call(d["id"], int(d["n"]), node.position))
			if took >= int(d["n"]):
				node.queue_free()
				continue
			d["n"] = int(d["n"]) - took
		if DropMath.in_magnet(node.position, player.position, age, dur) and GameState.bag.count(d["id"]) >= 0 and _room(d["id"]):
			node.position = DropMath.magnet_step(node.position, player.position, delta)
		spr.offset.y = -6.0 - DropMath.pop_height(age, dur, apex) - DropMath.rebound_height(age, dur, apex) - DropMath.bob(age, float(d["phase"]), dur)
		if age >= dur and DropMath.in_pickup(node.position, player.position) and _room(d["id"]):
			var left := GameState.bag.add(d["id"], int(d["n"]))
			picked.emit(d["id"], int(d["n"]) - left)
			if left <= 0:
				node.queue_free()
				continue
			d["n"] = left
		if age > DropMath.LIFETIME:
			node.queue_free()
			continue
		keep.append(d)
	drops = keep

func _room(id: String) -> bool:
	var probe := GameState.bag
	for s in probe.slots:
		if s == null or (s.id == id and s.n < probe.limit(id)):
			return true
	return false
