class_name AnimalView
extends Node2D
## Wild chickens and a horse roam near the start. Feed turnips (E) to build trust and tame them;
## tamed animals follow you, lay eggs / give milk each day, and the horse can be ridden.

signal hopped
signal landed
signal message(msg: String)

const LOOK := {   # y: how far the sprite is lifted; mouth: where breath steams, facing right (default by size)
	"chicken": {"y": 8, "shadow": 14},
	"horse": {"y": 22, "shadow": 28, "mouth": Vector2(20, -24)},
	"cow": {"y": 22, "shadow": 28, "mouth": Vector2(20, -20)},
	"sheep": {"y": 9, "shadow": 18},
	"goat": {"y": 9, "shadow": 18},
	"deer": {"y": 12, "shadow": 24},
	"rabbit": {"y": 6, "shadow": 10},
	"boar": {"y": 9, "shadow": 20},
}
## Wild herd the land keeps topped up (hunted ones return over the days). id -> [count, min radius, max radius] in tiles.
const WILD := {
	"chicken": [4, 4, 14], "horse": [1, 6, 14], "cow": [2, 6, 16], "sheep": [3, 6, 16], "goat": [3, 8, 26],
	"deer": [5, 10, 28], "rabbit": [7, 5, 22], "boar": [2, 14, 30],
}
const FEED_ITEM := "turnip"   # default treat; grazers also eat hay (feed_for)

func feed_for(id: String) -> String:
	## The item this animal would be fed now: hay first for grazers when the bag has some, else turnips.
	var feeds: Array = model.animals.get(id, {}).get("feed", [FEED_ITEM])
	for f in feeds:
		if GameState.bag.count(String(f)) > 0:
			return String(f)
	return FEED_ITEM
var world: Node2D
var player: Player
var gen: WorldGen
var model := AnimalModel.new(DataDB.load_json("animals"))
var critters: Array = []  # {st, node, sprite, wild, prog, target, t, frames, cols}
var riding = null
var keep_out := Rect2()  # the rocket pad once its site is open (AnimalModel.pad_zone)
var car: Node2D          # set by main: animals scatter from it (AnimalDodge)
var scares: Dictionary = {}   # species id -> dodges started (QA)
var feathers_shed := 0
var mount_stamina := 1.0
var mount_winded := false
var hop_t := -1.0          # seconds into a hop (HopMath), -1 = rested
var _stumble_t := 0.0
var rig: MountRig          # the seated-rider art (horse and cow)
var stamina_bar: ColorRect
var stamina_back: ColorRect
var heart: Sprite2D

func setup(w: Node2D, p: Player, g: WorldGen) -> void:
	world = w
	player = p
	gen = g
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for st in GameState.animals:
		_spawn(String(st["id"]), _free_spot(rng, 2, 5), st)
	for id in WILD:
		for i in int(WILD[id][0]):
			_spawn(id, _free_spot(rng, int(WILD[id][1]), int(WILD[id][2])), null)

var extra_solid: Dictionary = {}   # cell -> true: the village paddock fence (TownView) pens animals too

func _land(c: Vector2i) -> bool:
	if extra_solid.has(c):
		return false
	if GameState.build.placed.has(c) and GameState.build.defs[GameState.build.placed[c]].solid:
		return false  # fences and walls pen animals in
	return gen.sdf_at(c.x, c.y) >= 2.0 and not (c in gen.trees) and not (c in gen.rocks) and not (c in gen.bushes) and not GameState.nodes.is_solid(c)

func _free_spot(rng: RandomNumberGenerator, rmin: int, rmax: int) -> Vector2:
	var pc := Vector2i(floori(player.position.x / 32.0), floori(player.position.y / 32.0))
	for i in 160:   # second half searches a wider ring (from inside Port Halden the nearest meadow is far)
		var r := rmax if i < 80 else rmax * 3
		var c := pc + Vector2i(rng.randi_range(-r, r), rng.randi_range(-r, r))
		if maxi(absi(c.x - pc.x), absi(c.y - pc.y)) >= rmin and _land(c) and AnimalModel.wild_ok(c) and not AnimalModel.in_zone((Vector2(c) + Vector2(0.5, 0.6)) * 32.0, _open_zone()):
			return (Vector2(c) + Vector2(0.5, 0.6)) * 32.0
	return player.position + Vector2(48, 0)

func _open_zone() -> Rect2:
	return AnimalModel.pad_zone() if ShipModel.site_open(GameState.story.done) else Rect2()

