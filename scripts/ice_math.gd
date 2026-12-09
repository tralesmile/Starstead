class_name IceMath
extends RefCounted
## Winter lake ice (pure rules): fishing through a hole, the thaw-crack warning near the shelf edge, skate scrape.

const BITE_MULT := 1.3        # fish are sluggish under the ice: bites take 30% longer
const BAR_BONUS := 0.05       # still water under a hole is easier to hold the reel on
const CRACK_FROM := 0.50      # |sdf| at an ice cell centre (safe middle of the shelf)
const CRACK_TO := 0.72        # |sdf| where the shader shelf ends: full warning

static func hole(season: int, sdf: float) -> bool:
	## A cast that lands on the frozen shallows drills a hole.
	return PlayerMath.on_ice(season, sdf)

static func crack_level(season: int, cell_sdf: float, point_sdf: float) -> float:
	## 0 on the solid shelf .. 1 at its thin outer edge; only while standing on ice (cell_sdf) using the smooth sdf at the feet.
	if not PlayerMath.on_ice(season, cell_sdf):
		return 0.0
	return smoothstep(CRACK_FROM, CRACK_TO, -point_sdf)

static func creak_gap(level: float) -> float:
	## Seconds between creaks: none below 0.15, 2.4 s apart rising to 0.55 s at the edge.
	if level < 0.15:
		return INF
	return lerpf(2.4, 0.55, clampf(level, 0.0, 1.0))

static func creak_pitch(level: float) -> float:
	return lerpf(0.9, 1.5, clampf(level, 0.0, 1.0))

static func crack_segments(level: float) -> int:
	## Hairline cracks drawn under the boots (0..6).
	return int(floor(clampf(level, 0.0, 1.0) * 6.0 + 0.001))

static func scrape_gain(speed: float, turn_dot: float) -> float:
	## Skate scrape grows with slide speed and a sharp turn (turn_dot = cos of heading change; 1 straight, -1 reversal).
	var s := clampf((speed - 60.0) / 120.0, 0.0, 1.0)
	return s * (0.35 + 0.65 * clampf((1.0 - turn_dot) * 0.5, 0.0, 1.0))
