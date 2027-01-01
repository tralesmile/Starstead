# Self-playtest notes (date | what I tried | what felt good/bad | fix)

2026-11-16 | Booted game under xvfb, viewed frame | Spawn on path, grass/water/trees read clearly, HUD legible | Not yet hand-played (no input in unattended run); tool loop covered by unit tests only.
2026-11-16 | Screenshots at dock, river and oak grove after art pass | Reads as a cosy painted world now; water depth and dock close to the reference | Still flat: no shadows under props, no sway, character lower detail than reference.
2026-11-16 | Screenshot of spawn + stall; shop and fishing covered by unit tests only (no input in unattended run) | Stall reads clearly beside the path | Needs hands-on feel check of reel difficulty.
2026-11-17 | Screenshots: hut stamp, night dock with lanterns, NPC lunch spot | Night lanterns read cosy; NPC hidden behind trees at plaza (place snapping) | Needs town clearing and pathing.
2026-11-17 | Screenshot at dock in rain (--rain) | Rain reads as mood without hiding the scene | Drops faint; add ripples on water and thunder later.

2026-11-17 | Drove the car from the spawn onto the dirt path: drift leaves skid marks and smoke, trees block it, repairs only near the workshop. Town buildings are solid; doors are locked (no interiors yet). Bait is bought at the stall BUY tab.
2026-11-17 | Screenshot --wanted: cops spawn around the player, WANTED stars show top-right; robbery/sprint covered by unit tests only | Cops at 1 star slower than walking, 4+ stars need sprint | Needs hands-on feel check.
2026-11-17 | Screenshots: chickens near the stall, held hoe mid-swing, race HUD with car-demo | Chickens read well; checkpoint markers are faint squares; held tool sits near the hand | Combat/taming/shift feel covered by unit tests only (no input in unattended run); needs hands-on check of flee distances and club cooldown.

## Playtest checklist (use every 5th run; log the answers below as a dated entry)
Start a new game with no flags and play ~10 minutes with only the key legend visible. Answer yes/no, then fix the worst "no" first:
1. Do I know what to do in the first 30 seconds without reading docs? (goal text, prompts)
2. Can I till, plant, water and harvest a crop without confusion? Is the reward clear (pickup, sell price, xp)?
3. Is there a reason to leave the farm in the first 5 minutes? (fish, chop, town, race)
4. Does anything feel sluggish or floaty (movement, tool swings, camera, car)?
5. Does any text overflow, overlap or vanish? Any screen I cannot close with Esc/E?
6. Is energy/money pacing fair (never stuck, never trivial) over one in-game day?
7. What would I show in a trailer? What is the ugliest thing on screen?
(Note: the playtest is done by the agent through the demo flags and screenshots; a human playtest by the owner is still the real test.)

2026-11-18 | PLAYTEST run 5 (checklist, demos + screenshots; no live input) | 1 NO: no goal visible at start (fixed: GoalText line under the HUD). 2 yes by unit tests/screens: till/plant/water/harvest with pickups. 3 yes: road east to Port Halden now exists with signposts, bank, hospital, shop. 4 car now slides more on grass and grips on asphalt (needs hands-on check). 5 yes in screenshots (bank/hospital interiors fit; region banner overlaps the back wall in interiors: cosmetic). 6 unchecked by hand; bank interest capped $200/day. 7 trailer: Port Halden street at night with lit windows; ugliest: big flat grey plazas and the hospital window glow wash.

2026-11-18 | Run 8 screenshots: circuit start straight, pit office, Sports Hall interior, boxing UI | Kerbs and chequered line read clearly; Sports Hall ring/lockers fit the room; mini-game timing numbers (meter speed 1.4, dodge window 0.9s) need a hands-on feel check | Tune after the owner plays.

2026-11-18 | Run 9 | Story log screenshot (K) and Town Hall interior with the ledger desk | Log reads clearly, 9 beats; ledger fits beside the notice desk | Needs hands-on check of beat pacing (day-3 Vance visit).

2026-11-18 | PLAYTEST run 10 (checklist via demos/screens + data audit; no live input) | 1 yes: goal line + K quest log. 2 yes (unit tests + farm demo). 3 yes: road to Port Halden, harbour, circuit, mine. 4 unchecked by hand: car smoke now reads the surface. 5 yes: shop list fits, trend tag is tiny. 6 WORST NO: money pacing had no ceiling on selling one crop (fixed with sell pressure); audit: crops earn $3.5-8/day per tile, jobs $1.6-2.6 per energy, start $500 vs Vance debt $2000 looks fair but needs a hands-on day. 7 trailer: spawn dock at noon with the new water shadow; ugliest: flat grey plazas in Port Halden (queued in PLAN).

2026-11-18 | OWNER HANDS-ON PLAYTEST (human) | 1 NO: spawned by the water with everything in the bag; maybe start empty and craft tools. 2 yes but growth time unclear; hoed dirt, plants and watering look bad. 3 yes (fish, chop) but fishing looks/feels bad and the character does not hold the rod; chopping should drop a tree then logs; no map, town hard to find; car good but small; race should start at a marked place. 4 camera bad (too close), wanted looks bad, movement/sprint need work. 5 K screen did not close. 6 do not know where to fuel the car, unsure how much energy there is. 7 graphics still bad, nothing feels real, sports and racing do not feel real; wants a story start, city unlock, then planets. Extra: camera too close, wants hunting and more animals, wanted looks bad. | Fixed this run: K close, zoom 1.5x default, wanted HUD, hunting + more animals. The rest is queued at the top of PLAN.md (OWNER PLAYTEST).

