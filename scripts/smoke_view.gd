class_name SmokeView
extends Node2D
## Smoke bombs in the world: throws the clay pot (SmokeMath arc, with its shadow), breaks it into a layered
## pixel smoke cloud, and tells the police which sight lines the clouds cover. All art is drawn in code.

signal message(msg: String)
signal sound(name: String, gain: float, pitch: float)

const ID := "smoke_bomb"
const PUFF_PX := 20           # radius of the pre-painted puff, scaled to size
const TONES := [Color(0.40, 0.40, 0.47), Color(0.61, 0.61, 0.66), Color(0.83, 0.82, 0.82)]

var world: Node2D
var player: Node2D
var weather: Node2D           # WeatherView: rain makes the wind push harder
var pots: Array = []          # {state, node}
var clouds: Array = []        # {origin, age, node}
var cooldown := 0.0
static var _puffs: Array = []

func setup(w: Node2D, p: Node2D, wx: Node2D) -> void:
	world = w
	player = p
	weather = wx

func throw_bomb() -> bool:
	## From the player's hand, the way they face. False when there is nothing to throw yet.
	if cooldown > 0.0:
		return false
	if not GameState.bag.remove(ID, 1):
		message.emit("No smoke bombs - the back-alley dealer sells them")
		return false
	cooldown = SmokeMath.COOLDOWN
	player.held_tool = "hand"
	player.swing()
	var dir := CombatModel.facing_vec(player.facing)
	var n := Node2D.new()
	n.position = player.position + dir * 6.0
	var state := SmokeMath.pot_new(n.position, dir)
	n.draw.connect(_draw_pot.bind(n, state))
	world.add_child(n)
	pots.append({"state": state, "node": n})
	return true

func drift() -> Vector2:
	var rain: float = 0.0 if weather == null else weather.now
	return SmokeMath.wind_drift(rain, PlayerMath.wind_angle(GameState.clock.day))

func circles() -> Array:
	## [{pos, r}] on the ground, for the line-of-sight test.
	var out := []
	var d := drift()
	for c in clouds:
		out.append({"pos": SmokeMath.centre(c["origin"], c["age"], d), "r": SmokeMath.radius(c["age"])})
	return out

func _blocked(at: Vector2) -> bool:
	## Anything solid at this spot: house walls, trees, the shore and deep water all have colliders.
	var q := PhysicsPointQueryParameters2D.new()
	q.position = at
	if player is CollisionObject2D:
		q.exclude = [(player as CollisionObject2D).get_rid()]
	return not world.get_world_2d().direct_space_state.intersect_point(q, 1).is_empty()

func _physics_process(delta: float) -> void:
	for i in range(pots.size() - 1, -1, -1):
		var p: Dictionary = pots[i]
		var s: Dictionary = p["state"]
		var n: Node2D = p["node"]
		var hops := int(s["bounces"])
		var falling := float(s["vz"])
		SmokeMath.pot_step(s, delta, _blocked)
		if int(s["bounces"]) > hops:
			sound.emit("mine", 0.5 * SmokeMath.clink_gain(falling), 1.7)   # fired clay on stone
		n.position = s["pos"]
		n.queue_redraw()
		if s["done"]:
			burst(s["pos"])
			n.queue_free()
			pots.remove_at(i)

func burst(at: Vector2) -> void:
	sound.emit("splash", 0.9, 0.55)   # a low, soft whump as the pot breaks open
	var n := Node2D.new()
	n.position = at
	n.z_index = 12   # smoke hangs in front of people, roofs and treetops
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var cloud := {"origin": at, "age": 0.0, "node": n}
	n.draw.connect(_draw_cloud.bind(n, cloud))
	world.add_child(n)
	clouds.append(cloud)

func _process(delta: float) -> void:
	cooldown = maxf(cooldown - delta, 0.0)
	var d := drift()
	for i in range(clouds.size() - 1, -1, -1):
		var c: Dictionary = clouds[i]
		c["age"] = float(c["age"]) + delta
		var n: Node2D = c["node"]
		if float(c["age"]) >= SmokeMath.LIFE:
			n.queue_free()
			clouds.remove_at(i)
			continue
		n.position = SmokeMath.centre(c["origin"], c["age"], d).round()
		n.queue_redraw()

