class_name FarmView
extends Node2D
## Draws tilled soil (autotiled so furrows connect, darker when watered) and crop growth stages.

var dry: Texture2D = load("res://assets/sprites/soil_dry.png")
var wet: Texture2D = load("res://assets/sprites/soil_wet.png")
var turnip: Texture2D = load("res://assets/sprites/crop_turnip.png")
var weed_tex: Texture2D = load("res://assets/sprites/weed.png")
var scarecrow_tex: Texture2D = load("res://assets/sprites/scarecrow.png")
var sprinkler_tex: Texture2D = load("res://assets/sprites/sprinkler.png")
var generic: Texture2D = load("res://assets/sprites/crop_generic.png")

var rain := 0.0        # 0..1, set by Main
var leaf: LeafView     # wind source: a gust rolling over the field bends the crops downwind
var walker: Node2D     # the player: crops bend away when brushed past

var _soaking := {}      # cell -> seconds since a pour started on dry soil there
var soak_hold := -1.0   # QA (--soak-demo): freeze the soak at this age

func soak(cells: Array) -> void:
	for c in cells:
		_soaking[c] = 0.0

func _soak_blots(cell: Vector2i, age: float) -> void:
	## Round dark patches that spread from where each drop lands, until the whole tile has darkened.
	var centre := Vector2(cell) * 32.0 + Vector2(16, 16)
	for i in PourMath.DROPS_PER_CELL:
		var k := PourMath.drop_soak(i, age)
		if k <= 0.0:
			continue
		var at := (centre + PourMath.spread(i)).round()
		var w := roundf(2.0 + 5.0 * k)
		var col := Color(0.13, 0.07, 0.04, 0.5 * (1.0 - PourMath.tile_soak(age)))
		draw_rect(Rect2(at + Vector2(-w * 0.5, -1), Vector2(w, 3)), col)
		draw_rect(Rect2(at + Vector2(-w * 0.5 + 1, -2), Vector2(maxf(w - 2.0, 1.0), 5)), col)

func _ready() -> void:
	z_index = -9

func _process(delta: float) -> void:
	for c in _soaking.keys():
		_soaking[c] = soak_hold if soak_hold >= 0.0 else float(_soaking[c]) + delta
		if float(_soaking[c]) >= PourMath.soak_duration():
			_soaking.erase(c)
	var host := get_parent()   # flowers and tufts give way to tilled soil and built floors (GroundCover)
	if host != null and "world" in host and host.world != null:
		host.world.cover_decor(GameState.farm.soil, GameState.build.placed)
	queue_redraw()

