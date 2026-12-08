class_name ShoreReflection
extends Sprite2D
## The upside-down image of a tree, rock or bush in the water below it (assets/shaders/reflection.gdshader).
## It is a child of its prop body: hidden or freed with it, and wearing the same seasonal colour.

const ALPHA := 0.48
const REACH := 2          # cells of bank a reflection can still reach across

var source_sprite: Sprite2D

## Rows south of the prop at which water starts, or 0 when it is too far inland to be mirrored.
static func water_row(gen: WorldGen, local: Vector2i) -> int:
	for d in range(1, REACH + 1):
		if gen.sdf_at(local.x, local.y + d) < -0.25:
			return d
	return 0

static func make(src_body: Node2D, src: Sprite2D, ground: ShaderMaterial, phase: float) -> ShoreReflection:
	var r := ShoreReflection.new()
	r.source_sprite = src
	r.texture = src.texture
	r.flip_v = true
	r.offset = Vector2(src.offset.x, -src.offset.y - 2.0)
	r.z_index = -7
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/reflection.gdshader")
	for p in ["data", "data_size", "data_pad", "origin_tiles"]:
		var v: Variant = ground.get_shader_parameter(p)
		if v != null:
			m.set_shader_parameter(p, v)
	m.set_shader_parameter("foot_y", src_body.position.y)
	m.set_shader_parameter("phase", phase)
	r.material = m
	r.follow()
	return r

func follow() -> void:
	if not is_instance_valid(source_sprite):
		visible = false
		return
	var c := source_sprite.modulate
	modulate = Color(c.r, c.g, c.b, ALPHA)

func _process(_delta: float) -> void:
	follow()
