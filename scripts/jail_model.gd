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

# the criminal record: it outlives the cell, and weighs on the next booking
const WIPE_DAYS := 7          # clean days that wipe one entry
const SURCHARGE := 0.25       # more bail per prior booking
const SURCHARGE_MAX := 2.0
const PRIOR_HOURS_MAX := 4    # one more hour of sentence per prior, up to this

# Old Piet on the bunk: one tip a booking, each worth something until you walk out
const TIPS := ["lock", "guard", "bail"]
const TIP_BAND := 0.05        # sweet spot half width added
const TIP_AWAY := 2.0         # seconds more with the guard's back turned
const TIP_BAIL := 0.8         # share of bail left to pay
const TIP_LINES := {
	"lock": "Piet: \"That lock is worn out. The pins sit wide, if you go gentle.\"",
	"guard": "Piet: \"Night man's brewing tea. Two more seconds before he looks.\"",
	"bail": "Piet: \"Tell the desk sergeant Piet sent you. A fifth off your bail.\"",
}
const TIP_SHORT := {"lock": "wider lock", "guard": "slower guard", "bail": "20% off bail"}
const TIP_SPENT := "Piet: \"One tip a visit, friend. I've my own sentence to think on.\""

var stars := 0       # 0 = not held
var hours := 0.0
var pins := 0
var caught := 0
var priors := 0      # bookings on the record before this one
var tip := ""        # what Piet told you this booking
var record := 0      # bookings as of record_day (see record_on)
var record_day := 1

static func jails(star_n: int) -> bool:
	return star_n >= CELL_FROM

func held() -> bool:
	return stars > 0

## Entries still on the record on `day`: one drops off for every WIPE_DAYS without a new booking.
func record_on(day: int) -> int:
	return maxi(record - maxi(day - record_day, 0) / WIPE_DAYS, 0)

func book(star_n: int, day: int = 1) -> void:
	release()
	priors = record_on(day)
	record = priors + 1
	record_day = day
	stars = clampi(star_n, 1, 5)
	hours = HOURS_PER_STAR * stars + mini(priors, PRIOR_HOURS_MAX)

## Lets you out. The record stays.

func release() -> void:
	stars = 0
	hours = 0.0
	pins = 0
	caught = 0
	priors = 0
	tip = ""

## What the court multiplies bail by for a repeat offender.
static func surcharge(prior_n: int) -> float:
	return minf(1.0 + SURCHARGE * prior_n, SURCHARGE_MAX)

func bail_cost(honest: int) -> int:
	var cost := ReputationModel.apply_fine(WantedMath.fine(stars) * 2, honest) * surcharge(priors)
	return roundi(cost * (TIP_BAIL if tip == "bail" else 1.0))

## One tip a booking, taking turns with the record. With the spoon gone only the bail tip is worth anything.
## Returns the tip given, "" when there is none to give.
func ask_piet() -> String:
	if not held() or tip != "":
		return ""
	tip = TIPS[priors % TIPS.size()] if can_pick() else "bail"
	return tip

func away_time() -> float:
	return AWAY + (TIP_AWAY if tip == "guard" else 0.0)

func sweet(skill: int) -> float:
	return band(skill) + (TIP_BAND if tip == "lock" else 0.0)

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
static func guard_state(t: float, away: float = AWAY) -> String:
	var p := fposmod(t, away + COMING + WATCHING)
	if p < away:
		return "away"
	return "coming" if p < away + COMING else "watching"

## How far the guard has walked in towards the door: 0 = out of sight, 1 = at the bars looking in.
static func guard_near(t: float, away: float = AWAY) -> float:
	var p := fposmod(t, away + COMING + WATCHING)
	if p < away:
		return clampf(1.0 - p / 0.8, 0.0, 1.0) if t >= away else 0.0   # walking off again
	return clampf((p - away) / COMING, 0.0, 1.0)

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
	if guard_state(t, away_time()) == "watching":
		caught += 1
		pins = 0
		hours += EXTRA_HOURS
		return "caught"
	if absf(marker(t) - float(PIN_AT[pins])) <= sweet(skill):
		pins += 1
		return "out" if pins >= PINS else "pin"
	pins = maxi(pins - 1, 0)
	return "slip"

func to_dict() -> Dictionary:
	var d := {}
	if record > 0:
		d = {"record": record, "record_day": record_day}
	if held():
		d.merge({"stars": stars, "hours": hours, "caught": caught, "priors": priors, "tip": tip})
	return d

func from_dict(d: Variant) -> void:
	release()
	record = 0
	record_day = 1
	if not d is Dictionary:
		return
	var in_cell := int(d.get("stars", 0)) > 0
	record = maxi(int(d.get("record", 1 if in_cell else 0)), 0)
	record_day = int(d.get("record_day", 1))
	if in_cell:
		stars = clampi(int(d["stars"]), 1, 5)
		hours = float(d.get("hours", HOURS_PER_STAR * stars))
		caught = int(d.get("caught", 0))
		priors = maxi(int(d.get("priors", 0)), 0)
		var told := String(d.get("tip", ""))
		tip = told if told in TIPS else ""