2026-11-20 | Run 14 screenshots: city noon/night, crime demo, map with gates, causeways | Port Halden finally feels alive at noon (people on both sidewalks, someone on each zebra), nearly empty at 23:00 as intended. Crime: "!" over fleeing walkers reads but is small at zoom 1. Map hatching makes "why can't I go there" obvious. Ugliest thing on screen now: cows wandering onto city sidewalks; pedestrians walk through each other. | Owner hands-on: does the sprint zoom punch feel good or nauseating? Are toasts (now visible for the first time) too chatty?

2026-11-23 | PLAYTEST run 20 (checklist via demos/screens + data audit; no live input) | 1 yes: goal line + K log. 2 yes (farm tests). 3 yes: city, mine (5 floors), harbour, circuit. 4 unchecked by hand; car now tunable. 5 yes: forge menu fits 5 rows, workshop anvil sits beside the furnace. 6 WORST NO: gear sinks are thin - bars have uses (vests, parts) but no spend for money late game and vest price is only crafting; no hands-on day pacing for mines (ore per energy unaudited). 7 trailer: smoking car on the dirt road at noon / anvil glow; ugliest: forge has no sparks or hammer feedback (queued).

2026-11-24 | PLAYTEST run 25 (checklist via demos/screens + data audit; no live input) | 1 yes (goal line + K log). 2 yes (farm tests). 3 yes (city, mine, harbour, circuit, now a dealer alley). 4 unchecked by hand; full bag now also sluggish to start. 5 yes: dealer window fits, msg line needed taller panel (fixed). 6 WORST NO: late-game money sinks still thin (dealer adds two; no balance audit of bribe vs fine yet, test only covers kingpin). 7 trailer: hooded dealer under a green lantern at night; ugliest: dealer reuses the barrel-spot, no idle animation.

2026-11-25 | PLAYTEST run 30 (checklist via demos/screens; no live input) | 1 yes. 2 yes. 3 yes. 4 unchecked by hand; sprint slide has dust. 5 yes: upgrade panel fits. 6 WORST NO: passing out is never triggered (Energy.new_day(true) unused), so exhaustion has no consequence and a bed upgrade has no effect. 7 trailer: farm in rain; ugliest: race START banner in farm demo.

2026-11-25 | PLAYTEST run 35 (checklist via demos/screens; no live input) | 1 yes. 2 yes. 3 yes. 4 unchecked by hand. 5 yes. 6 WORST NO: hunting had no passive income (fixed: snares); butcher/bait next. 7 trailer: winter dawn with steaming deer; ugliest: empty dock edges.

2026-11-26 | Run 38 screenshots: bow drawn at noon, storm meadow, craft menu | The drawn bow reads clearly; all 14 recipes now fit | Needs hands-on feel check: draw time 0.9 s, arrow drift in storms, 120 licence price.

2026-11-26 | Run 39 screenshots + --sfx-log: ferry post, crossing, Gull Isle jetty/beach/cairn, lighthouse at 22:00 | Crossing reads like a real trip and the isle looks like a new place; finds glint on the sand. Nobody has HEARD the new sounds: the log only proves they fire | Needs hands-on: loudness and harshness of steps/chops/ambience (N mutes), perfect-shot window 0.28 s, ferry $60 vs finds (~$150-250 a day).

2026-11-26 | PLAYTEST run 40 (checklist via no-flag boot + demo screens + data audit; no live input) | 1 yes: goal line (now outlined, it was hard to read on grass). 2 yes by farm tests/screens. 3 yes: city, mine, harbour, circuit, isle, now a football league. 4 unchecked by hand. 5 WORST NO: (a) the shop BUY list is 29 lines and ran off the screen, so most of it could not be seen; (b) a long help line along the bottom was cut off at the right and overlapped the hotbar and key legend; (c) the water prompt told a new player to use key 7 for a rod they did not own. All three fixed this run. 6 unchanged: match fee $15, win $90, one a day (about one job shift). 7 trailer: a goal with confetti; ugliest after the fix: craft/garage/cook menus still look like debug boxes next to the new shop window; the pitch in the world has its practice goal on the north edge while the painted lines run east-west. | Needs hands-on: football controls (tap/hold Space), AI difficulty, match length 2 x 60 s.

2026-11-26 | Run 41 screenshots: barn with machines, dressed animals, wooden menus | Barn row and ready bubbles read at a glance; gear is clearly visible on horse, cow, goat and sheep; menus now match the shop | Needs hands-on: loudness/harshness of the new engine note and gear shifts (nobody has heard it), whether 1-3 night waits and prices feel worth it, and whether players find the barn machines without a story hint.

2026-11-26 | Run 42 screenshots + real restart check (--continue, new-farm path run headless) | Welcome card and perk cards read clearly; the open door shows a lit room; the legendary shadow is easy to spot. The wind-up pose is subtle when facing the camera | Needs hands-on: close and reopen the real game to confirm it continues; door sound loudness; reel click rate; whether a 40% legendary bite per cast beside the shadow is too generous; perk balance.