func _spawn(id: String, pos: Vector2, st) -> void:
	var node := Node2D.new()
	var s := Sprite2D.new()
	var look: Dictionary = LOOK.get(id, LOOK["chicken"])
	s.texture = load("res://assets/sprites/%s.png" % (id if LOOK.has(id) else "chicken"))
	s.hframes = 2
	s.offset = Vector2(0, -float(look.y))
	node.add_child(s)
	var sh := World.make_shadow(float(look.shadow))
	sh.scale = Vector2(float(look.shadow) / 32.0, 0.7)
	node.add_child(sh)
	node.position = pos
	world.add_child(node)
	var wild: bool = st == null
	if not wild and not st.has("gear"):
		st["gear"] = {}
	critters.append({"st": st if st != null else {}, "id": id, "node": node, "sprite": s, "wild": wild, "prog": model.new_approach(id),
		"target": pos, "t": randf() * 3.0, "step": 0.0, "hp": HuntModel.hp_for(model.animals, id), "rage": 0.0, "charge": BoarCharge.new_state()})
	if not wild:
		_dress(critters[-1])

func near(pos: Vector2, radius: float = 36.0) -> Dictionary:
	var best := {}
	var bd := radius
	for c in critters:
		if c == riding:
			continue
		var d: float = (c["node"] as Node2D).position.distance_to(pos)
		if d < bd:
			bd = d
			best = c
	return best

func prompt_for(c: Dictionary) -> String:
	if c.is_empty():
		return ""
	var nm := String(model.animals[c["id"]]["name"])
	if c["wild"] and not HuntModel.tameable(model.animals, c["id"]):
		return "Hunt %s: bow, club or bare hands" % nm
	if c["wild"]:
		return KeyBinds.fill("{interact}: Feed %s (%s) trust %d%%" % [nm, feed_for(c["id"]), int(100.0 * float(c["prog"]["trust"]) / model.trust_max())])
	if model.is_rideable(c["st"]):
		return KeyBinds.fill("{interact}: Ride %s" % nm)
	return KeyBinds.fill("{interact}: Stay/follow %s" % nm if model.is_fed(c["st"]) else "{interact}: Feed %s" % nm)

func interact(c: Dictionary) -> void:
	if c.is_empty():
		return
	var nm := String(model.animals[c["id"]]["name"])
	if c["wild"]:
		if not HuntModel.tameable(model.animals, c["id"]):
			message.emit("%s is too wild to tame - hunt it (bow, club or fists)" % nm)
			return
		var fi := feed_for(c["id"])
		if GameState.bag.count(fi) < 1:
			message.emit("%s wants %s" % [nm, " or ".join(model.animals[c["id"]].get("feed", [FEED_ITEM]))])
			return
		GameState.bag.remove(fi, 1)
		model.feed_wild(c["prog"], fi)
		_pop_heart(c["node"])
		if model.is_tamed(c["prog"]):
			c["st"] = model.tame(c["prog"])
			c["wild"] = false
			GameState.animals.append(c["st"])
			message.emit("%s is tamed!" % nm)
		else:
			message.emit("%s trusts you more" % nm)
	elif model.is_rideable(c["st"]):
		_mount(c)
	elif GameState.bag.count(feed_for(c["id"])) > 0 and model.feed(c["st"], feed_for(c["id"])):
		GameState.bag.remove(feed_for(c["id"]), 1)
		_pop_heart(c["node"])
		c["st"]["bond"] = mini(AnimalModel.BOND_MAX, model.bond(c["st"]) + AnimalModel.FEED_GAIN)
		message.emit("%s is fed" % nm)
	elif model.pet(c["st"], GameState.clock.day):
		_pop_heart(c["node"])
		message.emit("You pet %s: %s (bond %d)" % [nm, model.bond_tier(c["st"]), model.bond(c["st"])])
	else:
		var st: Dictionary = c["st"]
		var stay := not bool(st.get("stay", false))
		st["stay"] = stay
		st["hx"] = (c["node"] as Node2D).position.x
		st["hy"] = (c["node"] as Node2D).position.y
		message.emit("%s stays here (fence them in for a pen)" % nm if stay else "%s follows you again" % nm)

func _mount(c: Dictionary) -> void:
	riding = c
	player.speed_mult = AnimalModel.ride_mult(model.ride_speed(c["st"]))
	mount_stamina = 1.0
	mount_winded = false
	if MountRig.has_art(c["id"]):
		rig = MountRig.new(c["id"])
		rig.set_rider(player.sprite.texture)
		(c["node"] as Node2D).add_child(rig)
		(c["sprite"] as Sprite2D).visible = false
		player.sprite.visible = false
	message.emit(KeyBinds.fill("Riding %s - {interact} to dismount" % model.animals[c["id"]]["name"]))

