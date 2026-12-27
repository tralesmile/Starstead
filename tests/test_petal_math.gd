extends BaseTest

func test_amount_window() -> void:
	check_eq(PetalMath.amount(1, 0.0, 720.0), 0.0, "none in summer")
	check_eq(PetalMath.amount(0, 0.5, 720.0), 0.0, "none in rain")
	check_eq(PetalMath.amount(0, 0.0, 400.0), 0.0, "none before 08:00")
	check_eq(PetalMath.amount(0, 0.0, 1100.0), 0.0, "none after 18:00")
	check_eq(PetalMath.amount(0, 0.0, 720.0), 1.0, "full at midday")
	check(PetalMath.amount(0, 0.0, 500.0) < PetalMath.amount(0, 0.0, 530.0), "fades in")

func test_visible_count() -> void:
	check(not PetalMath.visible(0, 0.0) and PetalMath.visible(PetalMath.COUNT - 1, 1.0), "count follows amount")

func test_fade_and_fall() -> void:
	for i in PetalMath.COUNT:
		for k in 120:
			var tt := float(k) * 0.17
			var f := PetalMath.fade(i, tt)
			check(f >= 0.0 and f <= 1.0, "fade in range")
			var b := PetalMath.base(i, tt)
			check(absf(b.x) <= PetalMath.SPREAD + 30.0 and absf(b.y) <= PetalMath.SPREAD, "inside spread")
	# within one fall the petal drops
	var i := 3
	var t0 := 0.2
	if PetalMath.phase(i, t0 + 0.5) > PetalMath.phase(i, t0):
		check(PetalMath.base(i, t0 + 0.5).y > PetalMath.base(i, t0).y, "falls")
