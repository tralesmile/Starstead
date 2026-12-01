class_name AuctionModel
extends RefCounted
## Pure rules of the evening fish auction on Halden quay: one lot a day, four buyers with their own limits,
## an English auction that only climbs, and "call it up": speak just after the auctioneer's call to
## talk one more bid out of the room.

const CELL := Vector2i(216, 99)    # the auctioneer's stand on the quay
const START_HOUR := 16.0
const END_HOUR := 20.0
const MAX_LOT := 10
const OPEN_FRAC := 0.6      # opening bid as a share of the stall value
const STEP_FRAC := 0.06     # bid step as a share of the stall value
const FEE := 0.08           # the house cut
const CALL_T := 1.3         # seconds each "going once / twice" hangs in the air
const SWEET := Vector2(0.3, 0.8)   # seconds into a call in which talking up works
const HYPES := 2
const HYPE_STRETCH := 0.14  # how far past their limit a talked-up buyer will go
const NO_LEADER := -1
const BUYERS := [
	{"name": "Fishmonger", "likes": "bulk", "line": "likes a big lot"},
	{"name": "Cafe cook", "likes": "lake", "line": "likes lake fish"},
	{"name": "Hotel buyer", "likes": "sea", "line": "likes sea fish"},
	{"name": "Collector", "likes": "legend", "line": "wants legends"},
]
const LIKE_BONUS := 0.28
const KEEN_BONUS := 0.15    # today's keen buyer, shown before you put the lot up

# --- window layout (pure, so tests can check it against the 640x360 screen) ---
const BOX := Rect2(130, 52, 380, 262)
const ROWS := 6             # lots shown at once; the list scrolls with the cursor

static func row_rect(i: int) -> Rect2:
	return Rect2(BOX.position + Vector2(14, 58 + i * 28), Vector2(BOX.size.x - 28, 25))

static func row_at(p: Vector2, count: int) -> int:
	for i in mini(count, ROWS):
		if row_rect(i).has_point(p):
			return i
	return -1

static func scroll_for(cursor: int, count: int) -> int:
	return clampi(cursor - ROWS + 1, 0, maxi(0, count - ROWS))

static func seat_rect(i: int) -> Rect2:
	return Rect2(BOX.position + Vector2(14 + i * 89, 56), Vector2(85, 90))

var lot_id := ""
var count := 0
var value := 0              # what the market stall would pay for the whole lot
var price := 0
var leader := NO_LEADER
var calls := 0              # 0 bidding, 1 going once, 2 going twice
var sold := false
var clock := 0.0            # seconds left until the next thing happens
var call_age := 0.0         # seconds since the latest "going" call
var hypes_left := HYPES
var hyped_this_call := false
var limits: Array[int] = []
var rng := RandomNumberGenerator.new()

static func open_at(hour: float) -> bool:
	return hour >= START_HOUR and hour < END_HOUR

static func keen_buyer(day: int) -> int:
	return posmod(day * 7 + day / 3, BUYERS.size())

static func likes(i: int, fish: Dictionary, n: int) -> bool:
	match String(BUYERS[i]["likes"]):
		"bulk":
			return n >= 5
		"legend":
			return bool(fish.get("legendary", false)) or int(fish.get("price", 0)) >= 250
		"sea":
			return bool(fish.get("sea", false))
		"lake":
			return not bool(fish.get("sea", false)) and not bool(fish.get("legendary", false))
	return false

static func buyer_limit(i: int, day: int, id: String, fish: Dictionary, n: int, stall_value: int) -> int:
	## The most buyer i will pay for the lot. Deterministic per day and lot, so reopening cannot reroll it.
	var h := float(absi(hash("%s:%d:%d" % [id, day, i])) % 1000) / 999.0
	var m := 0.72 + 0.34 * h
	if likes(i, fish, n):
		m += LIKE_BONUS
	if i == keen_buyer(day):
		m += KEEN_BONUS
	return maxi(1, int(round(stall_value * m)))

static func lots(bag: Inventory, table: Dictionary) -> Array:
	## [{id, n}] for every kind of fish in the bag, dearest lot first.
	var out: Array = []
	for id in table:
		var n := mini(bag.count(id), MAX_LOT)
		if n > 0:
			out.append({"id": String(id), "n": n})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var va: int = int(table[a["id"]]["price"]) * int(a["n"])
		var vb: int = int(table[b["id"]]["price"]) * int(b["n"])
		return va > vb if va != vb else String(a["id"]) < String(b["id"]))
	return out

func start(day: int, id: String, fish: Dictionary, n: int, stall_value: int) -> void:
	lot_id = id
	count = n
	value = maxi(1, stall_value)
	limits.clear()
	for i in BUYERS.size():
		limits.append(buyer_limit(i, day, id, fish, n, value))
	price = opening()
	leader = NO_LEADER
	calls = 0
	sold = false
	clock = 1.0
	call_age = 0.0
	hypes_left = HYPES
	hyped_this_call = false
	rng.seed = hash("%s:%d:%d" % [id, day, n])

func opening() -> int:
	return maxi(1, int(round(value * OPEN_FRAC)))

func step() -> int:
	return maxi(1, int(round(value * STEP_FRAC)))

func next_price() -> int:
	return price if leader == NO_LEADER else price + step()

func challengers() -> Array[int]:
	var out: Array[int] = []
	for i in limits.size():
		if i != leader and limits[i] >= next_price():
			out.append(i)
	return out

func _bid(i: int) -> void:
	price = next_price()
	leader = i
	calls = 0
	hyped_this_call = false
	clock = rng.randf_range(0.6, 1.1)

func tick(delta: float) -> String:
	## Advances the room. Returns "", "bid", "once", "twice" or "sold".
	if sold or limits.is_empty():
		return ""
	call_age += delta
	clock -= delta
	if clock > 0.0:
		return ""
	var c := challengers()
	if calls == 0 and not c.is_empty():
		_bid(c[rng.randi_range(0, c.size() - 1)])
		return "bid"
	calls += 1
	call_age = 0.0
	hyped_this_call = false
	clock = CALL_T
	if calls >= 3 or leader == NO_LEADER:
		sold = true
		return "sold"
	return "once" if calls == 1 else "twice"

func can_hype() -> bool:
	return not sold and calls > 0 and hypes_left > 0 and not hyped_this_call

static func on_the_beat(age: float) -> bool:
	return age >= SWEET.x and age <= SWEET.y

func hype() -> String:
	## "bid" a buyer was talked into one more, "flat" nobody could stretch that far,
	## "early"/"late" you stepped on the call or missed it, "" nothing to do.
	if not can_hype():
		return ""
	hypes_left -= 1
	hyped_this_call = true
	if not on_the_beat(call_age):
		return "early" if call_age < SWEET.x else "late"
	var best := NO_LEADER
	for i in limits.size():
		if i != leader and (best == NO_LEADER or limits[i] > limits[best]):
			best = i
	var stretched: int = limits[best] + int(round(value * HYPE_STRETCH))
	if stretched < next_price():
		return "flat"
	limits[best] = stretched
	_bid(best)
	return "bid"

func finish() -> void:
	## The player walks off mid-lot: the room finishes without any more talking up.
	var guard := 0
	while not sold and guard < 500:
		tick(CALL_T)
		guard += 1

static func fee_for(hammer: int) -> int:
	return maxi(1, int(round(hammer * FEE)))

func payout() -> int:
	return 0 if not sold or leader == NO_LEADER else maxi(1, price - fee_for(price))
