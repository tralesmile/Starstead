class_name DealerModel
extends RefCounted
## Pure back-alley dealer: street tier unlocks the stall; sells a lockpick set and bribes cops to forget your stars,
## and one street tier higher, smoke bombs; also fake plates for hot cars (HotPlates). Also holds the window layout (tests check it against 640x360).

const PICK_PRICE := 120
const SMOKE_PRICE := 60
const PLATES_PRICE := 75
const SMOKE_PACK := 2
const SMOKE_EXTRA_TIERS := 1   # tiers above reputation.json "dealer_min_tier"

const BOX := Rect2(130, 40, 380, 266)   # the window on the 640x360 screen
const ROWS_Y := 48.0                    # first row, from the top of BOX
const ROW_H := 42.0

static func row_rect(i: int) -> Rect2:
	return Rect2(BOX.position + Vector2(8, ROWS_Y + i * ROW_H), Vector2(BOX.size.x - 16, ROW_H - 4))

static func row_at(p: Vector2, count: int) -> int:
	for i in count:
		if row_rect(i).has_point(p):
			return i
	return -1

static func unlock_tier(id: String) -> int:
	## Street tier (data/reputation.json) at which the dealer sells this.
	var base := int(ReputationModel.cfg()["dealer_min_tier"])
	return base + SMOKE_EXTRA_TIERS if id == "smoke_bomb" else base

static func unlock_text(id: String) -> String:
	var t := unlock_tier(id)
	return "Street: %s (%d)" % [ReputationModel.cfg()["street_titles"][t], int(ReputationModel.cfg()["thresholds"][t])]

static func entries(street: int, stars: int, has_picks: bool, has_plates: bool = false) -> Array:
	## [{id, label, note, price, ok, locked}] in menu order. ok = there is a point in buying it.
	var out := []
	out.append({"id": "lockpick_set", "label": "Lockpick set", "note": "+%d skill while carried" % int(ReputationModel.cfg()["lockpick_bonus"]), "price": PICK_PRICE, "ok": not has_picks})
	out.append({"id": "bribe", "label": "Bribe the beat", "note": ("Forget %d star%s" % [stars, "" if stars == 1 else "s"]) if stars > 0 else "Nobody is looking for you", "price": ReputationModel.bribe_cost(stars, street), "ok": stars > 0})
	out.append({"id": "smoke_bomb", "label": "Smoke bombs x%d" % SMOKE_PACK, "note": "Throw one: police cannot see through it", "price": SMOKE_PRICE, "ok": true})
	out.append({"id": HotPlates.ID, "label": "Fake plates", "note": "Police miss your hot car; chop pays +%d%%" % roundi(HotPlates.CHOP_BONUS * 100.0), "price": PLATES_PRICE, "ok": not has_plates})
	for e in out:
		e["locked"] = ReputationModel.tier(street) < unlock_tier(e["id"])
	return out

static func buy(id: String, money: int, street: int, stars: int, has_picks: bool, has_plates: bool = false) -> Dictionary:
	## {money, ok, msg}; the caller applies the effect (item or heat) when ok.
	if not ReputationModel.dealer_open(street):
		return {"money": money, "ok": false, "msg": "Come back when you are Known on the street"}
	for e in entries(street, stars, has_picks, has_plates):
		if e["id"] != id:
			continue
		if e["locked"]:
			return {"money": money, "ok": false, "msg": "Not for you yet. Needs " + unlock_text(id)}
		if not e["ok"]:
			return {"money": money, "ok": false, "msg": "You do not need that"}
		if money < int(e["price"]):
			return {"money": money, "ok": false, "msg": "Cash first"}
		return {"money": money - int(e["price"]), "ok": true, "msg": "Done. You never saw me"}
	return {"money": money, "ok": false, "msg": "No such thing"}

static func give(bag: Inventory, id: String, n: int) -> bool:
	## All or nothing: a full bag takes (and costs) nothing.
	var before := bag.to_array()
	if bag.add(id, n) > 0:
		bag.from_array(before)
		return false
	return true
