extends BaseTest
## Petals kicked up by a passing car (FleckMath) and ground the hoe cannot work (GroundBlock).

func _fly(fps: float, secs: float) -> Dictionary:
	var f := FleckMath.launch(Vector2(100, 100), 5.0, Vector2(260, 0), 0.5, 0.5)
	for i in int(round(secs * fps)):
		FleckMath.step(f, 1.0 / fps)
	return f

func test_thrown_along_and_to_the_side_it_was_pushed() -> void:
	var f := FleckMath.launch(Vector2.ZERO, -4.0, Vector2(0, -260), 0.5, 0.5)
	check((f.vel as Vector2).y < 0.0, "follows a northbound car")
	check((f.vel as Vector2).x < 0.0, "blown to the pushed side")
	var slow := FleckMath.launch(Vector2.ZERO, 4.0, Vector2(100, 0), 0.5, 0.5)
	var fast := FleckMath.launch(Vector2.ZERO, 4.0, Vector2(260, 0), 0.5, 0.5)
	check(float(fast.vh) > float(slow.vh), "a faster pass throws higher")

func test_rises_falls_lands_and_fades_at_any_frame_rate() -> void:
	var up := _fly(60.0, 0.2)
	check(float(up.h) > 10.0, "in the air")
	var a := _fly(30.0, 0.4)
	var b := _fly(120.0, 0.4)
	check((a.pos as Vector2).distance_to(b.pos) < 2.0 and absf(float(a.h) - float(b.h)) < 2.0, "same flight at 30 and 120 fps")
	var down := _fly(60.0, 2.0)
	check_eq(float(down.h), 0.0, "landed")
	check(not FleckMath.done(down), "lies a moment")
	var gone := _fly(60.0, 4.5)
	check(FleckMath.done(gone), "gone")
	check_eq(FleckMath.alpha(gone), 0.0)

func test_no_hoeing_under_the_car_or_clutter() -> void:
	var car := Vector2(336, 336)
	check(GroundBlock.covered(Vector2i(10, 10), car, [], {}), "under the car")
	check(GroundBlock.covered(Vector2i(11, 10), car, [], {}), "under the bonnet")
	check(not GroundBlock.covered(Vector2i(12, 10), car, [], {}), "clear of the nose")
	check(not GroundBlock.covered(Vector2i(10, 12), car, [], {}), "clear below")
	check(GroundBlock.covered(Vector2i(2, 2), car, [Vector2(70, 80)], {}), "crate")
	check(GroundBlock.covered(Vector2i(3, 2), car, [], {Vector2i(3, 2): true}), "rock")
