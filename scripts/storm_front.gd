class_name StormFront
extends RefCounted
## The evening before a storm (run 124): the wind gets up in slow pulses from late afternoon and you are warned
## once, so a storm no longer arrives out of a clear sky. Pure: depends only on the day, the clock and wind time.

const BUILD_FROM := 660.0     # clock minutes after 06:00 (17:00): the air starts to move
const BUILD_FULL := 960.0     # 22:00: as strong as it gets before the storm itself
const WARN_AT := 750.0        # 18:30, clear of the outposts' 18:00 warning
const PEAK := 0.7             # storm strength (WeatherMath.tree_wind().y) at the top of a late pulse
const PULSE_FLOOR := 0.45     # share of the strength left between pulses
const MESSAGE := "The air turns heavy and the wind is getting up: a storm is due tomorrow."

static func storm_on(world_seed: int, day: int) -> bool:
	var season := ((day - 1) / GameClock.DAYS_PER_SEASON) % 4
	return WeatherMath.rain_for_day(world_seed, day, season) >= IsleModel.STORM_RAIN

## 0..1: how far the front has come in this evening.
static func level(storm_tomorrow: bool, minutes: float) -> float:
	if not storm_tomorrow:
		return 0.0
	return smoothstep(BUILD_FROM, BUILD_FULL, minutes)

## The gusting: a slow surge every nine seconds or so, never fully still.
static func pulse(t: float) -> float:
	return PULSE_FLOOR + (1.0 - PULSE_FLOOR) * pow(maxf(sin(t * 0.7), 0.0), 2.0)

## The rain figure the wind should be worked out from (trees, loose leaves): today's rain, or the front if stronger.
static func wind_rain(rain_now: float, front: float, t: float) -> float:
	if front <= 0.0:
		return rain_now
	return maxf(rain_now, 0.6 + 0.4 * PEAK * front * pulse(t))

static func warning(storm_tomorrow: bool, day: int, minutes: float, warned_day: int) -> String:
	if not storm_tomorrow or minutes < WARN_AT or warned_day == day:
		return ""
	return MESSAGE