2026-11-26 | Run 43 screenshots: cart on the floor 1 track, Warden's Hall mid-fight, anvil and furnace lists, wooden bag/chest/bus | Cart and rail read well; the slam ring and rock shadows are very clear. The boss health bar can cover the Warden when it stands north of you, and the hall looks bare | Needs hands-on: cart pumping and corner speed, dodge window when enraged (the dodging test bot has little slack: 0.7 s windup), boss damage vs energy, no input test of E-to-board with a real keyboard.

2026-11-26 | Run 44 screenshots: criterium grid and mid-race (dry, wet), bike rack prompt, rainy path and city street with puddles | The race reads well and the pack is easy to follow; puddle mirrors and the splash ring read at zoom 3; puddle edges look blocky on the wide city street | Needs hands-on: bike cornering and whether winning is too hard (especially wet), $20 entry vs $100 prize, splash sound loudness, aquaplane strength, and that closing and reopening the game puts you and the car back.

2026-11-26 | PLAYTEST run 45 (checklist via no-flag-style boot, demo screens, code audit, headless real-key probe; no hand play) | 1 yes: goal line. 2 yes by farm tests/screens. 3 yes: city, mine, harbour, circuit, isle, two ball leagues, bike race. 4 unchecked by hand. 5 WORST NO: no pause or quit menu, Esc did nothing on foot, and closing the window lost everything since the last sleep (fixed this run). 6 unchanged by audit: street ball $10 fee, $60-120 win, once a day. 7 trailer: lamp-lit rainy street, a street ball bucket; ugliest: fireflies in night rain (fixed), night puddles still flat navy, spawn view has a START line and race car right beside the dock which may confuse a new player (next). | Needs hands-on: close the real window and reopen; pause volume steps; street ball controls and difficulty (the first crew may be very easy); loaded cart braking and spill threshold.

2026-11-27 | Run 46 screenshots: title (with and without a save), Warden's Hall with the boulder throw, pit office prompt | Title reads clearly over the farm; the hall now looks like a place; the red warnings still stand out over the rune floor | Needs hands-on: title with real keyboard and mouse, whether footfall shake is nauseating when enraged, boulder dodge timing, venue job pay.

2026-11-27 | Run 47 screenshots: saplings and hardwood stump, bank vault wing, axe/hoe/can poses, boulder breaking a pillar, pause and title with the Music row | All read clearly; the tool poses are a big step up | Needs hands-on: LISTEN to the music (nobody has heard it: pitch, loudness, repetition, 45 s rests), longer swing times (sluggish?), vault difficulty, pillar-as-cover timing, copper-axe gate on hardwood.

2026-11-27 | Run 48 screenshots + real-input probes: built shop/bedroom/garage, farm shop window, Controls page, water pour | Rooms read at a glance from their door signs; the shop window shows expected takings. Mouse clicks had not reached the bag or other click menus (fixed; only the bag click was checked live) | Needs hands-on: click through chest/kitchen/garage/bus/upgrade menus, build a room by hand with B, rebind with mouse and gamepad, whether strike-frame delay feels weighty or laggy, farm shop income balance (demo stock: 12 sales for about $1015).

2026-11-27 | Run 49 screenshots + real-input check: shopper buying cheese, kitchen and smithy rooms, building shadows morning and evening | Shopper bubble and +$ read clearly; houses and barn now sit on the ground. Noon shadow is deliberately thin | Needs hands-on: how often shoppers call (first after 20-60 game minutes, then every 60-150), whether the club's lunge and 0.13 s delay feel weighty or laggy, new room build costs.

2026-11-30 | PLAYTEST run 50 (checklist via fresh boot, demo screens, real-key check; no hand play) | 1 PARTLY: the goal line shows, but a later day-1 line said to fish with key 6 (rod is 7) (fixed). 2 yes by farm tests/screens. 3 yes: city, mine, harbour, circuit, isle, sports. 4 unchecked by hand. 5 yes in screenshots; the key legend still covers a tall strip on the right (F1 hides it). 6 unchanged: no economy change since run 49 audit. 7 trailer: a lit city street with cars and commuters; WORST NO / ugliest: the cars, smaller than the player (owner said so on 11-18) (fixed this run). Next ugliest: flat grey city slabs. | Needs hands-on: driving with the bigger body (tight spots between trees, circuit corners, parking), whether the lean is visible or too much, whether E near a parked car ever steals a talk or door prompt, wind-up timing for cops/dogs/monsters, commuter name tags.

2026-11-30 | Run 51 screenshots + --dodge-demo: new city paving by day, night and rain; walkers leaping from the car; Saturday plaza | Streets read as streets now (kerbs separate road from pavement); the leap and its shadow read well; residents stand apart on days off | Needs hands-on: whether the leap looks natural in motion, whether 3 near misses is too harsh when parking, kerb bounce strength and thump sound, plaza paving repetition.

2026-11-30 | Run 52 screenshots + real-input check: plazas, quay, kerbs, the new bridge, present list | The paving now reads as different places; the bridge reads as a wooden bridge with a curve; the present list is clear | Needs hands-on: walk and drive over the bridge both ways (rail edges versus where you can actually stand differ by a few px), a played homestead-bank-circuit-mine-home trip with a stopwatch, animals dodging at road speed, whether fuel is now too cheap, whether the second E should open presents or just talk.

2026-11-30 | Run 53 screenshots: neighbours page, vehicle line-up, cones/bins/crates, soil soaking | The page reads clearly; the five body styles are easy to tell apart; the cone pile-up reads well; the soil goes dry, blotchy, wet | Needs hands-on: whether job pay feels fair, press O and deliver by hand, moving traffic with the new bodies and lean, prop weight and clonk sound (nobody has heard it), whether cones block the view of the bus stop.

