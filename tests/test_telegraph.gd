extends BaseTest

const DT := 1.0 / 60.0

func _run_monster(m: Dictionary, target: Vector2, secs: float) -> float:
	var total := 0.0
	for i in int(secs / DT):
		m["cd"] = maxf(0.0, float(m["cd"]) - DT)
		total += CaveModel.attack_tick(m, target, DT)
	return total

func test_contact_point_is_on_the_near_edge() -> void:
	check(TelegraphMath.contact_point(Vector2.ZERO, Vector2(30, 0), 9.0).is_equal_approx(Vector2(21, 0)))
	check(TelegraphMath.contact_point(Vector2(0, 40), Vector2.ZERO, 9.0).is_equal_approx(Vector2(0, 9)))
	check(TelegraphMath.contact_point(Vector2.ZERO, Vector2(10, 0), 9.0).is_equal_approx(Vector2(5, 0)), "overlap: midpoint")
	check_eq(TelegraphMath.contact_point(Vector2.ONE, Vector2.ONE, 9.0), Vector2.ONE, "no NaN")

func test_spark_styles() -> void:
	check_eq(TelegraphMath.material_for("crab"), "shell")
	check_eq(TelegraphMath.material_for("cop"), "armour")
	check_eq(TelegraphMath.material_for("slime"), "flesh")
	var cols := {}
	for mat in ["flesh", "shell", "armour"]:
		var a := TelegraphMath.spark_style(mat, false)
		var b := TelegraphMath.spark_style(mat, true)
		cols[a["color"]] = true
		for key in ["n", "star", "speed", "life", "flash"]:
			check(b[key] > a[key], "finisher bigger: " + key)
		check(float(b["life"]) <= 0.35, "short")
	check_eq(cols.size(), 3, "one colour per material")
	check(TelegraphMath.spark_pos(0, 7, 85.0, 0.2).length() > TelegraphMath.spark_pos(0, 7, 85.0, 0.05).length(), "flies outward")

func test_only_the_third_hit_is_the_finisher() -> void:
	for i in 3:
		check_eq(CombatModel.combo_weapon(CombatModel.weapon("club"), i)["finisher"], i == 2)

func test_windups_are_readable() -> void:
	for t in TelegraphMath.WINDUPS.values() + [TelegraphMath.DOG_WINDUP, TelegraphMath.COP_WINDUP]:
		check(t >= 0.3 and t <= 0.5, "0.3-0.5 s")

func test_state_machine() -> void:
	var s := TelegraphMath.new_state()
	check_eq(TelegraphMath.step(s, DT, 50.0, 20.0, 24.0, 0.4, true), TelegraphMath.IDLE, "too far")
	check_eq(TelegraphMath.step(s, DT, 10.0, 20.0, 24.0, 0.4, false), TelegraphMath.IDLE, "cooling down")
	check_eq(TelegraphMath.step(s, DT, 10.0, 20.0, 24.0, 0.4, true), TelegraphMath.STARTED)
	check_eq(TelegraphMath.step(s, 0.2, 10.0, 20.0, 24.0, 0.4, true), TelegraphMath.WINDING)
	check(is_equal_approx(TelegraphMath.progress(s, 0.4), 0.5))
	check_eq(TelegraphMath.step(s, 0.25, 23.0, 20.0, 24.0, 0.4, true), TelegraphMath.HIT, "grace")
	check(not TelegraphMath.winding(s))
	TelegraphMath.step(s, DT, 10.0, 20.0, 24.0, 0.4, true)
	check_eq(TelegraphMath.step(s, 0.5, 30.0, 20.0, 24.0, 0.4, true), TelegraphMath.MISS)
	TelegraphMath.step(s, DT, 10.0, 20.0, 24.0, 0.4, true)
	check_eq(TelegraphMath.step(s, 0.5, 10.0, 20.0, 24.0, 0.4, true, true), TelegraphMath.IDLE, "interrupted")
	check(not TelegraphMath.winding(s))
	check_eq(TelegraphMath.crouch(-1.0), Vector2.ONE)

func test_monsters_still_bite_a_player_who_stays() -> void:
	for kind in ["bat", "slime", "crab"]:
		var m := CaveModel.new_bat(Vector2(5, 0))
		if kind != "bat":
			m = CaveModel.new_slime(Vector2(5, 0)) if kind == "slime" else CaveModel.new_crab(Vector2(5, 0))
		var w: float = TelegraphMath.WINDUPS[kind]
		check_eq(_run_monster(m, Vector2.ZERO, w - 0.05), 0.0, kind + " warns first")
		check(_run_monster(m, Vector2.ZERO, 0.15) > 0.0, kind + " then bites")
		check(float(m["cd"]) > 0.5, "bite cooldown")
		check(_run_monster(m, Vector2.ZERO, 5.0) > 0.0, kind + " keeps biting: no stuck state")

