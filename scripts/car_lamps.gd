class_name CarLamps
extends Node2D
## The little lamps on an AI car, drawn over its sprite: red tail lamps (dim at night, bright when braking),
## warm head lamps at night, and amber corner indicators that blink before a lane change (both sides = hazards,
## when the car is stalled after a knock). Child of the rotating car body; it keeps itself upright like CarSprite.
## Lamp spots come from CarLamps.spot (pure: corner of the footprint turned to the heading and lifted to lamp height).

const LIFT := 5.0            # px: lamps sit this high above the ground point
const SQUASH := 0.85         # the ground plane is seen at a slant: depth reads shorter on screen
const BLINK_AMBER := Color(1.0, 0.68, 0.12)
const TAIL_RED := Color(1.0, 0.16, 0.12)
const HEAD_WARM := Color(1.0, 0.95, 0.72)
const REVERSE_WHITE := Color(0.96, 0.98, 1.0)

var style := VehicleStyles.SEDAN
var braking := false
var night := 0.0
var reversing := false        # run 110: white reverse lamps beside the tail lamps (your car only)
var blinker := 0              # -1 left, 1 right, 2 hazards, 0 off
var clock := 0.0

static func spot(style_id: String, heading: float, front: bool, left: bool) -> Vector2:
	## Screen offset (px, from the car's ground point) of one lamp corner.
	var st := VehicleStyles.stats(style_id)
	var half := float(st["half_len"]) * 0.95
	var side := float((st["box"] as Vector2).y) * 0.36
	var local := Vector2(half if front else -half, -side if left else side)
	var r := local.rotated(heading)
	return Vector2(r.x, r.y * SQUASH - LIFT)

static func reverse_spot(style_id: String, heading: float, left: bool) -> Vector2:
	## The reverse lamp: on the rear edge, a third of the way from the tail lamp toward the centre line.
	var tail := spot(style_id, heading, false, left)
	var centre := (spot(style_id, heading, false, true) + spot(style_id, heading, false, false)) * 0.5
	return tail.lerp(centre, 0.4)

static func facing_camera(heading: float, front: bool) -> bool:
	## A lamp end turned away from the viewer (pointing up the screen) is hidden by the roof.
	var dir := Vector2.from_angle(heading) * (1.0 if front else -1.0)
	return dir.y > -0.55

static func visible(heading: float, front: bool, left: bool) -> bool:
	## The end must face the viewer, and a far-side corner only shows when that end faces down the screen
	## (otherwise it would sit on the roof or bonnet).
	if not facing_camera(heading, front):
		return false
	var side := Vector2.from_angle(heading).rotated(-PI * 0.5 if left else PI * 0.5)   # outward normal of that side
	var near := side.y > -0.2
	var dir := Vector2.from_angle(heading) * (1.0 if front else -1.0)
	return near or dir.y > 0.45

const SLOW_TURN := 70.0       # px/s: below this a held steer at a junction blinks that way
const HAZARD_HEALTH := 25.0   # % car health: a badly battered car runs its hazards

static func player_signal(steer: float, speed: float, health: float, driving: bool) -> int:
	## Indicator state for YOUR car: hazards when it is badly damaged, otherwise a blink toward a slow,
	## held turn (pulling out of a junction or a drive), off at speed or when you are not at the wheel.
	if health <= HAZARD_HEALTH:
		return 2
	if not driving or speed > SLOW_TURN or speed < 4.0 or absf(steer) < 0.5:
		return 0
	return -1 if steer < 0.0 else 1

const BEEP_PERIOD := 0.9      # s between reversing beeps on a work van
const BEEP_STYLES := ["van"]   # body styles that carry a reversing beeper
const TICK_NEAR := 70.0       # px: a blinking car this close ticks at full volume (inside your own car: always)
const TICK_FAR := 260.0

static func blink_edge(sig: int, before: float, now: float) -> int:
	## The relay clicks twice per beat: 1 when the lamp comes on, -1 when it goes off, 0 for no change.
	var a := RoadTraffic.blink(sig, before)
	var b := RoadTraffic.blink(sig, now)
	if a == b:
		return 0
	return 1 if b else -1

