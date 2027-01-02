# Plan (the runner checks items off in order; reorder allowed, cutting is not)

Rule: one pillar at a time; every new feature must connect to at least one other. Never leave `main` broken.

## Phase 0: Pre-production (weeks 1-4)
- [x] Godot 4 project scaffold (project.godot, scenes/, scripts/, assets/, tests/), run headless
- [x] Art: generate placeholder 32x32 grass/dirt/path tiles as PNG via a Python script (tools/gen_art.py)
- [x] Art: water tile (2 depth shades) + tree + rock + player sprite placeholders
- [x] Art: yellow interactable outline shader/helper
- [x] Core loop doc + save/load skeleton + input map
- [x] Name check note (Steam/itch/trademark) recorded in docs/NAME_CHECK.md

## Phase 0.5: Art pass to the owner's reference (docs/ART_TARGET.md) - owner priority 2026-11-16
- [x] Detailed original sprites (pine, oak, bush, rock, shore stones, lily pads, reeds, fish, dock, bearded player) via tools/gen_sprites.py
- [x] Painted ground shader: water depth + submerged boulders + ripples, mossy shore stones, layered grass, dirt path
- [x] Water decor placement (lily pads, reeds, swimming fish shadows) + dock at shore near spawn, camera zoom 2
- [x] Soft drop shadows under trees, rocks, bushes, player
- [x] Tree/reed wind sway (vertex shader) and lily pad bob (done in the Ongoing list; ticked run 14)
- [x] Prop reflections/darkening in water; dock shadow on water (soft dark silhouette under the planks, 2026-11-18)
- [x] Higher-detail player (more frames, tool-use poses) and NPC base (player_hd 32x48; NPC base = tools/gen_npcs.py villager sheet, run 14)
- [x] Bank height: raised grass edge over shore stones (3/4 depth illusion) (done in the Ongoing list; ticked run 14)
- [x] Farm soil, crops and HUD/hotbar art in the same style (replace rect placeholders) (hotbar/HUD framed art done in runs 14/29; remaining crop art folded into Ongoing)

## Ongoing: Graphics & Physics polish (2+ items EVERY run, never finished; see RUNBOOK 5b)
- [x] Run 171: Physics/feel: spring dry late afternoons 16:00-19:00 (best 17:30) bring soft fresh air, up to +1.2% stride (PlayerMath.fresh_mult, tested) (CLAIMED 2027-01-02)
- [x] Run 166: Graphics: spring pollen motes drift on dry spring midday air 10:00-16:00, peak 13:00 (PollenMath, tested, drawn in AmbientView) (CLAIMED 2026-12-31)
- [x] Run 168: Graphics: summer dusk midge swarms, tiny dark dots circling in loose clouds on dry summer evenings 18:00-21:30, peak 19:45 (MidgeMath, tested, drawn in AmbientView) (CLAIMED 2027-01-01)
- [x] Run 165: Physics/feel: frost-slick dry winter mornings 05:00-11:00 trim grip up to 8% on grass, half on paths (PlayerMath.frost_grip, tested) (CLAIMED 2026-12-31)
- [x] Run 164: Graphics: autumn dawn mist wisps drift low over dry ground 05:30-09:30 (MistMath, tested) (CLAIMED 2026-12-30)
- [x] Run 163: Physics/feel: dew-wet grass at dawn (05:00-08:00, spring/summer, dry) trims grip up to 6% off paths (PlayerMath.dew_grip, tested) (CLAIMED 2026-12-30)
- [x] Run 161: Physics/feel: cool crisp air on dry autumn mornings 07:00-11:00 lends up to +2% walking speed (PlayerMath.crisp_mult, tested) (CLAIMED 2026-12-29)
- [x] Run 160: Graphics: wild animals pant (faster, bigger breath puffs) after bolting, recovering in ~6 s (per-critter winded, AmbientMath.winded_step, tested) (CLAIMED 2026-12-29)
- [x] Run 159: Physics/feel: rain turns open spring ground to mud, up to -6% speed, paths stay firm (PlayerMath.spring_wet_speed, tested) (CLAIMED 2026-12-29).
- [x] Run 158: Graphics: sprinting leaves you winded: breath puffs come up to 2.2x faster and 1.25x bigger, easing off in ~6 s (AmbientMath.winded_step/breath_rate, tested). [ ] next: NPC breath after a chase
- [x] Run 157: Physics/feel: wet fallen leaves make autumn rainy ground slick, grip -7% grass / -15% paths (PlayerMath.leaf_grip, tested) (CLAIMED 2026-12-28). [ ] next: breath faster after sprinting
- [x] Run 154: Graphics: spring blossom petals tumble down and sway across dry days 08:00-18:00 (PetalMath, tested) (CLAIMED 2026-12-27)
- [x] Run 147: Physics/feel: crouched steps are sure-footed, grip x1.2 while sneaking (PlayerMath.sneak_grip, tested) (CLAIMED 2026-12-25)
- [x] Run 151: Physics/feel: leather boots grip the ground better (PlayerMath.boots_grip, tested) (CLAIMED 2026-12-26)
- [x] Run 144: Graphics: winter frost glints on the grass in cold dry mornings (FrostMath, tested) (CLAIMED 2026-12-24)
- [x] Run 146: Graphics: golden-hour pollen motes drift and glow warm gold over dry fields 17:00-20:00 (GoldenMath, tested) (CLAIMED 2026-12-24)
- [x] Run 143: Physics/feel: crouching (sneak) braces against storm gusts, shove halved (PlayerMath.gust_shove brace, tested) (CLAIMED 2026-12-23)
- [x] Run 142: Graphics: dawn dew glints on the grass (DewMath, tested) (CLAIMED 2026-12-23)
- [x] Run 123: Graphics: built farmhouse upgrades show in the room (hanging pack, copper pan rack, cellar hatch with preserve jars; tools/gen_upgrades.py; screen homeup; before: nothing changed indoors).
- [x] Run 156: Graphics: breath puffs grow and travel with the cold (AmbientMath.breath_reach 0.8-1.3x, tested). [ ] next: breath faster after sprinting
- [x] Run 155: Physics/feel: winter small hours (22:00-08:00, deepest 03:00) stiffen the legs up to 3%, a bit more in rain (PlayerMath.cold_mult, tested). [ ] next: breath puffs sync with cold
- [x] Run 119: Graphics: faint streaks of moving air run downwind across the view in each gust, stronger on stormy days (GustMath, screen gust; before: gusts only moved leaves). Physics/feel: streetball bucket replays at half speed from match-tick frames (HoopReplay, tested). [ ] next: gust streaks on the sea and in the city, a gust that flaps awnings and washing
- [x] Run 118: Graphics: litter differs by tree (pine needle pairs in twos and threes, capped acorns off the oaks; screens leaves, needles). Physics/feel: acorns drop, bounce, roll with grass friction, ignore wind and whirls, and a boot sends them rolling (LeafMath, tested 30 vs 120 fps). [ ] next: a gust line on windy days, acorns as forage
- [x] Run 113: Graphics: campfire smoke reads by day (pale puffs, shaded underside) and it and chimney smoke draw above roofs, trees and cars (screen campfiretall); wild finds sit on a pale ground glow. Physics/feel: a loose bumper hangs off a badly hit nose or tail and swings on an under-damped spring with speed, road, kerbs and crashes, with a clack and drag sparks (BumperMath, tested frame-rate independent; screen bumper). [ ] next: listen to the clack, smoke from chimneys bent by the daily wind
- [x] Run 112: Graphics: AI traffic cars dent, scrape and crack their windscreen on the side you hit them, and ~15% carry old scuffs (AiDents, CarDents.bold; before /tmp/r112/aidents_before.png clean cars after knocks; screen aidents); wild finds on the meadow with a contact shadow and a glint (screen forage). Physics/feel: moving overtakes on the avenue with acceleration-aware pass kinematics (CityTraffic.pass_run, closed form checked against a numeric run), sight distance for oncoming traffic, the crossing inside the swing taken first, softer body yaw (screen cityovertake); forage stalks lean away from you on an under-damped spring (WildForage.lean_step, frame-rate independent). [ ] next: loose bumper rattle, AI-vs-AI knocks
- [x] Run 111: Graphics: dents (dark crease, lit lip, bare metal), paint scrapes and a cracked then shattered windscreen on your car where it was hit, worse with lower health, wiped by repair (CarDents; before /tmp/r111/before pristine at 18% health; screen cardents). Physics/feel: crash crumple, a hit throws the sprung body toward the impact with a hop, then it rocks back (CarBody.crash_kick, tested frame-rate independent). [ ] next: dents on AI cars after knocks, a loose bumper that rattles at speed
- [x] Run 110: Graphics: white reverse lamps inboard of the tail lamps with a cool light pool behind the bumper at night (CarLamps.reverse_spot; before /tmp revB: only red tail lamps while backing; screen carreverse); a drawn leather-glove icon for the bare-hand slot (was the word "hand"). Physics/feel: brake to a full stop, hold 0.35 s, then reverse (VehicleMath.reverse_hold/reverse_ok, step allow_reverse; tests/test_reverse_gate.gd, frame-rate independent); seated breathing idle and a lean toward the fire (CampfireMath.idle_pose, tested). [ ] next: reversing beeper on vans, city overtaking
- [x] Run 109: Graphics: child sprite sheet for Pip and Wren (tools/gen_kids.py, KidLook; big heads, short limbs, Pip ginger in a yellow raincoat, Wren dark pigtails in a green dress) replaces shrunken adult villagers; drawn tail/brake, head, blinker and hazard lamps on your own car (CarLamps.player_signal). Physics/feel: sit by the campfire on an under-damped spring (drop, small settle bump, rise) with a new sit column in player_hd.png (CampfireMath.sit_step, tested frame-rate independent). Sound: blinker relay tick from your dash and from blinking cars near you (CarLamps.blink_edge/tick_gain). [ ] next: reverse lamps, seated idle breathing, kids in the plaza crowd
- [x] Run 108: Graphics: drawn car lamps (tail, head, amber blinkers with a dark rim, hazards) on all AI cars (before /tmp traffic frame had only a red glow cone; screens overtakesignal, fleet). Physics/feel: open-road overtaking on an eased lane-change curve with yaw, sight-distance and bend rules (RoadTraffic pass math, tested frame-rate independent). [ ] next: indicator tick sound, lamps on the player's car, brake-light flicker on the race rivals
- [x] Run 107: Graphics: grey smoke column off the campfire, leaning further downwind as it climbs; rain beats the flames squat and red, dims the light and hisses steam off the stones (before /tmp/r107b bright fire in rain; screen campfirerain). Physics/feel: smoke puffs on exact-drag substeps with lift that fades and wind shear growing with height (CampfireMath.smoke_step, tested frame-rate independent). [ ] next: smoke over tall props (z), sit pose by the fire, rain puts out an unroofed fire after hours
- [x] Run 106: Graphics: built campfire with looping flames and a flickering warm light pool (strongest at night). Physics/feel: embers on fading buoyancy + exact drag, drifting downwind (CampfireMath.ember_step, tested). [ ] next: rain dims the fire with hiss puffs, campfire smoke column bent by the wind
- [x] Run 105: Graphics: steam wisps rise off wet clothes, faint outdoors and thick beside a stove (IceMath.steam_puff/steam_rate; screen drystove). Physics/feel: drying rate by heat, 1x outdoors, 2.5x in a room, 6x beside a stove (IceMath.dry_step, tested frame-rate independent). [ ] next: outdoor campfire heat, breath puffs in winter air
- [x] Run 69: Graphics: race start light gantry + launch/finish banners + win confetti (RaceStartView; before: instant start, plain yellow label). Physics/feel: held grid, false-start penalty and reaction launch bonus that fades (RaceStart, tested). [x] run 70: lap-split gap to your best lap on the race HUD (RaceModel.split_delta, green ahead/red behind, tested). [ ] next: rival brake lights, grid slot marks, rolling-start option
- [x] Run 58: seated rider and new horse art, mounted hop physics, arrow water splash, weighted arrow push. [x] run 59: standing horse matches the ridden one, new cow art + cow rider rig, rails snap and scatter splinters (RailBreak tested). [x] run 65: rider sleeves tan (gen_mount.py). [ ] next: rider blanket/saddle only when worn, rivals break rails too
- [x] Run 43: Graphics: wooden bag, chest and bus windows; silver/gold ore, rail, cart and Stone Warden art; boss floor warning rings, rock shadows, dust. Physics: mine-cart rail physics (slope, pumping, brake, corner jolt, sprung buffers, ramming monsters; CartMath tested) and falling rocks that speed up. [ ] next: cart spark light, Warden footstep shake, puddle reflections of props, stronger cast wind-up silhouette
- [x] Run 38: Graphics: storm wind bends trees, bushes, reeds and tufts downwind with a fast flutter (WeatherMath.tree_wind, prop shader global) and torn leaves race past the camera. Physics: arrow ballistics (drag, storm drift, swept hit test) + drawing slows your walk (PlayerMath.draw_slow), tested. [ ] next: bollard lamp night glow, puddle reflections of props, drawn-bow player pose frames, bow twang/impact particles
- [x] Run 37: Graphics: six working props on the Port Halden quay (lobster pots, gull barrel, crates, rope, bollard lamp; HarbourProps, tools/gen_dock.py). Physics/feel: storm rain leans with the daily wind (WeatherMath.slant/streak, tested). [ ] next: wind on trees, bollard lamp night glow, puddle reflections
- [x] Run 36: Graphics: working-quay props beside the spawn dock (crates, barrel, net, drying rack, fish basket; tools/gen_dock.py; before: empty dock edges). Physics/feel: storm wind (PlayerMath.wind_mult: headwind -6%, tailwind +3% above rain 0.6, daily wind angle; tested). [ ] next: dock props at the harbour, wind-blown rain slant matching the wind angle, wind on trees
- [x] Run 24: Graphics: footstep dust takes the ground colour (green flecks on grass, tan on dirt/path, grey on asphalt, white in snow; AmbientMath.step_dust_color, tested; before: always tan). Feel/physics: a nearly full bag slows you to 0.9x (PlayerMath.load_mult from Inventory.fill_fraction, tested). [ ] next: residents seen in windows, porches art, crows with scarecrow reaction, car thieves leave a hot-car trail (police recognise hot cars)
- [x] Run 23: Graphics: city home windows are dark sky-blue glass unless someone is awake at home (Household.window_lit; before: every window baked orange all day; screenshots 19:35 lit vs 23:35 dark at 180,9). Feel/physics: woken residents shove the intruder out (Household.shove, HitMath knockback, -3 energy, tested). [ ] next: dust on sand, residents seen in windows, porches art
- [x] Run 22: Graphics: red siren flash + glowing alarm panel + screen pulse when a home alarm trips (AlarmMath, tested; before: silent rooms). Feel/physics: footstep noise indoors, sneaking (Ctrl) is silent and sprinting loud (RobberyModel.step_noise_rate, tested). [ ] next: porches art, dust on sand, crows with scarecrow reaction
- [x] Run 21: Graphics: crows perch on ripe uncovered crops by day (CrowMath.perch_cells/peck/flee_offset, tested) and flap off when you come within 72px; before: empty ripe fields all day. Feel/physics: exhaustion drag below 25 energy (PlayerMath.tired_mult 1.0->0.8, tested). [ ] next: crows with scarecrow reaction, dust on sand, rest-sit when tired, car crumple smoke
- [x] Run 20: Graphics: battered cars (<60% health) trail dark engine smoke (GearModel.smoke_rate/alpha, tested), anvil sprite with glowing bar in the workshop. Feel/physics: engine kit raises the speed clamp (VehicleMath.step top_mult), grip tyres, bumper guard, vests soften bites (tested). [x] sparks when forging (menu spark fan, tested). [ ] next: crows landing on crops, dust on sand, cloud shadows over water
- [x] Run 19: Graphics: lamp-lit dust motes drifting in the mine, monster death splat bursts, slime squash-and-stretch hop, ladder tiles with a glow (before: mine was static and flat). Feel: monster bites knock the player back by weight (crab 1.2, slime 0.75, bat 0.45) with a small shake; crab shells soak 35% of club damage (CaveModel.bite_force/slime_squash/crab_damage, tested). [ ] next: crows landing on ripe crops, dust on sand, car crumple smoke, falling rock dust in caves
- [x] Run 18: Graphics: dawn crow flock (CrowMath, tested). Feel: car crash dust/debris by impact speed (VehicleMath.crash_dust, tested). [ ] next: crows landing on ripe crops, dust on sand, car crumple smoke
- [x] Run 17: Graphics: cold-weather breath steam (AmbientMath.breath_cold/age/puff, winter all day, autumn/spring mornings; before: no cue for the cold). Feel: hoe dig swing + soil clods (HitMath.hoe_angle/clod_velocity, tested). [ ] next: breath from NPCs and animals, crow flock sprite flying off at dawn (crow.png exists), dig dust on sand, cloud shadows over water
- [x] Run 12: Graphics: held fishing rod with charge/cast/bite poses (RodMath tested). Physics: planting your feet during a tool swing (PlayerMath.swing_slow 0.35x, tested). [ ] next: fishing cast pose frames, swing slow only for heavy tools
- [x] Run 42: Graphics: fishing body poses (cast wind-up, throw, reeling) + swinging build doors with a lamp-lit doorway + the legendary shadow in the water. Physics: verlet fishing line (sags, bows in storm wind, snaps taut on a bite, bobber tugs with the fish, reddens before it snaps; FishingLine tested). [ ] next: stronger wind-up silhouette, door swing for town buildings, line wake on the water, puddle reflections of props
Rule: add new items at the bottom whenever one is ticked, so this queue never runs dry.
- [x] Run 40: Graphics: wooden market-stall window with striped awning, item icons, tabs and scrolling (before: plain black text box whose 29-line BUY list ran off the screen). Physics: football ball (height, rolling friction, bounce, curl, posts/boards) and a wet pitch that skids further and bounces lower (FootballBall, tested). [ ] next: same wooden style for the craft/garage/cook menus, wet-ground car braking spray, bag icons in dialogue
- [x] Run 29: Graphics: crops sway in the wind (CropMath.sway: shear grows with growth stage, neighbours out of phase, gust envelope) and watered soil twinkles (CropMath.glint); before: static crops. Feel/physics: letting go of the stick at sprint speed slides ~15px (PlayerMath.brake_slide, tested; stop distance < 24px). [ ] next: crop sway reacts to the player walking through, rain-darkened soil, slide dust puff
- [x] Run 28: Graphics: porches on townhouse-style homes (steps, mat, railings, pots, lantern; tools/gen_porch.py; check screen 'porch'; before: flat door). Feel/physics: ground speed now eases between surfaces over ~0.15 s (PlayerMath.surface_ease, tested; before: speed snapped on stepping onto path/wet bank/snow). [ ] next: dust on sand, residents seen in windows, residents answer the door, bench glow at night
- [x] Run 27: Graphics: ridden horses kick up ground-coloured hoof dust at a gallop (MountMath.dust_rate, tested; --ride-demo + check.sh screen 'ride'; before: silent gallop). Feel/physics: a standing mount catches its breath 1.6x faster than a walking one (MountMath.regen_rate, tested). Key legend panel (F1 toggles). [ ] next: dust on sand/asphalt tiles for mounts, rider bob by gait, legend rebinding
- [x] Run 26: Graphics: gravel dust behind galloping derby runners. Feel/physics: derby slipstream (DerbyModel.draft_mult, tested). [ ] next: derby dust in the open world for ridden horses, residents seen in windows, porches art
- [x] Run 25: Graphics: dim green lantern glow at the alley dealer after dark (night_lights, per-light dim meta; before: dark alley, after: readable green pool). Feel/physics: a full bag also cuts acceleration grip to 0.8x (PlayerMath.load_grip, tested). [ ] next: breath steam from animals/NPCs, residents seen in windows, porches art, hot-car trail
- [x] Run 16: Graphics: drifting cloud shadows by day (CloudMath, world-anchored soft ellipses in AmbientView, none at night/rain/fog, softer in winter). Physics: car wall hits bounce 30% off the wall, scrape keeps 80% and the nose is shoved away (VehicleMath.crash_response, tested). [ ] next: cloud shadows slide over water, car crumple dust, rain streak on windshield
- [x] Run 15: Graphics: boot tracks in winter snow (PrintMath.snow/snow_alpha, PrintView; before: bare snow, after: blue-grey dents with a lit rim that fade over 22 s). Physics: winter snow drag -8% on grass and icy paths (PlayerMath.snow_speed/snow_grip, tested). [x] snow spray on footsteps (AmbientMath.step_puffs, tested). [ ] next: footprints on sand/dirt, breath steam in cold mornings, ice on water edge
Graphics:
- [x] Run 13: road barricades with warning sign at story gates (before: roads just ran into the city on day 1; after: the road visibly ends at a striped barrier). [x] Run 14: soft two-step shadow on the water south-east of causeways/roadside banks (ground shader, warped path-mask lookup). [ ] next: [x] wet footprints on paved ground in rain (PrintMath + PrintView, tested, screen prints), reflections of pedestrians in puddles
- [x] Port Halden plazas: checkered slab tone, terracotta inlays, 8 planters (run 11). [ ] Next graphics ideas: shadow under bridges/causeways on water, [x] wet footprints on paved ground in rain (PrintMath + PrintView, tested, screen prints)
- [x] Port Halden asphalt with painted lane dashes, paved sidewalk slabs, crisp cell-exact street edges (ground shader, texelFetch); city window glow and streetlamp pools at night
- [x] Zebra crossings (CityModel.zebra, bars across the avenue and the streets) and a curb shadow/lit lip between sidewalk and street (ground shader). [x] wet-asphalt shine and puddles in rain (ground shader `wet`, World.set_wet)
- [x] Harbour quay in the paved-slab shader look (grey stone, sunlit curb) instead of orange dirt
- [x] Wind sway shader on trees, bushes, reeds (top moves, base fixed, whole-pixel steps, gusts)
- [x] Lily pads bob/drift and part around the player (reeds parting still to do)
- [x] Raised grass bank over shoreline stones (3/4 height illusion: stone face under north banks, sunlit grass lip)
- [x] Higher-detail player sheet 32x48 (6-frame walk, generic tool-swing pose) via tools/gen_player_hd.py
- [x] Held tool sprites sweep during the swing (hoe, can, axe, pickaxe, rod, club; tools/gen_tools.py, HitMath.swing_angle). Per-tool body poses done in run 47
- [x] Sun glints on water (twinkling single pixels in ground shader)
- [x] Foam rings at dock posts (DockFoam)
- [x] Light rays on water
- [x] Ambient particles: drifting leaves, fireflies at night, dust when running (AmbientView/AmbientMath)
- [x] Long evening shadows (ShadowMath: shadows lean west in the morning, east at dusk, stretch near the horizon, fade at night; World.apply_sun). [ ] warm point lights at night (lanterns, windows partly done)
- [x] Rain waters crops at day end (FarmModel.rain_water)
- [x] Weather: rain (drops + splashes, overcast darkening, seeded per day; WeatherMath)
- [x] Weather: rain ripples on water (WeatherMath.ripple, elliptical rings)
- [x] Weather: morning fog (WeatherMath.fog_for_day/fog_now, overlay)
- [x] Weather: storm lightning (WeatherMath.lightning_flash, full-screen flash on storms >=0.8 rain; thunder_delay for audio later)
- [x] (tools/run_tests.sh wrapper added) Test runner: fail the run when any SCRIPT ERROR / parse error appears in the output (found 2026-11-17: errors were printed while TESTS said 0 failed)
- [x] Tool-hit feedback: wood chips, stone sparks, screen shake (squash on hit still to do)
Physics / feel:
- [x] Run 13: camera recentre when standing still + per-tool swing plant (tested). [x] Run 14: sprint zoom punch (CameraMath.sprint_zoom: 4% kick out when a sprint starts, decays in ~0.3 s, holds 5% out while running; tested). [ ] next: tyre squeal audio, landing squash after a jump/fall
- [x] Drift smoke by surface (VehicleMath.smoke_style: white tyre smoke on asphalt, tan dust on paths, olive dust on grass, thin in rain, puffs scale with slide angle; tested). [x] drift leaderboard (run 14: DriftBoard top-5, rank in the drift toast, E on the circuit flag shows it, saved; tested) [x] tyre squeal audio (run 14: SquealMath level by slip/surface/rain, procedural looping noise, no assets; untested by ear)
- [x] Circuit kerb rumble (VehicleMath.rumble: shake + 8% grip loss on red/white kerbs) and slipstream drafting (VehicleMath.slipstream, up to +8% top speed behind a rival), both tested
- [x] Graphics: car headlights (cone beams) + tail lights at night, brake lights flare (VehicleMath.light_levels). [x] tyre marks linger 40 s on the circuit (skid_life, tested)
- [x] Physics: pit-lane/infield speed limit (DriftScore.pit_cap) and drift scoring on the circuit (DriftScore: multiplier by drift time, banks on clean exit, crash loses it, best saved). [ ] drift leaderboard/ghost, tyre squeal audio
- [x] Car high-speed understeer (VehicleMath.steer_scale: up to 40% less steering at top speed; tested)
- [x] Car tyre grip by surface (VehicleMath.surface_grip: asphalt 1.2, path 0.95, grass 0.7, wet bank 0.5, rain slicks asphalt most), wired into the car step
- [x] Car is capped to half speed on city sidewalks (VehicleMath.surface_cap sidewalk, tested). [x] skid mark opacity by surface (VehicleMath.skid_alpha: asphalt strongest, rain washes out) and kerb bump (VehicleMath.kerb_bump: fast drop onto a sidewalk/quay loses up to 25% speed + camera jolt, tested). [ ] tyre squeal audio
- [x] Player acceleration + friction (no instant start/stop), tested in PlayerMath
- [x] Rounded/capsule player collider + corner sliding so you do not snag on trees
- [x] Trees and bushes fade semi-transparent when the player is behind them (player now y-sorts with props)
- [x] Footstep signal synced to walk frames (audio later); wet-bank slowdown, faster on paths
- [x] Knockback + hit-stop + whole-pixel shake framework (HitMath, wired to axe/pickaxe)
- [x] Vehicle physics prototype math (drift, grip, handbrake) for the car slice
- [x] Reeds part when the player walks through (ReedMath + prop shader push)
- [x] Squash/stretch on tool swing (HitMath.squash, tested, wired to player sprite)
- [x] Shop BUY tab data-driven (items.json buy/buy_price; wood for building)
- [x] Planet price multipliers (data/planets.json, Shop/ShopMenu world-aware, tested)
- [x] Shop BUY tab: bait (worm/glow, data/bait.json; faster bites, wider reel bar). Tool upgrades still to do
- [x] Fish journal (count + best size per species, saved, shown on catch)
- [x] Fishing: bait (consumed per cast)
- [x] Fishing: rod upgrades (data/rods.json, buy in shop, stacks with bait)
- [x] Fishing: journal screen (J: silhouettes until caught, count, best size, depth/season hints; FishJournal.rows tested). [x] legendary fish events (run 42: every 5th day from day 8 one uncaught legendary is sighted: note, circling shadow + sparkles, boosted bite beside it in its hours; 3 new legendaries; FishEvents tested)
- [x] Water: reflections of trees/rocks/bushes/player on the surface (flipped, tinted, wobbling)
- [x] Footprints on dirt paths (FootprintMath/View, fade)
- [x] Grass tufts sway near the player (gen_tufts.py sprite, WorldGen.tufts, ReedMath push, wind sway)
- [x] Camera: tiny look-ahead in walk direction (integer-snapped), hard limits at chunk edge (soft clamp math in CameraMath, unused yet)
- [x] Vehicle: wire VehicleMath into a drivable car node (enter/exit, skid marks, tyre smoke on drift)
- [x] Build: save/restore verified in-game, door open/close animation [x] (run 42: 5-frame swing near the player + creak/latch sounds, DoorMath tested); save/restore verified in-game [x] (run 42: --save-roundtrip in check.sh; fixed: the game never loaded its save), wall autotiling view [x] (run 14: build_wall_auto.png 16-frame sheet via gen_build.py, walls+doors link, free ends keep the outline)
- [x] Day/night: warm lanterns that light the ground (Lantern + PointLight2D, DayNight.lamp_strength)
- [x] Physics: rain makes paths muddy (PlayerMath.wet_grip/wet_speed: slower start, longer slide)
- [x] Sprint (Shift/B): PlayerMath.sprint_mult/cost, drains energy; cops outrun walking at 4+ stars so sprint is the escape
- [x] Car hits knock pedestrians/cops over (CombatModel.car_hit + HitMath knockback, hit-and-run heat)
- [x] Collision polish: shoreline collision follows the painted shore (ShoreMath, bilinear sdf, 8px runs; --show-collision debug)
- [x] Run 51 graphics: Port Halden ground redrawn: small paving stones, raised kerbs with lit lip and shade, gutters, drain grates, manholes, asphalt wear, chipped paint. [ ] next: a separate plaza and quay pattern, dropped kerbs at crossings, rain puddles on pavements
- [x] Run 51 physics/feel: walkers and named residents leap clear of fast cars (CarDodge, tested, --dodge-demo); the car body bounces as each axle crosses a kerb (CarBody.bump, tested; not seen moving). [ ] next: hands-on strength, dogs and animals dodge too, AI traffic heaves
- [x] Run 51 Phase 3 slice: the city remembers (3 near misses in 90 game minutes get reported; residents who jumped or saw a crime say so; saved) and weekend routines (days 6 and 7, plaza spots spread out). [ ] next: homebody errands, weekday name on the HUD, apologising or gifts to make it up
- [x] Run 51 readability: hints, goals, story and room text use {action} tokens that follow rebound keys, with a guard test. [ ] next: car, theft and commute prompts still pass through KeyBinds.adopt; give them tokens

