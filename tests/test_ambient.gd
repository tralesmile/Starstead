extends BaseTest


func test_animal_breath() -> void:
	check(AmbientMath.animal_breath_age(0.0, 0, 0.6) >= -1.0)
	var seen := 0
	for i in 40:
		if AmbientMath.animal_breath_age(float(i) * 0.1, 3, 1.0) >= 0.0:
			seen += 1
	check(seen > 5 and seen < 40)
	check(AmbientMath.animal_breath_size(1.5, 1.0) > AmbientMath.animal_breath_size(0.6, 1.0))

func test_firefly_trail() -> void:
	check_eq(AmbientMath.firefly_trail(3, 10.0, 0), AmbientMath.firefly_pos(3, 10.0))
	var d := AmbientMath.firefly_trail(3, 10.0, 3).distance_to(AmbientMath.firefly_pos(3, 10.0))
	check(d > 0.0 and d < 20.0, "tail is short and behind: %f" % d)

func test_chased_animal_pants() -> void:
	var w := 0.0
	for i in 60:
		w = AmbientMath.winded_step(w, true, 0.1)
	check(w >= 1.0 and AmbientMath.breath_rate(w) > 2.0)
	for i in 80:
		w = AmbientMath.winded_step(w, false, 0.1)
	check(w < 0.1)
