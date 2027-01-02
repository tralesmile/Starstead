class_name PlayerMath
extends RefCounted
## Pure movement/facing math (unit-tested without scenes).

enum Facing { DOWN, LEFT, UP, RIGHT }  # matches rows of assets/sprites/player.png
const SPEED := 90.0
const ACCEL := 900.0     # px/s^2: reaches full speed in 0.1 s
const FRICTION := 1200.0 # px/s^2: stops in 0.075 s, no ice-skating
const WALK_FPS := 10.0
const TOOL_FRAME := 7    # column of the tool-swing pose in player_hd.png
const SHEET_COLS := 22   # columns in player_hd.png (tools/gen_player_hd.py); rows are Facing
const SIT_COL := 21      # column of the sitting-on-the-ground pose (campfire rest)
const CAST_WINDUP_FRAME := 8
const CAST_FOLLOW_FRAME := 9
const REEL_FRAME := 10   # 10 and 11 alternate
const CAST_FOLLOW_TIME := 0.3
const REEL_FPS := 6.0    # pose changes per second while reeling

static func fishing_frame(charging: bool, cast_age: float, reeling: bool, t: float) -> int:
	## Body pose column while fishing, or -1 for no fishing pose. Wind-up beats follow-through beats reeling.
	if charging:
		return CAST_WINDUP_FRAME
	if cast_age < CAST_FOLLOW_TIME:
		return CAST_FOLLOW_FRAME
	if reeling:
		return REEL_FRAME + int(t * REEL_FPS) % 2
	return -1

static func velocity(input: Vector2, speed: float = SPEED) -> Vector2:
	## 8-way: diagonal is normalized so it is not faster.
	return input.limit_length(1.0) * speed

static func facing_for(v: Vector2, current: int) -> int:
	if v.length() < 0.01:
		return current
	if absf(v.x) > absf(v.y):
		return Facing.RIGHT if v.x > 0 else Facing.LEFT
	if absf(v.y) > absf(v.x):
		return Facing.DOWN if v.y > 0 else Facing.UP
	return current  # pure diagonal keeps previous facing (no flicker)

static func walk_frame(t: float, moving: bool) -> int:
	## Frames 0,1,2 -> idle(0), step(1), idle-ish(2) cycle at ~8 fps.
	if not moving:
		return 0
	return [1, 0, 2, 0][int(t * 8.0) % 4]

static func facing_tile(pos: Vector2, facing: int, tile: int = 32) -> Vector2i:
	var dir: Vector2i = [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0)][facing]
	return Vector2i(floori(pos.x / tile), floori(pos.y / tile)) + dir

static func accelerate(v: Vector2, input: Vector2, delta: float, speed: float = SPEED, grip: float = 1.0) -> Vector2:
	## Smooth start/stop: move toward the target velocity with ACCEL, brake with FRICTION. grip < 1 = slippery.
	## Letting go of the stick at sprint speed slides a few pixels (brake_slide) instead of stopping dead.
	var target := velocity(input, speed)
	var rate := (ACCEL if target.length() > 0.01 else FRICTION * brake_slide(v.length())) * grip
	return v.move_toward(target, rate * delta)

static func walk_frame_hd(t: float, moving: bool) -> int:
	## player_hd.png: column 0 idle, 1-6 walk cycle.
	if not moving:
		return 0
	return 1 + int(t * WALK_FPS) % 6

const WET_BANK_FACTOR := 0.8   # squelching along the water's edge
const WET_EDGE_A := 0.6        # fully wet below this distance from the water
const WET_EDGE_B := 1.2        # fully dry from here
const PATH_FACTOR := 1.1       # packed dirt paths are quicker

static func terrain_factor(sdf: float, on_path: bool) -> float:
	## Speed multiplier from the ground under the feet. sdf >= 0 is land; the first tile of
	## land next to the water is wet. Water itself is blocked by collision, so this never
	## needs a deep-water case.
	if sdf < 0.0:
		return 0.6  # wading (dock gaps, future shallow ford)
	var dry := PATH_FACTOR if on_path else 1.0
	# Wet sand blends into dry ground over a short band, so the speed never jumps at a tile edge.
	return lerpf(WET_BANK_FACTOR, dry, smoothstep(WET_EDGE_A, WET_EDGE_B, sdf))