2026-11-30 | Run 54 screenshots + real-input check: knocking, the resident on the step, the door prompt, tilled field, bin litter, quay wall | The resident reads clearly on the step, though the player stands partly in front of her; the door prompt is long when a job prompt shares the line; quay and field read better | Needs hands-on: knock timing (0.6-1.7 s), whether Ctrl+E to pick a lock is discoverable and comfortable, how long they stay (9 s), being asked in then looting, litter and sidestep in motion.

2026-11-30 | PLAYTEST run 55 (checklist via fresh boot, full demo screen set, real-key check; no hand play) | 1 yes: goal line. 2 yes by farm tests/screens. 3 yes: city, mine, harbour, circuit, isle, sports, and the city now has traffic. 4 still unchecked by hand. 5 WORST NO: the K quest log ran off the bottom of the screen so later acts could not be read, and the region title covered the back wall indoors (both fixed this run). 6 unchanged: no economy change. 7 trailer: a driver waiting at the zebra for you; ugliest in the first frame: the dawn crows looked to stand on the water (fixed). Next ugliest: the back-alley dealer menu (plain dark box). | Needs hands-on: ramming and being blocked by city traffic, horn frequency when you stand on a crossing (about one beep per queued driver every 4.5 s), parking your own car in a one-way street (cars queue behind it and only far-off ones give up after 25 s), journal paging.

2026-11-30 | Run 56 screenshots + real-input check: sword and spear blows, anvil list, dealer window, smoke cloud | Sword arc and tip stars read clearly; the officers' ? shows who has lost you; the facing-down spear is mostly hidden by whoever it hits | Needs hands-on: whether the spear sweet spot is findable, sword versus club balance, officers needing to get within 150 px after losing you (too easy to escape?), smoke throw distance (about 90 px).

2026-12-01 | Run 57 screenshots + real-input check: body kits in the garage and on the road, boar wind-up, arrow puffs, a van passing a parked car, dealer with plates | Kits are easy to tell apart and the wing and rack read from every heading; the boar's mark and crouch are clear; the van's pull-out looks like a lane change | Needs hands-on: kit prices and strength (can you feel the wing?), side-stepping the boar with a keyboard, whether officers recognising a hot car makes theft too hard without plates, drivers passing while you walk or drive around them.

2026-12-01 | Run 58 screenshots + real-input check: cross-country ride, seated rider, hangar guard and cage, arrow splash, sea legend | The rider now sits on the horse and the gallop reads; fences and flags are clear; name tags help in the pack; riders overlap at the start line | Needs hands-on: ride the course with a keyboard (jump timing, pace of the three riders, how often the mount winds), whether Space = jump while E = dismount feels natural, cow mounts (old art, and likely too slow to win), lifting the hangar keycard, arrow push strength.

2026-12-01 | Run 59 screenshots + real-input check: fish auction stand, lot list, bidding, result; night bus and city shelters; horse, cow and cow riding; rail break | The auction reads at a glance and the green timing bar explains itself; the cow is clearly a cow; broken rail pieces read well. The rider's green shirt blends into grass when mounted (looks see-through; it is not) | Needs hands-on: whether the 0.5 s call window feels fair, bid pacing and sounds, whether a lot that sells under stall value feels like fair risk, night bus fare, the rail break in motion, whether ridden animals should show a blanket with no saddle.

2026-12-01 | PLAYTEST run 60 (checklist via fresh boot, demo screens, real-key check; no hand play) | 1 yes: goal line, now on a plate. 2 yes by farm tests/screens. 3 yes: fishing hint, road, city, mine, harbour. 4 still unchecked by hand. 5 WORST NO: goal text vanished against Port Halden's white buildings, and the 15-row key list covered walkers and cars (both fixed this run). 6 unchanged, not re-audited: no economy change. 7 trailer: the hangar guard coming to look for you; ugliest in the first frame was a crow across the car windscreen (fixed). Next ugliest: the big barn roof beside the spawn dock reads as a palisade; the back-alley dealer's idle pose. | Needs hands-on: whether 45 s is long enough to learn the keys, plate darkness at night, whether the guard comes looking too readily (notice level 0.3), rival rail breaks in motion.

2026-12-01 | Run 61 screenshots + real-input check: Moon Claim tin, night test launch, price board window and boards, rider bump, new barn and bridge | The launch reads well (countdown, smoke along the pad, flame lighting the yard); the board window explains where else to sell; the bridge now reads as a way across, still humped from far off | Needs hands-on: launch pacing (17 s) and shake, whether players find the two caches from the goal line alone, whether hauling to a far board feels worth the trip, bump strength, a shove next to a wall.

2026-12-01 | Run 62 screenshots + real-input check: rocket window, crane lift, finished rocket at night | The five stages read clearly and the lit finished ship is a good sight; the crane is tall beside the farmhouse | Needs hands-on: part prices and materials (about $6200 plus gold, silver, one Warden Core), lift length (about 7 s) and whether holding F feels like it does something, whether players find the pad from the arrow.

2026-12-01 | Run 63 screenshots + real-input check: lift-off, coast, descent, Crater Marius site, dome, leap over the rift, mining, claim flag | The Moon reads as a place (hard light, craters, Earth over the rim, bootprints) and the leap with its detached shadow is clear | Needs hands-on: leap feel and distance (about 1.4 s and 130 px moving), air budget (100 s; there and back to the claim is about 45 s), whether the dome refill radius is too generous, flight pacing (11 s, skippable), whether the north ore is worth the $150 fuel.

