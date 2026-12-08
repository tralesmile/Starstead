extends BaseTest

const BASES := ["int_floor", "int_wall", "int_window"]

func test_every_mapped_texture_exists() -> void:
	for id in InteriorStyle.STYLES:
		check(id in InteriorModel.PUBLIC, "%s is a public building" % id)
		for base in BASES:
			var name := InteriorStyle.sprite(base, id)
			check(name != base, "%s has its own %s" % [id, base])
			check(FileAccess.file_exists("res://assets/sprites/%s.png" % name), "missing %s" % name)

func test_homes_keep_the_wooden_default() -> void:
	for id in ["farmhouse", "barn", "workshop", "city_shop", "some_house", ""]:
		for base in BASES:
			check(InteriorStyle.sprite(base, id) == base, "%s keeps %s" % [id, base])