static func footstep_due(prev_frame: int, frame: int) -> bool:
	## A footfall lands when the walk cycle enters frame 2 or 5 (feet pass the body) from another frame.
	return frame != prev_frame and (frame == 2 or frame == 5)

static func wet_grip(rain: float, on_path: bool) -> float:
	## Rain turns dirt paths to mud: slower to start and slower to stop (a little slide). Grass keeps more grip.
	var k := 0.45 if on_path else 0.25
	return 1.0 - k * clampf(rain, 0.0, 1.0)

static func wet_speed(rain: float, on_path: bool) -> float:
	## Mud also drags: paths lose their speed bonus in heavy rain.
	return 1.0 - (0.12 if on_path else 0.04) * clampf(rain, 0.0, 1.0)

static func heat_mult(season: int, tod_hours: float, rain: float) -> float:
	## Summer afternoon heat (11:00-17:00, peak 14:00) saps up to 4% of walking speed; rain cools it off.
	if season % 4 != 1 or tod_hours <= 11.0 or tod_hours >= 17.0:
		return 1.0
	var k := 1.0 - absf(tod_hours - 14.0) / 3.0
	return 1.0 - 0.04 * k * (1.0 - clampf(rain, 0.0, 1.0))

static func cold_mult(season: int, tod_hours: float, rain: float) -> float:
	## Winter small hours (22:00-07:00, deepest 03:00) stiffen the legs by up to 3%; rain makes it a touch worse.
	if season % 4 != 3:
		return 1.0
	var h := fmod(tod_hours + 24.0, 24.0)
	var dist := minf(absf(h - 3.0), 24.0 - absf(h - 3.0))
	if dist >= 5.0:
		return 1.0
	var k := 1.0 - dist / 5.0
	return 1.0 - 0.03 * k * (1.0 + 0.3 * clampf(rain, 0.0, 1.0))

static func crisp_mult(season: int, tod_hours: float, rain: float) -> float:
	## Autumn (season 2) dry mornings 07:00-11:00, best at 09:00: cool crisp air lends a spring to the step, up to +2%.
	if season % 4 != 2 or tod_hours <= 7.0 or tod_hours >= 11.0:
		return 1.0
	var k := 1.0 - absf(tod_hours - 9.0) / 2.0
	return 1.0 + 0.02 * k * (1.0 - clampf(rain, 0.0, 1.0))

static func chill_mult(season: int, tod_hours: float, rain: float) -> float:
	## Winter (season 3) dry evenings 18:00-22:00, deepest at 20:00: numbing cold stiffens the stride, down to -2%.
	if season % 4 != 3 or tod_hours <= 18.0 or tod_hours >= 22.0:
		return 1.0
	var k := 1.0 - absf(tod_hours - 20.0) / 2.0
	return 1.0 - 0.02 * k * (1.0 - clampf(rain, 0.0, 1.0))

static func balmy_mult(season: int, tod_hours: float, rain: float) -> float:
	## Summer (season 1) dry dusk 19:00-22:00, best at 20:30: soft warm air lifts the stride up to +1.5%.
	if season % 4 != 1 or tod_hours <= 19.0 or tod_hours >= 22.0:
		return 1.0
	var k := 1.0 - absf(tod_hours - 20.5) / 1.5
	return 1.0 + 0.015 * k * (1.0 - clampf(rain, 0.0, 1.0))

static func fresh_mult(season: int, tod_hours: float, rain: float) -> float:
	## Spring (season 0) dry late afternoons 16:00-19:00, best at 17:30: soft fresh air lifts the stride up to +1.2%.
	if season % 4 != 0 or tod_hours <= 16.0 or tod_hours >= 19.0:
		return 1.0
	var k := 1.0 - absf(tod_hours - 17.5) / 1.5
	return 1.0 + 0.012 * k * (1.0 - clampf(rain, 0.0, 1.0))