static func tick_gain(dist: float, own_car: bool) -> float:
	## How loud the indicator tick is: your own car's relay is right in front of you, others fade with distance.
	if own_car:
		return 0.55
	return 0.4 * SfxSynth.distance_gain(dist, TICK_NEAR, TICK_FAR)

var edge := 0                 # blink_edge of the last feed, read by SfxDirector for the tick

func feed(delta: float, is_braking: bool, night_k: float, sig: int) -> void:
	edge = blink_edge(sig, clock, clock + delta)
	clock += delta
	if is_braking != braking or absf(night_k - night) > 0.02 or sig != blinker or sig != 0:
		braking = is_braking
		night = night_k
		blinker = sig
		queue_redraw()

func _process(_delta: float) -> void:
	var p := get_parent() as Node2D
	if p != null:
		rotation = -p.global_rotation
		queue_redraw()   # lamp corners move as the car turns

func _lamp(at: Vector2, col: Color, glow: float, size: float = 2.0) -> void:
	at = at.round()
	if glow > 0.0:
		draw_circle(at, 3.0 + 2.5 * glow, Color(col, 0.3 * glow))
	if size > 2.0:   # indicators get a dark pixel rim so they read on sunlit paint and road too
		draw_rect(Rect2(at - Vector2(size + 2.0, size + 2.0) * 0.5, Vector2(size + 2.0, size + 2.0)), Color(0.16, 0.08, 0.04, 0.9))
	draw_rect(Rect2(at - Vector2(size, size) * 0.5, Vector2(size, size)), col.lightened(0.25) if size > 2.0 else col)

func _draw() -> void:
	var p := get_parent() as Node2D
	if p == null:
		return
	var h := p.global_rotation
	for left: bool in [true, false]:
		var rear_ok := visible(h, false, left)
		var front_ok := visible(h, true, left)
		if rear_ok:
			var tail_glow := 1.0 if braking else (0.45 * night)
			var tc := TAIL_RED if braking or night > 0.05 else TAIL_RED.darkened(0.45)
			_lamp(spot(style, h, false, left), tc, tail_glow)
			if reversing:   # the white reverse lamp sits just inboard of the tail lamp
				var inboard := reverse_spot(style, h, left).round()
				if night > 0.05:   # a cool pool of light on the ground behind the bumper
					var back := Vector2.from_angle(h + PI)
					var behind := spot(style, h, false, left) + Vector2(back.x, back.y * SQUASH) * 18.0 + Vector2(0, LIFT)
					draw_circle(behind.round(), 9.0, Color(REVERSE_WHITE, 0.13 * night))
					draw_circle(behind.round(), 5.0, Color(REVERSE_WHITE, 0.1 * night))
				draw_circle(inboard, 2.5, Color(REVERSE_WHITE, 0.35))
				draw_rect(Rect2(inboard - Vector2(1, 1), Vector2(2, 2)), REVERSE_WHITE)
		if front_ok and night > 0.05:
			_lamp(spot(style, h, true, left), HEAD_WARM, 0.6 * night)
		var on: bool = RoadTraffic.blink(blinker, clock) and (blinker == 2 or (blinker == -1) == left)
		if on:   # indicators wrap round the corners, so a far-side one still shows at the outline
			if facing_camera(h, true):
				_lamp(spot(style, h, true, left) + Vector2(0, 1), BLINK_AMBER, 1.4, 3.0)
			if facing_camera(h, false):
				_lamp(spot(style, h, false, left) + Vector2(0, 1), BLINK_AMBER, 1.4, 3.0)

## Reversing beeper (run 112): has a beep started between `prev` and `now` seconds of continuous reversing? The first
## beep sounds the moment the van starts backing (prev < 0), then one every BEEP_PERIOD. Frame-rate independent:
## the number of beeps over a stretch depends only on its length.
static func beep_due(prev: float, now: float) -> bool:
	if now < 0.0:
		return false
	if prev < 0.0:
		return true
	return floorf(now / BEEP_PERIOD) > floorf(prev / BEEP_PERIOD)

static func has_beeper(style: String) -> bool:
	return style in BEEP_STYLES
