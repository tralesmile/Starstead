class_name HangarRun
extends RefCounted
## Pure state of one hangar break-in, stepped by HangarView (and by the play-through tests): walking, the detection
## meter (cameras and the foot guard share it), lifting the keycard, the partition door, cracking cases, leaving.

var t := 0.0
var pos := HangarHeist.entrance()
var meter := 0.0
var opened: Array = []
var crack := 0.0
var crack_idx := -1
var has_card := false
var story_card := false    # the story's Vance clearance: the door just opens
var door_open := false
var lift := 0.0
var alarm := false
var left := false          # walked out through the way in
var guard := HangarGuard.new()

func _init(story_keycard: bool = false) -> void:
	story_card = story_keycard
	has_card = story_keycard

func lifting() -> bool:
	return lift > 0.0

func guard_state() -> Dictionary:
	return guard.now(t)

func step(d: float, v: Vector2, sneaking: bool, interact: bool, pin := Vector2(-1, -1)) -> void:
	## `pin` (screenshot helper) holds the player on one spot.
	if alarm or left:
		return
	t += d
	pos = HangarHeist.move(pos, v, HangarHeist.SNEAK_SPEED if sneaking else HangarHeist.WALK_SPEED, d, door_open)
	if pin.x >= 0.0:
		pos = pin
	if has_card and not door_open and HangarHeist.at_partition_door(pos):
		door_open = true
	guard.advance(d)
	var gs := guard_state()
	var guard_saw := HangarGuard.sees_from(gs, pos, door_open)
	var in_cone := guard_saw or HangarHeist.seen(t, pos)
	meter = HangarHeist.step_meter(meter, in_cone, sneaking, d)
	if HangarGuard.touching_at(gs, pos):
		meter = 1.0
	if meter >= 1.0:
		alarm = true
		return
	guard.notice(t, guard_saw, meter, pos)
	var lift_now := not has_card and HangarGuard.can_lift_from(guard_state(), pos, sneaking)
	if lift_now and interact:
		lift += d
		if lift >= HangarGuard.LIFT_TIME:
			has_card = true
			lift = 0.0
	else:
		lift = maxf(lift - d * 2.0, 0.0)
	var ci := HangarHeist.case_near(pos)
	if interact and not lift_now and ci >= 0 and not (ci in opened):
		if crack_idx != ci:
			crack_idx = ci
			crack = 0.0
		crack += d
		if crack >= HangarHeist.CRACK_TIME:
			opened.append(ci)
			crack = 0.0
			crack_idx = -1
	else:
		crack = maxf(crack - d * 2.0, 0.0)
	if HangarHeist.at_door(pos) and v.y > 0.1:
		left = true

func hint(sneaking: bool) -> String:
	## Context line for the HUD (key names are filled in by the view).
	if not has_card and HangarGuard.can_lift_from(guard_state(), pos, sneaking):
		return "Hold {interact}: lift the guard's keycard"
	if guard.investigating():
		return "The guard is checking where he saw you: stay out of his cone"
	if guard.alerted:
		return "The guard has spotted something: break his line of sight"
	if not has_card and HangarHeist.at_partition_door(pos):
		return "Locked. The guard wears the keycard: sneak up behind him"
	if has_card and not door_open and not story_card:
		return "You have the keycard: take it to the partition door"
	return ""