static func thaw_mult(season: int, tod_hours: float, rain: float) -> float:
	## Winter (season 3) dry middays 11:00-15:00, best at 13:00: low sun takes the edge off the cold, up to +1% on the stride.
	if season % 4 != 3 or tod_hours <= 11.0 or tod_hours >= 15.0:
		return 1.0
	var k := 1.0 - absf(tod_hours - 13.0) / 2.0
	return 1.0 + 0.01 * k * (1.0 - clampf(rain, 0.0, 1.0))

static func dew_grip(season: int, tod_hours: float, rain: float, on_path: bool) -> float:
	## Spring and summer (0, 1) dry dawns 05:00-08:00, worst at 06:30: dew on the grass trims grip up to 6%; paths stay dry.
	if on_path or season % 4 > 1 or tod_hours <= 5.0 or tod_hours >= 8.0:
		return 1.0
	var k := 1.0 - absf(tod_hours - 6.5) / 1.5
	return 1.0 - 0.06 * k * (1.0 - clampf(rain, 0.0, 1.0))

static func frost_grip(season: int, tod_hours: float, rain: float, on_path: bool) -> float:
	## Winter (3) dry mornings 05:00-11:00, worst at 07:00: frost glazes the ground, grip down up to 8% on grass, half that on paths.
	if season % 4 != 3 or tod_hours <= 5.0 or tod_hours >= 11.0:
		return 1.0
	var k := 1.0 - absf(tod_hours - 7.0) / (4.0 if tod_hours > 7.0 else 2.0)
	var cut := 0.08 * k * (1.0 - clampf(rain, 0.0, 1.0))
	return 1.0 - (cut * 0.5 if on_path else cut)

static func leaf_grip(season: int, rain: float, on_path: bool) -> float:
	## Autumn (season 2): rain-soaked fallen leaves are slick, worst on paths where they pile up.
	if season % 4 != 2:
		return 1.0
	return 1.0 - (0.15 if on_path else 0.07) * clampf(rain, 0.0, 1.0)

static func spring_wet_speed(season: int, rain: float, on_path: bool) -> float:
	## Spring (season 0): rain turns open ground to mud, up to -6% speed; paths stay firm.
	if season % 4 != 0 or on_path:
		return 1.0
	return 1.0 - 0.06 * clampf(rain, 0.0, 1.0)

static func snow_speed(season: int, on_path: bool) -> float:
	## Winter snow drags on open ground (-8%); trodden paths are cleared a little (-3%).
	if season % 4 != 3:
		return 1.0
	return 0.97 if on_path else 0.92

static func snow_grip(season: int, on_path: bool) -> float:
	## Frozen paths are icy: slower to start and stop. Powder on grass keeps most grip.
	if season % 4 != 3:
		return 1.0
	return 0.8 if on_path else 0.93

const ICE_DEPTH := 0.55   # the first shallow ring (cells sit at sdf -0.5 / -0.9); the shader shelf grows 0.22..0.64 tiles out

static func on_ice(season: int, sdf: float) -> bool:
	## Winter ice shelf on the shallows beside a lake bank (ground.gdshader grows it from 0.22 tiles out).
	return season % 4 == 3 and sdf < 0.0 and sdf >= -ICE_DEPTH

static func ice_grip(season: int, sdf: float) -> float:
	## Slippery: slow to start and slow to stop (compare icy paths 0.8, powder 0.93).
	return 0.3 if on_ice(season, sdf) else 1.0

static func ice_speed(season: int, sdf: float) -> float:
	## Frozen shallows are firm ground, not wading (0.6): a brisk but careful 0.88.
	return 0.88 if on_ice(season, sdf) else 1.0

const SPRINT_MULT := 1.45
const SPRINT_DRAIN := 3.0   # energy per second

static func sprint_mult(wants: bool, moving: bool, energy: float) -> float:
	## Sprint only while moving with at least 1 energy left.
	return SPRINT_MULT if (wants and moving and energy >= 1.0) else 1.0

