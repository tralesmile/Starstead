class_name MountRig
extends Node2D
## A ridden horse or cow in three layers: the animal behind, the seated rider, then what is in front of the rider
## (their leg, or the animal's head or rump). Origin = the ground under the hooves. Art: tools/gen_mount.py.

const FRAME := 48
const RIDER_CROP := 36        # rows of the walking sheet above the legs
const FOOT_Y := -21.0         # centred 48 px frame with its hooves on the origin
## Species with seated-rider sheets (<species>_ride_*.png). rider_y: a cow's saddle sits a pixel higher.
const SPECIES := {"horse": {"rider_y": -37.0}, "cow": {"rider_y": -38.0}}
const GEAR := ["coat", "armour", "saddle"]   # drawn bottom to top: the saddle lies over both
## The player's walking sheet is swapped for its seated version (leather vest, dark rim) so grass cannot hide the rider.
const WALK_SHEET := "res://assets/sprites/player_hd.png"
const SEAT_SHEET := "res://assets/sprites/rider_seat.png"

var species := "horse"
var _back: Sprite2D
var _rider: Sprite2D
var _front: Sprite2D
var _gear: Array[Sprite2D] = []
var _gear_key := "?"
var _step := 0.0

func _init(kind: String = "horse") -> void:
	species = kind if SPECIES.has(kind) else "horse"
	_back = _sheet("res://assets/sprites/%s_ride_back.png" % species)
	_rider = Sprite2D.new()
	_rider.region_enabled = true
	_front = _sheet("res://assets/sprites/%s_ride_front.png" % species)
	for n in [_back, _rider, _front]:
		add_child(n)

static func _sheet(path: String) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.hframes = 3
	s.vframes = 4
	return s

static func has_art(kind: String) -> bool:
	return SPECIES.has(kind)

static func rider_y(kind: String) -> float:
	return float(SPECIES.get(kind, SPECIES["horse"])["rider_y"])

## Gallop cycle: stretched, passing, gathered, passing. A hop holds the stretch.
static func gallop_col(step: float, moving: bool, airborne: bool) -> int:
	if airborne:
		return 1
	if not moving:
		return 0
	return [1, 0, 2, 0][int(step) % 4]

## The rider sits a little behind the shoulders when seen from the side.
static func seat_offset(facing: int) -> float:
	return 3.0 if facing == PlayerMath.Facing.LEFT else -3.0 if facing == PlayerMath.Facing.RIGHT else 0.0

## Strides per second grow with ground speed.
static func stride_rate(speed: float) -> float:
	return 0.0 if speed < 8.0 else clampf(speed / 18.0, 5.0, 13.0)

func set_rider(tex: Texture2D, tint: Color = Color.WHITE) -> void:
	_rider.texture = seated_texture(tex)
	_rider.self_modulate = tint

static func seated_texture(tex: Texture2D) -> Texture2D:
	return load(SEAT_SHEET) if tex != null and tex.resource_path == WALK_SHEET else tex

func set_coat(tint: Color) -> void:
	_back.self_modulate = tint
	_front.self_modulate = tint

func set_gear(worn: Dictionary) -> void:
	var key := ",".join(GEAR.filter(func(g: String) -> bool: return worn.has(g)))
	if key == _gear_key:
		return
	_gear_key = key
	for g in _gear:
		g.queue_free()
	_gear.clear()
	var at := {"back": _back.get_index(), "front": _front.get_index()}
	for slot in GEAR:
		if not worn.has(slot):
			continue
		for part in ["back", "front"]:
			var path := "res://assets/sprites/%s_ride_%s_%s.png" % [species, slot, part]
			var s := _sheet(path)
			add_child(s)
			at[part] += 1
			move_child(s, at[part])
			if part == "back":
				at["front"] += 1
			_gear.append(s)

func pose(facing: int, speed: float, hop_h: float, delta: float) -> void:
	_step += delta * stride_rate(speed)
	var col := gallop_col(_step, speed >= 8.0, hop_h > 0.5)
	var bob := -1.0 if col == 1 else 0.0
	var frame := facing * 3 + col
	for s in get_children():
		if s != _rider:
			(s as Sprite2D).frame = frame
			(s as Sprite2D).offset = Vector2(0, FOOT_Y - hop_h)
	_rider.region_rect = Rect2(0, facing * FRAME, 32, RIDER_CROP)
	_rider.offset = Vector2(seat_offset(facing), rider_y(species) + bob - hop_h)