2026-12-02 | PLAYTEST run 65 (checklist via demo screens + tests; no hand play) | 1 yes: goal line and story plate. 2 yes by farm tests. 3 yes: road, city, mine, harbour, now a Moon rover. 4 unchecked by hand; rover drift strength (grip 0.11) is a guess. 5 WORST NO (minor): the story banner and the Moon title plate overlap at the top-left on the Moon, and hint text was spelling E (fixed, now {interact}). 6 not re-audited. 7 trailer: the Moon launch and the rover hopping past a beacon gate; ugliest: the Moon story banner covering the site title. | Needs hands-on: rover feel, lap speeds (gold 150 px/s average), whether the pad is found.

2026-12-02 | PLAYTEST run 70 (checklist via tests, demo screens and a race-HUD screenshot; no hand play) | 1 yes: goal line and story plate. 2 yes by farm tests/screens. 3 yes: road, city, mine, harbour, Moon rover. 4 still unchecked by hand; rover now squats on landing. 5 yes: the new lap-gap label sits under the race line and fits at zoom 2. 6 not re-audited. 7 trailer: the lit start gantry with the car on the grid; ugliest: the race label is plain yellow text over busy ground (outlined gap now; the status line should get an outline too). WORST NO: only one Moon site, so the Moon is a one-trip place (split into 4 PLAN items).

2026-12-03 | PLAYTEST run 75 (checklist via check.sh demo screens + tests; no hand play) | 1 yes: goal line and story plate. 2 yes by farm tests/screens. 3 yes: road, city, mine, harbour, Moon rover and now two Moon sites. 4 still unchecked by hand; rover in crater dust now slides and throws more dust. 5 WORST NO (minor): the rover's boarding hint always named the amber gate, even at Tycho where there is none (fixed). The story plate still covers the top of tall props at zoom 2. 6 not re-audited. 7 trailer: the rover leaving the pad at Tycho under the mast beacon; ugliest: the story plate overlapping tall cliffs/rocks at the top of the screen.

2026-12-03 | PLAYTEST run 80 (checklist via demos/screens + data audit; no live input) | 1 yes: goal line + K log, now continues to Act 4. 2 yes by farm tests. 3 yes: city, mine, harbour, circuit, isle, three Moon sites. 4 unchecked by hand; new rover ice scrape sound unheard. 5 yes in screens (story banner fits). 6 WORST NO: after Act 3 the story ends with one teaser beat and no new destination, so late-game goals are thin (money sinks beyond fuel). 7 trailer: Shackleton rig under blue ice; ugliest: 1px ice glints barely read at zoom 1. Next: deep-space booster and a first ice/jungle planet site.

2026-12-07 | PLAYTEST run 85 (checklist via fresh boot frame, cafe screen, tests; no hand play) | 1 yes: goal line on a plate. 2 yes by farm tests/screens. 3 yes: fishing hint, road, city, mine, harbour, Moon, Kryos. 4 still unchecked by hand; rival cars now brake in turns. 5 yes: the new cafe desk fits at zoom 1 (8 rows + notes). 6 WORST NO: money sinks late game remain thin and Act 4 has one ice planet only (cafe staff and menu added as a sink/choice this run). 7 trailer: spawn dock at noon with the red car; ugliest: the plain 'Knocked out!' toast text on a fresh boot demo and tiny rival lamps. | Needs hands-on: whether staff pay off enough, whether corner braking makes rivals too easy.
2026-12-07 | Run 86 screenshots + real-input check: Verdance Basin, strider mount/gallop/spring, launch board with five worlds | The jungle reads as its own world and the striders stand out well against the green; the rider sits in the saddle. Riding straight up or down still shows the side view | Needs hands-on: gallop speed and turn radius, whether skid-to-reverse feels good or sticky, taming while creeping, 6 trips + $600 fuel pacing.


2026-12-07 | Run 87 screenshots + real-input check: Sirocco Reach arrival, well, gust, maw burst, last camp, strider front/back, paddock | The desert reads as its own world and the maw is unmistakable; the gust streaks are faint in a still frame | Needs hands-on: gust strength and rhythm (every 9 s may annoy), whether creeping past maws feels fair, water budget at noon, riding up (the animal is mostly hidden behind the rider).
2026-12-07 | Run 88 screenshots + real keys: lantern at night, fit panel, house module on Moon/jungle/desert, its menu, stalker coil and winded | Playable. By hand still to judge: module cost, stalker creep speed (74 px/s) and whether the coil warning (0.5 s) is long enough.

2026-12-08 | Run 89 screenshots + real-input check: outpost works on three worlds, freight ledger, freighter lift-off, ending pages, desert tumbleweeds | The whole story can now be finished. Works read as yours (lamp sign) and the ending picture is the best frame in the game; the story banner still covers the top of the works on arrival | Needs hands-on: outpost prices and payback (about 2-3 weeks), whether 'R cycles the board' is clear with nine boards (a pick list may be better), ending pace, tumbleweeds in motion.

