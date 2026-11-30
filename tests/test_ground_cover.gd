extends BaseTest

func test_soil_and_floors_cover_but_fences_and_lamps_do_not() -> void:
	var c := GroundCover.covered_cells({Vector2i(1, 1): {}}, {Vector2i(2, 1): "floor", Vector2i(3, 1): "fence", Vector2i(4, 1): "lamp", Vector2i(5, 1): "door"})
	check(c.has(Vector2i(1, 1)), "tilled soil covers")
	check(c.has(Vector2i(2, 1)), "floor covers")
	check(c.has(Vector2i(5, 1)), "doorway covers")
	check(not c.has(Vector2i(3, 1)), "fence leaves the meadow")
	check(not c.has(Vector2i(4, 1)), "lamp leaves the meadow")

func test_flower_stays_in_its_own_cell() -> void:
	# the highest and lowest places a flower is ever planted inside a cell (y 12..28, x 6..26)
	for p in [Vector2(6, 12), Vector2(26, 28)]:
		var cells := GroundCover.cells_under(Vector2(64, 64) + p, GroundCover.FLOWER_ART)
		check(cells.size() == 1 and cells[0] == Vector2i(2, 2), "flower at %s only on its cell: %s" % [p, cells])

func test_low_tuft_spills_into_the_cell_below() -> void:
	var cells := GroundCover.cells_under(Vector2(16, 28), GroundCover.TUFT_ART)
	check(Vector2i(0, 0) in cells and Vector2i(0, 1) in cells, "tuft overlaps both: %s" % [cells])
	check(GroundCover.is_hidden(cells, {Vector2i(0, 1): true}), "hidden by the soil below")
	check(not GroundCover.is_hidden(cells, {Vector2i(1, 0): true}), "not by the soil beside")

func test_changed_lists_new_and_cleared_cells() -> void:
	var d := GroundCover.changed({Vector2i(0, 0): true, Vector2i(1, 0): true}, {Vector2i(1, 0): true, Vector2i(2, 0): true})
	check(d.size() == 2 and Vector2i(0, 0) in d and Vector2i(2, 0) in d, "diff: %s" % [d])
