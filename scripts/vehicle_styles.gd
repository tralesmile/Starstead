class_name VehicleStyles
extends RefCounted
## Pure per-body-style data: which style a seed gets, its size, how briskly it drives in traffic and how soft its
## springs are. The art is tools/gen_car.py (80 px wide frames, frame_h tall, ground point on row ground_y).
## The player's own driving (VehicleMath) never reads this.

const SEDAN := "sedan"
const ORDER: Array[String] = ["sedan", "pickup", "van", "taxi", "police"]

## half_len: drawn half length (px). accel/brake: traffic px/s^2. cruise: share of the cruise speed.
## soft: spring softness (slower, floatier). lean: how far the body moves on its wheels.
const STATS := {
	"sedan":  {"half_len": 29.0, "accel": 70.0, "brake": 260.0, "cruise": 1.0,  "soft": 1.0,  "lean": 1.0,  "box": Vector2(52, 26), "frame_h": 76, "ground_y": 44, "label_y": -50.0},
	"pickup": {"half_len": 31.0, "accel": 60.0, "brake": 225.0, "cruise": 0.95, "soft": 1.25, "lean": 1.2,  "box": Vector2(56, 26), "frame_h": 90, "ground_y": 56, "label_y": -52.0},
	"van":    {"half_len": 31.0, "accel": 48.0, "brake": 195.0, "cruise": 0.9,  "soft": 1.6,  "lean": 1.45, "box": Vector2(56, 26), "frame_h": 94, "ground_y": 60, "label_y": -58.0},
	"taxi":   {"half_len": 29.0, "accel": 78.0, "brake": 270.0, "cruise": 1.04, "soft": 1.0,  "lean": 1.0,  "box": Vector2(52, 26), "frame_h": 90, "ground_y": 56, "label_y": -52.0},
	"police": {"half_len": 29.0, "accel": 85.0, "brake": 290.0, "cruise": 1.0,  "soft": 0.85, "lean": 0.85, "box": Vector2(52, 26), "frame_h": 90, "ground_y": 56, "label_y": -52.0},
}

## Traffic mix in parts per 1000: [style, cumulative upper bound].
const MIX := [["sedan", 600], ["pickup", 770], ["van", 910], ["taxi", 980], ["police", 1000]]

const TAXI_YELLOW := Color(1.0, 0.8, 0.18)
const POLICE_NAVY := Color(0.22, 0.29, 0.52)
const VAN_WHITE := Color(0.95, 0.95, 0.91)

static func stats(style: String) -> Dictionary:
	return STATS.get(style, STATS[SEDAN])

static func _roll(seed_value: int) -> int:
	## Well-mixed 0..999 from a small serial number (no RNG state, same answer every run).
	var h := (seed_value * 2654435761 + 374761393) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return (h ^ (h >> 16)) % 1000

static func style_for(seed_value: int) -> String:
	## Road traffic: mostly sedans, some pickups and vans, the odd taxi, a rare police car.
	var r := _roll(seed_value)
	for m in MIX:
		if r < int(m[1]):
			return m[0]
	return SEDAN

static func parked_style(seed_value: int) -> String:
	## Kerbside cars (car theft): private vehicles only, no taxis or police cars.
	var r := _roll(seed_value)
	return SEDAN if r < 700 else ("pickup" if r < 860 else "van")

static func body_color(style: String, paint: Color, seed_value: int = 0) -> Color:
	## Taxis and police cars have their own livery; most vans are plain white; the rest keep `paint`.
	if style == "taxi":
		return TAXI_YELLOW
	if style == "police":
		return POLICE_NAVY
	if style == "van" and _roll(seed_value + 977) < 600:
		return VAN_WHITE
	return paint

static func offset(style: String) -> Vector2:
	## Sprite offset that puts the sheet's ground point on the node origin.
	var s := stats(style)
	return Vector2(0.0, float(s["frame_h"]) * 0.5 - float(s["ground_y"]))

## Drawn px above and below the ground point facing north / south (the van's roof stands tall when it faces you).
const UP_N := {"sedan": 40.0, "pickup": 43.0, "van": 43.0, "taxi": 40.0, "police": 40.0}
const UP_S := {"sedan": 40.0, "pickup": 44.0, "van": 56.0, "taxi": 40.0, "police": 40.0}
const DOWN := {"sedan": 27.0, "pickup": 29.0, "van": 29.0, "taxi": 27.0, "police": 27.0}
const PEEK := 4.0   # road showing between two queued bodies

static func queue_extra(heading: float, mine: String, lead: String, gap: float) -> float:
	## How much further back than `gap` a `mine` car stands behind `lead` so neither is drawn over the other.
	## Only north-south lanes: a body's height eats into the gap there, not side on.
	var y := sin(heading)
	if absf(y) < 0.9:
		return 0.0
	var need := float(UP_N.get(mine, 40.0)) + float(DOWN.get(lead, 27.0)) if y < 0.0 else float(UP_S.get(lead, 40.0)) + float(DOWN.get(mine, 27.0))
	return maxf(need + PEEK - gap, 0.0)

static func extra_len(style: String) -> float:
	## How much further this body reaches from its centre than the sedan every gap was tuned for.
	return maxf(float(stats(style)["half_len"]) - float(STATS[SEDAN]["half_len"]), 0.0)
