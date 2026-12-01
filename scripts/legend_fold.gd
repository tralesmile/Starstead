class_name LegendFold
extends RefCounted
## Pure rule for the key legend folding itself away (playtest run 60: fifteen rows sat over the street all day).
## It opens by itself the first time each mode is met (a new player gets long enough to read it), then folds into a
## small "F1 Keys" tab. F1 opens or folds it, and that choice then holds in every mode.

const FIRST_FOOT := 45.0   # seconds: the walking keys on first sight
const FIRST_MODE := 10.0   # seconds: car, mount and indoor keys the first time

var mode := ""
var left := 0.0       # seconds the panel stays open by itself
var choice := 0       # 0 = automatic, 1 = held open, -1 = held folded
var _seen := {}

func step(new_mode: String, delta: float) -> void:
	if new_mode != mode:
		mode = new_mode
		left = 0.0
		if not _seen.has(mode):
			_seen[mode] = true
			left = FIRST_FOOT if mode == "foot" else FIRST_MODE
		return
	left = maxf(left - delta, 0.0)

func is_open() -> bool:
	return choice == 1 or (choice == 0 and left > 0.0)

func toggle() -> void:
	choice = -1 if is_open() else 1
