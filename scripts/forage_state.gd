class_name ForageState
extends IsleState
## GameState.forage: which wild finds are taken today (as IsleState) and every kind ever picked up (journal page).

var found: Dictionary = {}   # item id -> true

func discover(item: String) -> void:
	found[item] = true

func to_dict() -> Dictionary:
	var d := super.to_dict()
	d["found"] = found.keys()
	return d

func from_dict(d: Dictionary) -> void:
	super.from_dict(d)
	found = {}
	for k in d.get("found", []):
		found[str(k)] = true
