class_name FinaleSpots
extends RefCounted
## Pure rules for the Act 2 finale quest (data/story.json "moon_claim"): where grandmother's two caches are
## and when the Vance test launch can be watched.

const LIGHT_STEP := "claim_light"
const MINE_STEP := "claim_mine"
const LAUNCH_STEP := "night_launch"
const LIGHT_CELL := Vector2i(231, 120)     # on the pier head, at the foot of the lighthouse
const LIGHT_REACH := 56.0                  # px
const MINE_FLOOR := 3
const LAUNCH_FROM := 21.0                  # hour
const LAUNCH_TO := 2.0
const ROCKET_CELL := Vector2i(285, -110)   # the test rocket stands west of the half-built one
const WATCH_CENTRE := Vector2i(288, -101)
const WATCH_REACH := 11.0 * 32.0           # px: the gate and the front of the yard

static func cell_centre(c: Vector2i) -> Vector2:
	return (Vector2(c) + Vector2(0.5, 0.5)) * 32.0

static func at_light(pos: Vector2) -> bool:
	return pos.distance_to(cell_centre(LIGHT_CELL)) <= LIGHT_REACH

static func mine_found(floor_no: int) -> bool:
	return floor_no >= MINE_FLOOR

static func launch_hour(hour: float) -> bool:
	var h := fposmod(hour, 24.0)
	return h >= LAUNCH_FROM or h < LAUNCH_TO

static func can_watch(pos: Vector2) -> bool:
	return pos.distance_to(cell_centre(WATCH_CENTRE)) <= WATCH_REACH

## "" = start the launch now; otherwise why it waits ("" is never returned for a wrong place or hour).
static func launch_blocker(pos: Vector2, hour: float, driving: bool, wanted: bool) -> String:
	if not can_watch(pos):
		return "far"
	if not launch_hour(hour):
		return "early"
	if driving:
		return "driving"
	if wanted:
		return "wanted"
	return ""

static func blocker_hint(why: String) -> String:
	match why:
		"early":
			return "The pad is dark. Whatever Vance is testing, it waits until after 21:00."
		"driving":
			return "Engines on the pad! Get out of the car to watch."
		"wanted":
			return "Not with the police on your heels. Lose them first."
	return ""
