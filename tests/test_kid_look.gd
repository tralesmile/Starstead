extends BaseTest

func test_index_of_names_the_two_children() -> void:
	check_eq(KidLook.index_of("Pip"), 0)
	check_eq(KidLook.index_of("Wren"), 1)
	check_eq(KidLook.index_of("Nobody"), 0, "unknown falls back to the first child")

func test_frame_math_picks_the_kid_row_and_column() -> void:
	check_eq(KidLook.frame(0, 0, 0), 0)
	check_eq(KidLook.frame(0, 3, 7), 31)
	check_eq(KidLook.frame(1, 0, 0), 32, "Wren's block starts after Pip's four rows")
	check_eq(KidLook.frame(1, 2, 3), (1 * 4 + 2) * 8 + 3)
	check_eq(KidLook.frame(5, 9, 20), KidLook.frame(1, 3, 7), "clamped to the sheet")
	check_eq(KidLook.frame(-1, -1, -1), 0, "clamped below")

func test_sheet_size_matches_the_layout() -> void:
	var tex: Texture2D = load(KidLook.SHEET)
	check(tex != null, "kids.png loads")
	check_eq(tex.get_width(), 8 * 32)
	check_eq(tex.get_height(), KidLook.KIDS.size() * 4 * 48)
