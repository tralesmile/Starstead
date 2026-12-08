class_name JailModel
extends RefCounted
## Pure rules for the Halden police cells. A grab at 2+ stars books you; you leave by paying bail, by serving the
## hours, or by working the lock while the night guard's back is turned (street road). 1 star stays a street fine.

const CELL_FROM := 2          # stars that mean a cell
const HOURS_PER_STAR := 3.0
const EXTRA_HOURS := 3.0      # added every time the guard catches you at the lock
const MAX_TRIES := 2          # caught this often and they take your bent spoon away
const RELEASE_BY := 16 * 60   # minutes after 06:00 (22:00): a sentence ending later lets you out next morning
const MORNING := 2 * 60       # 08:00

const PINS := 3
const PIN_AT := [0.30, 0.70, 0.45]   # where each pin sets on the meter
const SWEEP := 1.5                   # seconds for the marker to run there and back

# the guard's round: back turned, boots coming (warning), looking in
const AWAY := 4.2
const COMING := 0.9
const WATCHING := 1.8

const ESCAPE_STREET := 4
const ESCAPE_HONEST := 3
const ESCAPE_STARS := 2

var stars := 0       # 0 = not held
var hours := 0.0
var pins := 0
var caught := 0

static func jails(star_n: int) -> bool:
	return star_n >= CELL_FROM

func held() -> bool:
	return stars > 0

func book(star_n: int) -> void:
	stars = clampi(star_n, 1, 5)
	hours = HOURS_PER_STAR * stars
	pins = 0
	caught = 0

func release() -> void:
	stars = 0
	hours = 0.0
	pins = 0
	caught = 0

func bail_cost(honest: int) -> int:
	return ReputationModel.apply_fine(WantedMath.fine(stars) * 2, honest)

## Cash first, then the bank. {ok, cash, bank}; nothing moves when the two together fall short.
static func pay(cash: int, bank: int, cost: int) -> Dictionary:
	if cash + bank < cost:
		return {"ok": false, "cash": cash, "bank": bank}
	var from_cash := mini(cash, cost)
	return {"ok": true, "cash": cash - from_cash, "bank": bank - (cost - from_cash)}

## Sitting the hours out from `minutes` after 06:00: {next_day, minutes} of the moment the door opens.
func serve(minutes: float) -> Dictionary:
	var out := minutes + hours * 60.0
	if out >= RELEASE_BY:
		return {"next_day": true, "minutes": float(MORNING)}
	return {"next_day": false, "minutes": out}

## "away" | "coming" | "watching" at t seconds into the picking.
static func guard_state(t: float) -> String:
	var p := fposmod(t, AWAY + COMING + WATCHING)
	if p < AWAY:
		return "away"
	return "coming" if p < AWAY + COMING else "watching"

## How far the guard has walked in towards the door: 0 = out of sight, 1 = at the bars looking in.
static func guard_near(t: float) -> float:
	var p := fposmod(t, AWAY + COMING + WATCHING)
	if p < AWAY:
		return clampf(1.0 - p / 0.8, 0.0, 1.0) if t >= AWAY else 0.0   # walking off again
	return clampf((p - AWAY) / COMING, 0.0, 1.0)

## The marker runs 0 -> 1 -> 0 along the lock meter.
static func marker(t: float) -> float:
	return pingpong(t * 2.0 / SWEEP, 1.0)

## Half width of the sweet spot: street skill widens it.
static func band(skill: int) -> float:
	return clampf(0.08 + 0.01 * skill, 0.08, 0.17)

func can_pick() -> bool:
	return held() and caught < MAX_TRIES

## One press at time t. "caught" (guard looking: pins drop, hours added), "pin", "out" (last pin), "slip" (one pin drops).
func press(t: float, skill: int) -> String:
	if not can_pick():
		return ""
	if guard_state(t) == "watching":
		caught += 1
		pins = 0
		hours += EXTRA_HOURS
		return "caught"
	if absf(marker(t) - float(PIN_AT[pins])) <= band(skill):
		pins += 1
		return "out" if pins >= PINS else "pin"
	pins = maxi(pins - 1, 0)
	return "slip"

func to_dict() -> Dictionary:
	return {"stars": stars, "hours": hours, "caught": caught} if held() else {}

func from_dict(d: Variant) -> void:
	release()
	if d is Dictionary and int((d as Dictionary).get("stars", 0)) > 0:
		stars = clampi(int(d["stars"]), 1, 5)
		hours = float(d.get("hours", HOURS_PER_STAR * stars))
		caught = int(d.get("caught", 0))
