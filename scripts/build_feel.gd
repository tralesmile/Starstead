class_name BuildFeel
extends RefCounted
## Pure feel of laying pieces: which ones can be dragged out in a line, the cells a drag covers, and the short
## drop and squash a new piece makes as it lands.

const DRAGGABLE := ["floor", "wall", "fence", "roof", "court_floor", "turf", "ring_mat"]
const DROP_H := 11.0      # px it falls from
const FALL := 0.12        # s to hit the ground
const SETTLE := 0.16      # s of squash after landing
const SQUASH := 0.14

## Pitch of the landing thud for a piece that costs `cost`: stone and metal ring lower than timber.
const THUD_WOOD := 1.05
const THUD_STONE := 0.72

static func thud_pitch(cost: Dictionary) -> float:
	var hard := int(cost.get("stone", 0)) + 3 * (int(cost.get("iron_bar", 0)) + int(cost.get("copper_bar", 0)))
	return THUD_STONE if hard > 0 and hard >= int(cost.get("wood", 0)) else THUD_WOOD

## The cells from just after `from` up to `to`, stepping one side at a time so walls and fences stay joined.
static func line(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var c := from
	while c != to and out.size() < 12:
		var d := to - c
		if absi(d.x) >= absi(d.y):
			c.x += signi(d.x)
		else:
			c.y += signi(d.y)
		out.append(c)
	return out

## Pose of a piece `t` seconds after it was set down: {"lift" px above its place, "scale", "done"}.
## Gravity on the way down (lift falls with t squared), then one squash that springs back.
static func drop(t: float) -> Dictionary:
	if t < FALL:
		var u := maxf(t, 0.0) / FALL
		return {"lift": DROP_H * (1.0 - u * u), "scale": Vector2(1.0, 1.0), "done": false}
	var k := (t - FALL) / SETTLE
	if k >= 1.0:
		return {"lift": 0.0, "scale": Vector2.ONE, "done": true}
	var a := SQUASH * sin(k * PI) * (1.0 - k * 0.5)
	return {"lift": 0.0, "scale": Vector2(1.0 + a * 0.6, 1.0 - a), "done": false}
