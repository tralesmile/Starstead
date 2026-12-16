class_name TrafficMath
extends RefCounted
## Pure rules for what the AI cars sound like as they pass: loudness by distance, engine pitch by speed with a
## Doppler shift, and which few cars get a voice. Also when their wheels throw puddle spray.

const HEAR := 340.0          # px: silent beyond this (a little past half the 640 px view)
const FULL := 60.0           # px: no louder closer than this
const VOICES := 3            # nearest cars that sound at once
const SOUND_SPEED := 900.0   # px/s, stylised so a 150 px/s pass bends the note by about a sixth
const BEND_MAX := 0.25
const IDLE_PITCH := 0.75

static func level(dist: float, speed: float) -> float:
	## 0..1: squared falloff from FULL to HEAR; an idling car murmurs, a fast one roars.
	var near := 1.0 - clampf((dist - FULL) / (HEAR - FULL), 0.0, 1.0)
	return near * near * clampf(0.35 + absf(speed) / 220.0, 0.0, 1.0)

static func volume_db(lv: float) -> float:
	## Quieter than your own engine (EngineMath tops out at -11 dB).
	if lv <= 0.01:
		return EngineMath.SILENT_DB
	return linear_to_db(clampf(lv, 0.0, 1.0)) - 15.0

static func doppler(to_listener: Vector2, car_vel: Vector2, ear_vel: Vector2) -> float:
	## Pitch factor: above 1 while the two close on each other, below 1 once they part.
	if to_listener.length_squared() < 1.0:
		return 1.0
	var n := to_listener.normalized()
	var f := (SOUND_SPEED + ear_vel.dot(-n)) / maxf(SOUND_SPEED - car_vel.dot(n), 1.0)
	return clampf(f, 1.0 - BEND_MAX, 1.0 + BEND_MAX)

static func pitch(speed: float) -> float:
	return IDLE_PITCH + clampf(absf(speed) / 200.0, 0.0, 1.0)

static func nearest(ear: Vector2, spots: Array, n: int = VOICES) -> Array:
	## Indices of up to n spots within earshot, closest first.
	var near: Array = []
	for i in spots.size():
		var d := ear.distance_to(spots[i])
		if d < HEAR:
			near.append([d, i])
	near.sort_custom(func(a, b) -> bool: return a[0] < b[0])
	return near.slice(0, n).map(func(e) -> int: return e[1])