func dismount() -> void:
	if riding == null:
		return
	if rig != null:
		rig.queue_free()
		rig = null
		(riding["sprite"] as Sprite2D).visible = true
		player.sprite.visible = true
	riding["node"].position = player.position + Vector2(24, 0)
	riding = null
	_ground()
	player.speed_mult = 1.0
	if stamina_back != null:
		stamina_back.visible = false

func _ground() -> void:
	hop_t = -1.0
	_stumble_t = 0.0
	player.hop_h = 0.0
	player.air_lock = Vector2.ZERO

## Space while riding: take off along the way you are going.
func hop() -> bool:
	if riding == null or not HopMath.ready(hop_t) or player.held_still:
		return false
	hop_t = 0.0
	var v := player.velocity
	player.air_lock = v.normalized() if v.length() > 20.0 else Vector2.ZERO
	hopped.emit()
	return true

func rest_mount() -> void:
	mount_stamina = 1.0
	mount_winded = false
	_ground()

func full_ride_mult() -> float:
	return 1.0 if riding == null else AnimalModel.ride_mult(model.ride_speed(riding["st"]))

func clean_jump() -> void:
	mount_stamina = minf(mount_stamina + CrossCountry.CLEAN_STAMINA, 1.0)

func stumble_mount() -> void:
	_stumble_t = CrossCountry.STUMBLE_TIME
	mount_stamina = maxf(mount_stamina - CrossCountry.STUMBLE_STAMINA, 0.0)
	player.move_v *= CrossCountry.STUMBLE_MULT

func _step_hop(delta: float) -> void:
	var was := HopMath.airborne(hop_t)
	hop_t = HopMath.step(hop_t, delta)
	player.hop_h = HopMath.height(hop_t)
	if was and not HopMath.airborne(hop_t):
		player.air_lock = Vector2.ZERO
		player.squash_left = 0.14
		landed.emit()
	if _stumble_t > 0.0:
		_stumble_t = maxf(_stumble_t - delta, 0.0)
		player.speed_mult *= CrossCountry.STUMBLE_MULT

func hunt(origin: Vector2, face: Vector2, weapon: Dictionary) -> int:
	## A weapon swing at wild animals in the cone. Returns how many were hit; kills drop meat, hides, feathers.
	var hits := 0
	for c in critters.duplicate():
		if not c["wild"] or not HuntModel.huntable(model.animals, c["id"]):
			continue
		var node: Node2D = c["node"]
		var body := node.position + Vector2(0, -6)
		if not WeaponMath.strikes(weapon, origin, face, body):
			continue
		hits += 1
		HitSparkFx.spawn(node.get_parent(), TelegraphMath.contact_point(origin, node.position + Vector2(0, -8), 8.0), "flesh", bool(weapon.get("finisher", false)))
		if WeaponMath.at_tip(weapon, origin, face, body):
			WeaponFx.tip_star(node.get_parent(), node.position + Vector2(0, -10))
		_wound(c, float(weapon["dmg"]) * WeaponMath.damage_scale(weapon, origin, face, body), origin, float(weapon["force"]))
	return hits

func shot(from: Vector2, to: Vector2, damage: float, perfect: bool = false, power: float = 1.0) -> bool:
	## An arrow's path this step: the first wild animal it passes through takes the hit.
	for c in critters:
		if not c["wild"] or not HuntModel.huntable(model.animals, c["id"]):
			continue
		var node: Node2D = c["node"]
		if not BowMath.hits(from, to, node.position + Vector2(0, -6)) and not BowMath.hits(from, to, node.position):
			continue
		HitSparkFx.spawn(node.get_parent(), BowMath.spark_point(to - from, node.position + Vector2(0, -8)), "flesh", perfect).stick_to(node)
		var weight := float(model.animals[c["id"]].get("weight", HitMath.REF_WEIGHT))
		c["push"] = {"dir": (to - from).normalized(), "dist": HitMath.arrow_push(power, weight), "t": 0.0}
		_wound(c, damage, from, 0.0)
		return true
	return false

func _wound(c: Dictionary, damage: float, from: Vector2, force: float) -> void:
	var node: Node2D = c["node"]
	c["hp"] = CombatModel.hit(float(c["hp"]), damage)
	c.erase("dodge")   # a hit interrupts a leap from the car
	node.position += HitMath.knockback(from, node.position, force) * 0.5
	var spr: Sprite2D = c["sprite"]
	spr.modulate = Color(1.6, 0.7, 0.7)
	get_tree().create_timer(0.12).timeout.connect(func(): if is_instance_valid(spr): spr.modulate = Color.WHITE)
	if CombatModel.is_down(float(c["hp"])):
		_kill(c)
		return
	if HuntModel.fights_back(model.animals, c["id"]):
		c["rage"] = 6.0
	else:
		c["spooked"] = 3.0   # wounded game bolts even from a distant archer

