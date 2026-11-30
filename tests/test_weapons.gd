extends BaseTest
## Sword and spear: hit shapes, the spear's sweet spot, blade motion, slot 8, upgrades and forge recipes.

const O := Vector2(100, 100)
const R := Vector2.RIGHT

func _w(id: String) -> Dictionary:
	return CombatModel.weapon(id)

func test_sword_cleaves_wider_than_the_club() -> void:
	var beside := O + Vector2(0, 30)   # square to the side
	check(WeaponMath.strikes(_w("sword"), O, R, beside), "sword reaches the side")
	check(not WeaponMath.strikes(_w("club"), O, R, beside), "club does not")
	check(not WeaponMath.strikes(_w("sword"), O, R, O + Vector2(-30, 0)), "not behind")
	check(not WeaponMath.strikes(_w("sword"), O, R, O + Vector2(60, 0)), "not past its reach")

func test_spear_reaches_far_down_a_narrow_lane() -> void:
	var far := O + Vector2(56, 0)
	check(WeaponMath.strikes(_w("spear"), O, R, far))
	check(not WeaponMath.strikes(_w("sword"), O, R, far) and not WeaponMath.strikes(_w("club"), O, R, far))
	check(not WeaponMath.strikes(_w("spear"), O, R, O + Vector2(40, 20)), "off the lane")
	check(not WeaponMath.strikes(_w("spear"), O, R, O + Vector2(-20, 0)), "behind")
	check(not WeaponMath.strikes(_w("spear"), O, R, O + Vector2(70, 0)), "too far")
	for f in [Vector2.UP, Vector2.DOWN, Vector2.LEFT]:
		check(WeaponMath.strikes(_w("spear"), O, f, O + f * 56.0), "any facing")

func test_club_shape_is_the_old_swing_cone() -> void:
	for t in [Vector2(30, 0), Vector2(20, 20), Vector2(0, 30), Vector2(-10, 0), Vector2(39, 0), Vector2.ZERO]:
		check_eq(WeaponMath.strikes(_w("club"), O, R, O + t), CombatModel.in_swing(O, R, O + t, 38.0))

func test_spear_tip_beats_a_cramped_poke() -> void:
	var s := _w("spear")
	check_eq(WeaponMath.damage_scale(s, O, R, O + Vector2(55, 0)), WeaponMath.TIP_MULT)
	check_eq(WeaponMath.damage_scale(s, O, R, O + Vector2(30, 0)), 1.0)
	check_eq(WeaponMath.damage_scale(s, O, R, O + Vector2(12, 0)), WeaponMath.CRAMPED_MULT)
	check(WeaponMath.at_tip(s, O, R, O + Vector2(55, 0)) and not WeaponMath.at_tip(s, O, R, O + Vector2(12, 0)))
	check_eq(WeaponMath.damage_scale(_w("sword"), O, R, O + Vector2(5, 0)), 1.0)

func test_thrust_draws_back_shoots_out_and_comes_home() -> void:
	check_eq(WeaponMath.thrust_ext(0.0), 0.0)
	check_eq(WeaponMath.thrust_ext(1.0), 0.0)
	check(WeaponMath.thrust_ext(0.3) < -4.0, "drawn back first")
	var strike := PoseMath.strike_delay("spear") / PoseMath.swing_time("spear")
	check(WeaponMath.thrust_ext(strike) > WeaponMath.REACH_PX * 0.85, "nearly full out when the hit lands")
	check_eq(WeaponMath.thrust_ext(0.55), WeaponMath.REACH_PX)
	var prev := WeaponMath.thrust_ext(0.0)
	for i in range(1, 101):
		var v := WeaponMath.thrust_ext(i / 100.0)
		check(absf(v - prev) < 5.0, "no jump at %d" % i)
		prev = v

func test_sword_sweeps_one_way_and_is_mid_arc_on_the_strike() -> void:
	check_eq(WeaponMath.sweep_u(0.1), 0.0)
	check_eq(WeaponMath.sweep_u(0.9), 1.0)
	var prev := 0.0
	for i in 101:
		var u := WeaponMath.sweep_u(i / 100.0)
		check(u >= prev)
		prev = u
	var at := WeaponMath.sweep_u(PoseMath.strike_delay("sword") / PoseMath.swing_time("sword"))
	check(at > 0.3 and at < 0.7, "the blade is crossing the target as the hit lands")
	check(WeaponMath.sweep_deg(0.0, PlayerMath.Facing.RIGHT) > WeaponMath.sweep_deg(0.99, PlayerMath.Facing.RIGHT) + 150.0)
	check_eq(PoseMath.reach_offset("sword", 0.5, PlayerMath.Facing.RIGHT), Vector2.ZERO)
	check(PoseMath.reach_offset("spear", 0.55, PlayerMath.Facing.UP).y < -10.0)

func test_both_blades_land_before_the_next_swing() -> void:
	for id in ["sword", "spear"]:
		check(PoseMath.strike_delay(id) > 0.0 and PoseMath.strike_delay(id) < CombatModel.cooldown(id))
		check(ToolUse.held_frame(id) > 8, "has its own sprite")
		check(PlayerMath.tool_plant(id) < 1.0)
		check(Energy.COSTS.has(id))
	check(float(_w("spear")["force"]) > float(_w("sword")["force"]), "the spear keeps them off you")
	check(CombatModel.cooldown("spear") > CombatModel.cooldown("sword"), "but is slower")

func test_slot_8_steps_through_owned_weapons() -> void:
	var owned := ["hoe", "club", "spear", "bow"]
	var seen: Array = []
	for i in 4:
		seen.append(ToolKit.melee_tool(i, owned))
	check_eq(seen, ["club", "spear", "bow", "club"])
	check_eq(ToolKit.melee_tool(0, ["sword"]), "sword")
	check_eq(ToolKit.melee_tool(3, []), "club")

func test_upgrades_only_lift_their_own_weapon() -> void:
	var table: Dictionary = DataDB.load_json("clubs")
	var bag := Inventory.new()
	bag.add("sword_iron", 1)
	check_eq(float(CombatModel.carried("sword", bag, table)["dmg"]), float(_w("sword")["dmg"]) * 1.4)
	check_eq(float(CombatModel.carried("spear", bag, table)["dmg"]), float(_w("spear")["dmg"]))
	check_eq(float(CombatModel.carried("club", bag, table)["dmg"]), float(_w("club")["dmg"]))

func test_forge_makes_blades() -> void:
	var r: Dictionary = DataDB.load_json("forge")
	var bag := Inventory.new()
	bag.add("copper_bar", 3)
	bag.add("wood", 1)
	var owned: Array = []
	check_eq(ToolKit.craft(owned, r["sword"], bag), "")
	check("sword" in owned and bag.count("copper_bar") == 0)
	check(r.has("spear") and r.has("sword_iron") and r.has("spear_iron"))

func test_each_weapon_has_its_own_whoosh_and_the_pot_clinks_by_impact() -> void:
	check(WeaponMath.swing_pitch("sword") > WeaponMath.swing_pitch("club") and WeaponMath.swing_pitch("spear") < WeaponMath.swing_pitch("club"))
	check(SmokeMath.clink_gain(-200.0) > SmokeMath.clink_gain(-80.0), "harder landing, louder")
	check_eq(SmokeMath.clink_gain(-900.0), 1.0)
	check(SmokeMath.clink_gain(0.0) > 0.0)