func test_stepping_away_dodges_a_monster() -> void:
	var m := CaveModel.new_crab(Vector2(5, 0))
	_run_monster(m, Vector2.ZERO, 0.1)
	check(TelegraphMath.winding(m))
	check_eq(_run_monster(m, Vector2(60, 0), 0.6), 0.0, "missed")
	check(not TelegraphMath.winding(m))
	check(_run_monster(m, Vector2.ZERO, 1.5) > 0.0, "can attack again")

func test_club_interrupts_a_windup() -> void:
	var m := CaveModel.new_slime(Vector2(5, 0))
	_run_monster(m, Vector2.ZERO, 0.2)
	m["down"] = 0.35
	check_eq(CaveModel.attack_tick(m, Vector2.ZERO, DT), 0.0)
	check(not TelegraphMath.winding(m))

func test_long_frame_still_lands() -> void:
	var m := CaveModel.new_bat(Vector2(5, 0))
	CaveModel.attack_tick(m, Vector2.ZERO, DT)
	check_eq(CaveModel.attack_tick(m, Vector2.ZERO, 3.0), 5.0)

func test_dog_bite_is_telegraphed() -> void:
	var s := TelegraphMath.new_state()
	var at := Vector2(10, 0)
	check_eq(YardGuard.attack_tick(s, Vector2.ZERO, at, true, DT), TelegraphMath.STARTED)
	check_eq(YardGuard.attack_tick(s, Vector2.ZERO, at, true, 0.5), TelegraphMath.HIT)
	check_eq(s["cd"], YardGuard.BITE_COOLDOWN)
	check_eq(YardGuard.attack_tick(s, Vector2.ZERO, at, true, DT), TelegraphMath.IDLE, "cooldown")
	s["cd"] = 0.0
	YardGuard.attack_tick(s, Vector2.ZERO, at, true, DT)
	check_eq(YardGuard.attack_tick(s, Vector2.ZERO, Vector2(40, 0), true, 0.5), TelegraphMath.MISS)
	s["cd"] = 0.0
	YardGuard.attack_tick(s, Vector2.ZERO, at, true, DT)
	check_eq(YardGuard.attack_tick(s, Vector2.ZERO, at, false, 0.5), TelegraphMath.IDLE, "left the fence")

func test_cop_grab_is_telegraphed() -> void:
	var s := TelegraphMath.new_state()
	var at := Vector2(10, 0)
	check_eq(PoliceModel.arrest_tick(s, Vector2.ZERO, at, DT), TelegraphMath.STARTED)
	check_eq(PoliceModel.arrest_tick(s, Vector2.ZERO, at, 0.5), TelegraphMath.HIT)
	PoliceModel.arrest_tick(s, Vector2.ZERO, at, DT)
	check_eq(PoliceModel.arrest_tick(s, Vector2.ZERO, Vector2(40, 0), 0.5), TelegraphMath.MISS)
	check_eq(PoliceModel.arrest_tick(s, Vector2.ZERO, at, DT), TelegraphMath.IDLE, "recovering from the whiff")
	check_eq(PoliceModel.arrest_tick(s, Vector2.ZERO, at, 1.0), TelegraphMath.STARTED, "then tries again")

func _chase(stars: int, flee_speed: float) -> bool:
	## An officer a few px behind a fleeing player for 6 s, moving as PoliceView moves them.
	var s := TelegraphMath.new_state()
	var cop := Vector2.ZERO
	var you := Vector2(30, 0)
	for i in 360:
		you.x += flee_speed / 60.0
		cop = PoliceModel.step(cop, you, stars, 1.0 / 60.0)
		if PoliceModel.arrest_tick(s, cop, you, 1.0 / 60.0) == TelegraphMath.HIT:
			return true
	return false

func test_a_faster_officer_still_catches_a_walker() -> void:
	check(_chase(5, PlayerMath.SPEED), "walking does not escape five stars")
	check(not _chase(5, 130.0), "sprinting does")
	check(not _chase(1, PlayerMath.SPEED), "a one-star officer is slower than a walk")
	check(_chase(1, 0.0), "standing still gets you arrested")
