extends BaseTest
## The build palette: every piece and blueprint once, a layout that fits 640x360, and keyboard movement.

func test_every_piece_and_blueprint_exactly_once() -> void:
	var pieces := []
	var prints := []
	for e in BuildPalette.entries():
		(prints if e["bp"] else pieces).append(e["id"])
	for pair in [[pieces, BuildModel.PIECES], [prints, BuildModel.BLUEPRINT_ORDER]]:
		var got: Array = pair[0].duplicate()
		var want: Array = pair[1].duplicate()
		got.sort()
		want.sort()
		check_eq(got, want)
	check_eq(BuildPalette.count(), BuildModel.PIECES.size() + BuildModel.BLUEPRINT_ORDER.size())
	check_eq(BuildPalette.SECTIONS.map(func(s): return s[0]), ["Structure", "Rooms", "Sports & Yard", "Blueprints"])

func test_layout_fits_the_screen_without_overlap() -> void:
	var screen := Rect2(Vector2.ZERO, BuildPalette.SCREEN)
	check(screen.encloses(BuildPalette.WINDOW.grow(6)), "window and frame on screen")
	for i in BuildPalette.count():
		var r := BuildPalette.cell_rect(i)
		check(BuildPalette.WINDOW.encloses(r), "cell %d inside the window" % i)
		check(r.end.y <= BuildPalette.FOOTER_Y, "cell %d above the footer" % i)
		for j in i:
			check(not r.intersects(BuildPalette.cell_rect(j)), "cells %d and %d overlap" % [i, j])

func test_short_names_fit_their_cells() -> void:
	for e in BuildPalette.entries():
		var s := BuildPalette.short_name(e["id"], e["bp"])
		var w := ThemeDB.fallback_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, BuildPalette.NAME_SIZE).x
		check(w <= BuildPalette.CELL.x - 2.0, "%s is %d px" % [s, int(w)])

func test_hit_test() -> void:
	for i in BuildPalette.count():
		check_eq(BuildPalette.index_at(BuildPalette.cell_rect(i).get_center()), i)
	check_eq(BuildPalette.index_at(Vector2(2, 2)), -1)
	check_eq(BuildPalette.index_at(BuildPalette.cell_rect(BuildPalette.index_of("campfire", false)).get_center() + Vector2(BuildPalette.CELL.x + BuildPalette.GAP, 0)), -1, "past a short row")

func test_keyboard_movement() -> void:
	var at := func(id: String) -> int: return BuildPalette.index_of(id, false)
	check_eq(BuildPalette.move(at.call("floor"), Vector2i.RIGHT), at.call("wall"))
	check_eq(BuildPalette.move(at.call("strongbox"), Vector2i.RIGHT), at.call("bed"), "end of a row leads into the next")
	check_eq(BuildPalette.move(0, Vector2i.LEFT), BuildPalette.count() - 1, "wraps")
	check_eq(BuildPalette.move(at.call("door"), Vector2i.DOWN), at.call("shelf"))
	check_eq(BuildPalette.move(at.call("quench_tub"), Vector2i.DOWN), at.call("campfire"), "clamped to a shorter row")
	check_eq(BuildPalette.move(at.call("bleacher"), Vector2i.UP, 8), at.call("quench_tub"), "the chosen column comes back")
	check_eq(BuildPalette.move(at.call("floor"), Vector2i.UP), BuildPalette.index_of("hut", true), "top wraps to blueprints")
	check_eq(BuildPalette.move(BuildPalette.index_of("hut", true), Vector2i.DOWN), at.call("floor"))
	for i in BuildPalette.count():
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n := BuildPalette.move(i, d)
			check(n >= 0 and n < BuildPalette.count() and n != i, "move from %d" % i)

func test_fit_shrinks_but_never_enlarges() -> void:
	var box := Rect2(0, 0, 50, 32)
	check_eq(BuildPalette.fit(Vector2(32, 64), box).size, Vector2(16, 32))
	check_eq(BuildPalette.fit(Vector2(20, 20), box), Rect2(15, 6, 20, 20))