static func sprint_cost(dt: float) -> float:
	return SPRINT_DRAIN * dt

## Grip while riding a faster mount: the faster, the more it slides and the wider it turns (1.0 = on foot).
static func ride_grip(speed_mult: float) -> float:
	return clampf(1.0 - (speed_mult - 1.0) * 0.6, 0.45, 1.0)

const SPRINT_RAMP_UP := 2.6    # multiplier units/s: ~0.17 s from walk to full sprint
const SPRINT_RAMP_DOWN := 3.6  # eases back a little faster than it builds

static func sprint_ease(cur: float, target: float, dt: float) -> float:
	## Sprint builds up and winds down instead of snapping (inertia of effort).
	var rate := SPRINT_RAMP_UP if target > cur else SPRINT_RAMP_DOWN
	return move_toward(cur, target, rate * dt)

const SLIDE_MIN_FRICTION := 0.4   # sprint-speed braking uses 40% of the normal friction
static func brake_slide(speed: float) -> float:
	## Friction multiplier while braking from `speed`: full friction at walking pace, down to 0.4x at a full sprint.
	var lo := SPEED * 1.1
	var hi := SPEED * SPRINT_MULT
	return lerpf(1.0, SLIDE_MIN_FRICTION, clampf((speed - lo) / (hi - lo), 0.0, 1.0))

static func slide_dust_amount(speed: float, input_len: float) -> int:
	## Letting go of the stick at sprint pace kicks a small puff for each ~0.1 s of the slide (0 when walking or still pushing).
	var lo := SPEED * 1.15
	if input_len > 0.1 or speed < lo:
		return 0
	return clampi(1 + int((speed - lo) / 25.0), 1, 4)

const SKID_MIN_SPEED := 55.0

static func is_skid(v: Vector2, input: Vector2) -> bool:
	## A hard reversal (input roughly opposite to a fast current velocity) kicks up dust.
	if v.length() < SKID_MIN_SPEED or input.length() < 0.5:
		return false
	return v.normalized().dot(input.normalized()) < -0.35

static func skid_dust_amount(speed: float) -> int:
	## Particle count grows with the speed being shed (3..8).
	return clampi(2 + int(speed / 30.0), 3, 8)

## Speed factor while a tool swing is playing: you plant your feet (0.35x) and ease back to full speed over the last 0.06 s.
static func swing_slow(tool_left: float, floor_mult: float = 0.35) -> float:
	if tool_left <= 0.0:
		return 1.0
	return lerpf(1.0, floor_mult, clampf(tool_left / 0.06, 0.0, 1.0))

## How hard a tool plants your feet: heavy tools (axe, pickaxe, club) stop you, medium (hoe, scythe) slow you, light ones barely do.
static func tool_plant(tool: String) -> float:
	match tool:
		"axe", "pickaxe", "club":
			return 0.35
		"spear":
			return 0.45
		"hoe", "scythe":
			return 0.55
		"watering_can", "rod", "hand", "":
			return 0.85
	if tool.begins_with("axe") or tool.begins_with("pickaxe"):
		return 0.35
	return 0.7

const SNEAK_MULT := 0.55

static func sneak_mult(wants: bool, moving_or_not: bool = true) -> float:
	## Holding Ctrl crouches: slower, but wild animals notice you from half as far (HuntModel.scare_scale).
	return SNEAK_MULT if wants and moving_or_not else 1.0

const BOOTS_MULT := 1.08

static func boots_mult(boots_in_bag: int) -> float:
	## Carrying leather boots (crafted from hide) is a flat +8% walking speed.
	return BOOTS_MULT if boots_in_bag > 0 else 1.0

## Leather boots bite the ground: grip x1.1 with boots in the bag.
static func boots_grip(boots_in_bag: int) -> float:
	return 1.1 if boots_in_bag > 0 else 1.0

## Exhaustion drag: below 25 energy you trudge, easing to 0.8x at empty (full speed above 25).
static func tired_mult(energy: float) -> float:
	if energy >= 25.0:
		return 1.0
	return lerpf(0.8, 1.0, clampf(energy / 25.0, 0.0, 1.0))