2026-12-08 | PLAYTEST run 90 (checklist via fresh-boot frame, demo screens, real-input check; no hand play) | 1 yes: goal line. 2 yes by farm tests. 3 yes: road, city, mine, harbour, planets. 4 unchecked by hand. 5 WORST NO: the story banner covered the date and energy bar (and the top of whatever you had just arrived at); fixed this run. 6 not re-audited; a match day pays $40-290 once a week per venue. 7 trailer: running the ball into your own goal with the village cheering; ugliest: ring side ropes are flat lines, crowd appears out of thin air. | Needs hands-on: kick strength walking and sprinting, whether Shift+E is discoverable, venue costs, 23-piece Q cycle (a build palette would be better).

2026-12-08 | Run 91 screenshots + real-input check: build palette and chip, neighbours walking over, shot meter, ring ropes | The palette reads at a glance; walkers make match day feel attended. Walkers are only seen if they start on screen | Needs hands-on: meter speed (0.9 s fill) and green band size on long shots, strike strength at your goal, whether the 4-8 s walk-in is a pleasure or a wait (E skips), sprint bounce off the ropes.

## Run 92 (home protection, drag building): self-notes, not yet hands-on
- Try: B, Q, pick Fence, hold F and walk sideways; Q then 1-3 repeats a pick.
- Try: Door Bolt on your own door (needs an iron bar), a Dog Kennel (wood + raw meat), a Strongbox; walk past the kennel.
- To judge by hand: thief frequency and loss, whether the dog is in the way by a doorway, drag speed at a sprint.

2026-12-08 | Run 93 screenshots + real-input check: contract board, league table, trophy, shore reflections, startled fish | Playable. Needs hands-on: contract pay and deadlines, rival skill per venue, new sound volumes, whether skittish fish feel fair when you walk straight up to cast (wait a few seconds or creep with Ctrl). Next run 95 is a PLAYTEST run.

2026-12-08 | Run 94 screenshots + real keys: decorating strip, furnished farmhouse by morning/evening, window light, freighter landing and crates | The room finally feels yours and the back wall is visible. Try: enter the farmhouse, press B, Q/R to pick, E to place, X to pack away; walk past the fern. Needs hands-on: decor prices, rested bonus size, camera easing near the door, whether "B: Decorate" by the door is enough to discover it.

2026-12-08 | PLAYTEST run 95 (checklist via fresh boot, city/meadow/farm/bag/night/ride frames, real-input check; no hand play) | 1 yes: goal line. 2 yes by farm tests. 3 yes: road, city, mine, harbour, planets. 4 unchecked by hand. 5 yes in the frames looked at; the key legend covers the right edge for its first 45 s by design. 6 WORST NO: a 5-star arrest cost a fine and sent you home, so crime had no weight (fixed: the cells). 7 trailer: the guard stopping outside the bars while you hold a bent spoon; ugliest: people standing inside parked cars and a police station with farmhouse floorboards (both fixed). | Needs hands-on: lock meter speed and green band, guard round length (4.2 s clear), bail prices ($400 at 2 stars to $2500 at 5), whether 3 hours per star feels fair.

2026-12-08 | Run 96 screenshots + real keys: upgraded and damaged outpost, ledger, cellmate, lit windows, police at a parked car | The damaged works read at once (smoke, wreck, red lamp); the shield dome is subtle. Try: on another world, open your house, 4, then U and B. Needs hands-on: hazard frequency (16% a night after 6 calm nights), crew price, whether Piet's tips feel worth it.

2026-12-09 | Run 97 screenshots + real-input check: festival plaza by day (spring, autumn, winter) and night, show window and standings, ledger with a storm due, dirt path, pebbles | The plaza reads as an event at a glance; fireworks are drawn on the screen sky. Try: on day 13 take the bus to Port Halden with your best crop, E at the white table, E at the red stall, stay past 20:00. Needs hands-on: prize size, how often neighbours beat a plain crop, firework size and sound, whether pebbles are noticeable.

2026-12-09 | Run 98 screenshots + real-input check: the four festival games, calendar page, name tags | Each game has its own painted scene and its controls are written under it; eggs read clearly on the plaza; name tags no longer cover faces | Needs hands-on: tug beat window and how hard the rival surges, snowball aim step (0.04 rad per key repeat) and wind strength, whether the lantern current is readable before the first launch, whether 45 s is right for the egg hunt.

2026-12-09 | PLAYTEST run 100 (checklist via fresh boot frame, plaza frames, baseline tools/check.sh; no hand play) | 1 yes: title then goal line. 2 yes by farm tests. 3 yes: road, city, mine, harbour, planets, festivals. 4 unchecked by hand. 5 yes in the frames looked at. 6 unchecked by hand. 7 trailer: the title frame (red car by the lit river, moon) and the plaza fair; ugliest: festival spectator shadows sat at the world origin (fixed). WORST NO: festival crowds ignored the player (fixed: shuffle) and had no music (fixed: fair tune). | Needs hands-on: how loud the fair tune sits against the plaza sounds.

2026-12-09 run 104 self-playtest (demo screens): walking to the shelf edge in winter, the cracks and creaks build, then the ice gives way about a second later: the drop, bob and scramble onto the rocks read clearly, the hole stays with shards. Ice-hole casts can now land Frost Char / Burbot (journal shows 'Ice hole, Win'). Feels fair because the creak warning comes first; the 45 s soaked slowdown is mild. Hands-on check wanted: is 1.1 s at the very edge too quick while fishing there?

