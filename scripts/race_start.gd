class_name RaceStart
extends RefCounted
## Pure rules for the standing start: three red lights, then green. Pressing the throttle early is a
## false start (wheelspin, slower); pressing just after green gives a launch bonus that fades out.

const LIGHT_STEP := 0.7
const LIGHTS := 3
const GO_T := 2.8            # seconds after the grid forms when the lights go green

## Red lights lit at time t (0..3); all go out at GO_T.
static func lights(t: float) -> int:
	if t < 0.0 or t >= GO_T:
		return 0
	return clampi(floori(t / LIGHT_STEP) + 1, 0, LIGHTS)

static func is_go(t: float) -> bool:
	return t >= GO_T

## Seconds between green and the first throttle press (negative = jumped the start).
static func reaction(press_t: float) -> float:
	return press_t - GO_T

## {"mult": top-speed factor, "secs": how long it fades, "label": banner text}
static func launch(react: float) -> Dictionary:
	if react < 0.0:
		return {"mult": 0.8, "secs": 2.0, "label": "FALSE START"}
	if react <= 0.3:
		return {"mult": 1.1, "secs": 2.5, "label": "PERFECT LAUNCH"}
	if react <= 0.6:
		return {"mult": 1.05, "secs": 1.5, "label": "GOOD START"}
	return {"mult": 1.0, "secs": 0.0, "label": ""}

## Launch factor `since` seconds after green: starts at mult and eases back to 1.
static func mult_at(l: Dictionary, since: float) -> float:
	var secs := float(l["secs"])
	if secs <= 0.0 or since >= secs:
		return 1.0
	var k := 1.0 - maxf(since, 0.0) / secs
	return 1.0 + (float(l["mult"]) - 1.0) * k

## Rival AI waits for green; a little reaction spread per rival (0..0.35 s) so they don't launch as one.
static func rival_delay(index: int) -> float:
	return 0.12 + 0.11 * float(index % 3)

## Banner text when you cross the line.
static func finish_banner(place: int) -> String:
	match place:
		0: return "OUT OF TIME"
		1: return "WINNER!"
		2: return "2ND PLACE"
		3: return "3RD PLACE"
	return "%dTH PLACE" % place

## Confetti pieces for a win (none otherwise); fewer for tighter margins is not needed, keep it simple.
static func confetti_count(place: int) -> int:
	return 36 if place == 1 else 0
