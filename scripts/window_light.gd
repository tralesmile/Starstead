class_name WindowLight
extends RefCounted
## Pure shape and colour of the light a window throws on the floor: it slants with the sun, turns gold at
## dawn and dusk, thins under rain clouds and becomes pale moonlight at night.

const NOON := 12.5

## {color, alpha, slant (px the far end is shifted east), length (px down the floor)}
static func patch(hour: float, rain: float) -> Dictionary:
	var h := fposmod(hour, 24.0)
	var clear := 1.0 - 0.75 * clampf(rain, 0.0, 1.0)
	var rise := smoothstep(5.0, 7.0, h) * (1.0 - smoothstep(18.5, 20.5, h))
	var low := clampf(absf(h - NOON) / 6.5, 0.0, 1.0)   # 0 high sun, 1 on the horizon
	var sun := Color(1.0, 0.95, 0.76).lerp(Color(1.0, 0.62, 0.28), low * low)
	var moon := Color(0.5, 0.66, 1.0)
	return {
		"color": moon.lerp(sun, rise),
		"alpha": lerpf(0.09, 0.2 + 0.06 * low, rise) * clear,
		# morning sun in the east throws the light west; evening light falls east
		"slant": lerpf(18.0, clampf((h - NOON) * 11.0, -62.0, 62.0), rise),
		"length": lerpf(74.0, 62.0 + 66.0 * low, rise),
	}

## Floor polygon below a window whose sill centre is at `sill` (floor top edge), cut off at the room's walls.
static func polygon(sill: Vector2, p: Dictionary, left: float, right: float, bottom: float) -> PackedVector2Array:
	var length := minf(float(p["length"]), bottom - sill.y)
	var s := float(p["slant"]) * length / float(p["length"])
	var out := PackedVector2Array()
	for v in [sill + Vector2(-11, 3), sill + Vector2(11, 3), sill + Vector2(14 + s, length), sill + Vector2(-14 + s, length)]:
		out.append(Vector2(clampf(v.x, left, right), v.y))
	return out

## Where the camera looks inside a room `rows` tall (px below the floor's top edge): up at the back wall and its
## windows while you are in the room, easing down as you near the doorway.
static func look_y(feet_y: float, rows: int) -> float:
	var top := 42.0                       # shows the whole wall (view is 180 px tall, wall 48)
	var bottom := rows * 32.0 - 74.0      # shows the doorway
	if bottom <= top:
		return (top + bottom) * 0.5
	return lerpf(top, bottom, smoothstep(rows * 32.0 - 100.0, rows * 32.0 - 24.0, feet_y))