2026-12-10 | PLAYTEST run 105 (checklist via check.sh frames start/icehole/journal/drystove; no hand play) | 1 yes: goal line 'press 1 for the hoe' on the first frame. 2 yes by farm tests. 3 yes: road, city, mine, harbour, planets, festivals, winter ice. 4 unchecked by hand. 5 yes: the journal fits 18 species incl. 'Legendary - Ice Hole lake, Win'. 6 unchecked by hand. 7 trailer: plunging through the ice and steaming by the farmhouse stove; ugliest: a reed tuft drawn over the open ice hole and the swimmer. WORST NO: after falling in you just shivered for 45 s with nothing to do (fixed: dry 2.5x indoors, 6x by the stove, with steam). | Needs hands-on: is 7.5 s at the stove too quick, is outdoor steam visible enough.

## 2026-12-10 run 106 (self-playtest notes, from frames)
- Campfire at 21:00 (screen campfire): reads at once as a fire ring; warm pool on the ground; embers are small and subtle against the lit fence. Is it worth building? Only to dry off for now: cooking on it is the next obvious ask.
- Soaked beside the fire in winter (campfirewet): steam rises thick at the shoulders, as indoors by the stove.
- Winter dawn on the shelf (pikeshadow): the pike's long shadow is visible out over the deeper water; subtle (alpha 0.32), which suits a rare legend.

## 2026-12-10 run 107 (self-playtest notes, from frames)
- Roasting (campfireroast): the stick reaches from your hands over the flames with the meat on it; 'Roasting...' prompt; the meat browns and pops into the bag as Grilled Meat. The campfire is now worth building: food without the farmhouse.
- Resting (campfirerest): a warm amber fade, the clock jumps 21:01 -> 22:01, '+18 energy'. Hands-on question: is +18 per hour too generous next to sleeping? It costs an hour of the day, and you can only do it until 01:50.
- Rain (campfirerain): the flame squats low and red, the light pool shrinks, a grey smoke column leans downwind. The smoke goes under the parked car (car is drawn above z 3): fine at the homestead, watch it near tall props.

## 2026-12-10 run 109 (self-playtest notes, from frames)
- Resting by the fire (campfirerest): you now sit on the ground facing the flames, knees up; the drop has a small settle bump. Roasting is done seated too, the skewer from your knees. Hands-on: does the 0.3 s rise after roasting feel like lag when you want to walk off?
- Festival children (egg hunt, snowball, lanterns): Pip (ginger, yellow raincoat) and Wren (dark pigtails, green dress) read as kids at a glance.
- Battered car at night (carhazard): amber hazards blink at the four corners; the dash ticks. Hands-on: is the tick audible but not annoying at 0.55 gain?

2026-12-10 | PLAYTEST run 110 (checklist via fresh-boot frames at 06:01/06:17, campfire rest, car at night; no hand play) | 1 yes: the goal line. 2 yes by farm tests. 3 yes: the fishing prompt points at crafting a rod, and the road leads to town. 4 unchecked by hand. 5 WORST NO: hotbar slot 4 showed the word "hand" (fixed: glove icon). 6 unchecked by hand (queued a scripted day-1 pacing sim). 7 trailer: seated by the campfire at night; ugliest after the fix: crows standing on the dirt path in front of the car. | Needs hands-on: is 0.35 s before reverse engages too long for parking, and does the breathing read at zoom 2?

## 2026-12-10 run 111 (scripted)
- Q6 by DayOneSim (tests/test_day_one_pacing.gd): a sensible day 1 earns $55 ($500 -> $535 after buying 2 seeds); energy lasts exactly to 12:00, then the afternoon is idle. Never stuck, but thin after noon: next item is energy-free afternoon things to do.
- Festival day: Pip and Wren now run round the maypole in the crowd (screen festkids).

## 2026-12-10 run 112 (self-playtest notes, from frames)
- Playable: day 1 on a fresh game, five dandelions/wild leeks lie on the home meadow with a glint (screen forage); walking over one pops it to the bag with foraging xp, no energy spent. The leek reads clearly at zoom 3; a dandelion at zoom 2 is close in colour to the meadow flowers, but the glint and shadow set it apart.
- Avenue traffic: a car stuck behind a slow one swings out, passes and cuts back in before the crossing (screen cityovertake). The yaw on the pull-out still reads a bit sharp at zoom 1.5 (sprite angle steps).
- Not checked by hand: the reversing beeper volume in a van.

## 2026-12-14 run 113 (self-playtest notes, from frames)
- Forest, lake and sea shores now hold finds (screens forageforest, foragelake, foragesea); they read against grass and forest floor. Hands-on: is it enough to pull you out of the meadow?
- Journal forage page fits, unfound entries are silhouettes with season and place, so it says where to go.
- Loose bumper reads as part of the car in nose/tail views; the clack is unheard, sparks not seen in a still.

## 2026-12-14 run 114 (self-playtest notes, from frames)
- Forage journal: the progress bar under the grid says what comes next ("13/16 Next: $250, Strawberry Seeds x10"). Hands-on: do the rewards arrive often enough to pull you out each morning?
- Chimney smoke at the workshop and farmhouse now reads at noon and at 07:00; summer noon is very faint on purpose.
- Driving through the meadow parts the flowers behind the car; the car itself hides the nearest plants, so it needs a hands-on look in motion.