## OWNER PLAYTEST 2026-11-18 (human hands-on; do these BEFORE Phase 3 slices, top to bottom)
- [x] K quest log did not close (stale canvas redraw after close; StoryView now redraws on toggle)
- [x] Camera too close: default zoom 1.5x (TargetMath.ZOOMS 1/1.5/2/3, +/- cycles; tested)
- [x] Wanted HUD looked bad: drawn badge with 5 stars that fill with heat + red/blue siren strip when seen (WantedHud, tested); cops lighter police-blue instead of black faces
- [x] Hunting: club hits wild animals (HuntModel + AnimalView.hunt), drops raw meat / hide / feathers, boar fights back, game restocks overnight; new deer, rabbit, boar sprites (gen_wildlife.py), more wildlife around the start (WILD table), Grilled Meat recipe. [x] run 35: snares (Snares pure model, SnareView, shop 55, hotbar slot 0 cycles to it, forest/meadow catches overnight, rain halves them, wear out after 6 catches, saved, tested) [x] run 36: butcher block in the workshop (ButcherView, data/butcher.json: jerky, leather, snare bait x2, leather vest -10% damage), baited snares (+20% catch chance, richer table, bait eaten nightly, saved; tested) [x] run 38: bow (hold to draw, release; arrows drag + drift in storm wind, stick in trees/ground and can be taken back; key 8 swaps club/bow; BowMath/BowView), fists on the hand slot, hunting licence at the Town Hall + ranger heat/fines (RangerModel); tested
- [x] First 30 seconds: new game starts with hoe, axe, hand and seeds; C opens the craft menu (wood -> can, scythe, club, rod, pickaxe; ToolKit/CraftView, data/crafting.json, saved, old saves own everything), unowned hotbar slots dim, goal line says chop wood + craft the can. [x] run 28: carpenter bench beside the farmhouse (E opens the craft menu) and a gold tutorial arrow on the screen edge pointing at the nearest tree, then the farmhouse bed (GoalArrow tested). [x] run 43: copper/iron axe, hoe and watering can forgeable from bars at the anvil (pickaxes since earlier; shop still sells them)
- [x] Crops: show growth time (days left / stage bar on hover), and redo hoed-dirt, crop and watering art (they look bad) (CropInfo hover label + stage bar, new soil rows and sprout art; tested)
- [x] Fishing: character visibly holds the rod (RodMath: leans back while charging, whips forward on release, tip dips on a bite, flexes while reeling; line starts at the tip). [x] fish jumping out of the water (run 14, LeapMath). [x] cast/reel player pose frames (run 42: wind-up, follow-through, two reel frames in all 4 directions)
- [x] Chopping: tree should fall, then be chopped into logs you pick up (TreeFall: last hit topples the tree, trunk needs 2 chops, wood drops; tested. logs not saved)
- [x] Map: M world map with the town, roads, circuit, harbour, player marker (owner could not find the town) (MapModel/MapView: M opens terrain+roads+regions+POIs+player dot, fuel stations in orange with nearest-fuel hint; tested)
- [x] Race start line: R only works at a start line (chequered strip beside the parked car, or the circuit line), prompt tells you where to drive (RaceModel.gate_near, StartGateView). Fuel gauge + fuel stations on the map done; still: bigger car, race start line prompt), mark fuel station(s) on the map/prompt where to refuel; race must start at a marked start line, not wherever you press R
- [x] Energy bar: make energy readable (bar + number in the HUD) (HudBars: green/amber/red bar with number, blinks when low; car fuel gauge while driving)
- [x] Movement/sprint/camera feel pass: camera drifts back onto the player after 0.35 s standing still (CameraMath.recenter, tested); swing slow depends on the tool (PlayerMath.tool_plant: axe/pickaxe/club 0.35, hoe/scythe 0.55, can/rod/hand 0.85, tested). [x] sprint zoom punch (run 14). [ ] hands-on check by owner
- [ ] Graphics overall: owner says nothing feels real; [x] run 69: racing feel (RaceStart: three-light gantry, held grid, reaction launch, winner banner + confetti; sports feel was done in runs 14-58, so this item's graphics part is closed except the owner's hands-on check) raise the art bar toward docs/ART_TARGET.md (characters, farm tiles, UI), sports/racing feel. Run 14: [x] UI: framed wooden HUD panel (day dial with sun/moon, date, time, coin + $1,234 money, energy bar inside; HudText.dial/money_text tested; right-aligned text no longer spills). [x] characters: villager sheet replaces tinted clones. [x] hotbar: wooden tray, inset parchment slots, lifted gold-framed pick, name tag above it, outlined counts. [ ] [x] farm tiles (run 29: crops sway in the wind by stage, wet soil twinkles; CropMath tested), sports/racing feel
- [x] Story-first start: data/gates.json locks Port Halden, harbour and circuit until the Vance visit (step vance_car, day 3), the Highlands until the ledger visit, the Vance yard until the debt is cleared. StoryGate/Keeper bounces walker or car back with a message, red-white road barricades (tools/gen_barrier.py) stand on the roads and vanish when the story opens them; demo flags bypass (use --gated to test). Tested. [x] map shows locked regions (run 14: red hatching over gated chunks, LOCKED tags on POIs, short hints from gates.json; MapModel.locked_regions tested). [x] NPC hint about the closed road (run 14: every other talk a villager gossips about a still-closed road, data/gates.json "gossip", Dialogue.gate_gossip tested). [ ] planets gate (rocket)