## A heavy pack also makes starts and turns sluggish: full bag = 0.8x grip (same 80%..100% ramp as load_mult).
static func load_grip(fraction: float) -> float:
	if fraction <= 0.8:
		return 1.0
	return lerpf(1.0, 0.8, clampf((fraction - 0.8) / 0.2, 0.0, 1.0))

## Tired legs are slow to start and turn too: grip eases from 1.0 at 25 energy to 0.75 at empty.
static func tired_grip(energy: float) -> float:
	if energy >= 25.0:
		return 1.0
	return lerpf(0.75, 1.0, clampf(energy / 25.0, 0.0, 1.0))

## Heavy pack: a bag under 80% full costs nothing, a full bag slows you to 0.9x (fraction = used slots / all slots).
static func load_mult(fraction: float) -> float:
	if fraction <= 0.8:
		return 1.0
	return lerpf(1.0, 0.9, clampf((fraction - 0.8) / 0.2, 0.0, 1.0))

const SURFACE_EASE := 7.0   # 1/s: ground speed changes blend over ~0.15 s instead of snapping

static func surface_ease(cur: float, target: float, dt: float) -> float:
	## Speed multiplier from the ground blends toward the new surface (no jolt stepping onto path, wet bank or mud).
	var k := 1.0 - exp(-SURFACE_EASE * maxf(dt, 0.0))
	return cur + (target - cur) * k

const BUMP_MIN_SPEED := SPEED * 1.4   # only a real sprint stumbles
const BUMP_MIN_LOSS := 0.6            # share of speed lost in one frame (head-on, not a glancing slide)

## Speed shed against an obstacle this frame: `pre` is the intended velocity, `post` what move_and_slide left.
## Returns 0 for glancing slides or walking pace; otherwise the lost speed (px/s).
static func bump_impact(pre: Vector2, post: Vector2) -> float:
	var ps := pre.length()
	if ps < BUMP_MIN_SPEED:
		return 0.0
	var lost := ps - post.length()
	if lost < ps * BUMP_MIN_LOSS:
		return 0.0
	return lost

## Stumble after a head-on bump: {"stagger": seconds of slowed legs, "slow": speed floor, "shake": camera px, "dust": puffs}.
static func stumble(impact: float) -> Dictionary:
	if impact <= 0.0:
		return {"stagger": 0.0, "slow": 1.0, "shake": 0.0, "dust": 0}
	var k := clampf((impact - BUMP_MIN_SPEED * BUMP_MIN_LOSS) / (SPEED * 1.5), 0.0, 1.0)
	return {"stagger": 0.25 + 0.3 * k, "slow": 0.55, "shake": 0.8 + 1.2 * k, "dust": 2 + int(3.0 * k)}

## Leg speed factor while staggering: floor right after the hit, easing back to 1 as the timer runs out.
static func stagger_mult(left: float, total: float, floor_mult: float = 0.55) -> float:
	if left <= 0.0 or total <= 0.0:
		return 1.0
	return lerpf(1.0, floor_mult, clampf(left / total, 0.0, 1.0))

## Carving: a hard turn at speed bites less than a straight run. 1 straight on or standing, down to 0.7 for a full reversal at sprint speed.
static func turn_grip(v: Vector2, input: Vector2) -> float:
	if input.length() < 0.01 or v.length() < SPEED * 0.5:
		return 1.0
	var c := v.normalized().dot(input.normalized())   # 1 straight, -1 reversal
	var sharp := clampf((0.5 - c) / 1.5, 0.0, 1.0)    # 0 for gentle bends, 1 for a reversal
	var fast := clampf((v.length() - SPEED * 0.5) / (SPEED * 0.9), 0.0, 1.0)
	return 1.0 - 0.3 * sharp * fast

## Crouched steps are sure-footed: grip x1.2 while sneaking (turns and stops snap, no slide).
static func sneak_grip(sneaking: bool) -> float:
	return 1.2 if sneaking else 1.0

