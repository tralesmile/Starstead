class_name TelegraphMath
extends RefCounted
## Pure combat-feel rules: where a blow connects (and how its sparks look), and the enemy wind-up state
## machine. An attack starts when the target is within `trigger`, the attacker plants for `total` seconds,
## and only then lands: HIT if the target is still within `reach` (a hair more than `trigger`), else MISS.

enum {IDLE, STARTED, WINDING, HIT, MISS}

const GRACE := 4.0            # px: a pixel of jitter must not turn a landed bite into a miss
const MISS_COOLDOWN := 0.6    # s before a whiffed attacker may wind up again
const DOG_WINDUP := 0.4
const COP_WINDUP := 0.4
const WINDUPS := {"bat": 0.32, "slime": 0.4, "crab": 0.5}

static func new_state() -> Dictionary:
	return {"wind": -1.0, "cd": 0.0}

static func winding(s: Dictionary) -> bool:
	return float(s.get("wind", -1.0)) >= 0.0

static func progress(s: Dictionary, total: float) -> float:
	## 0..1 through the wind-up, -1 when not winding up.
	if not winding(s):
		return -1.0
	return clampf(float(s["wind"]) / total, 0.0, 1.0)

static func step(s: Dictionary, dt: float, dist: float, trigger: float, reach: float, total: float, ready: bool, interrupted: bool = false) -> int:
	## Only touches s["wind"]; the caller owns cooldowns and applies the damage on HIT.
	if interrupted:
		s["wind"] = -1.0
		return IDLE
	if not winding(s):
		if ready and dist <= trigger:
			s["wind"] = 0.0
			return STARTED
		return IDLE
	s["wind"] = float(s["wind"]) + dt
	if float(s["wind"]) < total:
		return WINDING
	s["wind"] = -1.0
	return HIT if dist <= reach else MISS

static func crouch(k: float) -> Vector2:
	## Sprite scale while winding up: sinks and widens (k = progress), neutral when idle.
	if k < 0.0:
		return Vector2.ONE
	var a := minf(k * 2.0, 1.0)
	return Vector2(1.0 + 0.2 * a, 1.0 - 0.22 * a)

static func warn_tint(k: float) -> Color:
	## Red-hot blink that quickens just before the blow.
	if k < 0.0:
		return Color.WHITE
	var on := k > 0.75 or fposmod(k * 4.0, 1.0) < 0.5
	return Color(1.8, 0.75, 0.65) if on else Color.WHITE

# --- impact sparks ---
static func contact_point(attacker: Vector2, target: Vector2, radius: float) -> Vector2:
	## The target's edge on the attacker's side; never past the midpoint when the two overlap.
	var d := target - attacker
	var l := d.length()
	if l < 0.001:
		return target
	return target - d / l * minf(radius, l * 0.5)

static func material_for(kind: String) -> String:
	if kind == "crab":
		return "shell"
	if kind == "cop" or kind == "warden":
		return "armour"
	return "flesh"

static func spark_style(material: String, finisher: bool) -> Dictionary:
	var color := Color(1.0, 0.42, 0.3)            # flesh: warm red-orange
	if material == "shell":
		color = Color(1.0, 0.8, 0.35)             # shell: amber chips
	elif material == "armour":
		color = Color(0.55, 0.85, 1.0)            # armour: cold steel blue
	return {"color": color, "n": 12 if finisher else 7, "star": 11.0 if finisher else 7.0,
		"speed": 130.0 if finisher else 85.0, "life": 0.3 if finisher else 0.22, "flash": 0.12 if finisher else 0.08}

static func spark_pos(i: int, n: int, speed: float, age: float) -> Vector2:
	## Offset of spark i of n from the contact point: an uneven ring that slows as it flies.
	var ang := TAU * float(i) / float(maxi(n, 1)) + 0.35 + 0.25 * float(i % 3)
	var v := speed * (0.7 + 0.15 * float((i * 7) % 3))
	return Vector2.from_angle(ang) * v * (age - 1.2 * age * age)
