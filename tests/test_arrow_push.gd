extends BaseTest

func _w(id: String) -> float:
	return float(DataDB.load_json("animals")["animals"][id]["weight"])

func test_every_species_has_a_weight() -> void:
	var animals: Dictionary = DataDB.load_json("animals")["animals"]
	for id in animals:
		check(float(animals[id].get("weight", 0)) > 0.0, id)

func test_longer_draw_pushes_farther() -> void:
	check(HitMath.arrow_push(1.0, 80.0) > HitMath.arrow_push(0.6, 80.0))
	check(HitMath.arrow_push(0.6, 80.0) > HitMath.arrow_push(BowMath.MIN_DRAW, 80.0))

func test_light_animals_fly_more() -> void:
	check(HitMath.arrow_push(1.0, _w("rabbit")) > HitMath.arrow_push(1.0, _w("deer")))
	check(HitMath.arrow_push(1.0, _w("deer")) > HitMath.arrow_push(1.0, _w("boar")))
	check(HitMath.arrow_push(1.0, _w("boar")) > HitMath.arrow_push(1.0, _w("cow")))
	check(HitMath.arrow_push(1.0, _w("rabbit")) > 2.0 * HitMath.arrow_push(1.0, _w("cow")))
	check(HitMath.arrow_push(1.0, _w("rabbit")) <= 40.0, "stays beside its spark")

func test_push_eases_out() -> void:
	check_eq(HitMath.push_offset(20.0, 0.0), 0.0)
	check_eq(HitMath.push_offset(20.0, HitMath.PUSH_TIME), 20.0)
	check_eq(HitMath.push_offset(20.0, 9.0), 20.0)
	var first := HitMath.push_offset(20.0, HitMath.PUSH_TIME / 3.0)
	var last := 20.0 - HitMath.push_offset(20.0, HitMath.PUSH_TIME * 2.0 / 3.0)
	check(first > last * 4.0, "fast then settling")

func test_push_stops_at_walls_and_slides() -> void:
	var free := func(p: Vector2) -> bool: return p.x < 32.0
	var pos := Vector2(20, 10)
	for i in 20:
		pos = HitMath.slide(pos, Vector2(3, 0), free)
	check(pos.x < 32.0 and pos.x >= 29.0, "stops short of the wall")
	check_eq(HitMath.slide(Vector2(30, 10), Vector2(4, 4), free), Vector2(30, 14), "slides along it")
	check_eq(HitMath.slide(Vector2(30, 10), Vector2(4, 0), free), Vector2(30, 10))
