class_name MoonRover
extends RefCounted
## Pure rules of the rover's upgrades and ore hold (unit-tested): three bolt-ons bought at the rover bay and a
## cargo hold on the rack that scoops ore you roll over. A loaded rover is heavy: it is slower and coasts further.

const UPGRADES := [
	{"id": "rack", "name": "Cargo rack", "cost": 300, "note": "scoops ore you roll over, holds %d" % 16},
	{"id": "tyres", "name": "Wide tyres", "cost": 350, "note": "more grip"},
	{"id": "motor", "name": "Hot motor", "cost": 450, "note": "faster"},
]
const HOLD_MAX := 16
const SCOOP_R := 26.0          # px from the ore cell centre
const SCOOP_SPEED := 40.0      # px/s: crawling over ore does not scoop it
const TYRE_GRIP := 1.45        # x grip
const MOTOR_TOP := 1.18        # x top speed
const LOAD_TOP := 0.14         # a full hold costs this much top speed
const LOAD_GRIP := 0.45        # and this much grip (momentum): a full hold coasts further

var owned: Array = []          # upgrade ids
var hold: Dictionary = {}      # item id -> count

func has(id: String) -> bool:
	return id in owned

func hold_count() -> int:
	var n := 0
	for id in hold:
		n += int(hold[id])
	return n

func load_frac() -> float:
	return clampf(float(hold_count()) / HOLD_MAX, 0.0, 1.0)

func next_upgrade() -> Dictionary:
	for u in UPGRADES:
		if not has(u["id"]):
			return u
	return {}

static func why_not(next: Dictionary, money: int) -> String:
	if next.is_empty():
		return "The rover has every upgrade"
	if money < int(next["cost"]):
		return "%s costs $%d" % [next["name"], int(next["cost"])]
	return ""

func buy() -> void:
	var u := next_upgrade()
	if not u.is_empty():
		owned.append(u["id"])

func top_mult() -> float:
	return MoonBuggy.TOP_MULT * (MOTOR_TOP if has("motor") else 1.0) * (1.0 - LOAD_TOP * load_frac())

func grip() -> float:
	return MoonBuggy.GRIP_BUGGY * (TYRE_GRIP if has("tyres") else 1.0) * (1.0 - LOAD_GRIP * load_frac())

## Can the hold take `n` more of anything?
func room() -> int:
	return HOLD_MAX - hold_count() if has("rack") else 0

func scoop(id: String, n: int) -> int:
	var k := mini(n, room())
	if k > 0:
		hold[id] = int(hold.get(id, 0)) + k
	return k

## True when a rolling rover at `speed` reaches the ore cell centred `d` px away.
static func scoops(d: float, speed: float) -> bool:
	return d <= SCOOP_R and speed >= SCOOP_SPEED

## Empties the hold, returning {id: n}.
func unload() -> Dictionary:
	var out := hold.duplicate()
	hold = {}
	return out

func to_dict() -> Dictionary:
	return {"owned": owned.duplicate(), "hold": hold.duplicate()}

func from_dict(d: Dictionary) -> void:
	owned = []
	for id in d.get("owned", []):
		owned.append(str(id))
	hold = {}
	var h: Dictionary = d.get("hold", {})
	for id in h:
		hold[str(id)] = int(h[id])
