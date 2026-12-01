class_name PuffMath
extends RefCounted
## Pure motion of a small drawn puff: flying chips (splinters or clods) thrown back from a contact, plus soft
## dust blobs that swell and fade. Kinds: "wood" (arrow in a tree or wall), "ground" (arrow in the dirt),
## "paw" (a boar's hoof scraping), "skid" (a boar pulling up or ramming something).

static func style(kind: String) -> Dictionary:
	match kind:
		"wood":
			return {"chips": 7, "chip": Color(0.93, 0.74, 0.45), "len": 3.5, "speed": 75.0, "dust": 2, "dust_color": Color(0.8, 0.66, 0.46), "radius": 3.0, "life": 0.35}
		"paw":
			return {"chips": 5, "chip": Color(0.42, 0.27, 0.14), "len": 0.0, "speed": 62.0, "dust": 4, "dust_color": Color(0.86, 0.75, 0.52), "radius": 4.0, "life": 0.45}
		"skid":
			return {"chips": 6, "chip": Color(0.42, 0.27, 0.14), "len": 0.0, "speed": 55.0, "dust": 6, "dust_color": Color(0.86, 0.75, 0.52), "radius": 5.0, "life": 0.5}
	return {"chips": 6, "chip": Color(0.45, 0.3, 0.16), "len": 0.0, "speed": 55.0, "dust": 3, "dust_color": Color(0.84, 0.72, 0.5), "radius": 3.5, "life": 0.4}

static func chip_pos(i: int, n: int, back: Vector2, speed: float, age: float) -> Vector2:
	## Offset of chip i: a fan around `back`, tossed up a little and pulled down again.
	var fan := (float(i) / float(maxi(n - 1, 1)) - 0.5) * 2.2
	var v := back.normalized().rotated(fan) * speed * (0.65 + 0.2 * float((i * 5) % 3))
	return v * age + Vector2(0, -50.0 * age + 190.0 * age * age)

static func dust_pos(i: int, n: int, back: Vector2, speed: float, age: float) -> Vector2:
	var fan := (float(i) / float(maxi(n - 1, 1)) - 0.5) * 1.8
	var v := back.normalized().rotated(fan) * speed * (0.3 + 0.12 * float(i % 3))
	return v * (age - 0.7 * age * age) + Vector2(0, -14.0 * age)

static func dust_radius(radius: float, i: int, k: float) -> float:
	## k = 0..1 through the life: the blob swells.
	return radius * (0.6 + 0.8 * clampf(k, 0.0, 1.0)) * (1.0 - 0.15 * float(i % 3))

static func alpha(k: float) -> float:
	return clampf(1.6 * (1.0 - k), 0.0, 1.0)
