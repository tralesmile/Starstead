class_name WeaponMath
extends RefCounted
## Pure sword and spear rules and motion. The sword sweeps a wide arc and cleaves everyone in it; the spear
## thrusts down a narrow lane, reaches furthest, and hits hardest with the tip (keep your distance).

const SWEEP_CONE_COS := -0.2   # about 200 degrees in front
const LANE_BACK := 6.0         # px behind the attacker the thrust lane still counts (somebody pressed against you)
const TIP_FROM := 0.62         # share of the reach where the tip's sweet spot starts
const TIP_MULT := 1.35
const CRAMPED := 20.0          # closer than this the shaft is in the way
const CRAMPED_MULT := 0.6

const PULL_PX := 5.0           # the spear is drawn back this far...
const REACH_PX := 15.0         # ...then shoots out this far
const SMEAR_TIME := 0.16

static func in_lane(origin: Vector2, face: Vector2, target: Vector2, reach: float, half: float) -> bool:
	var d := target - origin
	var f := face.normalized()
	var along := d.dot(f)
	return along >= -LANE_BACK and along <= reach and absf(d.cross(f)) <= half

## Does a blow of weapon `w` (CombatModel.weapon) reach `target`?
static func strikes(w: Dictionary, origin: Vector2, face: Vector2, target: Vector2) -> bool:
	var reach: float = w["range"]
	if w.get("shape", "") == "thrust":
		return in_lane(origin, face, target, reach, float(w["half"]))
	var d := target - origin
	if d.length() > reach:
		return false
	if d.length() < 0.001:
		return true
	return d.normalized().dot(face.normalized()) >= float(w.get("cone", CombatModel.CONE_COS))

## Damage factor by where the blow lands: only the spear cares.
static func damage_scale(w: Dictionary, origin: Vector2, face: Vector2, target: Vector2) -> float:
	if w.get("shape", "") != "thrust":
		return 1.0
	var along := (target - origin).dot(face.normalized())
	if along < CRAMPED:
		return CRAMPED_MULT
	return TIP_MULT if along >= float(w["range"]) * TIP_FROM else 1.0

static func at_tip(w: Dictionary, origin: Vector2, face: Vector2, target: Vector2) -> bool:
	return damage_scale(w, origin, face, target) > 1.0

## Pitch of the swing's whoosh: the sword hisses high, the heavy spear jab sits low; the club is as it was.
static func swing_pitch(id: String) -> float:
	return {"sword": 1.25, "spear": 0.78}.get(id, 1.0)

## Spear travel along the facing direction over swing progress k: drawn back, shot out, held, drawn home.
static func thrust_ext(k: float) -> float:
	if k <= 0.0 or k >= 1.0:
		return 0.0
	if k < 0.3:
		return -PULL_PX * sin(k / 0.3 * PI * 0.5)
	if k < 0.47:
		var u := (k - 0.3) / 0.17
		return lerpf(-PULL_PX, REACH_PX, 1.0 - pow(1.0 - u, 3.0))
	if k < 0.65:
		return REACH_PX
	var r := (k - 0.65) / 0.35
	return REACH_PX * (1.0 - r * r * (3.0 - 2.0 * r))

## Share of the sword's arc already covered at swing progress k: a short cock, a fast whip, a soft finish.
static func sweep_u(k: float) -> float:
	var u := clampf((k - 0.22) / 0.4, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)

## Sword angle in degrees above the horizontal toward the facing side. Facing down or up it swings flat across
## the body; side on it comes from behind the shoulder down through the target.
static func sweep_deg(k: float, facing: int) -> float:
	var u := sweep_u(k)
	match facing:
		PlayerMath.Facing.DOWN:
			return lerpf(15.0, -195.0, u)
		PlayerMath.Facing.UP:
			return lerpf(-10.0, 190.0, u)
	return lerpf(130.0, -55.0, u)
