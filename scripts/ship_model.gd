class_name ShipModel
extends RefCounted
## Pure rules for the Moon rocket you build beside the barn (Act 3, data/moonship.json). Each part: bring the
## materials (a few at a time is fine), pay to start the assembly, wait some nights, then lift it on with the crane.

const OPEN_STEP := "night_launch"          # the site appears once this story step is done
const RECT := Rect2i(39, 16, 7, 4)         # homestead cells north of the barn, kept clear by WorldGen

var parts: Array = []
var installed := 0
var stock: Dictionary = {}                 # item id -> delivered for the current part
var ready_day := -1                        # -1 = not being assembled

func _init(data: Dictionary = {}) -> void:
	parts = data.get("parts", [])

## The rocket's foot in world px.
static func base_px() -> Vector2:
	return Vector2((RECT.position.x + RECT.size.x * 0.5) * 32.0, RECT.end.y * 32.0 - 40.0)

static func site_open(done: Dictionary) -> bool:
	return done.has(OPEN_STEP)

const PILE_STAGES := 4

## How big one delivery stack looks (0 = nothing, 1..PILE_STAGES), by the share of that kind's materials delivered.
## `bars` picks the metal-bar stack (ids ending in "_bar"), otherwise the crates and sundries.
static func pile_stage(want: Dictionary, have: Dictionary, bars: bool) -> int:
	var total := 0
	var got := 0
	for id in want:
		if str(id).ends_with("_bar") == bars:
			total += int(want[id])
			got += clampi(int(have.get(id, 0)), 0, int(want[id]))
	return 0 if got == 0 else clampi(ceili(float(got) * PILE_STAGES / float(total)), 1, PILE_STAGES)

## True for a world point close enough to work at the pad.
static func near_site(pos: Vector2) -> bool:
	return Rect2(Vector2(RECT.position) * 32.0, Vector2(RECT.size) * 32.0).grow(30.0).has_point(pos)

func complete() -> bool:
	return installed >= parts.size()

func current() -> Dictionary:
	return {} if complete() else parts[installed]

## "done", "gather" (materials and money), "building" (nights to wait) or "crane" (ready to lift).
func state(day: int) -> String:
	if complete():
		return "done"
	if ready_day < 0:
		return "gather"
	return "building" if day < ready_day else "crane"

func nights_left(day: int) -> int:
	return maxi(0, ready_day - day) if ready_day >= 0 else 0

func need(id: String) -> int:
	return int(current().get("items", {}).get(id, 0))

func delivered(id: String) -> int:
	return int(stock.get(id, 0))

## item id -> how many are still missing for the current part.
func missing() -> Dictionary:
	var out := {}
	for id in current().get("items", {}):
		var n := need(id) - delivered(id)
		if n > 0:
			out[id] = n
	return out

func can_deliver(bag: Inventory) -> bool:
	if complete() or ready_day >= 0:
		return false
	for id in missing():
		if QualityMath.count_any(bag, id) > 0:
			return true
	return false

## Moves everything the part still wants out of the bag. Returns how many items moved.
func deliver(bag: Inventory) -> int:
	if not can_deliver(bag):
		return 0
	var moved := 0
	var want := missing()
	for id in want:
		var n := mini(int(want[id]), QualityMath.count_any(bag, id))   # silver and gold sea glass fits too
		if n > 0 and QualityMath.remove_any(bag, id, n):
			stock[id] = delivered(id) + n
			moved += n
	return moved

func stocked() -> bool:
	return not complete() and missing().is_empty()

## Pays the shipwrights and starts the nights. {ok, cost, why}: why = "" | "materials" | "money" | "busy".
func start(money: int, day: int) -> Dictionary:
	if complete() or ready_day >= 0:
		return {"ok": false, "cost": 0, "why": "busy"}
	if not stocked():
		return {"ok": false, "cost": 0, "why": "materials"}
	var cost := int(current()["money"])
	if money < cost:
		return {"ok": false, "cost": cost, "why": "money"}
	ready_day = day + int(current()["nights"])
	return {"ok": true, "cost": cost, "why": ""}

## The crane has set the part down. Returns the part, or {} when nothing was waiting.
func install(day: int) -> Dictionary:
	if state(day) != "crane":
		return {}
	var p := current()
	installed += 1
	stock = {}
	ready_day = -1
	return p

func to_dict() -> Dictionary:
	return {"installed": installed, "stock": stock.duplicate(), "ready_day": ready_day}

func from_dict(d: Dictionary) -> void:
	installed = clampi(int(d.get("installed", 0)), 0, parts.size())
	stock = {}
	for id in d.get("stock", {}):
		stock[str(id)] = int(d["stock"][id])
	ready_day = int(d.get("ready_day", -1))
