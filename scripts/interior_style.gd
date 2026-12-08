class_name InteriorStyle
extends RefCounted
## Which floor / back-wall / window tiles a building's room uses (art: tools/gen_floors.py).
## Buildings not listed (farmhouse, homes, shops) keep the wooden default.

const STYLES := {
	"city_police": "police",
	"city_bank": "bank",
	"city_hospital": "hospital",
	"city_garage": "garage",
}

static func style_of(building_id: String) -> String:
	return String(STYLES.get(building_id, ""))

## base is "int_floor", "int_wall" or "int_window"; returns the sprite name for this building.
static func sprite(base: String, building_id: String) -> String:
	var s := style_of(building_id)
	return base if s.is_empty() else "%s_%s" % [base, s]
