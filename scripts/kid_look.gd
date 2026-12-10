class_name KidLook
extends RefCounted
## The festival children's sprite sheet (assets/sprites/kids.png, tools/gen_kids.py) and the frame to show.
## Sheet: 8 columns (idle, 6 walk, throw wind-up) x 4 rows per kid (down, left, up, right), kids stacked.

const SHEET := "res://assets/sprites/kids.png"
const KIDS := ["Pip", "Wren"]
const COLS := 8

static func index_of(who: String) -> int:
	return maxi(0, KIDS.find(who))

static func frame(kid: int, facing: int, col: int) -> int:
	return (clampi(kid, 0, KIDS.size() - 1) * 4 + clampi(facing, 0, 3)) * COLS + clampi(col, 0, COLS - 1)
