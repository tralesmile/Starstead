class_name BannerLayout
extends RefCounted
## Where the story banner sits (pure, tested). It hangs along the top edge to the RIGHT of the date/energy panel, so it
## never covers your energy and leaves the middle of the screen (and whatever you just arrived at) in view.

const HUD_RIGHT := 164.0    # Hud.PANEL.end.x
const GAP := 8.0
const MARGIN := 4.0
const TOP := 4.0
const BUSY_TOP := 46.0      # under the wanted badge or the race line
const MAX_W := 520.0
const CHAR_W := 5.6
const LINE_H := 13.0

static func width(screen_w: float) -> float:
	return minf(MAX_W, screen_w - HUD_RIGHT - GAP - MARGIN)

static func chars(screen_w: float) -> int:
	return int((width(screen_w) - 16.0) / CHAR_W)

static func rect(screen_w: float, lines: int, top_busy: bool) -> Rect2:
	var w := width(screen_w)
	var left := HUD_RIGHT + GAP
	var x := left + floorf((screen_w - MARGIN - left - w) * 0.5)
	return Rect2(x, BUSY_TOP if top_busy else TOP, w, 18.0 + lines * LINE_H)