## 2026-12-14 PLAYTEST run 115 (checklist via fresh-boot, farm, town, night, bag, kitchen, gift and drive frames; no hand play)
1 yes: the goal line and the Hoe label. 2 NO (worst): the hoe took ground under the parked car and against solid things, so a field and seeds could vanish beneath them (fixed: "Something is in the way"). 3 yes: rod prompt at the dock, road to town. 4 unchecked by hand. 5 yes: kitchen (now 16 dishes), bag, gift window fit; the key legend folds by itself. 6 unchecked by hand (DayOneSim tests stay green). 7 trailer: the bridge at noon and the night dock lanterns; ugliest: the car at zoom 3 is flat red blocks (queued).
- Forage now has somewhere to go: dishes and neighbour tastes. Hands-on: are dishes worth cooking over selling?
- Petals behind the car read as pink specks in stills; needs a look in motion.

## 2026-12-14 run 116 (self-playtest notes, from frames; no hand play)
- Autumn by the oaks: leaves in four colours fall and lie, readable at zoom 2 (screen leaves). Hands-on: too busy beside big oaks? Kick-up when walking or driving through is unit tested but not seen in motion.
- Cars now read as rounded bodies at zoom 3; glass is still bright on the side windows of the sedan.

## 2026-12-14 run 117 (self-playtest notes, from frames; no hand play)
- Spring: blossom on the oaks reads at once; petals show well on grass (screen blossom). Hands-on: too many petals beside big oaks?
- Summer: parachutes are deliberately faint (a solid white tuft read as snow). Hands-on: visible enough in motion?
- Whirls: a three-frame strip shows leaves circling under the dust rings. Every 9-18 s may be too often; needs a look in motion.
- Goal replay: hint and plank read; hands-on: is 1 s hold + 5 s replay welcome on the fifth goal?

## 2026-12-15 run 118 (self-playtest notes, from frames; no hand play)
- Autumn: needle pairs under the pines and acorns under the oaks read at zoom 2 (screens needles, leaves). Hands-on: does the bounce and roll read in motion, and is 7% of oak drops too many acorns?
- Bank perk: teller line and morning interest line are unit tested, not seen on screen. Hands-on: does 3% at Trusted feel worth staying honest for?

2026-12-15 | PLAYTEST run 120 (check.sh frames, start.png; no hand play) | 1 yes: goal line plus fishing hint. 2 yes by farm tests. 3 yes: road and fishing prompt. 4 unchecked by hand. 5 yes: no overflow in 370 screens. 6 yes by DayOneSim ($55 day 1, thin after noon but forage fills it). 7 trailer: dock and red car at dawn; ugliest: crows clustered on the stall. | No new worst no; added bobber wind drift.

## Run 122
Playable: buy hay, fertiliser, arrows in the Port Halden General store. Not checked by hand: whether the prices feel fair.

## Run 124
Playable: the evening before a storm the wind gets up and you are told. Not checked by hand: whether the gusting reads well in motion.

2026-12-17 | PLAYTEST run 125 (check.sh frames; no hand play) | 1 yes: goal line. 2 yes (farm frame). 3 yes: fishing and road prompts. 4 unchecked by hand. 5 WORST NO: race lap line and FALSE START bare over flag, birds and road, goal line up during the race (fixed). 6 unchecked by hand. 7 trailer: dock and red car at dawn; ugliest: crows packed on the fish stall (fixed).

Run 126: walk up to the farmhouse washing line, walk through it, drive past it; watch it on a stormy or rainy day (motion checked by tests and stills only, not by hand).

2026-12-19 | PLAYTEST run 130 (check.sh frames; no hand play) | 1 yes, 2 yes, 3 yes, 4 and 6 unchecked by hand, 5 yes. Worst: goal line and fishing hint stack on the first frame (next item).

2026-12-21 | PLAYTEST run 135 (check.sh frames; no hand play) | no new worst no; 4 and 6 unchecked by hand. Hands-on: does walking inland from the shore feel smoother (no speed hitch)?

2026-12-22 | PLAYTEST run 140 (check.sh frames; no hand play) | 1 yes, 2 yes, 3 yes, 5 yes (no overflow in all screens), 4 and 6 unchecked by hand. No new worst no. Trailer: red car at the start line; ugliest: bare asphalt at the grid (fixed: grid boxes).
2026-12-24 | PLAYTEST run 145 (check.sh frames; no hand play) | 1 yes, 2 yes, 3 yes, 5 yes, 4 and 6 unchecked by hand. No new worst no. Hands-on: does a hard reversal at a sprint feel like a carve, not a snap?
2026-12-26 | PLAYTEST run 150 (check.sh frames; no hand play) | 1 yes, 2 yes, 3 yes, 5 yes, 4 and 6 unchecked by hand. No new worst no. Hands-on: do the dusk bats read as bats at zoom 1.5?

2026-12-29 | PLAYTEST run 160 (frames from check.sh, no live input) | 1,2,3,5 yes (unchanged since run 150); 4 and 6 still unchecked by hand; no new worst no. Ugliest/trailer picks unchanged. Owner hands-on test remains the real check.
2026-12-31 | PLAYTEST run 165 (check.sh frames, no live input) | 1,2,3,5 yes; 4 and 6 unchecked by hand; no new worst no. Hands-on: does a frosty winter morning feel slightly slick on grass but sure on paths?
2027-01-01 | PLAYTEST run 170 (check.sh frames, no live input) | 1,2,3,5 yes; 4 and 6 unchecked by hand; no new worst no. Hands-on: do autumn morning silk threads read as gossamer, not scratches?
