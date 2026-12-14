class_name ForageState
extends IsleState
## GameState.forage: which wild finds are taken today (as IsleState) and every kind ever picked up (journal page),
## plus the collection milestones already paid (ForageRewards).

var found: Dictionary = {}   # item id -> true
var claimed: Dictionary = {}   # milestone id -> true

func discover(item: String) -> void:
	found[item] = true

func to_dict() -> Dictionary:
	var d := super.to_dict()
	d["found"] = found.keys()
	d["claimed"] = claimed.keys()
	return d

func from_dict(d: Dictionary) -> void:
	super.from_dict(d)
	found = {}
	for k in d.get("found", []):
		found[str(k)] = true
	claimed = {}
	for k in d.get("claimed", []):
		claimed[str(k)] = true