func _draw_pot(n: Node2D, s: Dictionary) -> void:
	var z := float(s["z"])
	var k := clampf(1.0 - z / 90.0, 0.35, 1.0)
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.45))
	n.draw_circle(Vector2.ZERO, 7.0 * k, Color(0.05, 0.05, 0.1, 0.55 * k))
	var at := Vector2(0, -z - 5.0).round()
	n.draw_set_transform(at, (s["pos"] as Vector2).distance_to(player.position) * 0.07, Vector2.ONE)
	n.draw_circle(Vector2.ZERO, 5.5, Color(0.13, 0.08, 0.04))          # outline
	n.draw_circle(Vector2.ZERO, 4.3, Color(0.38, 0.27, 0.24))          # dark clay belly
	n.draw_rect(Rect2(-4, -1, 8, 2), Color(0.76, 0.62, 0.36))          # twine band
	n.draw_rect(Rect2(-3, -3, 2, 2), Color(0.66, 0.51, 0.42))          # top-left light
	n.draw_rect(Rect2(-2, -8, 4, 4), Color(0.13, 0.08, 0.04))
	n.draw_rect(Rect2(-1, -7, 2, 3), Color(0.62, 0.44, 0.24))          # cork
	n.draw_line(Vector2(0, -8), Vector2(3, -11), Color(0.2, 0.14, 0.08), 1.0)
	n.draw_rect(Rect2(2, -13, 3, 3), Color(1.0, 0.72, 0.2))            # lit fuse
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

static func puff_textures() -> Array:
	## Three white pixel blobs (one per tone): solid heart, lit top-left, dithered soft rim.
	if not _puffs.is_empty():
		return _puffs
	for tone in 3:
		var size := PUFF_PX * 2
		var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
		for y in size:
			for x in size:
				var p := Vector2(x + 0.5 - PUFF_PX, y + 0.5 - PUFF_PX)
				var lump := 1.0 + 0.09 * sin(p.angle() * 5.0 + tone * 2.0) + 0.05 * sin(p.angle() * 9.0)
				var d := p.length() / (PUFF_PX * 0.9 * lump)
				if d > 1.0 or (d > 0.86 and (x + y) % 2 == 0):
					continue
				var col: Color = TONES[tone]
				# a lit crescent along the top-left and a shaded one underneath keep the lumps readable when stacked
				var under := (p + Vector2(3, 5)).length() / PUFF_PX
				var over := (p - Vector2(4, 6)).length() / PUFF_PX
				if under > 0.82:
					col = col.darkened(0.16)
				elif under > 0.72 and (x + y) % 2 == 0:
					col = col.darkened(0.16)
				elif over > 0.86:
					col = col.lightened(0.28)
				col.a = 1.0 if d < 0.74 else (0.72 if d < 0.86 else 0.5)
				img.set_pixel(x, y, col)
		_puffs.append(ImageTexture.create_from_image(img))
	return _puffs

func _draw_cloud(n: Node2D, c: Dictionary) -> void:
	var age := float(c["age"])
	var r := SmokeMath.radius(age)
	var a := SmokeMath.density(age)
	var tex := puff_textures()
	# haze on the ground under the cloud
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))
	n.draw_circle(Vector2.ZERO, r * 0.95, Color(0.2, 0.2, 0.28, 0.25 * a))
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for i in 27:
		var q := SmokeMath.puff(i, age)
		var size: float = float(q["size"]) * r * (1.0 + 0.5 * (1.0 - a) if age > SmokeMath.FADE_AT else 1.0)
		var at: Vector2 = (q["off"] as Vector2) * r + Vector2(0, -18.0 * r / SmokeMath.RADIUS)
		var tone := int(q["tone"])
		n.draw_texture_rect(tex[tone], Rect2((at - Vector2(size, size)).round(), (Vector2(size, size) * 2.0).round()), false, Color(1, 1, 1, a * [0.74, 0.76, 0.78][tone]))