func _draw() -> void:
	var farm: FarmModel = GameState.farm
	var t := Time.get_ticks_msec() * 0.001
	var joins := {}
	for cell in farm.soil:
		joins[cell] = true
	var crops: Array = []
	for cell in farm.soil:
		var s = farm.soil[cell]
		var m := Autotile.mask(joins, cell, [true])
		var soaking: bool = s.watered and _soaking.has(cell)
		var tex: Texture2D = wet if s.watered and not soaking else dry
		var dk := CropMath.rain_darken(rain, s.watered)
		draw_texture_rect_region(tex, Rect2(Vector2(cell) * 32.0, Vector2(32, 32)), Rect2(Autotile.atlas_index(m) * 32, 0, 32, 32), Color(dk, dk, dk * 1.02))
		if soaking:
			var age: float = _soaking[cell]
			draw_texture_rect_region(wet, Rect2(Vector2(cell) * 32.0, Vector2(32, 32)), Rect2(Autotile.atlas_index(m) * 32, 0, 32, 32), Color(dk, dk, dk * 1.02, PourMath.tile_soak(age)))
			_soak_blots(cell, age)
		var pd := CropMath.puddle(cell, rain)
		if bool(pd["on"]):   # rain puddle: pale sky sheen with a lit rim and a ripple ring
			var pc := Vector2(cell) * 32.0 + Vector2(float(pd["x"]), float(pd["y"]))
			var prx := float(pd["rx"])
			var pry := float(pd["ry"])
			var pa := float(pd["a"])
			draw_set_transform(pc, 0.0, Vector2(1.0, pry / prx))
			draw_circle(Vector2.ZERO, prx, Color(0.62, 0.78, 0.9, pa))
			draw_circle(Vector2(-1.0, -1.0), prx * 0.55, Color(0.85, 0.93, 1.0, pa * 0.7))
			var ring := CropMath.puddle_ring(cell, 0, t)
			draw_arc(Vector2.ZERO, prx * float(ring["r"]), 0.0, TAU, 16, Color(0.92, 0.97, 1.0, float(ring["a"]) * 0.8), 1.0)
			draw_set_transform_matrix(Transform2D.IDENTITY)
		if s.watered and not soaking:   # wet soil catches the light: two tiny twinkles per tile
			for gi in 2:
				var g := CropMath.glint(cell, gi, t)
				if float(g["a"]) > 0.05:
					draw_rect(Rect2(Vector2(cell) * 32.0 + Vector2(float(g["x"]), float(g["y"])), Vector2(2, 1)), Color(0.78, 0.88, 0.95, 0.55 * float(g["a"])))
		if bool(s.get("fert", false)) and not bool(s.get("fert_spent", false)):   # fertiliser: pale-green flecks in the furrows
			var o := Vector2(cell) * 32.0
			for i in 7:
				var h: int = (cell.x * 92821 + cell.y * 68917 + i * 7919) & 0xffff
				draw_rect(Rect2(o + Vector2(4 + h % 24, 6 + (h / 24) % 22), Vector2(1, 1)), Color(0.72, 0.86, 0.45, 0.9))
				draw_rect(Rect2(o + Vector2(5 + h % 24, 6 + (h / 24) % 22), Vector2(1, 1)), Color(0.45, 0.6, 0.25, 0.9))
		if s.crop != "":
			crops.append(cell)
	for cell in crops:  # crops drawn after all soil so tall plants overlap the next row
		var s = farm.soil[cell]
		var f := FarmModel.stage(int(s.age), int(farm.crops[s.crop].grow_days))
		var ct: Texture2D = turnip if s.crop == "turnip" else generic
		var mod := Color.WHITE
		if s.crop != "turnip" and f == 4 and farm.crops[s.crop].has("tint"):
			mod = Color(String(farm.crops[s.crop].tint)).lerp(Color.WHITE, 0.25)  # ripe fruit takes the crop's colour
		var foot := Vector2(cell) * 32.0 + Vector2(16, 30)   # shear around the plant's foot so the roots stay put
		draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(CropMath.sway(cell, t, f) + (CropMath.gust_lean(leaf.clock, foot, leaf.wind(), f) if leaf != null else 0.0) + (CropMath.brush(foot, walker.position + Vector2(0, 14), f) if walker != null else 0.0), 1), foot))
		draw_texture_rect_region(ct, Rect2(Vector2(-16, -28), Vector2(32, 32)), Rect2(f * 32, 0, 32, 32), mod)
		draw_set_transform_matrix(Transform2D.IDENTITY)
		if walker != null and "velocity" in walker:
			for lf in CropMath.rustle(foot, walker.position + Vector2(0, 14), f, (walker.velocity as Vector2).length(), t, cell.x * 7 + cell.y):
				draw_rect(Rect2(foot + Vector2(float(lf["x"]), float(lf["y"])), Vector2(2, 1)), Color(0.45, 0.72, 0.28, float(lf["a"])))
	for cell in farm.weeds:
		draw_texture_rect_region(weed_tex, Rect2(Vector2(cell) * 32.0, Vector2(32, 32)), Rect2(0, 0, 32, 32))
	for cell in farm.scarecrows:
		var sway := sin(Time.get_ticks_msec() * 0.0015 + float(cell.x)) * 1.0
		draw_texture_rect(scarecrow_tex, Rect2(Vector2(cell) * 32.0 + Vector2(sway, -16), Vector2(32, 48)), false)
	for cell in farm.sprinklers:
		draw_texture_rect_region(sprinkler_tex, Rect2(Vector2(cell) * 32.0, Vector2(32, 32)), Rect2(0, 0, 32, 32))