## Push-off: the first steps from a standstill grip a little harder (x1.25 at rest, fading to 1 by 30% of walk speed), so starts feel crisp.
static func pushoff_grip(v: Vector2, input: Vector2) -> float:
	if input.length() < 0.01:
		return 1.0
	return 1.0 + 0.25 * clampf(1.0 - v.length() / (SPEED * 0.3), 0.0, 1.0)

const MUD_MAX_SPEED_LOSS := 0.07   # fully caked boots cost 7% walking speed

static func mud_load(cur: float, rain: float, on_path: bool, moving: bool, dt: float) -> float:
	## Mud on the boots (0..1): builds up while walking on rain-soaked grass (rain > 0.2), 1 per ~25 s of heavy rain;
	## wears off on paved/dirt paths (~8 s) and slowly everywhere else, so it vanishes soon after the rain stops.
	if moving and not on_path and rain > 0.2:
		return clampf(cur + dt * (rain - 0.2) / 0.8 / 25.0, 0.0, 1.0)
	var shed := (1.0 / 8.0) if (on_path and moving) else (1.0 / 40.0)
	return clampf(cur - dt * shed, 0.0, 1.0)

const MUD_SPECKS := [Vector2i(-6, -1), Vector2i(4, -1), Vector2i(-4, -3), Vector2i(2, -4), Vector2i(-7, -5), Vector2i(6, -3), Vector2i(0, -2), Vector2i(-2, -6)]

static func mud_specks(load: float) -> Array:
	## Dried-on mud splashes on the boots and shins, in feet-origin pixels: [{x, y, w, a}]. None below 5% load,
	## more and bigger as the load rises (up to all 8), and the oldest specks fade first as it wears off.
	var out: Array = []
	if load < 0.05:
		return out
	var n := clampi(int(ceil(load * float(MUD_SPECKS.size()))), 1, MUD_SPECKS.size())
	for i in n:
		var p: Vector2i = MUD_SPECKS[i]
		var fade := clampf((load * float(MUD_SPECKS.size()) - float(i)) / 1.0, 0.0, 1.0)
		out.append({"x": p.x, "y": p.y, "w": 2 + (1 if load > 0.6 and i < 4 else 0), "a": 0.55 + 0.4 * fade})
	return out

static func mud_speed(load: float) -> float:
	return 1.0 - MUD_MAX_SPEED_LOSS * clampf(load, 0.0, 1.0)

## Storm wind: above rain 0.6 a daily wind blows; walking into it costs up to 6% speed, walking with it adds up to 3%.
static func wind_angle(day: int) -> float:
	return fposmod(float(day) * 2.399963, TAU)

static func wind_mult(rain: float, angle: float, input: Vector2) -> float:
	if rain <= 0.6 or input.length() < 0.1:
		return 1.0
	var storm := clampf((rain - 0.6) / 0.4, 0.0, 1.0)
	var along := input.normalized().dot(Vector2.from_angle(angle))   # +1 with the wind, -1 into it
	return 1.0 + storm * (0.03 * along if along > 0.0 else 0.06 * along)

## A storm gust (peak 0..1, GustMath.peak) leans on you: up to 26 px/s downwind at full peak in a storm, none below rain 0.6,
## and a heavy bag (fill 0..1) holds you steadier by up to 40%; crouching (braced) halves it. Added to the walker's velocity, never to the facing.
static func gust_shove(rain: float, angle: float, peak: float, fill: float = 0.0, braced: bool = false) -> Vector2:
	if rain <= 0.6 or peak <= 0.0:
		return Vector2.ZERO
	var storm := clampf((rain - 0.6) / 0.4, 0.0, 1.0)
	return Vector2.from_angle(angle) * 26.0 * storm * clampf(peak, 0.0, 1.0) * (1.0 - 0.4 * clampf(fill, 0.0, 1.0)) * (0.5 if braced else 1.0)

static func draw_slow(power: float) -> float:
	## Walking with the bowstring back: from a careful 0.75x down to a creeping 0.4x at full draw.
	return lerpf(0.75, 0.4, clampf(power, 0.0, 1.0))