## Phase 1.5: Feel & polish (OWNER PRIORITY 2026-11-17, do these BEFORE new Phase 2/3 items; order chosen by owner: feel first)
Owner choices: mouse+keyboard like Stardew; houses are enterable (yours, NPCs', shops, robbery targets). Stardew-inspired.
Controls + camera (1, 9)
- [x] Mouse support: tile cursor (yellow in reach), left-click uses the tool on that tile, right-click interacts, wheel changes slot, Ctrl+wheel or +/- zoom (TargetMath, CursorView, legend line)
- [x] Tab/I opens the inventory screen
- [x] Context action: E talks/opens doors/enters/rides already, and now harvests a ripe crop on the faced or underfoot tile with any tool in hand (ContextAction, tested). [x] pick up drops (they fly to you) / open chest (E in the farmhouse; ticked run 60); also on-screen key hints shown in a small bottom-right legend, rebindable later [x] run 27: KeyLegend (foot/car/mount/indoors rows, F1 toggle, drawn bottom-right by Hud, tested); drops already fly to you so no E pickup needed
- [x] Camera zoom 1-3 (Ctrl+wheel, +/-) with a quick glide; look-ahead, pixel snap, shake and edge limits kept
- [x] Camera dead-zone follow (small free box before the camera moves), softer map-edge clamp
- [x] Camera zooms out one step while driving the car or riding the horse
Items, pickup, inventory (2, 3, 4)
- [x] Dropped items in the world (DropMath/DropsView; trees, rocks and crop harvests now drop pickups that pop, bob and magnet to you; fish/loot still go straight to the bag): chopped wood, stone, crops, loot, fish scraps drop as small bobbing sprites that magnet to the player within ~48px and are picked up (ItemDrop node + pure DropMath, tested; stack merges when full)
- [x] Item icons (tools/gen_items.py -> assets/sprites/items.png + data/item_icons.json; used by drops, still to wire into hotbar/inventory/shop): 16x16 icon per item in data/items.json (wood, stone, turnip, egg, milk, fish, seeds, bait...) via tools/gen_items.py; icons used in hotbar, inventory, shop, drops
- [x] Hotbar UI: icon slots with counts, selected highlight, selected-tool name, keys 1-9/0 (durability/quality tint still to do)
- [x] Inventory screen (Tab): 30-slot icon grid, hover tooltip (name, sell price), click-to-move/merge/swap, S sort, X trash, money + energy (item descriptions and tabs later)
- [x] Item rarity/quality border colours (normal/silver/gold like Stardew) and item names with plurals
Farming + working the land (7)
- [x] Tilled soil autotile (connected furrows, darker wet soil), 5-stage turnip + generic crop sprites (tools/gen_farm.py, FarmModel.stage), dirt puff on tilling; harvest pops as pickups
- [x] Weeds sprout on fallow tilled soil overnight (deterministic, capped at half the fields, block planting) and the new scythe (hotbar 9, frame 7) cuts them for fibre (FarmModel.spawn_weeds/cut_weed, saved). [x] scythe cuts wild grass tufts for hay (run 14: World.cut_tuft, grass puff, hay icon, cows/sheep/horses eat hay before turnips, tested). [x] Hoe dig animation (run 17: HitMath.hoe_angle lift/chop/drag-back, 5 soil clods fan away from the player, tested)
- [x] Watering can holds 20 water (refill by using it on water, bar on the hotbar slot, saved; WaterCan). [x] 3x1 line upgrade (done via hoe/can tiers). [x] Sprinkler (shop 120, hotbar 0, waters 3x3 each night, hand picks it up, saved; gen_sprinkler.py). [x] scarecrow (run 17: craft 6 wood+3 fibre+2 hay, slot 0 cycle, crows eat up to a third of ripe crops a night unless a scarecrow is within 6 tiles; FarmModel.crow_raid/scared, saved, sprite + icon)
- [x] Skill xp + levels (SkillModel: farming/foraging/mining/fishing, +5%/level bonus harvest, shown in bag, saved). [x] Seed packets by season: potato (spring), tomato (summer), pumpkin (autumn) with icons, shop, wrong-season message; press the seed key again to cycle seeds; ripe fruit tinted. [x] crop quality: silver/gold crops by farming level (QualityMath, items share the base icon, cooking accepts them, rarity borders). [x] fertiliser (run 14: craft 2 hay + 1 fibre -> 3 in the C menu, item recipes in crafting.json, hotbar slot 0 cycles sprinkler/crab pot/fertiliser, +12% gold chance on the next harvest, green flecks on the soil, saved; tested)
Wood chopping (8)
- [x] Trees take 5 axe hits with canopy wobble + falling leaves, topple away from you (ChopFx), leave a stump (gen_stump.py) and drop wood pickups; regrow after days (run 47: sap/seed drops and saplings done)
- [x] Axe upgrades (copper/iron) cut faster (ResourceNodes.hit power param done and tested; need items/shop); logs and big stumps need a better axe
Fishing (6)
- [x] Fishing visuals: line from the rod tip, bobber that bobs/dips, splash rings, "!" alert, framed reel bar with the fish icon (BobberMath, FishingWorldView). Hold-to-cast done (power bar, 2-7 tiles, CastMath; farther = deeper water)
- [x] fish pop out of the water onto the player (run 14: LeapMath arc with 1.5 flips, ground shadow, water drops, landing squash; tested; --leap-demo). [x] treasure chests in the mini-game (run 14: 18% of reels, keep the bar on the chest to open it while the fish slips, loot only if the fish is landed; Fishing.treasure_loot tested). [x] Fish icons (every fish has its own icon in items.png, used by the reel bar, bag and journal; checked run 38), [x] crab pots placeable (shop 150, hotbar 0 cycles sprinkler/crab pot, fill overnight, hand empties; CrabPots tested, saved) and legendary River King + journal screen
Houses, buildings, graphics (5, 10)
- [x] Interior system: E at a door -> fade -> room (InteriorModel layouts, InteriorView, 16 interior sprites via tools/gen_interior.py), walk out through the door gap to return to the exact outside spot; barn, workshop, farmhouse walk-in, other houses after picking the lock
- [x] Farmhouse placed near the start with a bed (E sleeps: next day, crops grow, autosave). [x] storage chest in the farmhouse (E near it: ChestView, click/shift-click moves stacks, saved; ChestModel tested). [x] kitchen/cooking (farmhouse stove: CookView, 6 recipes in data/recipes.json, dishes restore energy, right-click a dish in the bag to eat; CookModel tested). [x] NPC home furniture (run 18: layout_for gives each city home its own furnishing, tested). [x] (checked run 43: done by earlier runs: residents homes, shop counter, workshop, loot furniture, dogs, footstep noise) NPC houses and the market/workshop interiors with counters; robbery loot inside rooms (dogs, noise) reusing RobberyModel
- [x] (chimney smoke + window lights at night done; existing sprites already have shingles/windows) Building art pass: roofs with shingle detail and chimney smoke, windows that glow at night, porches, painted wood trim, fences/gates, paths; new building sprites via tools/gen_town.py
- [x] Graphics pass: tile transitions, seasonal colours, flowers, water foam, UI frame, outlines, porches (run 28: porch_house.png overlay with mat, steps, railings, flower pots and lantern on every townhouse-style front; before: bare door slab)

- [x] Graphics: clustered meadow flowers in 6 colours that sway and bend away from you (tools/gen_flowers.py)
- [x] Graphics: lapping white shore foam in the ground shader (2026-11-18)
- [x] Graphics: grass-to-path transition in the ground shader (dark fringe, lit blade tips, grass creeping onto the dirt rim). [x] seasonal ground/tree colours (SeasonMath: warm summer, orange autumn leaves/grass, frosted pale winter, flowers hidden; ground shader season_mul/frost; --season=N demo flag). [x] fences autotile (build_fence_auto.png 16 frames, BuildView refreshes neighbours). [x] porches art (run 28)
- [x] Physics: camera look-ahead grows to 56px and the dead zone shrinks to 2x1 at car speeds (CameraMath.look_for_speed/box_for_speed, Player.ext_velocity, tested)
- [x] Physics: sprint inertia (PlayerMath.sprint_ease) and skid dust on hard reversals (is_skid). [x] mount stamina (MountMath, winded trot, bar; found already wired). [x] car top speed by ground (roads full, grass 0.82, wet bank 0.55, rain; VehicleMath.surface_cap)

## Backlog
- 2026-12-21 (run 135 Monday search, titles only): lists of 2026 Stardew-likes (Fields of Mistria etc.) https://www.pcgamer.com/games/best-farm-sims-games-like-stardew-valley/ ; weakest part vs them stays hands-on feel (unchecked by hand), no new feature found.
- 2026-12-10 (run 112 search, titles only): Stardew foraging: seasonal forageables per map area, foraging-skill professions (Gatherer double finds, Botanist best quality, Tracker shows finds on the edge of the screen) https://stardewvalleywiki.com/Foraging , https://stardewvalleywiki.com/Gatherer , https://stardewvalleywiki.com/Tracker . Ideas: a foraging perk that doubles finds sometimes and one that points at off-screen finds; region tables (forest mushrooms, shore shells).
- 2026-12-08 (run 94 search, titles only): home decorating as expression; grid-free clutter placement https://www.pcgamer.com/games/life-sim/tales-of-the-shire-embraces-a-clutter-core-experience-with-grid-free-decorating-for-your-hobbit-house , furniture quality-of-life wishes https://forums.stardewvalley.net/threads/quality-of-life-for-furniture.9335 . Weakest versus Stardew/Littlewood: your own house could not be changed (fixed first slice). Ideas (ours): small items on tables, rotate sofas, visitors who comment.
- 2026-12-08 (run 93 search, titles only): fishing quality-of-life in a former Stardew developer's upcoming life sim: https://www.gamesradar.com/games/simulation/former-stardew-valley-devs-upcoming-life-sim-has-a-brilliant-quality-of-life-feature-for-its-fishing-that-speaks-to-my-completionist-heart . Weakest versus Stardew/Littlewood/Moonlighter: after the ending there were no goals with a date on them, and neighbours never competed with you (both addressed: contracts, league). Idea (ours): show on the water which uncaught species are about.
- 2026-12-07 (run 86 search, titles only): rideable creatures as the reward for taming. Weakest versus Palworld/Starbound: one alien planet and nothing alien to ride (fixed: Verdance striders). https://palworld.wiki.gg/wiki/Rideable_Pals , https://pcgamer.com/palworld-mounts . Ideas (ours): mount stamina fed by plumes, strider races through the ferns, saddle bags that add bag slots.
- 2026-12-01 (run 62 search, titles only): staged ship building as visible progress; weakest versus Starbound/Stardew: late-game ore and the boss core had nowhere to go and Act 3 had no object in the world (fixed first slice). Idea: let each finished part change something you can use (cabin = bed on the pad). https://pcgamer.com/starbound-creator-outlines-future-player-progression https://techradar.com/gaming/consoles-pc/starfields-ship-builder-makes-me-feel-like-a-kid-again additions (2026-11-17 research)
- 2026-12-01 (run 59) Weakest vs Moonlighter: selling was one click with no performance (fixed first slice: the fish auction). Reference list, titles/links only: https://saschb2b.github.io/game-mechanics/games/moonlighter-2/shop-pricing , https://siliconera.com/?p=709874 , https://primagames.com/tips/moonlighter-2-shop-guide-pricing-furniture-perks-explained . Ideas (ours): shoppers' faces react to your farm shop prices; a monthly produce auction.
- 2026-11-30 (run 56) Weakest vs Core Keeper/Terraria: one melee weapon (fixed first slice: sword and spear). Reference list, titles/links only: https://xgamingserver.com/blog/core-keeper-best-weapons-guide/ and https://screenrant.com/valheim-spears-swords-better-weapon-stronger-attack-combat/. Next idea (ours): a charged heavy attack per weapon.
- Living townsfolk (2026-11-30, run 51; search gave titles only): https://www.thegamer.com/stardew-valley-teaches-an-important-lesson-the-world-doesnt-revolve-around-you/ , https://gamedeveloper.com/design/breaking-down-gta-v-s-pedestrian-dialogue-system-an-analysis-with-speculative-examples , https://anv.itch.io/the-year-after/devlog/176557/how-to-make-npcs-feel-alive . Weakest part vs GTA 2 / Stardew / Citizen Life: people ignored the player's car and every day was the same (both addressed). Our own ideas: rainy-day routines, remarks about your job or car colour, ways to win back a resident.
- Chunk streaming / roads (2026-11-18, run 4): https://forum.godotengine.org/t/how-to-build-a-2d-open-world/105697 , https://godotengine.org/asset-library/asset/5268 (Chunk Loader), https://docsearch.algolia.com/mcp/docs/repo/theduckcow/godot-road-generator (road generator ideas). Weakest part of Starstead vs Core Keeper/Palworld this run: the world was one 64x64 pond-map; fixed by E1/E2. Next weakest: nothing to do outside the homestead (no NPCs/animals/cars beyond it) -> E3 city block.
- Game juice / feel (2026-11-17, run 3): small feedback on every action (screen pop, particles, banner) is what makes Stardew-like tool use satisfying: https://eolt.org/articles/game-feel/ and https://sites.google.com/view/game-dev-guide/home/construct/game-juice . Weakest part of Starstead vs Stardew this run: level/reward feedback (fixed: fanfare + skill bars) and interaction clarity (context action started). Ideas: crop quality stars, tool-use body poses, mount stamina.
- Stardew-like satisfaction comes from small visible progress each day (skill levels, quality stars, tool upgrades) plus low-stress loops: https://www.popsci.com/health/stardew-valley-psychology-farming/ and https://mechanicsofmagic.com/?p=1915 . Weakest part of Starstead vs Stardew: progression feedback (no levels/upgrades before today) -> added skills + axe upgrades; next: pickaxe/hoe/can upgrades, level-up fanfare, crop quality stars.
- [x] Pickaxe upgrades (pickaxes.json, copper/iron, shop). [x] Hoe/watering-can upgrades (copper/iron: till/water 2-3 tiles in a line, can 40/60 water; LineMath, hoes.json, cans.json, icons, shop). [x] skill-based perks (level 5 choices) (run 42: 8 perks, wooden two-card chooser, P reopens, saved)
- [x] Level-up fanfare (LevelFx sparkle ring + rising banner, skill-coloured, fishing too) and coloured skill bars in the bag (LevelFxMath, tested)
- [x] Floating \"+2 Wood\" pickup labels with item icons (FloatFx/FloatMath, tested)

## Phase 1: Prototype (months 2-3)
- [x] Player scene: CharacterBody2D, 8-way move from input map, test movement vector math
- [x] Camera2D follow with integer pixel snap
- [x] 4-direction facing + walk-cycle placeholder animation
- [x] HUD: clock, day, season, money labels bound to GameState
- [x] Day/night tint from GameClock (CanvasModulate), bedtime/pass-out to next day with save
- [x] TileMap world chunk (64x64) generated from seed, with collision
- [x] Nearest-target highlight (yellow outline on the faced tree/rock)
- [x] Interactable base class + interact prompt (Interactables registry, E prompt label)
- [x] Inventory model + hotbar UI (tests: stack, add, remove) [model + tool hotbar done; item-slot hotbar UI still to do]
- [x] Tool use on facing tile: hoe tills soil
- [x] Plant seed from crops.json, watering can waters
- [x] Crop growth per day tick, harvest gives item
- [x] Energy bar limiting actions (Stardew-style limiter)
- [x] Fishing: cast on water tile, bite timer
- [x] Fishing: reel mini-game + fish table in data/fish.json
- [x] Visible fish shadows in water
- [x] Axe chops trees (hits, drops wood, stump/regrow)
- [x] Pickaxe breaks rocks (drops stone)
- [x] Build mode: grid ghost placement with valid/invalid colour
- [x] Placeable floor, wall, door, fence consuming inventory
- [x] Roof piece, blueprint stamp (hut) and enclosed-room detection in BuildModel (tests)
- [x] Wire blueprint stamp key + roof/interior fade into BuildView
- [x] Shop logic: sell/buy functions with tests (scripts/shop.gd)
- [x] Shop UI: sell items to shop for money (market stall + ShopView)
- [x] Shop UI: buy seeds (tools: still to add to the BUY tab)
- [x] Car: workshop workbench opens a garage menu (repair, refuel, repaint for money; GarageModel tested, paint saved)
- [ ] Gate: fun in the first 10 minutes (log self-playtest in docs/PLAYTEST.md)

## Phase 2: Vertical slice (months 4-6)
- [x] NPC schedule model + data/npcs.json (NpcSchedule, tested)
- [x] NpcView: spawn NPC sprites, walk their schedule in the world, talk prompt
- [x] NPC A* pathing around trees/rocks/water (NpcPath, AStarGrid2D)
- [x] NPC dialogue box with per-NPC lines (data/npcs.json)
- [x] Town layout model (TownModel) + barn/workshop/houses placed near NPC places with collision and door prompts (art tools/gen_town.py)
- [ ] Town: enterable interiors, farm fences/field around the barn (run 14: paddock, footpaths, bare-earth field plot south of the barn), roads between buildings
- [x] One drivable car (CarView: E enter/exit, VehicleMath, fuel, skid marks, tyre smoke; crash damage, speed cap, wood repair near the workshop)
- [x] Robbery model (RobberyModel, data/loot.json: locks, lockpick, noise, loot, NPC memory/dog; tested)
- [x] One house to rob in play: RobberyView on town doors (E pick lock, E loot, noise wakes residents -> heat, memory)
- [x] Robbery: enter interior scene, dogs bark, police respond to noise (interiors + loot furniture existed; run 14: houses that got a dog from NPC memory now have a visible guard dog that wakes, chases and barks, each bark is noise toward waking residents -> heat; raw meat keeps it chewing; DogMath tested, gen_dog.py, --dog-demo)
- [x] Wanted-level model (WantedMath: heat, stars, decay, police count, fine; tested)
- [x] Wanted HUD stars + police NPC spawn + chase + arrest/fine (PoliceModel/PoliceView; car hit-and-run is the first crime)
- [x] Basic combat: club tool (key 8), swing cone, NPC/cop health + knock-out + knockback + assault heat (CombatModel/CombatView)
- [x] Stall theft (T at the market stall: 3 grabs/day, vendor may shout and raise heat; StallTheft tested). [x] car theft (run 24: CarTheft/CarTheftView, parked cars on Port Halden kerbs, E hot-wires by lock and street skill, alarms/owner witness add heat, sell at the garage chop shop; tested) [ ] combat on animals/dogs
- [x] Animal model (AnimalModel, data/animals.json: taming trust, production, riding, gear slots; tested)
- [x] Animal in play: wild chickens+horse roam/flee, feed turnips to tame (E), tamed follow + daily eggs, ride horse (AnimalView, saved)
- [x] cow and sheep roam, tame and give milk/wool (sprites, LOOK table). [x] pen: E on a fed tame animal toggles stay/follow, stayers wander within 56px of their spot and fences/walls block animals (AnimalModel.pen_target). [x] Animal gear (G next to a tamed animal wears/removes saddle, coat, armour from the bag; shop sells them; tint; AnimalModel.next_gear tested)
- [x] Job + race models (JobModel/RaceModel, data/jobs.json; tested)
- [x] Jobs in play: J key shift at barn/market stall/workshop (JobView: pay, xp ranks, rep, clock; saved xp)
- [x] Race in play: R while driving starts a checkpoint lap vs a rival driver, prize by place, best time (RaceView)
- [x] Races: L picks 1-3 laps, two visible rival cars, prize x laps, best time per lap count saved (also fixed: rivals no longer overwrite your best). [ ] race track on the roads, sports venues
- [ ] Gate: trailer-ready + Steam page text/screens

## Phase 3: Earth alpha (months 7-15)
- [ ] Full Earth map (farmland, forest, lake, city, caves), built as slices from docs/EARTH_MAP.md:
  - [x] E1 World streaming: 8x8 chunk grid (ChunkGrid/ChunkStream/ChunkView), seamless global noise + padded sdf/data texture, 3x3 chunks around the player built one per frame, choppable trees/rocks in neighbours, data/regions.json biomes + region banner, sea wall around the 512x512 world. [x] run 32: region wildlife (data/wildlife.json, RegionWildlife, herds stream in/out with chunks, capped 24) + fish shadows in neighbour lakes. [ ] NPC/car awareness outside the homestead, fish reflections, [x] run 33: saving node state (ResourceNodes.to_array/from_array: chopped/damaged trees and mined rocks persist across save/load, incl. streamed chunks not yet loaded; tested)
  - [x] E12 Bus network (run 36): BusModel (8 stops, distance fares, buses every 30 min 06:00-23:00, ride time by distance, story-locked regions refuse), BusStopsView shelters, BusView menu, clock advances by wait+ride, fade; tested. [x] bus in the city grid (stops city, city_bank, city_garage, city_hall since run 107; tested in test_bus; ticked run 133), [x] night bus (23:00 and 00:00, 3 stops; found run 108)
  - [x] E11 Road traffic + travellers (run 34): RoadTraffic pure rules (lane keeping, follow gap, honk, density by hour, hit stall/shove; tested) + RoadTrafficView: up to 6 cars on the branch roads and the spine with headlights at night, solid bodies you can crash into, stop and BEEP for you/your car/each other, 2 hikers by day, no traffic in the home chunk or story-locked regions. [x] car sounds (run 121: nearest 3 AI cars hum with distance falloff and Doppler, TrafficMath/TrafficFx), [x] overtaking (run 108), bus stops, [x] traffic in the city grid (run 55), hikers carrying loot
  - [x] E2 Roads: RoadNet (A* on a coarse grid over the water noise + string pulling) paints branches from the east-west spine to farmland, highlands, harbour, circuit, Vance and the lumber camp; the spine crosses lakes on causeways; dry-land signposts (E reads direction + steps). [ ] asphalt in the city (E3), bridges over rivers, bus stops
  - [x] E3 Port Halden block (CityModel): land-forced 53x51 city over four chunks, asphalt streets with lane dashes + paved sidewalks + plazas, avenue to the spine, 12 buildings (shop, police, cafe, bank, hospital, garage, town hall, 2 apartments, 3 townhouses), street lamps/benches/fountain, enterable interiors with working counters (shop menu, bank deposit/withdraw + 2%/day interest, hospital treatment, police fine desk clears wanted, cafe coffee, notice board, garage). Apartments/townhouses are lockable robbery targets. [ ] NPC routines in the city, [x] asphalt tile in car sound/skid (already built: SquealMath, VehicleMath.skid_alpha; box was stale, checked run 117), [x] shop stock per building (run 122: the General store adds hay, fertiliser, arrows the village stall lacks; items.json "city_stock"), [x] jail cells use (run 95)
  - [x] E4 Caves: CaveModel (drunken-walk cavern, copper/coal/iron by depth, daily ore respawn, torches, bats), CaveView (fade in from a cave mouth at the Highlands road end, miner lamp + torch PointLights, pickaxe mines ore with skill xp, club drives off bats that bite energy, bat wings drop), furnace in the workshop (SmeltView, data/smelting.json: copper/iron bars), 6 item icons. [x] multi-floor mines (run 19: 5 floors via CaveModel.generate(day, floor), ladders down at the far end, south exit climbs a floor, per-floor seeds, iron-richer + more ore deeper, slimes from floor 2, armoured rock crabs from floor 3, drops slime gel/crab shell, copper/iron pickaxes craftable from bars). [ ] [x] run 43: ore veins, silver (floor 3+) and gold (floor 4+), rideable mine cart on a rail per floor, Stone Warden boss hall (floor 6, weekly), silver/gold bars, Gold Pickaxe + Deepglow Lamp. [ ] next: cart that carries ore, a second boss attack pattern, boss hall decor, a use for silver/gold beyond the anvil
  - [x] E5 Harbour: HarbourModel (forced sea south of the harbour road end, paved quay + T-pier, lighthouse, moored boats, bollards, barrels), 4 sea fish (sardine/mackerel/tuna/swordfish; Fishing.pick_fish sea flag, no lake legend in the sea), weekly contest every 7th day 8:00-18:00 (board: $25 entry, sea catches add cm, ranks vs 3 rivals pay $300/150/75; HarbourState tested), night smuggling crate every 3rd night at the pier head (+20 heat, fence barrel in Port Halden pays $200+, refuses at 3+ stars). Art via tools/gen_harbour.py. [x] contest entry + crate pickup saved (HarbourState.to_dict), stone-slab quay (shader). [x] ferry (run 39, E13) [x] legendary sea fish, fish auction (both already built; box was stale, checked run 114)
  - [x] E6 Race circuit + sports venues: CircuitModel (forced-land oval asphalt track at chunk (1,6), kerbs, chequered start line, 12 checkpoints, grid slots, pit office + Sports Hall interiors, football pitch, grandstand/gantry), circuit licence ($150, races pay x3), SportsModel/SportsView (basketball free throws, penalty shootout, boxing bouts), art tools/gen_circuit.py. [x] run 40: football matches with teams: Halden Sunday League at the noticeboard beside the pitch (4 clubs, 4-a-side, pass/tackle/charged curled shots, keepers, two halves, table, 3-round season, champion bonus, rivals sharpen per title, wet pitch on rainy days; FootballBall/FootballMatch/FootballLeague pure + FootballView; saved; tested). [ ] next: football passing/shooting hands-on tuning, crowd sound during play, goal replays. [x] bike racing (run 44), [x] basketball matches with teams (run 45), [x] venue jobs (run 46)
  - [x] E7 Story Act 1 beats: StoryModel + data/story.json (9 beats in 3 quests: grandmother's letter, Vance visit, grandmother's notes), events/polls drive the chain, rewards, K quest log + banner (StoryView), goal line follows the story after day 1, Vance debt $2000 paid in $250 slices at the new Town Hall ledger desk (Shift+E all), saved. [x] Vance NPC with dialogue (suit outfit, stands at his yard gate), debt deadline (due day 28, $100 per late week up to $500, clerk's note, log shows fees), Act 2 "Two Roads" (visit the yard, talk to Vance, 10 rep on either road, rocket seat by a $5000 ticket or a keycard from the harbour fence; multi-trigger "any" + rep_any_min + debt_clear in StoryModel, tested) (run 14). [x] gate rolls away as soon as the seat is earned. [x] honest ladder: Rocket Yard Tech job at Vance's gate (honest rep 10, Yard Hand -> Rigger -> Launch Tech, within EconomyAudit caps). [ ] Act 2 heists inside the yard
  - [x] E9 City life: villager sheet tools/gen_npcs.py (8 beardless outfits, 3 hair styles, police cap; NpcLook) replaces tinted player copies for named NPCs and cops (cops now animate), CityFolk/CityFolkView pedestrians walk sidewalks + plazas, cross only at zebras (AStar over CityFolk.walkable), idle at shop doors, sit on benches, 16 by day / 2 at night, go back inside a door when the crowd thins, 1-2 beat cops; tested. [x] pedestrians react to crime: witnesses within 7 cells make it count as seen (PoliceView.witness_cb), everyone within 9 cells runs for the nearest safe door with a red "!", beat cops walk to the scene, "N witnesses saw that!" (CityFolk.witnesses/panics/flee_spot tested, --crime-demo). [x] car hits and club swings knock pedestrians down (CombatView.extra_targets; they lie still, then limp home through a door; --knock-demo), pedestrians keep personal space (CityFolk.separation, tested), wild animals stay off city/circuit/quay paving (AnimalModel.wild_ok, tested). [x] named residents on city door prompts (CityFolk.RESIDENTS, door_label, tested)
  - [x] E10 Vance Aerospace yard (run 14): VanceYard model (forced paved compound north of the Vance road end, razor-wire fence ring, shut hazard gate that opens with the rocket_seat step, launch pad, half-built rocket in scaffolding, hangar, fuel tanks, floodlights, crates; tested), art tools/gen_vance.py, wild animals kept out. [x] floodlights throw cold white pools at night (night_lights group). [x] two guard dogs patrol loops, chase you inside the fence and bite for -10 energy (YardGuard rules + YardGuardView, tested, check screen yarddog). [x] two crates inside the fence can be searched once a week for cash + metal, +2 street rep, theft heat (YardHeist, tested, saved as yard_looted). [x] run 37: Vance hangar heist (HangarHeist pure: 3 sweeping camera cones blocked by crates, detection meter, 3 cases to crack by holding E, walk out the door to bank $120-400 + bars + street rep, alarm = +robbery heat and nothing banked, weekly cooldown saved; HangarView overlay, E at the hangar door; tested) [ ] guards/patrols in the hangar, keycard door, Act 3 hook
  - [x] E8 Economy + balance pass: MarketModel (first 4 units/day full price, -3% per extra unit down to 55%, quarter of the glut remembered overnight, deterministic +-8% daily demand, shop list shows +/- trend, saved), EconomyAudit + tests/test_economy.gd lock the ladders (crop profit/day within 3x, job pay per energy rises by rank, no buy-sell exploit, tool tiers, smelting gain, fish prices match items.json). [x] run 123: bars as upgrade currency (second-tier farmhouse upgrades take copper/iron bars; club and pickaxe upgrades already did). [x] Vance debt deadline pressure (run 172: goal line names the sum and days left in the last 7 days, GoalText.debt_line tested), [ ] price boards per town, export/import prices between regions
- [x] All jobs (2026-11-23): chef, builder, miner, police officer, hospital doctor, astronaut trainee (needs Launch-pad career xp 100) join farmhand/delivery/mechanic/rocket tech, each 3 ranks with a per-rank perk (food, wood, ore, energy back, rep), workplaces in Port Halden + cave mouth + Vance gate (JobModel.pick_at/unlocked/perk, tested, EconomyAudit-balanced). [x] own business (run 17: BusinessModel cafe franchise, till counter in the Port Halden cafe, deed $1200 needs honest rep 3, upgrades $1800/$3000, nightly takings in the till capped at 7 days, saved, tested). [x] job mini-games (run 21: ShiftGame/ShiftGameView, every shift is a 5-round timing, arrow-sequence or balance game per job in data/jobs.json, score scales pay x0.7-x1.3, perfect = +5 xp and +1 perk item, Esc skips for normal pay; tested). [x] franchise staff/menu choices (already built; box was stale, checked run 123)
- [x] Story Act 2 city ties (2026-11-23): quest City Ties (race win, finish a fishing contest, promotion, boxing bout, 25 reputation) via GameState.stats + StoryModel stat_min, road-specific say_street text, progress counts in the K log; launch-pad step moved after it. [ ] Sports: car/bike racing, football, basketball, boxing, fishing contests, animal races
- [x] Mining caves, ore, smelting; forge/garage/workshop crafting (run 20: workshop anvil + ForgeView, data/forge.json: copper/iron vests -15%/-30% damage taken, engine kit +12% top speed, grip tyres +20% grip, bumper guard -35% crash damage; carried in the bag, GearModel tested). [x] swords/spears (run 56), [x] car body kits (run 57, fitted at the garage) (animal armour is in the forge)
- [x] Residents at home (run 23): data/households.json routines (worker/homebody/kid/nightowl), Household pure model, sleepers (int_sleeper + zzz) and awake residents inside city homes, wake threshold by sleep depth/awake/empty house, suspicion meter (sneak halves range), woken residents shove you out, door prompt says 'lights on', home windows only glow when someone is awake. [x] E talks to awake residents (grudge-aware greeting, tested). [x] run 28: neighbours call the police (Neighbours: noise through the walls fills a report meter faster with more awake residents in OTHER homes, 35 heat on the call, tested). [x] residents answer the door (run 54), [x] residents commuting visibly in the street (run 50)
- [x] Full building system incl. shops, garages, sports venues, locks/alarms/dogs/safes [x] bank guard and cameras (the vault wing job, BankJob; ticked run 55, was already built). [x] run 22: home safes (seeded per house, E cracks with a skill-based chance, cash $120-320, refill at 60% after a robbery), alarm panels (cut the wire or it trips at noise 35: siren, noise maxed, +30 heat; re-armed after a robbery, homes may install one), footstep noise indoors (sneak silent, walk 0.8/s, sprint 9/s; pauses decay), AlarmMath red siren flash. [x] run 29: after-hours locks on public buildings (data/hours.json, ShopHours tested: shop 8-20, bank 9-17 etc; closed doors can be picked by street skill, failure = heat + maybe alarm; inside, closed counters become a till to crack once per night, bank = $300-650 with 70% alarm). (dogs done; bank guards and cameras done in the vault wing) [x] run 92: protection for your own buildings (bolts, kennel, strongbox, night thief); shops, garages, venues, locks, alarms, dogs and safes are all in.
- [x] Animals: livestock resources (milk/wool/eggs/hides), taming, riding, animal clothing = gear (audited run 95: saddle, fur coat and armour layers are in the game) [x] animal derby (run 26: DerbyModel/DerbyView, 4 runners, hold Space to gallop vs stamina, best tamed rideable gives up to +12%, $20 entry pays 150/60/25, flag by the circuit pitch, tested). [x] run 27: derby betting (Up/Down before the gate: $25/50/100 stake, 1st x3, 2nd x1.5, tested). [x] derby with ridden animals in the open world (run 58: Meadow Cross-Country)
- [x] Honest vs street reputation (run 25): data/reputation.json 5 tiers each side; honest = shop buy -3..-10% / sell +2..+8% / fines -10..-40%; street = fence pay +5..+50%, heat cools +10..+30%, cheaper bribes, +1..2 lockpick skill; double life (both >= 30) cools heat +15%; back-alley dealer (Known+) sells lockpick set and bribes cops; K log shows both titles (tested). [ ] economy and balance pass for the new sinks, [x] honest-only perks at the bank (run 118: daily interest 2/3/4% and cap $200-500 by honest tier), [x] dealer stock by tier (smoke bombs, fake plates)
- [x] Story Acts 1 and 2 (run 61: Act 2 ends with the Moon Claim and the night test launch, which opens Act 3)
- [ ] Gate: Steam demo, then Early Access

## Phase 4: Beyond Earth (month 16+)
- [ ] Rocket building (run 62: built on the home pad; the flight is next); Moon (low gravity, domes/oxygen, greenhouse farming, lunar mining, buggy racing, Act 3)
- [ ] Interplanetary trade and smuggling [x] run 67: Vance customs desk at the home pad after every Moon flight (CustomsModel/CustomsView: 3 common moon goods pass free, the rest and licensed ilmenite are taxed 10/15/40%; declare and pay, or slip through at a risk that rises with the goods' value and falls with street rep; a search seizes the goods, fines half their value and adds 30 heat), a customs booth with a barrier arm on the pad, and Port Halden's board pays +30% for moon goods (orders include lunar ice and ilmenite). [ ] SPLIT run 70: second Moon site is too big for one slice (MoonModel/MoonView/MoonPost/MoonTrial hold Crater Marius constants): (a) [x] run 71: MoonModel(site id) reads data/moon_sites.json (size, rift, lander, dome, claim, seeds, fuel; instance bounds()/rift()/near_air(); Marius constants kept as defaults; tests), (b) [x] run 71 data+model half: Tycho Ridge (52x34, own rocks and ore tables, richer ilmenite, fuel $220) is playable in the model, tested reachable; [x] run 72: MoonView builds from the model (size, rift, lander, dome, claim; trading post, rover bay, trial and claim flag stay at Marius) so Tycho Ridge can be entered, (c) [x] run 72: launch board (MoonDestView) at the rocket when 2+ sites are open (Tycho opens after the first trip home), fuel price by site, flight caption names the site, mined cells kept per site and saved, (d) [x] run 73: site-specific fence dealer and rates (data/moon_sites.json "fence": Tycho dealer by its lander, ice x1.7 / regolith x1.4 / ilmenite x1.3; glut counted per site; MoonFence.glut_key, tested) [x] site-specific export board prices (already built, checked run 129: each site has its own market in data/trade.json). Also [ ] next: a Moon-side board with Earth export orders, a black-market fence for ilmenite, a second planet's own customs
- [x] Dinosaur/jungle planet (tame and ride dinosaurs) [x run 86], ice planet [x run 81], desert planet [x run 87] (Act 4)
- [x] Endgame (Act 5), carry house to ship module [x] run 88: the carried-house module; [x] run 89: trade routes, outposts on every world, story ending (hands-on balance still open)

## Run 140 queue (PLAYTEST run)
- [x] Run 140: PLAYTEST; graphics: painted grid boxes behind the circuit start line (CircuitModel.grid_box, CircuitDecals, tested) (CLAIMED 2026-12-22)

## Run 139 queue
- [x] Run 139: tired_grip, exhausted legs start and turn sluggishly (tested) (CLAIMED 2026-12-22)

## Run 132 queue
- [x] Run 132: tug of war neighbours keep >= 30 px apart at the screen edge (TugGame.mate_x, tested); reversing beeper, smoke z and reverse lamps were already built (CLAIMED 2026-12-20)

## Run 131 queue
- [x] Run 131: day-1 goal lines shortened to fit one line (tested; was two stacked lines) (CLAIMED 2026-12-19)

## Run 130 queue (PLAYTEST run)
- [x] Run 130: playtest via check.sh frames; no new 'no' found (CLAIMED 2026-12-19)

## Run 129 queue
- [x] Run 129 graphics: gust cat's-paws, dark ruffled patches on lakes and sea where a gust passes (GustMath.ruffles, tested; screen gustwater) (CLAIMED 2026-12-18)
- [x] Run 129: ticked stale boxes (site export boards per Moon site, hangar guards and keycard door already built)

## Run 128 queue
- [x] Run 128: fallen acorns lying still on the ground can be picked up by walking over them (LeafMath.collectable, tested) (CLAIMED 2026-12-18)

## Run 127 queue
- [x] Run 127: Vance debt deadline pressure: the clerk reminds you at 7, 3, 1 days and on the due day while money is owed (StoryModel.reminder, tested)
- [x] Run 127 graphics: fireflies leave a short fading comet tail (AmbientMath.firefly_trail, tested)

## Run 125 queue (PLAYTEST run)
- [x] Run 125: playtest; worst no was race text readability (plates on the race line, split and launch banner; goal line hidden while racing). Graphics: the dawn crows wait clear of the fish stall clutter and above the bottom HUD.
- [x] Run 126: the parked car starts 5-10 cells from the dock instead of 3-8, so the first view is the quay and pond; city overtaking was done in run 112
- [x] Run 126 physics/feel: a washing line by the farmhouse; each garment a damped pendulum in the day's wind and gusts, heavy in rain, stirred by walkers and passing cars (ClotheslineMath, tested; screen washing)

## Run 121 queue
- [x] Run 121 feel: AI traffic has engine sound (TrafficMath/TrafficFx, tested)
- [x] Run 121 graphics: AI cars throw ripple rings and droplets through rain puddles (screen citysplash)
- [x] Run 122: north-south queues leave room for tall bodies (VehicleStyles.queue_extra); a 12-seed sim showed no heavier overlap than that
- [ ] Run 121 noted: hand-check the traffic sound level

## Run 120 queue (PLAYTEST run)
- [x] Run 120 playtest via check.sh frames (PLAYTEST.md): no new "no"; worst gap stays thin afternoons / hand-feel unchecked
- [x] Run 120 physics: the waiting bobber leans downwind and further in a gust (BobberMath.drift, tested)
- [ ] Run 120 next: [x] run 122 shop stock per city building; Phase 3 gate items still open (Steam demo needs owner)

## Run 115 queue (PLAYTEST run)
- [x] Run 115 playtest: checklist from fresh-boot and demo frames (PLAYTEST.md); worst "no": the hoe, sprinkler and scarecrow worked ground under the parked car and solid things (GroundBlock)
- [x] Run 115 feel: six forage dishes for every season (16 in the kitchen) and forage loves/likes for every neighbour
- [x] Run 115 graphics/physics: petals and grass blades torn up by a fast car or mount, fluttering down with drag and lying a moment (FleckMath/WakeFlecks)
- [x] Run 116 feel: forage quality tiers (silver/gold) by foraging level, botanist from level 8 (QualityMath.forage_roll)
- [x] Run 116 feel: forage dishes, blackberries and porcini wanted in neighbour requests
- [x] Run 116 graphics: car panels shaded (top-left falloff, shoulder line, rocker shadow, door seams, roof glint, sky gradient in glass), all five body styles (tools/gen_car.py)
- [x] Run 116 graphics/physics: wind-borne leaves and seeds in autumn that flutter, lie, skate and are kicked up (LeafMath/LeafView)
- [x] Run 117 graphics: oaks in blossom in spring (tools/gen_blossom.py), falling petals; summer dandelion parachutes off the meadow flowers (LeafView)
- [x] Run 117 physics/feel: small wind whirls that lift, circle and drop loose leaves, petals and fluff (WhirlMath, tested 30 vs 120 fps)
- [x] Run 117 feel: Field craft perk at foraging level 7: Full Basket or Choice Picking
- [x] Run 117 sports: slow-motion goal replays in league football, skippable (GoalReplay, tested)
- [x] Run 118 next: walk/drive through litter and whirls checked in motion, litter that differs by tree, a gust line on windy days (Backlog), goal replays for the venue matches, shop stock per city building; run 120 is a PLAYTEST run ([x] litter by tree done run 118: needle pairs under pines, acorns off oaks that bounce and roll) (CLAIMED 2026-12-15 run 119: gust line on windy days + venue-match goal replays)
- [x] Run 119 feel: streetball buckets replay in slow motion, skippable (HoopReplay on GoalReplay, tested 30 vs 120 fps)
- [x] Run 119 graphics/physics: gust lines on windy days (GustMath, same travelling peak the leaves feel, tested). [ ] next: shop stock per city building; run 120 is a PLAYTEST run

## Run 114 queue
- [x] Run 114 feel: forage journal milestones with rewards (5/10/16/22/27 kinds) and a keen-eye double-find perk (ForageRewards, data/forage_rewards.json)
- [x] Run 114 graphics: chimney smoke drawn as shaded puffs that bend with the daily wind and gusts (ChimneyMath/ChimneyView)
- [x] Run 114 physics/feel: a passing car or galloping mount blows grass tufts, flowers and reeds aside; they spring back (ReedMath.wake_*)
- [x] Run 114 fix: wild finds never lie on spots you cannot walk to (RegionForage.walkable)
- [ ] Run 115 is a PLAYTEST run. Candidates: more wake feel (leaves/dust flecks off mown verges), a second village use for forage (gifts, recipes), stale Phase 3 sub-boxes audit (legendary sea fish and fish auction already exist)

## Run 113 queue
- [ ] Run 113 next (milestones and keen eye done run 114): loose bumper clack and spark hands-on check, forage reachability on lake islets
- [x] Run 113 feel: wild finds in the forest and by the lakes and sea (mushrooms under trees, shells and driftwood on shores), streamed with the chunks, saved per day (CLAIMED 2026-12-14)
- [x] Run 113 UI: a forage page in the journal (each find, season, where, found yet) (CLAIMED 2026-12-14)
- [x] Run 113 physics/feel: a loose bumper rattles on a damaged car at speed and over bumps (damped spring, tested) (CLAIMED 2026-12-14)
- [x] Run 113 graphics: campfire and chimney smoke drawn over tall props (trees, roofs) instead of under them (CLAIMED 2026-12-14)

## Run 112 queue
- [x] Run 112 feel/balance: energy-free foraging on the home farmland: seasonal wild finds (leeks, dandelions, berries, elderflower, chanterelles, hazelnuts, winter root, holly) appear each morning on open grass, picked up by walking over them, foraging xp, saved per day; DayOneSim spends the afternoon foraging (CLAIMED 2026-12-10)
- [x] Run 112 graphics: dents and scrapes on AI cars after knocks (CarDents reused on road and city traffic) (CLAIMED 2026-12-10)
- [x] Run 112 physics/feel: overtaking on the city avenue at speed (lane-change curve, sight rule, tested frame-rate independent) (CLAIMED 2026-12-10)
- [x] Run 112 sound: reversing beeper on work vans (CLAIMED 2026-12-10)

- [ ] Run 112 next (day-1 afternoon social step done run 134): wild finds in the forest and lake regions (mushrooms under trees, shells on shores), a forage page in the journal, the day-1 afternoon still ends at ~13:30 (sim): talk/gift loop or cheaper early chopping; loose bumper rattle at speed; smoke over tall props

## Run 111 queue
- [x] Run 111 graphics: dents, scrapes and a cracked windscreen drawn on your car where it was hit, worse with lower health, cleared by repair (CarDents) (CLAIMED 2026-12-10)
- [x] Run 111 physics/feel: crash crumple: a wall or car hit kicks the sprung body away from the impact side (CarBody.crash_kick, tested frame-rate independent) (CLAIMED 2026-12-10)
- [x] Run 111 balance: a scripted day-1 pacing sim (money and energy over the first day, PLAYTEST Q6) as a test (CLAIMED 2026-12-10)
- [x] Run 111 feel: Pip and Wren mingle in the plaza crowd on festival days (CLAIMED 2026-12-10)

- [x] Run 111 next (run 112: foraging, city overtaking, van beeper; smoke over tall props still open): the day-1 afternoon is idle once energy runs out at noon (sim: a tree costs 20 energy for $15 of wood): add energy-free afternoon things (forage, talk, shop browsing, fishing tuned) or cheaper early chopping; overtaking in the city avenue at speed; smoke over tall props; reversing beeper on vans

## Run 110 queue (PLAYTEST run)
- [x] Run 110 graphics (playtest ugliest): a drawn open-hand icon in hotbar slot 4 and the bag instead of the word "hand" (CLAIMED 2026-12-10)
- [x] Run 110 graphics: white reverse lamps on your car while backing up, with a soft glow on the ground behind at night (CLAIMED 2026-12-10)
- [x] Run 110 physics/feel: brake to a full stop, then hold a moment before reverse engages (no instant shoot backwards; VehicleMath.reverse_gate, tested) (CLAIMED 2026-12-10)
- [x] Run 110 feel: a seated breathing idle by the campfire (slow chest rise, warming lean toward the fire) (CLAIMED 2026-12-10)

- [ ] Run 110 next: overtaking in the city avenue at speed, smoke over tall props (z), kids in the plaza crowd on festival days, a scripted one-day pacing sim (money/energy over day 1, PLAYTEST Q6 never checked by hand), a reversing beeper on work vans

## Run 109 queue
- [x] Run 109 graphics: a proper child sheet for Pip and Wren (tools/gen_kids.py: shorter, rounder kids in their own outfits, Wren with dark hair), used at the egg hunt, snowball toss and lantern float (CLAIMED 2026-12-10)
- [x] Run 109 graphics: drawn lamps on the player's car too (tail/brake, warm heads at night, blinkers while steering slowly at junctions, hazards when badly damaged) and brake-light flicker on race rivals (CLAIMED 2026-12-10)
- [x] Run 109 physics/feel: sit by the campfire: a sit pose column in player_hd.png, you lower onto the ground on a damped spring (settle bounce) while resting and roasting, and rise the same way (CampfireMath.sit_drop, tested) (CLAIMED 2026-12-10)
- [x] Run 109 sound: a soft indicator tick from blinking cars near you, louder the closer (SfxSynth tick, CarLamps) (CLAIMED 2026-12-10)

- [ ] Run 109 next: overtaking in the city avenue at speed, smoke over tall props (z), kids in the plaza crowd on festival days, a seated idle (breathing, warming hands) while resting, reverse lamps on your car

## Run 108 queue
- [x] Run 108 physics/feel: traffic overtaking, a car stuck behind a slower car swings into the clear oncoming lane on an eased lane-change curve (left blinker first, nose turns with the slope), passes and cuts back in; never on a bend or with someone coming (RoadTraffic.can_overtake/pass_room/lane_shift/lane_yaw/bend_ahead, tests/test_overtake.gd, screen overtake) (CLAIMED 2026-12-10)
- [x] Run 108 graphics: CarLamps on every AI car: tail lamps (bright when braking), warm head lamps at night, amber blinkers with a dark pixel rim before and after a lane change (open road and city passes), hazards while stalled; far-side lamps hidden (screens overtakesignal, fleet) (CLAIMED 2026-12-10)
- [x] Run 108 (swapped: the night bus already existed since run 36+, see DEVIATIONS) rain puts out a campfire after about 3 game hours of steady rain; cold wet logs, a wisp, E relights for 1 wood once the rain eases; saved (CampfireMath.soak_step, BuildModel.doused, screen campfireout) (CLAIMED 2026-12-10)
- [x] Run 108 children in other plaza games: Pip and Wren float their own small lanterns and lob snowballs that never score (own rng stream, tested) (CLAIMED 2026-12-10)
- [x] Run 108 next (done run 109 except city-avenue overtaking): a proper child outfit for Pip and Wren (Wren reads grey-haired), car sounds (indicator tick near you), overtaking in the city avenue at speed, sit pose by the fire

## Run 107 queue
- [x] Run 107 cook over the campfire: E at a burning fire roasts raw meat, a perch or a potato on a skewer that browns over the flames (CampfireMath.roast_pick/roast_tint, screen campfireroast) (CLAIMED 2026-12-10)
- [x] Run 107 rest by the campfire: Shift+E, a warm fade, an hour passes (cut short before 02:00), +18 energy and dried off (CampfireMath.rest_minutes/rest_gain, screen campfirerest) (CLAIMED 2026-12-10)
- [x] Run 107 graphics: smoke column off the fire bent by the wind; rain dims the flames and hisses puffs of steam (CLAIMED 2026-12-10)
- [x] Run 107 physics/feel: smoke puffs rise, slow, spread and shear downwind with height; rain dimming math (CampfireMath, tested) (CLAIMED 2026-12-10)

## Run 106 queue
- [x] Run 106 campfire: a build piece (5 wood, 4 stone, Sports & Yard row of the palette) you build outdoors; within about two cells its heat dries you 6x like a stove (CampfireMath.heat_at, main heat_cb) (CLAIMED 2026-12-10)
- [x] Run 106 graphics: campfire stone ring and logs, 4-frame looping flame, warm flickering light pool strongest at night (tools/gen_campfire.py by subagent, CampfireView; screens campfire, campfirewet) (CLAIMED 2026-12-10)
- [x] Run 106 physics/feel: embers rise on buoyancy that fades as they cool, exact linear drag per fixed substep, drift with the day's wind and storms (CampfireMath.ember_step, frame-rate independent, tested) (CLAIMED 2026-12-10)
- [x] Run 106 Glacier Pike sighting: at winter dawn on the shelf a long dark shadow sometimes glides past under the ice toward open water (IceMath.pike_window/pike_glide, IceView; screen pikeshadow) (CLAIMED 2026-12-10)
- [x] Run 106 reeds, tufts and flowers over an open ice hole are hidden until it refreezes (IceMath.hidden_by_hole, World.hide_over_holes) (CLAIMED 2026-12-10)
- [ ] Run 106 next: children in other plaza games ([x] campfire cooking, resting and rain done run 107)

## Run 105 queue (PLAYTEST run)
- [x] Run 105 playtest (docs/PLAYTEST.md checklist; worst 'no' decides the next items) (CLAIMED 2026-12-10)
- [x] Run 105 physics/feel: dry off faster indoors and beside a stove/fire (IceMath.dry_rate, tested) (CLAIMED 2026-12-10)
- [x] Run 105 graphics: steam wisps rise off a soaked player, thicker by a heat source (CLAIMED 2026-12-10)
- [x] Run 105 winter legendary under the ice: Glacier Pike bites only through an ice hole at dawn (fish.json, Fishing.legendary_for ice rule, icon, journal fit) (CLAIMED 2026-12-10)
- [x] Run 105 reuse ice holes: casting into an open broken hole skips the drilling slowdown (CLAIMED 2026-12-10)
- [x] Run 105 next: a campfire you can build outdoors to dry off in the cold, keep reeds/props from hiding an open hole, Glacier Pike sighting shadow under the ice (all done run 106)

## Run 104 queue
- [x] Run 104 ice-only winter fish: Frost Char and Burbot bite only through a hole drilled in the winter shelf (fish.json "ice", Fishing.pick_fish ice flag; journal says 'Ice hole'; icons by subagent in tools/gen_items.py) (CLAIMED 2026-12-09)
- [x] Run 104 ice that breaks: linger where the cracks are worst and the shelf gives way (IceMath.stress_step ~1.1 s at the very edge, heals on safe ice); you drop in, bob, scramble out onto the nearest bank, -12 energy, cast lost (CLAIMED 2026-12-09)
- [x] Run 104 graphics: open hole with a jagged lit rim, darker deep water, bobbing shards and a ripple ring until the night refreezes it; waist-deep body hidden by the hole's near half, splash crown; drips while soaked (screens icebreak, icehole)
- [x] Run 104 physics/feel: plunge is a damped drop-and-bob (IceMath.plunge_sink), hop arc out (climb_height), soaked walking 0.82x easing back over 45 s with a 1px shiver (chill_mult/shiver), all tested
- [x] Run 104 fish journal rows tighten to fit 17 species (FishJournal.cell_rect)
- [ ] Run 104 next: children in other plaza games ([x] stove drying, winter legendary and hole reuse done run 105)

## Run 103 queue
- [x] Run 103 ice fishing: standing on the winter shelf a cast drills a hole beside your boots (IceMath.hole; bites 30% slower, reel bar +0.05; lit-rim hole at the bobber; screen icefish) (CLAIMED 2026-12-09)
- [x] Run 103 thaw warning: hairline cracks spread under your boots toward the shelf's thin edge and the ice creaks faster (IceMath.crack_level/creak_gap, IceView; screen icecrack, tested)
- [x] Run 103 skate scrape: a hard turn or reversal at speed scrapes (IceMath.scrape_gain, tested)
- [ ] Run 103 next: ice-fishing-only winter fish (pike/char), cracks that really break the ice at the edge (fall in = wet + cold), tug spacing with 3 mates, children in other plaza games

## Run 102 queue
- [x] Run 102 ice you can slide on: winter ice on the first shallow ring of lake banks has grip 0.3 and speed 0.88 instead of wading 0.6 (PlayerMath.on_ice/ice_grip/ice_speed, tested)
- [x] Run 102 children hunting eggs: Pip and Wren toddle after eggs far from you (EggHunt.KIDS, own rng stream, never rivals; tested)
- [x] Run 102 tug mates sprites staggered into a queue, scene moved 16px right so they fit
- [x] Run 102 graphics: skate scratches on ice (PrintMath.ice_alpha/scratch_len, tested) and pale ice-shaving puffs (screen iceslide)
- [ ] Run 102 next: ice fishing through the shelf, a thaw crack warning near the shelf edge, hear skate scrape, children in the plaza games beyond egg hunt, tug spacing with 3 mates still overlaps

## Run 101 queue
- [x] Run 101 tug team: neighbours who like you (a heart or more) grab the rope behind you (TugGame.team_size/team_force, tested; the rival brings more weight per neighbour)
- [x] Run 101 name tags indoors: residents at home carry name tags (asleep / home / awake, angry)
- [x] Run 101 graphics: winter ice shelf with cracks and a dark rim grows out from lake banks (ground.gdshader, check screen iceshore)
- [x] Run 101 physics/feel: moon touchdown digs in by landing speed (MoonWalk.land_brake/land_squash, tested)
- [ ] Run 101 next: children hunting eggs, hear the fair tune by hand, ice you can slide on / fish through, mates tug sprites spaced wider

## Run 100 queue (PLAYTEST run)
- [x] Run 100 playtest (docs/PLAYTEST.md; worst 'no' = ghost/misplaced crowd shadows, fixed)
- [x] Run 100 festival music: 'fair' mood (MusicSynth.fair_on, brisk major loop, plays at the plaza in opening hours)
- [x] Run 100 graphics: spectator shadows ride with the spectator (they were parented to the world, so apply_sun reset them to the world origin)
- [x] Run 100 physics/feel: spectators shuffle aside when you push through and drift back (FestivalMath.crowd_shuffle, tested)
- [x] Run 100 next: tug team and indoor name tags done run 101; [ ] children hunting eggs, hear the fair tune by hand

## Run 99 queue
- [x] Run 99 trophy shelf (HomeDecor gift piece, FestivalModel.shelf_due/cups, tools/gen_trophy_shelf.py)
- [x] Run 99 EggHunt runners (neighbours dash from afar, egg stays on the ground until they arrive)
- [x] Run 99 shopper name tags (hidden while the sale bubble shows)
- [x] Run 99 graphics: trophy cups on the shelf, neighbours' running frames and dust in the egg hunt
- [x] Run 99 physics/feel: neighbour dash is a speed trapezoid (EggHunt.dash: push off, run, brake; tested)
- [ ] Run 99 next: festival music, a tug team of neighbours, children hunting eggs, name tags indoors for residents

## Run 98 queue
- [x] Run 98 a game at each festival, played at the plaza centrepiece (EggHunt, LanternFloat, TugGame, SnowToss + FestivalGameView; prize once a fair, best score saved)
- [x] Run 98 calendar as the journal's last page, neighbours talk about a near fair
- [x] Run 98 graphics: townsfolk name tags on small plates that fade with distance and never overlap (NameTags/NameTagMath); game art (tools/gen_festival_games.py)
- [x] Run 98 physics/feel: rope with static friction and surges, snowball drag + wind with swept hits, lanterns carried by the water and bumping each other (tested)
- [x] Run 99 (CLAIMED 2026-12-09) winner's trophy shelf (free wall piece after your first festival win, one cup per game you hold a best in), neighbours visibly run for the eggs (you can beat them to one), shoppers wear name tags
- [ ] Run 99 next: festival music, a tug team of neighbours, children hunting eggs, name tags indoors for residents

## Run 97 queue
- [x] Run 97 season festivals in the Port Halden plaza (day 13 of every season): Seed Fair, Lantern Night, Harvest Fair, Frost Feast; bunting that sags and swings, a show table judged against three neighbours (rosette, prize, friendship), a treat stall, evening fireworks (FestivalModel/Math/Ground/View, data/festivals.json, tools/gen_festival.py; tested + real keys)
- [x] Run 97 storm warning at 18:00 and bracing an outpost (free on site, $120 from afar)
- [x] Run 97 graphics: dirt paths with tone patches, bedded stones, tufts and grass standing proud of the edge
- [x] Run 97 physics/feel: loose pebbles kicked by feet, wheels and hooves on dirt (PebbleMath, tested)
- [x] Run 97 next: a game of its own at each festival (egg hunt, lantern floating, tug of war, snowball toss), the calendar in the quest log, residents talking about the fair (run 98); [ ] still open: festival music, decorate the house module inside on other worlds

## Run 96 queue
- [x] Run 96 outpost upgrades and local hazards: Bigger rig, Storm shield, Deep rig (U in the freight ledger on that world); six local hazards stop unshielded works until repaired on site ($250) or by a crew ($900) (FreightModel, OutpostFx, tools/gen_outpost.py; tested + real keys)
- [x] Run 96 criminal record: court surcharge and longer sentence for repeat offenders, wiped one per clean week; cellmate Old Piet gives one real tip per booking
- [x] Run 96 graphics: residents seen as silhouettes in their lit windows at night (WindowLife, tested)
- [x] Run 96 physics/feel: police run round parked cars (PoliceModel.step_round, tested)
- [ ] Run 96 next: decorate the house module inside on other worlds, a warning the evening before a storm [x run 124], residents in the remaining apartment windows, the lock meter tuned by hand, porches art

## Run 95 queue (PLAYTEST run)
- [x] Run 95 playtest fix and Phase 3 slice: the Halden police cells (JailModel, JailView, tools/gen_jail.py): a grab at 2+ stars books you; pay bail (cash then bank), sit it out (the clock runs on, late sentences end next morning) or pick the lock between the guard's rounds (+street, you walk out at 2 stars). Stolen cars are impounded; quitting does not get you out (saved, tested, real keys)
- [x] Run 95 graphics: police station, bank, hospital and garage have their own floors, walls and windows (InteriorStyle, tools/gen_floors.py)
- [x] Run 95 physics/feel: people walk round parked cars and are eased out from under one; kerb slots no longer sit on zebra crossings (FolkCars, tested)
- [ ] Run 95 next: cellmates or a visitor in the cells, a court fine for repeat offenders, the lock meter tuned by hand, cops chasing round cars too, decorate the house module inside on other worlds, outpost upgrades and local hazards

## Run 94 queue
- [x] Run 94 home decorating (B in the farmhouse): 14 pieces (rugs, furniture, wall hangings, aquarium, sleeping cat), buy once and move freely, never walls off the bed or door; comfort tiers give "rested" energy after sleep, and the same bonus travels to the house module (HomeDecor, data/decor.json, DecorView; 13 tests + 6 real-key steps)
- [x] Run 94 visible freighter: after a night's standing-order sales it lands beside the home pad, unloads crates and leaves (FreighterVisit, tested)
- [x] Run 94 graphics: sun and moon light slanting through windows with dust motes, lamp glow, and an indoor camera that shows the back wall (before it was off screen)
- [x] Run 94 physics/feel: light furniture leans and rocks when you brush past (DecorWobble, tested)
- [ ] Run 94 next: decorate the house module inside on other worlds, neighbours remark on your furniture, outpost upgrades and local hazards, a freighter for contract payments too, hear the new sounds, balance decor prices and rested bonus by hand

## Run 93 queue
- [x] Run 93 freight contract board with timed bulk orders (FreightContracts, data/contracts.json; T in the freight ledger after the ending; 3 daily offers, 2 held, part deliveries, hauler standing; tested + real keys)
- [x] Run 93 venue league against named neighbours (VenueLeague, data/venue_league.json: 3-round seasons per venue type, table card, champion prize and trophy, sharper rivals; saved, tested)
- [x] Run 93 sounds: farm dog, piece drop, thief report, freighter, stalker, desert wind (sfx_synth.gd; not yet heard by anyone)
- [x] Run 93 graphics: wavering reflections of trees, rocks and bushes, clipped to the water, now in every chunk (ShoreReflection, reflection.gdshader); physics/feel: fish dart from walking or running feet and the water bites slower for a few seconds (FishStartle, tested)
- [ ] Run 93 next: visible freighters arriving at the home pad [x run 94], decorate the house module (farmhouse done run 94), outpost upgrades and local hazards, NPC and car awareness outside the homestead (E1), hear and mix the new sounds, balance contracts and league by hand

## Run 92 queue
- [x] Run 92 building system: protect your own buildings: door bolt (fits on your doors, padlock shows), dog kennel (chained farm dog that bounds over to greet you, sleeps at night), strongbox (cash out of reach), lamps deter; a rare night thief (not before day 6, at least 6 days apart, only with 8+ pieces, loses at most $150), morning report with boot prints (HomeSecurity, data/security.json, tested)
- [x] Run 92 feel: hold {use_tool} and walk to lay a line of floor/wall/fence/roof/court tiles with your facing held; build palette keeps 3 recent picks (keys 1-3) (BuildFeel, BuildPalette, tested + real-key steps)
- [x] Run 92 match day: after the game the neighbours get up and stroll home
- [x] Run 92 graphics: sun-cast and contact shadows under everything you build (BuildShadows, tested)
- [x] Run 92 physics/feel: the dog's chain (LeashMath: yank and bounce, sag when slack) and new pieces drop, squash and puff dust, blueprints landing corner to corner (BuildFeel.drop, tested)
- [ ] Run 92 next: freight contract board with timed bulk orders, venue league against named neighbours, outpost upgrades and local hazards, sounds for the dog, the drop and the thief report, NPC and car awareness outside the homestead (E1), balance the thief by hand

## Run 91 queue
- [x] Run 91 build palette: in build mode Q opens a window with Structure / Rooms / Sports / Blueprints (BuildPalette, tested), unaffordable pieces dimmed, a chip shows the piece in hand; Shift+Q still steps back
- [x] Run 91 match day: the neighbours walk in from all sides round walls and water and sit down before the game (MatchWalk, tested; E starts at once)
- [x] Run 91 physics/feel: hold {use_tool} at your loose ball to shoot your own hoop or strike at your goal (power meter, rim, backboard, bank shots; KickBall, tested)
- [x] Run 91 graphics + physics: training ring ropes with three sagging outlined strands and padded posts that bend and fling a sprinter back (RopeMath/RingRopes, tested)
- [x] Run 91 process: tools/check.sh runs screens in parallel with a clean save folder each
- [x] Run 91 next: drag placing, recent pieces, neighbours walking home, protection for your own buildings (all run 92; freight contract board moved to the run 92 queue)

## Run 90 queue (PLAYTEST run)
- [x] Run 90 playtest fix: the story banner hangs right of the date/energy panel instead of over it, and drops below the wanted badge or race line (BannerLayout, tested)
- [x] Run 90 Phase 3 slice (building system): player-built Home Court, Backyard Pitch and Training Ring (data/venues.json, VenueModel, VenueView): surfaces + hoop/goal/punch bag, three new blueprints (R/H), {interact} practises, Shift+{interact} holds a weekly match day that sells bleacher seats, lamps allow evening matches, Shift+Q cycles pieces backwards
- [x] Run 90 graphics: tools/gen_venue.py (surfaces, hoop, goal, bag, bleachers, crowd, balls), painted court and pitch lines, ring ropes. Physics/feel: loose balls you dribble, kick and score with (KickBall, tested)
- [ ] Run 90 next: villagers who walk to match day instead of appearing in the seats, venue league against named neighbours, a way to shoot the loose ball at your own hoop, protection for your own buildings (locks, dog, safe) with a rare night thief, freight post-game goals

## Run 89 queue
- [x] Run 89 Act 5 second slice: Starstead Freight (data/freight.json, FreightModel, FreightView): an outpost on each of the six worlds (built from your house module there), standing orders that ship a crate or the home chest to any board overnight, a freight account; quest "Act 5: Starstead Freight"
- [x] Run 89 story ending: "Act 5: Starstead", light the lantern (EndingView: painted homestead, four pages that follow your honest/street road; the world stays open)
- [x] Run 89 graphics: tools/gen_freight.py (six outpost works, freighter, ending painting), clearer sandstorm streaks. Physics/feel: freighter spool-and-thrust lift-off, rolling and bouncing tumbleweeds driven by the gusts (Tumbleweed, tested)
- [ ] Run 89 next (the story is complete, so deepen the post-game): outpost upgrades and local hazards for them, a freight contract board with timed bulk orders, visible freighters arriving at the home pad, stalker/wind/freighter sounds, decorate the house module, a second look at puddle reflections of props

## Run 88 queue
- [x] Run 88 Act 5 first slice: grandmother's lantern lit beside the farmhouse door; E there refits the house as a rocket module (HomeModule: wood, stone, bars, $2500) that stands by the lander on every other world with your bed (once a day), home chest and kitchen; quest "Act 5: Home Goes With You" (CLAIMED 2026-12-07)
- [x] Run 88 jungle predator: fern stalkers at Verdance Basin creep only while unwatched, coil, pounce in a straight line, skid and lie winded; a strider at your side keeps them off (CLAIMED 2026-12-07)
- [x] Run 88 graphics (tools/gen_act5.py: stalker, house module, lantern) + physics/feel (pounce arc and frame-rate independent landing skid, maul knockback; tested) (CLAIMED 2026-12-07)
- [x] Run 88 next: Act 5 second slice (trade routes: standing orders between worlds that pay while you are away; businesses on other worlds) (run 89). [ ] still: stalker and wind sounds, hands-on balance of module cost and stalker speed, decorate the module inside

## Run 87 queue
- [x] Run 87 Phase 4: desert planet Sirocco Reach (7 trips + booster; water instead of air, noon heat, shade and 3 wells; rose salt, sun glass, star iron; export board, fence, greenhouse, buggy lap; sand maws that hunt footfalls; quest "Act 4: Sirocco Reach", the end of grandmother's trail) (CLAIMED 2026-12-07)
- [x] Run 87 graphics: front and back riding frames for striders; Sirocco art (tools/gen_sirocco.py), twin-sun sky, mesa rim, wells, airborne sand (CLAIMED 2026-12-07)
- [x] Run 87 physics/feel: desert gusts (warning, shove, lee of rocks, crouch braces, leaps catch the wind), heavy sand boots, maw bite knockback (DesertMath/SandMaw, tested) (CLAIMED 2026-12-07)
- [x] Run 87 Verdance: strider paddock (plumes bank while penned) and whistle that brings a strider over the gorge (CLAIMED 2026-12-07)
- [ ] Run 87 next: Act 5 first slice (hang grandmother's lantern at the farmhouse, carry-house ship module), a sound for the wind and maws, rover raising maw noise tuning by hand, wild jungle predator

## Run 86 queue
- [x] Run 86 Phase 4: jungle planet Verdance Basin (6 trips + booster, breathable air, 3 new ores, export board, fence, greenhouse, story quest) with crested striders: tame with meat while creeping, ride with E, daily plume (CLAIMED 2026-12-07)
- [x] Run 86 graphics: jungle ground, pools, giant trees, obelisk, strider art (tools/gen_verdance.py), ringed-world sky, glow spores, jungle landing scene; creatures now depth-sorted; story text no longer repeats off both screen edges
- [x] Run 86 physics/feel: StriderRide momentum (builds speed, wide turns at a gallop, dig-in skid, longer spring, footfall dust), tested
- [ ] Run 86 next: [x run 87] strider paddock at Verdance, strider call whistle, back/front frames, desert planet; [ ] a wild jungle predator

## Run 85 queue (PLAYTEST run)
- [x] Run 85 Phase 3: cafe franchise staff + menu choices (BusinessModel staff slots/wages, menu specials by weather/weekday, CafeView manager screen) (CLAIMED 2026-12-07)
- [x] Run 85 graphics: rival brake lights (additive red lamps + bloom only while braking, race_view; before: no cue a rival was slowing)
- [x] Run 85 physics/feel: rivals ease through sharp turns (RaceModel.corner_mult/braking, tested in test_race_corners; [ ] next: rival grid slipstream, player brake lights)
- [ ] Run 85 next: jungle/desert planet site (Act 4), pen feed trough, cafe staff names/portraits

## Run 84 queue
- [x] Run 84 Phase 4: frost fleece sells at +35% on the Kryos board (new trade group 'frost', also in its order pool; Port Halden +25%, Crater Marius +30%) and the Kryos hopper pen beside the greenhouse (data fauna.pen; E at the gate calls tamed hoppers in/out; penned ones bank up to 3 days of fleece) (CLAIMED 2026-12-07; [ ] next: jungle/desert planet fauna, pen feed trough)
- [x] Run 84 graphics: pen art (tools/gen_pen.py: straw floor, frost-wood rails, posts, heat lamp) with a warm pool of light; before: hoppers had nowhere to live (/tmp/b84), after --moon-demo=kryospen
- [x] Run 84 physics/feel: tamed hoppers push apart instead of stacking (MoonFauna.crowd_push, tested) and penned ones wander inside the rails (pen_vel/clamp_to_pen, tested)

## Run 83 queue
- [x] Run 83 Phase 4: Kryos Flats fauna: frost hoppers (MoonFauna pure model, MoonFaunaView, data "fauna" per site, new item frost_fleece, saved under "fauna"; creep with Ctrl and feed cooked food to tame, tamed ones follow and give one fleece a day) (CLAIMED 2026-12-07; [ ] next: sell fleece at the Kryos board, hopper pens at the greenhouse, jungle/desert planet fauna)
- [x] Run 83 graphics: frost hopper sprite (tools/gen_hopper.py, 4 frames, shadow and bound arc) so Kryos is no longer empty ice (before /tmp/ctl2 no life, after --moon-demo=kryoshoppers)
- [x] Run 83 physics/feel: wild hoppers flee by distance (MoonFauna.flee_vec, creep radius), tamed follow with eased stop and catch-up (follow_vel), landing puffs of ice grains (MoonFauna.landed); all tested

## Run 82 queue
- [x] Run 82 Phase 4: Kryos Flats story beat (quest kryos_flats after The Signal: land, find the relay spire, fly home; data "no_earth" sky with a small hard sun) (CLAIMED 2026-12-07; [ ] next: Act 5 teaser, desert/jungle planet sites)
- [x] Run 82 graphics: Kryos relay spire sprite (gen_kryos.py) + far-sun sky. [x] physics: boots grip less on ice (MoonWalk.ice_grip, tested)

## Run 81 queue
- [x] Run 81 Phase 4: deep-space booster (forge) + fourth site Kryos Flats (ice planet, data-driven, 5 trips + booster, longer flight, own market) (CLAIMED 2026-12-04; done: data/moon_sites.json kryos, forge deep_booster, MoonModel.site_unlocked/flight_minutes; [ ] next: Kryos story beat, ice-planet sky without Earth)
- [x] Run 81 graphics: Kryos aurora/ice sky glow + tinted frost ground
- [x] Run 81 physics/feel: rover tyre squeal pitch by speed (MoonBuggy)

## Run 80 queue (PLAYTEST run)
- [x] Run 80 Phase 4: Act 4 teaser 'The Signal' (quest the_signal in data/story.json, fired by the first sleep after shackle_home, $600; acts list gets Act 4; test_story). [ ] next: deep-space booster + first ice/jungle planet site, Moon-wide finale
- [x] Run 80 graphics: ice glints burn brightest on facets facing the sun, which turns once a day (MoonWalk.sun_angle/sun_gain/glint_face tested; before /tmp/a80/b, after /tmp/a80/a). [ ] next: long rim shadows that swing with the sun
- [x] Run 80 physics/feel: rover ice-skid scrape sound (sfx ice_skid, MoonBuggy.skid_gain tested, 0.32 s cooldown, pitch drops with slide). [ ] next: tyre squeal pitch by speed

## Run 79 queue
- [x] Run 79 Phase 4: Shackleton Rim story beat (data-driven landmark and story prefix per site; new sprite tools/gen_shackleton.py; test_site_story_hooks_come_from_data, test_story). [ ] next: ice planet teaser (Act 4), Moon-wide finale
- [x] Run 79 graphics: ice glints sparkle on Shackleton's sheet (MoonWalk.glint_points/glint_alpha tested; before /tmp/b79, after /tmp/a79_shackcliff, --moon-demo=shackrig). [ ] next: rim glints that follow the sun
- [x] Run 79 physics/feel: rover skid scratches on ice when steering against the slide (MoonBuggy.ice_skid tested; marks longer and paler with slip). [ ] next: skid sound

## Run 78 queue
- [x] Run 78 Phase 4: third Moon site Shackleton Rim (ice-rich polar rim, opens after 3 trips via data "trips", 56x36, fuel $300; data-driven fence, board market shackleton_rim, rover pad, 7-gate trial x1.8 purse, post farm x1.8, six cliffs; 2 tests). [x] run 79: story quest 'Shackleton Rim' (grandmother's ice-core rig, events shackle_land/mast/home; MoonModel mast_art/mast_event/story data per site). [ ] next: ice planet teaser (Phase 4 Act 4)
- [x] Run 78 graphics: cold blue ground, long cliff shadows (data "shadow" 1.7) and dust grains tinted by the site ground (MoonWalk.grain_color, tested; Tycho warm, Shackleton cool). [ ] next: ice glints on the sheet
- [x] Run 78 physics/feel: Shackleton's ice sheet makes the rover slick (data "slick" 0.82 scales wheel grip; MoonBuggy.slick/slick_grip, tested coasts further). [ ] next: rover skid marks on ice

## Run 77 queue
- [x] Run 77 Phase 4: Tycho Ridge greenhouse and trading post: MoonModel reads data "post" (beds, counter, locker, farm_mult 1.65 vs Marius 1.5), one MoonPost per site (own beds, glut, saved under "posts", old saves load), solid/keep-clear/ore rules use the site's post area, view builds beds + counter + tank rack at any site with a post (rover bay stays Marius; Tycho has its own pad). Tests in test_moon_post (3 new). Screen tychopost. [ ] next: third site (ice planet teaser), second planet's customs.
- [x] Run 77 graphics: greenhouse glass glows once a bed is watered (faint green) and ripe (warm), PointLight2D per bed (MoonPost.bed_glow, tested; before /tmp/ss_post dark beds, after /tmp/ss_post2; closer to ART_TARGET lit lived-in places). [ ] next: cliff shadows lengthen with the sun, rim glints.
- [x] Run 77 physics/feel: rover ramming rock, cliff or dome loses speed in a frame: shake, dust burst, thud and 45-80% speed kept by severity (MoonBuggy.wall_impact/impact_effects, tested; Player.slide_pre_v/slide_real_v expose the slide result). [ ] next: rover plume tinted by site ground, rival-free crash replay.

## Run 75 queue
- [x] Run 76 Phase 4: Tycho Ridge time trial (own gates, medals scaled to the course, 1.5x purse, best lap per site saved), amber pool under the next gate, wheel-spin at standing starts (MoonBuggy.spin_rate), and the gate span line now draws (it was bound to the draw signal with a missing argument). [ ] next: data-driven Tycho greenhouse post, third site.
- [x] Run 75 Phase 4: Tycho Ridge rover bay (data "rover_pad"; the rover, rack and ore scooping work at every site, the timed lap stays at Marius) and a three-step story quest "Tycho Ridge" (land, walk to grandmother's mast, fly home; events tycho_land/tycho_mast/tycho_home; StoryModel test extended). [ ] next: a Tycho-only rover trial, a Moon-side Tycho greenhouse, third site (ice planet teaser). [x] run 76: Tycho rover trial (data "trial": 7 gates, speed 0.95, purse x1.5; per-site best lap and purse day, saved; MoonTrial instance gates). [x] run 77: SPLIT run 76: Moon-side Tycho greenhouse is a refactor (MoonPost BEDS/COUNTER/BAY are static Marius cells read by MoonModel.solid and MoonPostView): (a) make post cells data-driven per site, (b) Tycho beds + counter props, (c) tests + screens. Then third site (ice planet teaser).
- [x] Run 75 graphics: five solid ridge cliffs along Tycho's north (tools/gen_tycho.py tycho_cliff.png, data "cliffs"; before: open flat ground with only the mast; closer to ART_TARGET: places with their own character). [ ] next: cliff shadows lengthen with the sun, rim glints.
- [x] Run 75 physics/feel: rover wheels throw up to 2.5x grains 1.6x harder in crater dust (MoonBuggy.crater_plume, tested). [ ] next: plume tinted by site ground.
- [x] Run 75 PLAYTEST checklist done (see PLAYTEST.md).

## Run 74 queue
- [x] Run 74 Phase 4: Tycho Ridge export board (data/trade.json tycho_ridge wants dairy/crops/preserves, 3-day order; moon_sites.json board cell+market; MoonModel.board_cell, MoonPostView.build_board; moon story line no longer says Crater Marius). [ ] next: rover bay at Tycho, a Tycho story beat.
- [x] Run 74 graphics: Tycho beacon throws a pulsing red light pool (before: lamp only; closer to ART_TARGET: lit, lived-in places). [ ] next: ridge cliffs.
- [x] Run 74 physics/feel: rover loses grip and 12% top speed in crater dust (MoonBuggy.crater_grip/crater_top, tested). [ ] next: wheel plume bigger in craters.

## Run 73 queue
- [x] Run 73 Phase 4 slice (d): Tycho Ridge fence dealer with its own rates (see Phase 4 item). [ ] next: Moon-side export board at Tycho, a Tycho story beat, rover bay at Tycho, story text still says Crater Marius at Tycho.
- [x] Run 73 graphics: Tycho radio mast with a blinking red beacon (tools/gen_tycho.py, data "mast"; before: tychosite had only rocks and rays; closer to ART_TARGET: places with their own character). [ ] next: ridge cliffs, a beacon glow light at night.
- [x] Run 73 physics/feel: leaps off crater dust throw a bigger plume (MoonWalk.leap_dust, tested). [ ] next: rover grip in craters.

## Run 72 queue
- [x] Run 72 Phase 4 slice (b)+(c): enter Tycho Ridge and the destination board (see Phase 4 item). [ ] next: (d) site-specific export board/fence prices, a post or rover at Tycho, a Tycho story beat.
- [x] Run 72 graphics: Tycho Ridge looks different from Marius (warm ground tint, pale ejecta rays fanning from the ridge; data/moon_sites.json tint/rays). [ ] next: Tycho-only props (radio mast, ridge cliffs).
- [x] Run 72 physics/feel: crater floors are loose dust, boots slow to 0.78x in the middle and ease back at the rim (MoonWalk.crater_mult/ground_mult, tested). [ ] next: dust plume bigger when you leap out of a crater, rover grip in craters.

## Run 71 queue
- [x] Run 71 Phase 4 slice (a)+(b model half): site-parametrised MoonModel and Tycho Ridge data (see Phase 4 item). [ ] next: MoonView reads model.w/h/rift_y/lander so Tycho can be entered, then (c) destination menu at the lander.
- [x] Run 71 graphics: landing dust billow across the pad on return (AmbientView.billow, LandingMath.ring_points) and a thrown-dust ring at the Moon lander; before: nothing happened at touchdown on the real pad. [x] dust ring on the real pad (was a next item).
- [x] Run 71 physics/feel: camera shake when you land (LandingMath.arrival_shake: firm on Earth, slow and soft on the Moon). [ ] next: rover wheels settling, shake scaled by how hard the flight was skipped.

## Run 67 queue
- [x] Run 67 Phase 4 slice 6: interplanetary trade and customs (see Phase 4 item above; tests/test_customs.gd, 7 tests; 4 check screens).
- [x] Run 67 graphics: customs booth with a lifting barrier arm and CLEARED/SEIZED stamps (tools/gen_customs.py, subagent) and a touchdown dust ring on the flight screens (soft puffs on Earth, flat far-flying grit on the Moon). [ ] next: dust ring on the real pad when you land, booth beacon lamp glow at night
- [x] Run 67 physics/feel: landing legs squat and rebound at touchdown, floatier on the Moon (LandingMath.settle damped spring, FlightMath.SETTLE phase; tested). [ ] next: camera shake on touchdown, rover wheels settling after a hop
- [x] Run 68 Phase 4 slice 7: Moon-side export board at the post (market crater_marius, world moon: +35% meals, +30% fish, +25% hides, an order every 2 days for Earth cooked food/fish at +25%; TradeView reused) and a black-market fence (MoonFence: ilmenite x1.6, lunar ice x1.25, rock x1.15, 4 units a day then -10% each; every unit fenced adds customs suspicion up to +30% search chance that fades 2 units a day; saved). Art tools/gen_moon_board.py. tests/test_moon_fence.gd; check screens moonboard/boardview/moonfence. [ ] next: customs for the next planet, second Moon site, a second planet.
- [x] Run 68 graphics: booth beacon lamp and desk lamp glow amber after dark (night_lights children of the booth). [ ] next: dust ring on the real pad at landing
- [x] Run 68 physics/feel: touchdown jolt on the flight screens (LandingMath.jolt, tested). [x] run 70: rover squat-and-rebound after a hop (MoonBuggy.settle, tested). [ ] next: camera shake on touchdown

## Run 64 queue
- [x] Run 64 Phase 4 slice 3: Moon trading post at Crater Marius: six glass greenhouse beds (plant any seed, water with lunar ice, 25% quicker, +1 harvest), a counter paying +50% for crops/eggs/milk/wool/cheese/jam (glut -6% per unit after 6/day) and base for moon rock, an oxygen-tank rack ($240, 2 max, +50 suit air each); saved (MoonPost/MoonPostView, tested). [ ] next: buildable extra domes, buggy racing, a second Moon site, second planet
- [x] Run 65 (PLAYTEST) Phase 4 slice 4: Moon rover (E at the pad by the lander): drift-heavy low-gravity driving (MoonBuggy: 2.2x speed, grip 0.11, Space hop), tyre dust and tracks, sealed cab (suit air drains at a fifth), seven-gate time trial around the basin with lap clock, arrow, gold/silver/bronze by average speed, one purse a day, best lap saved (MoonTrial, MoonBuggyView; tests/test_moon_buggy.gd; --moon-demo=pad|buggy|trial). [x] Run 66 Phase 4 slice 5: rover bay beside the greenhouse (E fits cargo rack $300, wide tyres $350, hot motor $450 in order) and a cargo hold: with the rack, rolling over ore deposits at 40+ px/s scoops them (16 units), stepping out tosses the hold into the bag; a loaded rover is slower and coasts further (MoonRover, tested, saved; --moon-demo=bay|haul). [ ] next, second Moon site, buggy racing against rivals, extra domes
- [x] Run 64: ChunkView._props sliced 24 per step and shore rectangles computed on the worker thread (identical world, test_chunk_slices). [ ] next: prefetch the 3 start-of-game sync generations on the worker (they now cost ~50 ms each)
- [x] Run 64 physics: tosses (mined ore, harvests) float in the Moon's low gravity (DropMath.MOON_POP, tested)

## Run 63 queue
- [x] Run 63 Phase 4 slice 2: fly your own rocket from the pad ($150 fuel, 2 h each way, take off before 21:00; lift-off, coast and descent screens, skippable), walk Crater Marius (a 44x30 basin: lander, landing dome that refills suit air, a rift only a low-gravity leap crosses, regolith / lunar ice / ilmenite that return daily, grandmother's claim flag beyond the rift, suit air gauge with an arrow home, rescue tether at 0 air), quest Act 3 "First Light", saved (MoonModel/MoonWalk/FlightMath tested + real keys). [ ] next: Moon domes you can build, greenhouse farming, buggy racing, moon market prices (sell there), a second Moon site, oxygen tanks as gear
- [x] Run 63: terrain generation moved to a worker thread with prefetch (ChunkStream.GenJob; main-thread generations 44 -> 3; worst frame not reliably better, noise as large as the gain). [ ] next: split ChunkView._props (worst step, ~47 ms) and the shore rectangle maths (~27 ms) so the worst frame drops
- [x] Run 63: grazers keep off the whole rocket pad and the delivered-materials pile grows in four stages (goods and metal bars; ShipModel.pile_stage, AnimalModel keep-out rules, tested)

## Run 64 notes
- Research (run 64, 1 search, titles only): late-game greenhouse use https://forums.stardewvalley.net/posts/241949/ ; Core Keeper automation https://primagames.com/featured/core-keeper-automated-farming-guide-mechanical-parts-wood-xp-and-more . Weakest vs Stardew/Core Keeper: farming is only on Earth and has no automation. Fixed the first half (Moon greenhouse); idea: sprinkler/robot arm automation for beds.

## Run 63 notes
- Research (run 63, 1 search, titles only): Starbound moons and low-gravity play https://www.pcgamer.com/uk/starbound-so-far-spelunking-eyeball-trees-and-moons-of-doom/ ; https://www.gamesradar.com/moon-gamings-weirdest-coolest-moments-lunar-surface . Weakest vs Starbound/Terraria: nothing past the home planet to do with the rocket (fixed: the Moon walk). Ideas: oxygen as the Moon's resource clock (done), moon-only gear (pressure suit tanks), a Moon market that pays more for farm goods.

## Run 62 queue
- [x] Run 62 Phase 4 slice 1: build your own Moon rocket beside the barn from Act 3: five parts (data/moonship.json: silver and gold bars and the Warden Core now have a use), partial material delivery, shipwrights' pay, assembly nights, then a farm-crane lift; new quest "Her Own Rocket" (ShipModel/ShipView/ShipSite, tested + real keys). [ ] next: the flight to the Moon (fuel, launch of your own ship, Moon chunk with low gravity), hands-on price and material balance
- [x] Run 62: edge arrow to the two Moon Claim caches, the yard gate and the rocket pad (GoalArrow.story_kind). [ ] next: arrow when the cave mouth target is reached by bus
- [x] Run 62: chunk-streaming hitches cut (dropped chunks freed in batches, a new chunk dresses only itself; --stream-bench prints STREAMSTEP lines; Earth gate travel already measured at 4.4 min by car in test_earth_gate). [ ] next: terrain generation (about 26 ms, half in compute_sdf) on a worker thread or split; time it on real hardware
- [x] Run 62 graphics: rocket pad, five build stages, gantry crane, hanging parts, crane work lamp and the finished ship's blue glow (tools/gen_moonship.py). [ ] next: sheep and chickens still graze across the pad, delivered-crate pile grows with deliveries
- [x] Run 62 physics/feel: crane lift with a damped pendulum on a moving trolley, wind, and tag lines you can haul to steady it (CraneMath, tested). [ ] next: tune by hand, creak and thud sounds of its own

## Run 61 queue
- [x] Run 61 Phase 3 slice: Act 2 finale "The Moon Claim" (grandmother's tin at the harbour lighthouse, her cache on mine floor 3+, then a skippable night test launch watched from the Vance gate after 21:00; Act 3 hook; FinaleSpots/FinaleView, tested + real keys). [ ] next: goal arrow to the two caches, own launch sounds (it borrows horn, tree fall and reel click), watch by hand
- [x] Run 61 Phase 3 slice: price boards and export orders (Homestead, Port Halden quay, Gull Isle, Highlands; data/trade.json tagged by world; daily-seeded bulk orders, up to 8 premium unit sales a board a day, shop-buyable goods refused; TradeModel/TradeView, tested incl. 112-day balance + real keys). [ ] next: hands-on balance with travel time, boards on the M map, Moon market
- [x] Run 61 graphics: barn redrawn (gambrel cedar-shingle roof, hayloft, braced doors) and the plank bridge, which was the real "palisade" shape: even boards with the road's dust carrying across, slim open rails, piles in the water. [ ] next: the road's sine still makes the long bridge look humped when zoomed out
- [x] Run 61 physics/feel: cross-country riders steer round each other and bump with a mass-weighted shove through the walking collision (RiderBump, tested over seeded races); the test launch climbs by thrust / mass - gravity with exhaust smoke that rolls along the pad (LaunchMath, tested). [ ] next: bumps and shake by hand, a shove against a wall in game

## Run 60 queue (PLAYTEST run)
- [x] Run 60 playtest fix: goal line, hints and messages sit on dark wooden plates (TextPlate), the goal wraps at 60 characters, and the key legend folds into an "F1 Keys" tab (45 s walking, 10 s the first time in a car, saddle or indoors; F1 holds it open or folded; LegendFold, tested + real keys). [ ] next: remember the F1 choice in settings, plates for the cross-country and race banners, balance two-line goals so one word is not left alone
- [x] Run 60 Phase 3 slice: the hangar guard walks round to what he glimpsed, looks both ways and picks his patrol up where he left it (HangarGuard, tested). [ ] next: hands-on balance, remember whether the seat came from the keycard or the ticket, better side-wall art
- [x] Run 60 graphics: the dawn crows wait on clear ground and their climb passes clear of the parked car (CrowMath.settle_clear, tested); the mounted rider has an oxblood vest and dark rim, saddle and blanket only with saddle gear. [ ] next: the rider's green sleeves still sit close to the grass
- [x] Run 60 physics/feel: cross-country rivals snap the rail they clip, with their own speed; each rail mends on its own (tested). [ ] next: rail snap in motion by hand, snap point can be up to about 20 px off the rail

## Run 58 queue
- [x] Run 58 Phase 3 slice: Meadow Cross-Country (open-world loop south of the homestead, on the M map): ride your own tamed mount, 8 flag gates x 2 laps, 4 rail fences, 3 riders, $15 entry, $110/45/15 once a day then free practice; Space jumps in the saddle anywhere (CrossCountry/HopMath/CrossCountryView; tested + real keys). [ ] next: hands-on balance, seated art for cows, riders bumping each other, a second course
- [x] Run 58 graphics + physics: new ridden-horse art with the rider seated in the saddle, 4 directions x 3 gallop frames, gear shows on it (tools/gen_mount.py, MountRig); hop arc with held momentum, landing squash and dust, rail stumbles. [ ] next: redraw the unridden horse to match; cow rig
- [x] Run 58 Phase 3 slice: Vance hangar foot guard on a patrol route, keycard lifted from him (or already held from the story) and a locked cage round one case (HangarGuard/HangarRun, tested). [ ] next: guard investigates what he glimpsed; remember whether the seat came from the keycard or the ticket; better side-wall art
- [x] Run 58 graphics + physics: arrows splash into water and sink; arrow knockback is a short eased push by draw strength and animal weight, spark follows (tested). [ ] next: splash in winter, plop heard by hand
- [x] Run 58 Phase 3 slice: two legendary sea fish off the harbour pier (Old Barnacle, Tidebell Ray; tested reachable). [ ] next: legendary_for should respect seasons; fish auction
- [x] Run 59 Phase 3 slice: evening fish auction on Halden quay (16:00-20:00, one lot a day, four buyers with their own tastes and a daily keen one, "call it up" timing for an extra bid, 8% house cut; AuctionModel tested, mean hands-off take about stall value) and legendary fish keep their seasons. [ ] next: hands-on bid pacing, auction non-fish goods, a quay crowd
- [x] Run 59: three more Port Halden bus stops and an hourly night bus (23:00 and 00:00, three stops, dearer fare)

## Run 57 queue
- [x] Run 57 Phase 3 slice: car body kits at the garage workbench, page 4 (CarKits: bull bar -20% crash damage, racing wing up to +15% grip at speed, roof rack and cans 25% longer fuel, stripes; money + materials, owned for good, saved; own car only; turning preview; tested + real keys). [ ] next: kits and paint for other body styles, more kit choices, hands-on price and strength balance
- [x] Run 57 Phase 3 slice: dealer fake plates (HotPlates: officers now recognise a hot car after 1.5 s within 150 px and heat creeps to 2 stars; plates stop that and the chop shop pays +20%; tested). [ ] next: save the hot car itself, plates swapped by hand
- [x] Run 57 graphics: boar charge wind-up (rear back, paw dust, warning mark), dirt and splinter puffs and hit sparks where arrows land. [ ] next: soften arrow knockback so the spark and the deer stay together; water splash for arrows
- [x] Run 57 physics/feel: boar lunges along a locked line you can side-step, then pants (BoarCharge, tested); city drivers stuck behind a vehicle for 3.5 s pull out round it when the other lane or an empty kerb row is clear (CityTraffic.pass_plan, tested). [ ] next: indicator blink while passing, passing on the shorter avenue blocks (needs about 290 px between crossroads)

## Run 56 queue
- [x] Run 56 Phase 3 slice: swords and spears forged at the anvil (WeaponMath: the sword cleaves about 200 degrees; the spear thrusts a narrow 62 px lane, 1.35x at the tip, 0.6x when crowded, hardest knockback, slower; iron upgrades; slot 8 steps through owned weapons; monsters, Warden, animals, people; tested). [ ] next: hands-on balance against boars and the Warden, strike sounds per weapon, car body kits
- [x] Run 56 Phase 3 slice: dealer stock by street tier; smoke bombs (2 for $60 at Connected) blind officers whose sight crosses the cloud, no arrest through it (SmokeMath, PoliceModel.chase_tick, chase tests). [ ] next: fake plates for hot cars, throwing in the mine and indoors, in-game wall bounce check. [x] clay clink by landing speed, burst whump, a different swing pitch for sword and spear (not heard by anyone)
- [x] Run 56 graphics: wooden dealer window with icon rows and locked tiers; sword, spear and smoke bomb art; blade streaks, spear speed lines and tip star; layered pixel smoke
- [x] Run 56 physics/feel: thrown pot arc with damped bounces and downwind drifting cloud; spear draw-back and shoot-out, sword whip curve (tested)

## Run 55 queue (PLAYTEST run)
- [x] Run 55 Phase 3 slice: moving traffic in the Port Halden street grid (CityTraffic: one-way E-W streets on the middle row, two-lane avenue, through and turning routes, one car per crossroads, drivers wait at zebras and for anyone in their lane, honk, are solid to crash into; saved nothing; 900 s simulation test). [ ] next: hands-on crash and jam feel, drivers steering round a car left in their lane, engine/passing sounds, pedestrians looking before they cross, traffic cars over puddles and loose props
- [x] Run 55 playtest fix: K quest log is a paged wooden journal inside the screen; no region title indoors or behind it. [ ] next: the back-alley dealer menu is still a plain debug box
- [x] Run 55 graphics: the dawn crows start on dry ground beside the player and climb with their own shadows (CrowMath.altitude). [ ] next: they still cross the parked car; start points do not check the ground on later days
- [x] Run 55 physics/feel: city drivers brake along a real stopping curve and stand just short of their line (CityTraffic.stop_speed/drive, tested: no overshoot)

## Run 54 queue
- [x] Run 54 Phase 3 slice: residents answer the door (DoorVisit/DoorVisitView: E knocks when somebody is up, sneak+E picks or enters; whoever is in comes to the step, hello, presents and job hand-ins; at 2 hearts they ask you in for the day, and touching their things ends that), all 8 residents post jobs again, offers respect progress (animal and mine goods only once you can get them). [ ] next: let a grudge household accept an apology present at the door, friend-only scenes indoors, knock on the flats' tenants by name
- [x] Run 54 graphics: flowers and tufts give way to tilled soil and built floors (GroundCover); the quay has a taller stone wall face with weed, foam, icicles in winter, and bank stones no longer cut holes in it. [ ] next: depth on the quay's east/west edges, player reflection showing on dry quay paving, rain shapes over the coping
- [x] Run 54 physics/feel: townsfolk and commuters step round fallen street props (PropAvoid); a knocked bin bursts into paper, cans and a core that bounce and skid (LitterMath). Traffic never reaches the props (nearest road about 800 px). [ ] next: see a commuter sidestep in play, hear the can clink

## Run 53 queue
- [x] Run 53 Phase 3 slice: Neighbours page (O: hearts, hello, presents left, tastes found) and daily help-wanted jobs from residents (NeighbourRequests + data/requests.json, 2 at a time, 5 days, cash 1.75x value + 60 friendship, saved; tested). Only residents met outdoors post jobs. [ ] next: residents answer the door (then the 3 homebodies post jobs too), offers that respect progress (no mine or animal goods before you have them), friend-only scenes
- [x] Run 53 graphics: pickup, delivery van, taxi and police body styles from 32 headings; traffic mixes them, parked cars include pickups and vans (gen_car.py, VehicleStyles with accel/brake/lean per style; traffic cars now lean too). [ ] next: open doors, damage dents, hands-on look at moving traffic
- [x] Run 53 physics/feel: loose cones, bins and crates in Port Halden that cars and shins send tumbling, bounce off walls and skid to rest; the city rights them out of sight (PropPhysics, tested, --props-demo). [ ] next: walkers step round fallen props, traffic cars hit them, litter from a burst bin, not saved
- [x] Run 53 feel: watered soil darkens as the drops land, in spreading blots (PourMath.tile_soak, tested). [ ] next: meadow flowers still draw over freshly tilled soil

## Run 52 queue
- [x] Run 52 Phase 3 slice: resident friendship and gifts (Friendship + data/friendship.json + GiftView: daily hello, loved/liked/disliked, 8 hearts, thank-you presents at 2/4/6, a welcome present forgives a scare, saved; real-input tested). [ ] next: a neighbours page listing hearts, friend-only scenes and requests, friendship for villagers outside Port Halden, birthdays
- [x] Run 52 graphics: herringbone plazas with medallions, stone-slab quay with coping, dropped kerbs with tactile strips, puddles on all paving. [ ] next: quay wall depth, winter frost check on the new stone
- [x] Run 52 physics/feel: animals, hikers and yard dogs scatter from fast cars, each species its own way (AnimalDodge, tested, --herd-demo). [ ] next: hands-on feel at road speed, see hikers and dogs dodge in play
- [x] Run 52 Earth gate audit: travel-time and drivability test (tests/test_earth_gate.gd), homestead plank bridge (the lake cut the west road), causeway shoulders, chunk streaming spread over frames (worst chunk work 261 -> 44 ms headless). [ ] next: a real timed play-through, find the rest of the 84 ms worst frame, rendered timing
- [x] Run 52 readability: weekday on the HUD; car, theft, commute and door prompts use key tokens.

## Run 50 queue (PLAYTEST run)
- [x] Run 50 graphics: cars at a believable size (about 58x32 px, was 28x16), 3/4 voxel renders from 32 headings with tinted paint, separate wheels and trim (tools/gen_car.py, CarSprite); colliders, lanes, traffic gaps, E reach, exit spot, lights and skid marks resized. [ ] next: other body styles (pickup, van, police car, race car), open doors, damage dents
- [x] Run 50 physics/feel: sprung car body leans out of corners, dives under braking, squats on power and rocks back on crashes (CarBody, tested). [ ] next: hands-on strength, heave over kerbs, same lean on bikes and the cart
- [x] Run 50 Phase 3 slice: named Port Halden residents commute on daily routines, E greets them (Commute/CommuteView, data/commutes.json, tested). [ ] next: homebody errands, weekend routines, residents react to cars and crime
- [x] Run 50 combat feel: contact-point hit sparks; cops, dogs and mine monsters wind up before they land (TelegraphMath, tested; cops keep running while they reach). [ ] next: boar telegraph, arrow sparks, mine combo finisher
- [x] Run 50 fixes: goal text sent new players to the wrong rod key (6, now 7); a stolen parked car stayed solid and invisible; the BEEP label swung round with the car. [ ] next: goal text and hints read the rebound keys
- [x] Run 50 is a PLAYTEST run (docs/PLAYTEST.md checklist)

## Run 49 queue
- [x] Run 49 Phase 3 slice (building system): villagers walk into your Farm Shop by day (same daily quota as the night sale), Kitchen (stove + table) and Smithy (anvil + quench tub) rooms (ShopVisit, tested). [ ] next: shoppers who react to what is on the shelves (emote bubbles), barn and sports-venue rooms
- [x] Run 49 graphics: town, city and circuit buildings get a contact shadow and a sun-cast wedge that swings west to east through the day (BuildingShadow, tested). [ ] next: the same for player-built walls and large props
- [x] Run 49 physics/feel: club blows land on the strike frame and step the body 5-10 px into the hit (walls still stop it); punches connect after 0.08 s (tested). [ ] next: club hit sparks on the contact point, enemy wind-up telegraphs
- [x] Run 49 QA: tools/check.sh now drives the running game with real keys and clicks (InputCheck, 16 steps; fails unless it prints its success line)
- [x] Run 50 was a PLAYTEST run (docs/PLAYTEST.md checklist)

## Run 48 queue
- [x] Run 48 Phase 1.5 leftover: rebindable keys (13 actions, Controls page in pause and title, swap on clash, reset, saved; KeyBinds tested). [ ] next: mouse + gamepad on the page by hand, fixed build/gear keys rebindable, remaining hint sentences that name default keys
- [x] Run 48 Phase 3 slice (building system): player-built Bedroom, Farm Shop (sells overnight) and Garage (25% off repairs) decided by furniture (RoomModel/FarmShopModel, data/rooms.json, tools/gen_rooms.py, saved, tested). [ ] next: shoppers who walk in, more room types (kitchen, barn, workshop, sports venue), roofs/fade by hand
- [x] Run 48 physics/feel: axe, pickaxe, club-free tool hits, hoe and can land on the strike frame of the swing (SwingHit + PoseMath.strike_delay, tested; mine pickaxe too). [ ] next: club and fists on the strike frame, hands-on responsiveness
- [x] Run 48 graphics: water arcs from the can as drops that ring on the soil (PourMath/PourView, tested). [ ] next: soil darkens as the water lands, bow hidden behind the head facing up
- [x] Run 48 fixes: mouse clicks reach the bag/chest/kitchen/garage/bus/upgrade menus (they were turned into tool swings); tools/check.sh bankjob and ride screens had merged into one broken spec. [ ] next: a real-input check (clicks and keys) inside tools/check.sh

## Run 47 queue
- [x] Run 47 Phase 1.5 leftovers: tree seeds + saplings you can plant, sap drops, hardwood stumps/logs that need a copper axe (Forestry, tested, saved). [ ] next: see seed drops and a sapling maturing in play; starter-axe swing should not flash hit effects on hardwood
- [x] Run 47 Phase 3 slice (Act 2): Halden Bank vault job (BankJob: patrolling guard, two cameras, fuse box, keycard, 4 cash bags, weekly cooldown saved; tested). [ ] next: hands-on difficulty, controller leave button, hangar guards/keycard door
- [x] Run 47 graphics: per-tool body poses in 4 directions (chop/mine, hoe, watering can, drawn bow; PoseMath tested). [ ] next: hit feedback on the strike frame (it fires on the button press), water droplets from the can, bow hidden behind the head facing up
- [x] Run 47 physics/feel: the Warden's boulder breaks on pillars (they are cover) and ploughs through braziers, which tip over and are relit after 12 s. [ ] next: hands-on feel of using pillars as cover
- [x] Run 47 weakness fix: procedural music (7 moods: four seasons, night, mine, boss; MusicSynth/MusicPlayer, Music setting in pause and title). [ ] next: owner listen-through, own title and town themes, more variants per mood

## Run 46 queue
- [x] Run 46: title screen (TitleModel + WelcomeView: logo, continue / two-press new farm / start, volume, sound, controls, quit; HUD hidden behind it) and the race START strips only show from a driver's seat. [ ] next: key rebinding, hands-on check with a real keyboard
- [x] Run 46 Phase 3 slice: venue jobs (Pit Crew, Groundskeeper, Sports Hall Coach; J works inside public workplaces, no longer also opens the fish journal). [ ] next: Sports Hall bonus played by hand
- [x] Run 46 graphics: Warden's Hall decor (rune dais that wakes with the boss, pillars, braziers, litter, banners); the boss bar sits above the hotbar and fades over the Warden. [ ] next: boulder should hit the hall's pillars and braziers (their colliders are not in CaveModel.is_solid)
- [x] Run 46 physics/feel: rolling boulder throw (friction, bounce, knockback by speed, punish window) and footfall shake by distance. [ ] next: hands-on dodge timing and shake strength

## Run 45 queue (PLAYTEST run)
- [x] Run 45 PLAYTEST: checklist logged in PLAYTEST.md; worst no (no pause/quit, closing the game lost the day) fixed.
- [x] Run 45: pause menu (Esc / pad Start: resume, save, volume, sound, controls, leave building or mine, save and quit) + save on window close; wanted heat is saved. [ ] next: title screen, key rebinding
- [x] Run 45 Phase 3 slice: 3-on-3 street basketball by the Sports Hall (HoopBall/HoopMatch/HoopLadder/HoopView, 3 crews, saved). [ ] next: hands-on tuning, crowd sound
- [x] Run 45 physics/feel: the mine cart hauls ore; weight changes pumping, downhill pull and braking, fast loaded bends spill (CartCargo + CartMath). [ ] next: clear ground drops on floor change, gamepad bindings for load/unload
- [x] Run 45 graphics: soft organic puddle edges, warm night reflection streaks, ground stays wet into the evening, fireflies hide from rain. [ ] next: deeper night puddles, less blobby city shapes

## Run 44 queue
- [x] Phase 3 slice (run 44): bike racing, the Halden Criterium at the circuit's bike rack (BikeModel pure rules + BikeView; 5 riders, 3 laps, drafting, stamina, lanes, cornering grip, wet road; $20 entry, one paid race a day; saved; tested). [ ] next: hands-on tuning (a bot with drafting rarely wins in the wet), riding a bicycle in the open world, more courses
- [x] Run 44: the save keeps the car (position, fuel, damage), the player's spot and what robbed houses remember (WorldState, tested + live check in --save-roundtrip). Fixed: passing out at the wheel left the walker hidden and frozen. [ ] next: save on quit, title screen
- [x] Run 44 graphics: puddle mirror images of people, trees and posts on dirt paths and asphalt, drop ripples, deeper puddle middles (PuddleView; one PuddleMath field shared by shader and game). [ ] next: reflections of buildings and lamp glow at night, softer puddle edges
- [x] Run 44 physics/feel: footfalls splash in puddles; cars throw spray, drag in water and aquaplane above 130 px/s (PuddleMath, tested). [ ] next: hands-on check of the aquaplane strength

## Backlog (ideas found by research; promote into phases)
- 2026-12-28 run 156 (Monday search, titles only): weakest vs Stardew/Story of Seasons: routine variety across the year and hands-on first-10-minutes feel (owner hands-on checks still open): https://www.pcgamer.com/games/sim/story-of-seasons-grand-bazaar-taught-me-that-farming-simulators-dont-have-to-follow-the-same-routine-to-be-just-as-fun-as-stardew-valley-this-year
- 2026-12-08 run 96 (titles/links only): on keeping random setbacks fair: https://www.gamedeveloper.com/design/game-design-deep-dive-managing-randomization-frustration-in-i-everspace-i- , https://gamedeveloper.com/design/reimagining-failure-in-strategy-game-design-in-i-into-the-breach-i- . Ideas (ours, pages not read): show tomorrow's weather per world in the ledger so a storm can be prepared for; never hit two outposts the same night.
- 2026-12-08 run 95 (titles/links only): players of life sims ask for arrest to have a place and choices, not only a fine: https://forum.playinzoi.com/t/topic/915 , https://forums.ea.com/discussions/the-sims-4-feedback-en/sims-4-prison-pack/12412791 , https://www.starcitizen.tools/Prison . Ideas (ours, pages not read): work off hours in the yard, a cellmate with tips for heists, a record that raises bail.
- 2026-12-08 run 91 (titles/links only): building comfort like Terraria/Core Keeper: drag to place a line, recently used pieces, a pick-up tool that returns the whole piece soon after placing (https://www.thegamer.com/core-keeper-terraria-similarities/ , https://tomgia.artstation.com/projects/aYPb0X)

## Backlog additions (2026-12-02 run 67, research; search returned titles/links only)
- Smuggling and customs in space games: https://fractalsoftworks.com/2014/08/25/trade-smuggling (Starsector: contraband is legal somewhere and scanned elsewhere), https://www.gosunoob.com/starfield/smuggling-cargo-system/ , https://charlieintel.com/starfield/starfield-players-call-for-changes-to-terrible-smuggling-mechanic-273424 (players call a scan-or-nothing smuggling system dull: give the player a real choice and cost). Applied: declare-or-gamble customs with odds shown. Ideas (ours): shielded crates that cut the search odds, a bribe row, inspectors who remember you.

## Backlog additions (2026-12-01 run 61, research)
- Regional supply and demand: prices that differ by town and move with what you sell make hauling a choice. Titles/links only: https://gamerant.com/stardew-valley-economy-cost-goods-market-supply-demand/ , https://www.moddb.com/features/price-elasticity , https://wiki.hoodedhorse.com/Manor_Lords/Trade . Weakest vs Starbound/Stardew for our interplanetary hook: every place paid the same (fixed first slice: price boards). Next: a glut that follows each board, off-world markets.
- 2026-12-01 (run 57, search returned titles/links only): vehicle customisation overview https://giantbomb.com/wiki/Concepts/Vehicle_Customization and a visual-upgrade wishlist thread https://forums.forza.net/t/more-options-for-visual-upgrades-nfs/547976. Ideas (ours): a second paint colour for stripes, wheel styles, horn sounds, townsfolk remarking on a kitted car.
- Run 52: friendship and gifting (search returned titles/links only): https://stardewvalleywiki.com/Friendship , https://stardewvalleywiki.com/Gifts . Applied from our own knowledge of the genre: hearts, tastes, weekly gift limit. Ideas: birthdays, friend-only requests, a neighbours page | 2026-11-30
- Run 49: shop-keeping feel, Moonlighter and the shop-sim genre (search returned titles/links only): https://siliconera.com/?p=709874 , https://gamedeveloper.com/design/the-appeal-of-the-shop-simulator-genre . Applied: customers you can watch buy. Idea (from knowledge of Moonlighter, not from these pages): the player sets prices and shoppers react with a face | 2026-11-27
- Run 47: generative game music frameworks (search returned titles/links only): https://gamasutra.com/audio/deep-dive-generative-music-in-video-games , https://alexlaverty.github.io/blog/music-thats-never-the-same/ . Applied: composed loops per mood with rests. Idea: layer parts in and out with the time of day instead of cross-fading whole tracks | 2026-11-27
- Run 46: boss readability and phases (search returned titles only): https://gamedeveloper.com/blogs/designing-for-difficulty-readability-in-arpgs , https://molbv.github.io/blog/2025-07-08-boss-phases.html . Applied: a second attack with its own warning shape and a clear punish window. Idea: introduce each attack alone before mixing them | 2026-11-27
- Run 42: Stardew-style permanent profession choices (https://stardewvalleywiki.com/Professions, https://www.thegamer.com/stardew-valley-profession-tips-guide/) -> done at level 5; a second choice at level 10 is next | 2026-11-26
- Run 42 follow-ups: save the car (position, fuel, damage), the player position and robbery memory (none are in the save yet); save on quit or a "save and quit" bed prompt; a title screen with settings | 2026-11-26
- Melee juice: hitbox/hurtbox + i-frames, hit flash, knockback, hit-stop (done: flash/knockback/stop); add i-frames + enemy attack telegraphs next | https://www.gdquest.com/library/juicy_attack , https://dev.to/saltmire/godot-4-hitbox-and-hurtbox-the-easy-way-damage-teams-i-frames-knockback-1ccj | 2026-11-17
- Weakest vs comparables (2026-11-17): Palworld/Core Keeper have creature variety + base building loops; we have 2 species and no pen/barn use. Next: cow/sheep in a fenced pen at the barn, gear UI, dogs for robbery defence.
- Cops cannot fight back yet (no player health): add player HP/knock-out + hospital fee | 2026-11-17
(runner appends here: idea, source link, date)
- Run 50: vehicles by sprite stacking (search returned titles only): https://voidedpixels.itch.io/superfluous-sand/devlog/161222/the-magic-of-sprite-stacking , https://edusilvart.itch.io/sprite-stack-cars . Applied the same idea offline: our own voxel model pre-rendered to 32 headings (no outside art used). Idea: more body styles from the same renderer | 2026-11-30
- Run 44: cycling drafting primer and a drafting-based board game as references for pack tactics (search returned titles only): https://efprocycling.com/cycling-101/tour-de-france-primer-drafting , https://meeplemountain.com/boardgame/breaking-away . Idea: team-mate riders who pull for you, and named rival personalities across a season | 2026-11-26
- Town layout generators (house footprints along roads, plaza first) | https://forum.godotengine.org/t/procedural-environment-generation-in-godot-a-whole-city/5296 | 2026-11-17
- Weakest vs comparables (2026-11-17): town is buildings with locked doors and no interiors; next: enterable house/shop interiors, then robbery slice.
- Rain puddle ripples + reflections floor shader, 4-frame pixel rain/reflection animation | https://godotshaders.com/?p=11585 , https://budgetpixel.com/blog/how-to-animate-pixel-art-rain-and-reflections-in-4-frames | 2026-11-17
- Thunder/lightning flash for storms | https://jacobjustice.itch.io/feed/devlog/759034/basic-2d-rain-thunder-and-lightning-in-godot | 2026-11-17
- Weakest vs comparables (2026-11-17): towns still have no buildings (NPCs wander an empty plaza); next: small town layout with house blueprints, then drivable car.
- NPCs currently walk straight lines and slide along water; replace with AStarGrid2D over land cells for routes around trees/buildings | https://papierkorp.github.io/blog/posts/godot-4-2d-pathing | 2026-11-17
- NPC art is a tinted copy of the player sheet: needs distinct NPC sprites + dialogue box + houses at the schedule places | 2026-11-17
- Roof piece only fades over enclosed floors; hut blueprint has a single interior cell, add a bigger house blueprint with roof cells | 2026-11-17
- NPC schedule techniques (time-slot tables, pathing to place targets) | https://forum.godotengine.org/t/what-technique-should-i-use-for-a-schedule/138270 | 2026-11-17
- Weakest vs comparables (2026-11-17): NPC data exists but nobody is visible in the world yet; NpcView is the next priority.
- Grid-building plugins separate placement rules (validators) from indicators, which our BuildModel.check mirrors; consider per-piece rules (needs floor beneath, wall adjacency) | https://chris-tutorials.itch.io/grid-building-godot/devlog | 2026-11-16
- Weakest part vs comparables (run 5): still no NPCs/animals/town and no goal loop beyond chores; build mode now exists but nothing to build for. Next: NPC base + routines.
- Use GUT or GdUnit4 for richer tests (mocking, signals) once scenes get complex | https://helpmetest.com/blog/godot-gut-advanced-testing/ | 2026-11-16
- Study Stardew balance analysis (crop profit vs time, energy as limiter) before tuning crops.json | https://mechanicsofmagic.com/2021/05/26/critical-play-balance-stardew-valley/ | 2026-11-16
- Pixel-art top-down movement: keep camera smoothing off + snap_2d_transforms_to_pixel to avoid sub-pixel jitter (applied) | https://forum.godotengine.org/t/the-character-shakes-when-moving/103543 | 2026-11-16
- Hit-stop should use real-time timers, trauma-based stacking shake | https://forum.godotengine.org/t/game-feel-effects-that-stack-without-fighting-your-code-trauma-shake-real-time-hit-stop-and-apply-the-difference/146379 | 2026-11-16
- Fishing minigame tuning: bar size/gravity vs fish darting; consider a bar-size upgrade via rod level | https://stardewvalleywiki.com/Fishing | 2026-11-16
- Weakest part vs comparables (2026-11-16 run 4): world is empty of life: no NPCs, animals or goals beyond farming/fishing; next priority NPCs + town. Earlier note: everything (no playable yet); priority is Phase 1 walk+farm loop for a 10-minute fun gate.
- Wanted\/heat system design: heat decays faster out of sight, unwitnessed crimes weigh less | https://bugnet.io/blog/how-to-design-a-wanted-or-heat-system , https://gta.fandom.com/wiki/GTA_2_Wanted_Level | 2026-11-17
- GTA-style solo Godot 4 systems showcase (police AI, wanted, chase) for reference | https://forum.godotengine.org/t/building-an-gta-inspired-open-world-crime-game-solo-showcasing-the-systems-ive-built-in-godot-4-6/137378 | 2026-11-17

## Backlog additions (2026-11-24 run 24, research)
- Weakest part vs GTA 2 / Citizen Life (run 24): the city had cars you could only look at; fixed with parked-car theft. Next weakness: hot cars are not recognised by police. Ideas: hot-wire minigame UI instead of a dice roll | https://www.gta5-mods.com/scripts/hotwire-v | 2026-11-24

## Backlog additions (2026-12-01 run 60, research)
- HUD that adapts to the moment: show control help while it is new, then get out of the way; keep always-on text on its own backing. https://bugnet.io/blog/how-to-design-a-hud-that-adapts-to-the-moment and https://bootcamp.uxdesign.cc/7-obvious-beginner-mistakes-with-your-games-hud-from-a-ui-ux-art-director-d852e255184a (titles only). Weakest vs Stardew Valley: our HUD covered the world (fixed first step). Next: fade the hotbar name tag, a HUD scale setting.

## Backlog additions (2026-11-18 run 5, research)
- Onboarding: Stardew-style first-days guidance (what to do first, a gentle quest log). Weakest part vs Stardew was no visible goal; GoalText hint added. Next: a real quest log screen (J tab) fed by data/story.json. Source: https://gamerant.com/stardew-valley-first-things-to-do/ , https://www.thegamer.com/stardew-valley-common-mistakes-new/ (2026-11-18, titles only)

## Backlog additions (2026-11-17 run 3, research)
- Interaction clarity and low-friction chores are what keep Stardew sticky: https://medium.com/super-jump/what-makes-a-game-about-mundane-chores-hopelessly-addictive and UI notes https://neverendingbacklog.substack.com/p/interfacing-with-the-player . Weakest part of Starstead vs Stardew/Core Keeper now: storage and crafting UI (no chest, no kitchen) -> promote: farmhouse storage chest, then cooking. Also tool-line upgrades done this run (hoe/can) to match Core Keeper-style tool tiers.
- [x] Storage chest with the bag-style grid, shift-click (farmhouse; placeable chest still to do)
- [x] Weeds and scythe (fibre) so the farm needs upkeep

## Backlog additions (2026-11-18 run 6, research)
- Weakest vs Core Keeper/Stardew mines: our mine is one chamber; they reward going deeper (floors, ladders, boss floors, light radius upgrades). Next: multi-floor mine with ladder holes and a lamp upgrade. Sources (titles only): https://www.thegamer.com/core-keeper-and-the-endless-craving-for-digging-holes/ , https://www.gamesradar.com/games/simulation/stardew-valley-creator-wanted-the-mines-to-be-like-terraria-but-it-was-way-too-ambitious-in-the-end-should-have-been-an-entire-game-on-its-own (2026-11-18)
- Use smelted bars for pickaxe/axe upgrades and car parts so the cave feeds the garage economy (E8).

## Backlog additions (2026-11-18 run 7, research)
- Weakest part vs Stardew Valley this run: fishing starts too hard for newcomers (Eric Barone admits it: https://www.pcgamer.com/games/life-sim/a-lot-of-people-hate-it-but-i-think-its-fun-eric-barone-backs-stardew-valleys-fishing-minigame-but-does-admit-that-it-starts-too-hard). Idea: wider reel bar for the first 5 catches (beginner assist) and a harbour fish auction / deep-sea fishing (community idea https://forums.stardewvalley.net/threads/%F0%9F%8E%A3-late-game-suggestion-deep-sea-fishing-pelican-town-fish-auction.53459/latest). Aquarium-style fish collection display (https://gamesradar.com/the-best-thing-about-animal-crossing-new-horizons-is-its-aquarium-so-this-indie-dev-is-bringing-it-to-their-stardew-valley-like-in-a-way-thats-as-fun-to-explore). Festival ideas: https://forums.stardewvalley.net/threads/new-festivals-at-zuzu-city-and-other-festival-suggestions.339/latest
- [x] Beginner fishing assist: bar +0.12 for the first 5 catches (Fishing.BEGINNER_BONUS, tested)

## Backlog additions (2026-11-18 run 8, research)
- Weakest part vs Stardew/Moonlighter: the new circuit and sports hall have one minigame each and no progression ladder; next: tournaments (bracket of 3 bouts, league table) and ranked circuit licences (B/A) tied to E8 economy.

## Backlog additions (2026-11-18 run 9)
- Weakest vs Stardew Valley: story was invisible (no letters, no named antagonist beat). Fixed with the Act 1 quest log + Vance debt. Next: Vance as an NPC who talks, deadline pressure (interest after day 30), Act 2 honest/street branch. Reference: Stardew's Joja vs Community Center choice as the model for the honest/street fork.
- Cassette Beasts/Moonlighter: quest log with tracked step on the HUD is the genre norm; ours is the goal line + K log.

## Backlog additions (2026-11-18 run 10, research)
- Weakest vs Stardew Valley: no price pressure, so one crop could be dumped forever and late-game had no money sinks. Added sell pressure/demand (MarketModel). Next: artisan goods (jam, cheese, bars) as the value-add ladder and money sinks (house upgrades, licences). Sources (titles only): https://gamerant.com/stardew-valley-economy-cost-goods-market-supply-demand/ , https://forums.stardewvalley.net/threads/market-economy-supply-demand-mechanic.2063/latest , https://mechanicsofmagic.com/?p=1915 (Critical Play: Balance, Stardew)

## Run 14 (continued): farming / animals / weapons
- [x] Farming: tomato vines regrow (crops.json "regrow": 3; ripe again after 3 watered days; FarmModel.harvest, tested).
- [x] Animals: bond (friendship) 0-100: pet once a day (E on a fed animal), feeding adds bond, bond >= 50 gives a chance of a double yield (AnimalModel.pet/bond_tier/bonus_roll, saved, tested).
- [x] Weapons: 3-hit combo (CombatModel.chain_len/combo_next/combo_weapon: +25% damage per chained hit within 0.9 s, heavy finisher, tested; applies to townsfolk and wild animals).
- [x] Hunting: Ctrl sneaks (0.55x speed) and wild animals spook from half the distance; sprinting spooks from 1.6x (HuntModel.scare_scale, AnimalModel.should_flee scare param, tested).
- [x] Hoeing: breaking ground can turn up a worm (14%) or a stone (4%), deterministic per cell (FarmModel.dig_find, tested).
- [x] Fishing: bite wait depends on time of day and rain (Fishing.bite_time_mult: dawn/dusk 0.75x, midday 1.15x, rain -15%; tested).
- Pushing to dev/main is impossible from this session (git proxy 403, add_repo needs a linked GitHub account). The bundle/patch are the delivery.
- [x] Building: blueprints Wood House (5x4, 3x2 floor, door) and Animal Pen (6x5 fence ring + gate); R cycles, H builds (BuildModel.BLUEPRINTS/next_blueprint, tested, screen blueprints).
- [x] Animals: tame animals bed down 21:00-05:00 (AnimalModel.asleep, tested).
- [x] Hunting: hide now has a use: Leather Boots (4 hide + 2 fibre, one pair, +8% walking speed while carried; recipe "limit", PlayerMath.boots_mult, new icon, tested).
- [x] Farming: two new crops: Strawberry (spring, 5 days, regrows every 2) and Kale (winter, 5 days); seeds sold, items with silver/gold quality, new icons, tinted crop art; winter is no longer turnips only (tested).
- [x] Animals: animals told to stay inside a sealed pen gain +1 bond/day (AnimalModel.pen_bonus + BuildModel.is_enclosed, tested).
- [x] Building: Lamp Post piece (3 wood, new sprite, warm PointLight2D after dark via the night_lights group; Q cycles to it; tested, screen blueprints at 22:00).
- [x] Weapons: banded clubs: Copper (+40% damage, 2 wood + 3 copper bars) and Iron (+80%, 2 wood + 3 iron bars), also sold in the shop; best one in the bag applies to town, wild animals and cave bats (data/clubs.json, CombatModel.club_mult, icons, tested).
- [x] Cooking: Strawberry Tart, Kale Soup and Hunter's Stew (raw meat + potato + turnip) use the new crops and hunting drops; each is worth more than its ingredients (tested).
- [x] Fishing: daily hot spots: 1 in 7 five-cell water blocks "bubble" each day (FishSpots, deterministic); hold the cast button to see ripples; casting into one cuts the bite wait to 55% (tested, screen hotspot).
- [x] Farming: Radish (spring/autumn, 3 days) and Corn (summer/autumn, 7 days, 2 ears, regrows every 3); every season now has several crops; seeds sold, quality items, icons, economy audit still green (tested).
- [x] Animals: Goat: wild herd (tameable, hay/turnip, gives Goat Milk every 2 fed days, huntable for meat and hide), new sprite and milk icon (tested).

## Run 30 (playtest run) queue
- [x] Money sinks (run 30): HomeUpgrades + data/home_upgrades.json (pack straps 30->40->50 slots, farm kitchen x1.25/x1.5 energy, root cellar +4/+8% sell; $6400 total) + UpgradeView at the Town Hall 'plans' desk, saved, tested. [ ] next: chest slots, porch light, garden plot, bed (pass-out never happens: wire exhaustion pass-out first)
- [x] Graphics (run 30): rain-darkened soil (CropMath.rain_darken) + crops lean away when you walk through (CropMath.brush), tested. [ ] next: puddle shine on dry soil, brush rustle particles
- [x] Physics/feel (run 30): slide dust puffs while braking from sprint (PlayerMath.slide_dust_amount, tested). [ ] next: stumble on rocks, tyre squeal

## Backlog additions (2026-11-25 run 30, research)
- Weakest vs Stardew Valley: late-game money sinks (Robin's house tiers, Stardew's cost ladder). Fixed with Town Hall farmhouse upgrades. Sources (titles only): https://studio-asv.pages.dev/blog/stardew-valley/stardew-valley-house-upgrade-design-guide , https://www.pcgamer.com/what-to-do-in-stardew-valleys-endgame | 2026-11-25

## Run 31 queue
- [x] Pass-out (run 31): 2am / zero energy collapse: lose up to 10% cash (max $1000), wake at home or the Port Halden hospital (bill), 50 energy, late-night warnings; PassOut pure model + test. 
- [x] Graphics (run 31): rain puddles on tilled soil with sky sheen + ripple rings (CropMath.puddle). [ ] next: brush rustle particles, puddles on paths
- [x] Physics/feel (run 31): sprinting head-on into an obstacle staggers (PlayerMath.bump_impact/stumble/stagger_mult, tested). [ ] next: tyre squeal, mud slows wheels

## Run 32 queue
- [x] Graphics (run 32): green leaf flecks tumble off crops you walk through (CropMath.rustle, tested). [ ] next: puddle shine on paths, breath steam for streamed deer
- [x] Physics/feel (run 32): rain-soaked grass bogs cars down (VehicleMath.mud_drag/mud_splash, tested) with dark mud flecks from the wheels. [ ] next: mud on boots slows walking slightly, tyre squeal pitch by surface

## Run 33 queue
- [x] Graphics (run 33): rain makes dirt paths muddy with glossy sky puddles, bright rims and ripple glints (ground shader; before/after --rain --at=80,32). [ ] next: puddle reflections of props, breath steam for streamed deer
- [x] Physics/feel (run 33): mud builds on boots on rain-soaked grass and costs up to 7% walking speed, paths wash it off (PlayerMath.mud_load/mud_speed, tested). [ ] next: visible mud on the player sprite, tyre squeal pitch by surface
- Backlog (2026-11-25 run 33, research): weather feel write-ups, Slime Rancher 2 weather/snow particles https://www.gamedeveloper.com/programming/the-art-and-science-of-creating-weather-in-slime-rancher-2 ; pixel rain+reflections in 4 frames https://budgetpixel.com/blog/how-to-animate-pixel-art-rain-and-reflections-in-4-frames . Weakest vs Stardew/Core Keeper: progress was lost on reload for chopped trees (fixed this run); next weakness is NPC life outside the homestead.

## Run 34 queue
- [x] Graphics (run 34): mud splashes on the player's boots and shins (PlayerMath.mud_specks, MudBootsView, tested; before/after --mud-demo --rain --zoom=4). Also headlights on night traffic. [ ] next: puddle reflections of props, breath steam for streamed deer
- [x] Physics/feel (run 34): traffic cars you hit stall with hazards and are shoved away (RoadTraffic.hit_response/shove_decay, tested), brake hard and pull away gently (ease_speed). [ ] next: tyre squeal pitch by surface (needs audio), skid marks for traffic braking

## Run 35 queue
- [x] Hunting snares (run 35): see Hunting item above; --snare-demo + check screen 'snares'. [ ] next: bait for better catches, butcher/tannery
- [x] Graphics (run 35): breath steam from wild and tame animals in the cold (AmbientMath.animal_breath_age/size, tested; before: only the player breathed steam; closer to ART_TARGET living world). [ ] next: puddle reflections of props
- [x] Physics/feel (run 35): road traffic drives slower in rain/fog and brakes earlier on wet roads (RoadTraffic.weather_cruise/weather_brake, tested). [ ] next: skid marks for traffic

## Backlog additions (2026-11-26 run 38, research)
- Bow feel: The Pathless builds archery on shot timing rather than precise aiming (https://giantsquidstudios.com/Archery-in-The-Pathless-Timing-Not-Aiming ; search returned titles only). Idea: a brief 'perfect release' window right at full draw that adds damage.

## Run 39 queue
- [x] Sound (run 39): procedural effects with no audio assets (SfxSynth: 23 one-shots + 5 ambience loops; Sfx pool; SfxDirector wires footsteps by surface, chop/mine/hoe/water/splash/swing, pickup, coin, bow, menus, rain/wind/birds/crickets/waves; N mutes; tested). [ ] next: hands-on listen by owner, car engine + traffic sounds, animal calls, volume slider, music
- [x] Phase 3 slice E13 (run 39): ferry to Gull Isle ($60 return, hourly, storm cancels outbound, trip home always runs, painted crossing scene), new island with jetty, beach forage that washes up daily (more after storms; shell/kelp/sea glass/pearl), grandmother's star cairn, map + saved, tested. [ ] next: isle-only fish, a beachcomber NPC, a reason to return after the cairn note (Act 3 hook)
- [x] Graphics (run 39): sweeping lighthouse beam + bright lamp room after dark, warm pool from the quay bollard lamp, arrow impact bursts (feathers / bark / dust). [ ] next: puddle reflections of props, drawn-bow player pose frames
- [x] Physics/feel (run 39): bow perfect-release window (+35% damage, +8% speed, less wind drift, gold glint) and arm shake when held too long; ferry hull bob/roll grows with weather. Tested.

## Backlog additions (2026-11-26 run 39, research)
- Godot procedural audio references (search returned titles only): https://gamedevacademy.org/audiostreamgenerator-in-godot-complete-guide/ , https://github.com/Relintai/gdfxr (sfxr-style generator), https://dktr0.github.io/game-design-course/sound-2/index.html (sound banks with random variation: used as 2-3 variants + pitch jitter) | 2026-11-26

## Backlog additions (2026-11-26 run 40, research)
- Top-down football feel: Sensible Soccer is remembered for a small zoomed-out pitch, a ball that is not glued to the feet and shots you can bend (search returned titles only): https://medium.com/@iain.mew/sensible-soccer-sensible-software-renegade-amiga-1992-fc3b72899b9c , https://readonlymemory.com/?p=1024 . Done: touch-ahead dribbling, curl. Ideas: aftertouch (bend after the ball leaves the foot), instant replay of goals.
- Weakest vs GTA 2 / Citizen Life / Stardew this run: no team sport (sports were timing meters; fixed with the league) and menus that look like debug text (shop fixed; craft/garage/cook next).

## Run 41 queue
- [x] Phase 3 slice (run 41): barn artisan goods + animal gear that matters. ArtisanModel + data/artisan.json (cheese press, 2 preserve jars, loom; overnight timers; plain crops used before silver/gold; saved), ArtisanView (steam while working, product bubble when ready), 6 goods + icons; worn coats/armour/saddles drawn on the animal (tools/gen_gear.py, 11 overlays); coats stop the winter produce delay (woolly sheep and chickens exempt, closed pens count); armoured mounts halve boar bites; saddle and coat crafted at the butcher block, animal armour at the anvil. Tested. [ ] next: more jars/machines to buy, quality-aware product prices, artisan story beat
- [x] Graphics (run 41): one wooden style (WoodUI) for craft, kitchen, anvil, furnace, butcher, garage (health/fuel gauges, paint swatch) and builder menus; fixed the 10-dish kitchen list running off screen (CraftGrid.list_rect, layout test). [x] run 43: wooden bag/chest/bus windows (journal done in 42). [ ] next: puddle reflections of props, boss bar that never covers the Warden
- [x] Physics/feel (run 41): engine note with a 4-gear automatic (EngineMath: shift hysteresis, load loudness, shift cut, misfire when battered); engine and the existing tyre squeal now obey N mute and hush indoors/in menus. Tested. [ ] next: hands-on listen, traffic engine sounds, animal calls

## Backlog additions (2026-11-26 run 41, research)
- Artisan goods are Stardew's main value ladder: process raw produce over time for roughly 2x value, machines as the late-game investment (search returned titles only): https://stardewvalleywiki.com/Artisan_Goods , https://carlsguides.com/stardewvalley/artisan-goods.php . Done: first four machines. Ideas: keg/drinks, aging cellar, buyable extra jars placed in sheds | 2026-11-26

## Backlog additions (2026-11-26 run 43, research; search returned titles/links only)
- Core Keeper's reviews lead with boss-beating as the goal of digging (https://www.thesixthaxis.com/2024/08/26/core-keeper-review-an-ore-mining-boss-beating-delight/). Starstead's mine had no goal at the bottom (fixed: Stone Warden). Next: a second boss elsewhere (lake or forest), boss drops that gate a story beat.
- Stardew's creator on wanting deeper, Terraria-like mines (https://www.gamesradar.com/games/simulation/stardew-valley-creator-wanted-the-mines-to-be-like-terraria-but-it-was-way-too-ambitious-in-the-end-should-have-been-an-entire-game-on-its-own): idea, lift checkpoint so cleared floors can be skipped.

## Backlog additions (2026-11-26 run 45, research; search returned titles/links only)
- Street basketball references to study for hands-on tuning (arcade shot timing, steals, fast breaks): https://basketballverse.gitbook.io/basketballverse/basketballverse-gameplay/on-court-mechanics , https://www.gameskinny.com/tips/fast-break-essential-nba-playgrounds-tips-for-starting-strong/

## Backlog additions (2026-11-27 run 48, research; search returned titles/links only)
- Rooms that count as homes/shops: https://terraria.wiki.gg/wiki/House and https://terraria.wiki.gg/wiki/Room (Terraria's valid-house rules). Ideas: a room check the player can run that lists what is missing (done), villagers who move into valid rooms or shop in them, room comfort bonuses.

## Backlog additions (2026-11-30 run 53, research; search returned titles/links only)
- Help-wanted board and special orders: https://stardewvalleywiki.com/Help_Wanted and https://stardewvalleywiki.com/Special_Orders (from memory, not read this run). Ideas: a physical notice board in the plaza, bigger week-long town orders that unlock things, fishing and monster jobs beside item deliveries.

## Backlog additions (2026-11-30 run 54, research; search returned titles/links only)
- Door knocking in life sims: https://forums.stardewvalley.net/threads/proposal-to-add-door-knocking-mechanics-to-npcs.50457/latest and https://www.curseforge.com/stardewvalley/mods/door-knock (titles only; the first is a player proposal and the second a mod, so it looks like something players ask Stardew for). Ideas: villagers who sometimes visit YOUR door, parcels left on the step, a "not now" answer late at night.

## Backlog additions (2026-11-30 run 55, research; search returned titles/links only)
- Quest journal and menu UX in farm sims (redesign case study): https://contra.com/p/gYOs2F7M-stardew-valley-user-experience-redesign
- Keeping a cozy life sim's loop continuous: https://gamedeveloper.com/design/creating-compelling-and-continuous-gameplay-in-a-cozy-farming-life-sim-adventure

## Backlog additions (2026-12-01 run 58, research; search returned titles/links only)
- Horse games as references for riding feel and jumping: https://themanequest.com/blog/2021/3/5/new-features-in-rival-stars-quick-ride-horse-types-jumping-stats , https://www.themanequest.com/blog/2025/11/16/review-the-ranch-of-rivershine-an-almost-perfect-horse-game-and-what-we-can-learn-from-it . Ideas (ours, pages not read): a per-mount jumping stat that grows with bond, courses that mix streams and logs with fences.

## Backlog additions (2026-12-02 run 65, research; search returned titles/links only)
- Low-gravity motorsport and rover racing references: https://80.lv/articles/unreal-engine-generalist-reimagines-motorsport-across-alien-worlds-where-gravity-shifts , https://www.pcgamer.com/exo-rally-championship-game-reveal-pcgs-2023 (meteor-storm rally hazards: falling rocks across a Moon time trial), https://pcgamer.com/i-put-my-car-into-space-sandbox-planetoid-pioneers-so-i-could-drive-it-on-the-moon (drive-your-car-on-the-Moon appeal), https://mellowarpeggiation.itch.io/drift-king/devlog/576431/drift-mechanics-deep-dive (drift tuning). Weakest vs Core Keeper/Terraria: the Moon had nothing to do with a vehicle and little reason to explore; rover plus lap purse is the first step, cargo and rival racers next.

## Backlog additions (2026-12-07 run 87, research; search returned titles/links only)
- Desert survival as a pressure system (water, heat, shade) and noise-hunting burrowers: https://pcgamer.com/spice-worms-and-water-first-details-on-the-upcoming-dune-mmos-survival-systems (built: water gauge, sand maws)
- Core Keeper's desert pairs harsh enemies with a fun vehicle (go-karts): https://pcgamer.com/core-keepers-desert-biome-is-brutal-but-the-new-go-karts-keep-things-cool (idea: sand sail or dune-jumps for the rover at Sirocco)

## Backlog additions (2026-12-07 run 88, research; titles/links only)
- Stalking AI with awareness, stalking and retreat states (used for the fern stalker; next: a wounded stalker that retreats and returns): https://github.com/eliasstepanik/ai-jam-5/issues/113 , https://medium.com/@armoury_ale_0s/how-to-build-a-stalker-system-for-your-game-77ad2babb127
- A-Life style world: creatures that hunt each other, not only the player (stalkers after wild striders): https://www.gamedeveloper.com/design/a-life-an-insight-into-ambitious-ai

## Backlog additions (2026-12-08 run 89, research; search returned titles/links only)
- Post-story goals in the games we compare with: https://www.palworld.tools/guides/post-game , https://pcgamer.com/what-to-do-in-stardew-valleys-endgame , https://www.palmods.gg/blog/palworld-1-0-endgame-problem (title says endgame is a problem). Ideas (ours, pages not read): outpost upgrade tiers, rotating freight contracts, a post-ending goal list in the K log (every outpost, every legendary fish, every mount).

## Backlog additions (2026-12-08 run 90, research; search returned titles/links only)
- Renovating sports grounds as its own loop: https://www.thesixthaxis.com/2025/01/15/want-to-renovate-a-basketball-court-sports-renovations-is-the-wholesome-sports-sim-for-you/ , https://store.steampowered.com/app/948880/Stadium_Renovator/ , https://forum.playinzoi.com/t/topic/8608 (players asking a life sim for live games and stadiums). Ideas (ours, pages not read): venue wear that you rake and repaint, a named home team, a season trophy shelf in the farmhouse.

## Backlog additions (2026-12-08 run 92, research; search returned titles/links only)
- Players of survival/farm sims ask for threats to stores that are rare and answerable, not punishing: keep the thief capped and always say what would have stopped them (https://www.vintagestory.at/forums/topic/21610-more-threats-to-harvests-stores/)
- "Reasons to thrive, not only survive": give the protected homestead something to show off (guest visits, a rating for your place) (https://www.vintagestory.at/forums/topic/15587-it-feels-like-we-dont-have-enough-reasons-to-thrive-as-opposed-to-just-survive/)

## Backlog additions (2026-12-09 run 97, research; search returned titles/links only)
- Festivals as the beat of the year: https://theboar.org/2025/03/celebrating-the-seasons-a-look-at-festivals-in-farm-life-sims , festival wishes from players https://forums.stardewvalley.net/threads/new-festivals-at-zuzu-city-and-other-festival-suggestions.339/latest and https://forums.stardewvalley.net/threads/new-festival-activities.1773/latest . Weakest versus Stardew/Littlewood: the calendar had no days to look forward to (fixed first slice). Ideas (ours): one mini-game per festival, a ribbon shelf in the farmhouse.

## Backlog additions (2026-12-09 run 98, research; search returned titles/links only)
- Festival variety and a reason to return each year: https://stardewvalleywiki.com/Festivals , https://www.thegamer.com/stardew-valley-annual-events-ranked/ (idea: a new twist per year, a year-two rule for each game)
- Player-suggested city festivals: https://forums.stardewvalley.net/threads/new-festivals-at-zuzu-city-and-other-festival-suggestions.339/latest (idea: a night market in Port Halden between the season fairs)

## Backlog additions (2026-12-14 run 115, research; search returned titles/links only)
- Forage quality tiers and a foraging perk choice (double find or better quality) at set levels: https://stardewvalleywiki.com/Foraging , https://stardewvalleywiki.com/Gatherer , https://stardewvalleywiki.com/Botanist

## Backlog additions (2026-12-14 run 116, research; search returned titles/links only)
- Players mod Stardew's autumn debris: https://www.curseforge.com/stardewvalley/mods/improved-fall-debris (idea: litter that differs by the tree above it, so oak and maple drop different leaves)
- Visible wind whirls in a former Stardew developer's life sim: https://gamesradar.com/games/simulation/a-former-stardew-valley-dev-is-making-their-own-life-sim-set-in-a-city-and-it-boasts-some-exciting-wind-waker-style-wind-whirlies (idea: a thin curling gust line on windy days that lifts the leaves it passes)

## Backlog additions (2026-12-14 run 117, research; search returned titles only)
- Weather and ambient-air write-up to read when picking the next sky effect: https://www.gamedeveloper.com/programming/the-art-and-science-of-creating-weather-in-slime-rancher-2 . Idea (ours): summer evenings with insects over the water, winter snow whirls.

## Run 132 queue
- [x] Run 132: tug of war neighbours keep >= 30 px apart at the screen edge (TugGame.mate_x, tested); reversing beeper, smoke z and reverse lamps were already built (CLAIMED 2026-12-20)

## Run 131 queue
- [x] Merge the first-frame goal line and the fishing hint so only one text plate shows at spawn (already true: GoalText.shown hides the goal while a toast or banner is up; run 131 one-line goals; ticked run 133)

## Run 133 queue
- [x] Run 133: audit only, ticked two stale boxes (city bus stops, goal/hint stacking) (CLAIMED 2026-12-20)

## Run 135 queue (PLAYTEST run)
- [x] Run 135: playtest via check.sh frames; physics: wet-bank speed blends smoothly into dry ground (CLAIMED 2026-12-21)
- [x] Run 136: audit, wild finds in forest and lake regions were already built (RegionForage, test_region_forage); graphics: evening ground steam after a rainy day (SteamMath, test_steam_math; --steam flag) (CLAIMED 2026-12-21)

## Run 137 queue
- [x] Run 137: audit (E4 cart cargo, silver/gold uses, boss boulder pattern all already built; those "next" boxes were stale); physics: dropped items rebound once after landing (DropMath.rebound_height, test_drops) (CLAIMED 2026-12-21)

## Run 138 queue
- [x] Run 138: audit (Phase 1.5 and Phase 3 have no open boxes; awnings/washing: washing already gusts); graphics: gusts bend crops downwind (CropMath.gust_lean on GustMath.peak, FarmView.leaf, tested) (CLAIMED 2026-12-22)

## Run 145 queue (PLAYTEST run)
- [x] Run 145 (PLAYTEST): playtest via check.sh frames; physics: hard turns at speed bite less (PlayerMath.turn_grip, tested) (CLAIMED 2026-12-24)

## Run 141 queue
- [x] Run 141: gust_shove, storm gusts push the walker downwind, steadier with a full bag (PlayerMath, tested) (CLAIMED 2026-12-23)

## Run 148 queue
- [x] Run 153: physics: midday summer heat slows the walker a little (PlayerMath.heat_mult, tested) (CLAIMED 2026-12-27)
- [x] Run 148: Graphics: daytime butterflies flutter over the meadow in dry spring/summer (ButterflyMath, tested); open "next" boxes are stale audit items, none started (CLAIMED 2026-12-25)
- [x] Run 149: physics: crisp push-off, grip eases up from a standstill (PlayerMath.pushoff_grip, tested) (CLAIMED 2026-12-25)
- [x] Run 150 (PLAYTEST): playtest via check.sh frames; graphics: dusk bats (BatMath, tested) (CLAIMED 2026-12-26)
- [x] Run 152: Graphics: summer dragonflies dart and hover over ponds, lakes and sea on warm dry days 09:00-19:00 (DragonflyMath, tested, drawn in LeafView); fixed the 6-hour time-base bug of dew/golden/butterfly/bat/frost effects (CLAIMED 2026-12-26)

## Run 162 queue
- [x] Run 162: Graphics: summer heat shimmer, pale wavering streaks rise off the ground on dry afternoons 11:00-17:00 (ShimmerMath, tested, drawn in AmbientView) (CLAIMED 2026-12-30)
- [x] Run 167: physics: winter dry evenings 18:00-22:00 stiffen the stride up to 2% (PlayerMath.chill_mult, tested) (CLAIMED 2026-12-31)
- [x] Run 169: physics: summer dry dusk 19:00-22:00 balmy air, up to +1.5% stride (PlayerMath.balmy_mult, tested) (CLAIMED 2027-01-01)
- [x] Run 170: Graphics: autumn gossamer, faint pale silk threads drift on dry autumn mornings 06:30-10:30 (GossamerMath, tested, drawn in AmbientView) (CLAIMED 2027-01-01)
