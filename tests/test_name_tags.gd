extends BaseTest

func _item(x: float, dist: float, shout: bool = false) -> Dictionary:
	return {"anchor": Vector2(x, 100), "size": Vector2(40, 10), "dist": dist, "shout": shout}

func test_tags_fade_with_distance() -> void:
	check_eq(NameTagMath.alpha(0.0), 1.0, "near")
	check_eq(NameTagMath.alpha(NameTagMath.GONE + 5.0), 0.0, "far")
	var mid := NameTagMath.alpha((NameTagMath.FULL + NameTagMath.GONE) * 0.5)
	check(absf(mid - 0.5) < 0.01, "half way")

func test_the_nearer_tag_keeps_its_place_and_the_other_climbs() -> void:
	var out := NameTagMath.layout([_item(10, 40.0), _item(20, 10.0)])
	check_eq(out[1]["rect"].position.y, 90.0, "nearest stays over its head")
	check(out[0]["rect"].position.y < 90.0, "the other climbs")
	check(not out[0]["rect"].intersects(out[1]["rect"]), "no overlap")

func test_a_crowd_hides_the_rest_instead_of_piling_up() -> void:
	var items: Array = []
	for i in 6:
		items.append(_item(float(i), 10.0 + i))
	var out := NameTagMath.layout(items)
	var shown: Array = out.filter(func(o: Dictionary): return o["alpha"] > 0.0)
	check_eq(shown.size(), NameTagMath.CLIMB + 1, "a few rows only")
	for a in shown.size():
		for b in range(a + 1, shown.size()):
			check(not shown[a]["rect"].intersects(shown[b]["rect"]), "clear of each other")

func test_a_shout_shows_at_any_distance_and_goes_first() -> void:
	var out := NameTagMath.layout([_item(0, 5.0), _item(0, 500.0, true)])
	check_eq(out[1]["alpha"], 1.0, "heard")
	check_eq(out[1]["rect"].position.y, 90.0, "takes the place over its head")