func _kill(c: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var drops := HuntModel.roll_drops(model.animals, c["id"], rng)
	var parts := []
	for item in drops:
		GameState.bag.add(item, int(drops[item]))
		parts.append("%d %s" % [int(drops[item]), String(item).replace("_", " ")])
	var law := GameState.ranger.on_kill(c["id"], GameState.clock.day)
	var note := String(law["msg"])
	if law["fine_due"]:
		var fine := RangerModel.fine_amount(GameState.money)
		GameState.money -= fine
		var taken := GameState.bag.count("hide")
		GameState.bag.remove("hide", taken)
		GameState.bump("ranger_fines")
		note = "A ranger catches you: $%d fine%s" % [fine, ", %d hides seized" % taken if taken > 0 else ""]
	if not law["legal"]:
		GameState.rep_honest = maxi(0, GameState.rep_honest - 1)
	message.emit("Hunted %s: %s%s" % [String(model.animals[c["id"]]["name"]).to_lower(), ", ".join(parts) if parts.size() > 0 else "nothing useful", ("\n" + note) if note != "" else ""])
	(c["node"] as Node2D).queue_free()
	critters.erase(c)

func populate_chunk(ch: Vector2i, region_id: String, stream: ChunkStream, day: int) -> void:
	## A streamed chunk brings its region's herd (data/wildlife.json); animals walk the chunk like the homestead ones.
	var want := RegionWildlife.wanted(_wildlife_table(), region_id)
	if want.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = RegionWildlife.chunk_seed(stream.seed_value, ch, day)
	var o := ChunkGrid.origin_cell(ch)
	for id in want:
		for i in RegionWildlife.room(_streamed_alive(), int(want[id])):
			for tries in 30:
				var c := o + Vector2i(rng.randi_range(2, WorldGen.SIZE - 3), rng.randi_range(2, WorldGen.SIZE - 3))
				if stream.sdf_at(c) >= 2.0 and AnimalModel.wild_ok(c) and not GameState.nodes.is_solid(c):
					var p := (Vector2(c) + Vector2(0.5, 0.6)) * 32.0
					_spawn(String(id), p, null)
					critters[-1]["streamed"] = true
					break

func drop_far(player_px: Vector2) -> void:
	## Streamed wildlife left behind goes away (the herd is rebuilt when the chunk streams in again).
	var chunk_px := float(WorldGen.SIZE * 32)
	for i in range(critters.size() - 1, -1, -1):
		var c: Dictionary = critters[i]
		if c.get("streamed", false) and c != riding and not RegionWildlife.should_keep((c["node"] as Node2D).position.distance_to(player_px), chunk_px):
			(c["node"] as Node2D).queue_free()
			critters.remove_at(i)

func _streamed_alive() -> int:
	var n := 0
	for c in critters:
		if c.get("streamed", false):
			n += 1
	return n

var _wl_table: Dictionary = {}
func _wildlife_table() -> Dictionary:
	if _wl_table.is_empty():
		var t = DataDB.load_json("wildlife")
		_wl_table = t if t is Dictionary else {}
	return _wl_table

func respawn_wild(rng: RandomNumberGenerator) -> void:
	## Overnight the land restocks hunted game, out of sight of the player.
	for id in WILD:
		var have := 0
		for c in critters:
			if c["wild"] and c["id"] == id:
				have += 1
		for i in maxi(0, int(WILD[id][0]) - have):
			_spawn(id, _free_spot(rng, maxi(int(WILD[id][1]), 8), int(WILD[id][2])), null)

func day_tick() -> void:
	var rr := RandomNumberGenerator.new()
	rr.randomize()
	respawn_wild(rr)
	for c in critters:
		if c["wild"]:
			continue
		var salt := critters.find(c)
		var hc := Vector2i(floori(float(c["st"].get("hx", c["node"].position.x)) / 32.0), floori(float(c["st"].get("hy", c["node"].position.y)) / 32.0))
		model.pen_bonus(c["st"], GameState.build.is_enclosed(hc))
		var cold := GameState.clock.season() == 3
		var sheltered: bool = bool(c["st"].get("stay", false)) and GameState.build.is_enclosed(hc)
		if model.shivers(c["st"], cold, sheltered):
			message.emit("%s shivers: a fur coat or a closed pen would help" % model.animals[c["id"]]["name"])
		var out := model.day_tick(c["st"], GameState.clock.day, salt, cold, sheltered)
		for item in out:
			GameState.bag.add(item, int(out[item]))
			message.emit("%s gave %s%s" % [model.animals[c["id"]]["name"], item, (" x%d (a happy one!)" % int(out[item])) if int(out[item]) > 1 else ""])

func _pop_heart(node: Node2D) -> void:
	var h := Sprite2D.new()
	h.texture = load("res://assets/sprites/heart.png")
	var lift := 26.0
	for c in critters:
		if c["node"] == node:
			lift = maxf(lift, 2.0 * float((LOOK.get(c["id"], LOOK["chicken"]) as Dictionary).y) - 8.0)   # clear of tall animals
	h.position = Vector2(0, -lift)
	h.z_index = 10
	node.add_child(h)
	var tw := create_tween()
	tw.tween_property(h, "position:y", -lift - 14.0, 0.8)
	tw.parallel().tween_property(h, "modulate:a", 0.0, 0.8)
	tw.tween_callback(h.queue_free)

func _process(delta: float) -> void:
	keep_out = _open_zone()
	_move_critters(delta)
	for c in critters:
		if not (c.get("layers", []) as Array).is_empty():
			_sync_gear(c)

func _move_critters(delta: float) -> void:
	for c in critters:
		var node: Node2D = c["node"]
		var s: Sprite2D = c["sprite"]
		var before := node.position
		if c == riding:
			node.position = player.position + Vector2(0, 2)
			s.offset.y = -22.0 - player.hop_h
			var dv := player.velocity
			s.flip_h = dv.x < -1.0 if absf(dv.x) > 1.0 else s.flip_h
			c["step"] = c["step"] + delta * (8.0 if dv.length() > 8.0 else 0.0)
			_update_stamina(c, dv.length(), delta)
			_step_hop(delta)
			if rig != null:
				rig.set_gear((c["st"] as Dictionary).get("gear", {}))
				rig.pose(player.facing, dv.length(), player.hop_h, delta)
				player.sprite.visible = false
			s.frame = int(c["step"]) % 2
			continue
		s.offset.y = -float((LOOK.get(c["id"], LOOK["chicken"]) as Dictionary).y)
		if c.has("push"):   # reeling from an arrow: nothing else moves it until the slide ends
			_shove(c, delta)
			continue
		if AnimalModel.in_zone(node.position, keep_out):   # the pad opened under it (or you got off there): walk out
			_leave_zone(c, delta)
			_face_and_step(c, node.position - before, delta)
			continue
		c.erase("exit")
		if _car_scatter(c, delta):
			if BoarCharge.busy(c["charge"]):   # leaping clear of the car breaks off a charge
				BoarCharge.cancel(c["charge"])
				_pose_charge(c)
			continue
		if c["wild"] and (float(c["rage"]) > 0.0 or BoarCharge.busy(c["charge"])):
			_fight(c, delta)
			continue
		var spd := float(model.animals[c["id"]]["wild_speed"])
		var move := Vector2.ZERO
		if c["wild"]:
			var tf := float(c["prog"]["trust"]) / model.trust_max()
			model.decay(c["prog"], delta)
			var dist := node.position.distance_to(player.position)
			var bolting: bool = float(c.get("spooked", 0.0)) > 0.0 or AnimalModel.should_flee(dist, tf, HuntModel.scare_scale(player.sneaking, player.sprinting))
			c["winded"] = AmbientMath.winded_step(float(c.get("winded", 0.0)), bolting, delta)   # run 160: panting after a chase
			if bolting:
				c["spooked"] = maxf(0.0, float(c.get("spooked", 0.0)) - delta)
				move = AnimalModel.flee_dir(node.position, player.position) * spd * 0.8 * delta
			else:
				c["t"] -= delta
				if c["t"] <= 0.0:
					c["t"] = randf_range(1.5, 4.0)
					var a := randf() * TAU
					c["target"] = AnimalModel.keep_out_target(node.position, node.position + Vector2(cos(a), sin(a)) * randf_range(10.0, 50.0), keep_out)
				var d: Vector2 = c["target"] - node.position
				if d.length() > 2.0:
					move = d.normalized() * spd * 0.25 * delta
		elif bool(c["st"].get("stay", false)) and AnimalModel.asleep(GameState.clock.hour(), false):
			move = Vector2.ZERO   # bedded down for the night
		elif bool(c["st"].get("stay", false)):
			var home := Vector2(float(c["st"].get("hx", node.position.x)), float(c["st"].get("hy", node.position.y)))
			if AnimalModel.in_zone(home, keep_out):   # parked on what is now the pad: its spot moves just outside
				home = AnimalModel.exit_point(home, keep_out, _dodge_free(false, false))
				c["st"]["hx"] = home.x
				c["st"]["hy"] = home.y
				c["t"] = 0.0
			c["t"] -= delta
			if c["t"] <= 0.0:
				c["t"] = randf_range(1.5, 4.0)
				c["target"] = AnimalModel.keep_out_target(node.position, AnimalModel.pen_target(home, node.position, randf() * TAU, randf_range(10.0, 40.0)), keep_out)
			var dd2: Vector2 = c["target"] - node.position
			if dd2.length() > 2.0:
				move = dd2.normalized() * spd * 0.25 * delta
		else:
			move = AnimalModel.follow_round(node.position, player.position, spd * 0.9, delta, 44.0 + 14.0 * critters.find(c), keep_out)
		if move.length() > 0.0 and bool(c.get("wild", false)) and not AnimalModel.wild_ok(Vector2i(floori((node.position.x + move.x) / 32.0), floori((node.position.y + move.y) / 32.0))):
			move = Vector2.ZERO   # wild ones turn back at the city edge
			c["t"] = 0.0
		if move.length() > 0.0:
			_walk(c, move)
		_face_and_step(c, node.position - before, delta)

func _face_and_step(c: Dictionary, moved: Vector2, delta: float) -> void:
	var s: Sprite2D = c["sprite"]
	if absf(moved.x) > 0.01:
		s.flip_h = moved.x < 0.0
	if moved.length() > 0.01:
		c["step"] = c["step"] + delta * 8.0
		s.frame = int(c["step"]) % 2
	else:
		s.frame = 0

const LEAVE_PATIENCE := 8.0   # s: still on the pad after this long (walled in) and it is simply moved out

func _leave_zone(c: Dictionary, delta: float) -> void:
	var node: Node2D = c["node"]
	if not c.has("exit"):
		c["exit"] = AnimalModel.exit_point(node.position, keep_out, _dodge_free(bool(c["wild"]), false))
		c["leave_t"] = 0.0
		c.erase("dodge")
		BoarCharge.cancel(c["charge"])
		_pose_charge(c)
	var goal: Vector2 = c["exit"]
	c["leave_t"] = float(c["leave_t"]) + delta
	var pace := maxf(float(model.animals[c["id"]]["wild_speed"]) * 0.5, 30.0)
	_walk(c, node.position.move_toward(goal, pace * delta) - node.position)
	if float(c["leave_t"]) > LEAVE_PATIENCE:
		node.position = goal
	if not AnimalModel.in_zone(node.position, keep_out):
		c.erase("exit")
		c["t"] = 0.0
		c["target"] = node.position

func _shove(c: Dictionary, delta: float) -> void:
	## One frame of the eased arrow push, in short steps that stop at walls, water and the city edge.
	var p: Dictionary = c["push"]
	var was := float(p["t"])
	p["t"] = was + delta
	var move: Vector2 = (p["dir"] as Vector2) * (HitMath.push_offset(float(p["dist"]), float(p["t"])) - HitMath.push_offset(float(p["dist"]), was))
	var free := _dodge_free(bool(c["wild"]))
	var node: Node2D = c["node"]
	var steps := maxi(1, ceili(move.length() / 4.0))
	for i in steps:
		node.position = HitMath.slide(node.position, move / float(steps), free)
	if float(p["t"]) >= HitMath.PUSH_TIME:
		c.erase("push")
		c["t"] = 0.0
		c["target"] = node.position

func _walk(c: Dictionary, move: Vector2) -> void:
	## One ordinary step: slides along walls and water edges.
	var node: Node2D = c["node"]
	var np := node.position + AnimalModel.keep_out_step(node.position, move, keep_out)
	if _land(Vector2i(floori(np.x / 32.0), floori(np.y / 32.0))):
		node.position = np
	elif _land(Vector2i(floori(np.x / 32.0), floori(node.position.y / 32.0))) and (c.has("exit") or not AnimalModel.in_zone(Vector2(np.x, node.position.y), keep_out)):
		node.position.x = np.x
	elif _land(Vector2i(floori(node.position.x / 32.0), floori(np.y / 32.0))) and (c.has("exit") or not AnimalModel.in_zone(Vector2(node.position.x, np.y), keep_out)):
		node.position.y = np.y
	else:
		c["t"] = 0.0

func _fight(c: Dictionary, delta: float) -> void:
	## An angry boar: closes in, winds up, lunges down a locked line, then stands winded (rules: BoarCharge).
	var node: Node2D = c["node"]
	var s: Sprite2D = c["sprite"]
	var st: Dictionary = c["charge"]
	c["rage"] = float(c["rage"]) - delta
	var before := node.position
	var was := int(st["phase"])
	var r := BoarCharge.step(st, delta, node.position, player.position, float(c["rage"]) > 0.0, _dodge_free(true))
	node.position = r["pos"]
	var phase := int(st["phase"])
	var dir: Vector2 = st["dir"]
	if phase == BoarCharge.IDLE and was == BoarCharge.IDLE:
		var to := player.position - node.position
		var move := to.normalized() * minf(float(model.animals[c["id"]]["wild_speed"]) * 0.9 * delta, maxf(0.0, to.length() - BoarCharge.KEEP_OFF))
		if move.length() > 0.0 and AnimalModel.wild_ok(Vector2i(((node.position + move) / 32.0).floor())):
			_walk(c, move)
	if r["paw"]:   # dirt flies out behind the scraping hoof
		PuffFx.spawn(world, node.position - Vector2(signf(dir.x) * 17.0, -1.0), "paw", Vector2(-dir.x, -dir.y * 0.5 - 0.25))
	if r["lunged"] or (was == BoarCharge.CHARGE and phase == BoarCharge.RECOVER):
		PuffFx.spawn(world, node.position + Vector2(0, 1) + dir * (-12.0 if r["lunged"] else 18.0), "skid", -dir if r["lunged"] else dir)
	if r["bumped"]:
		player.shake(1.0, 0.12)
	if r["hit"]:
		var guard := 1.0 if riding == null else AnimalModel.guard_mult(model.gear_total(riding["st"], "defense"))
		GameState.energy.value = maxf(0.0, GameState.energy.value - HuntModel.bite_damage(0.0) * guard)
		HitSparkFx.spawn(world, TelegraphMath.contact_point(node.position + Vector2(0, -8), player.position + Vector2(0, -12), 8.0), "flesh", true)
		player.shake(2.0, 0.18)
		message.emit("The boar gores you!" if guard >= 1.0 else "Your mount's armour takes most of the boar's charge")
	_pose_charge(c)
	var moved := node.position - before
	if phase == BoarCharge.WINDUP or phase == BoarCharge.CHARGE:
		if absf(dir.x) > 0.05:
			s.flip_h = dir.x < 0.0
	elif absf(moved.x) > 0.01:
		s.flip_h = moved.x < 0.0
	if phase == BoarCharge.IDLE and moved.length() > 0.01:
		c["step"] = c["step"] + delta * 8.0
		s.frame = int(c["step"]) % 2

func _pose_charge(c: Dictionary) -> void:
	var node: Node2D = c["node"]
	var s: Sprite2D = c["sprite"]
	var p := BoarCharge.pose(c["charge"])
	var k := BoarCharge.progress(c["charge"])
	TelegraphMark.show_on(node, s, k, 24.0)
	if k < 0.0:
		s.scale = p["scale"]
	s.position = p["shift"]
	s.frame = int(p["frame"])

func _dodge_free(wild: bool, off_pad: bool = true) -> Callable:
	return func(p: Vector2) -> bool:
		var cell := Vector2i(floori(p.x / 32.0), floori(p.y / 32.0))
		return _land(cell) and (not wild or AnimalModel.wild_ok(cell)) and not (off_pad and AnimalModel.in_zone(p, keep_out))

func _car_scatter(c: Dictionary, delta: float) -> bool:
	## Leap, flap or plod out of the way of the player's car. True while the dodge owns this animal's frame.
	if car == null:
		return false
	var node: Node2D = c["node"]
	var s: Sprite2D = c["sprite"]
	var free := _dodge_free(bool(c["wild"]))
	var before := node.position
	var d := AnimalDodge.drive(c, String(c["id"]), node.position, car, free, delta)
	if d["busy"]:
		node.position = d["pos"]
		s.offset.y -= float(d["height"])
		var face: Vector2 = d["face"]
		if absf(face.x) > 0.5:
			s.flip_h = face.x < 0.0
		if float(d["height"]) > 3.0:
			s.frame = 1
		elif node.position.distance_to(before) > 0.2:
			c["step"] = c["step"] + delta * 12.0
			s.frame = int(c["step"]) % 2
		else:
			s.frame = 0
		if d["started"]:
			scares[c["id"]] = int(scares.get(c["id"], 0)) + 1
			c["t"] = 0.0   # pick a fresh wander target afterwards, not the one back across the road
			c["target"] = node.position
		if d["takeoff"]:
			_shed_feathers(node, int(AnimalDodge.profile(c["id"]).get("feathers", 0)))
	if bool(car.get("driving")) and float(d["height"]) < 3.0:
		var pushed := AnimalDodge.shove(node.position, car.position, car.get("heading"), delta, free)
		if pushed != node.position:
			if c.has("dodge"):
				AnimalDodge.nudge(c["dodge"], pushed - node.position)
			node.position = pushed
	return d["busy"]

func _shed_feathers(at: Node2D, count: int) -> void:
	## A few loose feathers left hanging where the bird took off, rocking down slowly.
	for i in count:
		var f := Polygon2D.new()
		f.polygon = PackedVector2Array([Vector2(-3, 0), Vector2(0, -1.3), Vector2(3, 0), Vector2(0, 1.3)])
		f.color = Color(0.97, 0.95, 0.9) if i % 3 != 0 else Color(0.82, 0.62, 0.4)
		f.position = at.position + Vector2(randf_range(-8, 8), randf_range(-2, 2))
		f.z_index = 5
		world.add_child(f)
		var lift := randf_range(10.0, 24.0)
		var sway := randf_range(5.0, 11.0) * (1.0 if i % 2 == 0 else -1.0)
		f.position.y -= 8.0
		var rest := f.position + Vector2(sway, 10.0)
		var tw := f.create_tween()
		tw.tween_property(f, "position", f.position + Vector2(sway * 1.6, -lift), 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(f, "position", rest + Vector2(-sway, -8.0), 0.55).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(f, "rotation", -0.8 * signf(sway), 0.55)
		tw.tween_property(f, "position", rest, 0.55).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(f, "rotation", 0.5 * signf(sway), 0.55)
		tw.tween_property(f, "modulate:a", 0.0, 0.4)
		tw.tween_callback(f.queue_free)
		feathers_shed += 1

func _update_stamina(c: Dictionary, speed: float, delta: float) -> void:
	var full := AnimalModel.ride_mult(model.ride_speed(c["st"]))
	mount_stamina = MountMath.step(mount_stamina, speed, delta)
	var was := mount_winded
	mount_winded = MountMath.winded(mount_stamina, mount_winded)
	player.speed_mult = MountMath.speed_scale(mount_winded, full)
	if mount_winded and not was:
		message.emit("Your mount is winded - rest a moment")
	if stamina_back == null:
		stamina_back = ColorRect.new()
		stamina_back.color = Color(0, 0, 0, 0.6)
		stamina_back.size = Vector2(22, 4)
		stamina_back.position = Vector2(-11, -44)
		stamina_bar = ColorRect.new()
		stamina_bar.position = Vector2(1, 1)
		stamina_back.add_child(stamina_bar)
	if stamina_back.get_parent() != c["node"]:
		if stamina_back.get_parent() != null:
			stamina_back.get_parent().remove_child(stamina_back)
		(c["node"] as Node2D).add_child(stamina_back)
	stamina_back.position.y = -62.0 if rig != null else -44.0   # above the seated rider's head, not across the face
	stamina_back.visible = mount_stamina < 0.995
	stamina_bar.size = Vector2(20.0 * mount_stamina, 2)
	stamina_bar.color = Color(0.9, 0.35, 0.25) if mount_winded else Color(0.4, 0.85, 0.4)

func gear_action() -> void:
	## G near a tamed animal: put on the next gear piece from the bag, or take everything off when nothing fits.
	var c := near(player.position)
	if c.is_empty() or c["wild"]:
		message.emit("Stand next to a tamed animal (G: gear)")
		return
	var st: Dictionary = c["st"]
	var nm := String(model.animals[c["id"]]["name"])
	var have := {}
	for id in model.gear_defs:
		have[id] = GameState.bag.count(id)
	var next := model.next_gear(st, have)
	if next != "":
		GameState.bag.remove(next, 1)
		model.equip(st, next)
		message.emit("%s wears %s" % [nm, next.replace("_", " ")])
	elif not (st["gear"] as Dictionary).is_empty():
		for slot in (st["gear"] as Dictionary).keys():
			GameState.bag.add(model.unequip(st, slot), 1)
		message.emit("%s's gear is back in your bag" % nm)
	else:
		message.emit("No gear to put on %s (saddle, fur coat, armour: buy at the shop)" % nm)
	_dress(c)

const GEAR_LAYERS := ["coat", "armour", "saddle"]   # draw order, bottom to top

func _dress(c: Dictionary) -> void:
	## One overlay sprite per worn piece (tools/gen_gear.py), a child of the animal sprite.
	var base: Sprite2D = c["sprite"]
	for old in c.get("layers", []):
		(old as Sprite2D).queue_free()
	var layers := []
	for slot in GEAR_LAYERS:
		if not (c["st"] as Dictionary).get("gear", {}).has(slot):
			continue
		var path := "res://assets/sprites/gear_%s_%s.png" % [c["id"], slot]
		if not ResourceLoader.exists(path):
			continue
		var l := Sprite2D.new()
		l.texture = load(path)
		l.hframes = base.hframes
		base.add_child(l)
		layers.append(l)
	c["layers"] = layers
	_sync_gear(c)

func _sync_gear(c: Dictionary) -> void:
	var base: Sprite2D = c["sprite"]
	for l in c.get("layers", []):
		(l as Sprite2D).frame = base.frame
		(l as Sprite2D).flip_h = base.flip_h
		(l as Sprite2D).offset = base.offset
