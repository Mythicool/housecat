## Part 1. Sharper

### G5. Teeth and claws

1. **Bite and do not let go.** Keep the bite clamped when Robin picks up a bitten prop (`Human.pick_up`) or a toy launches it. If you hold `mouth` on a fallen mug or sock within 0.35 m of Robin's hand, Robin lifts a 4.2 kg dangling cat, freezes for 0.8 s (`jingled` fast), gasps, and drops the prop upward at 3.4 m/s. That feeds straight into a mid-air bat, and on try twenty players bait Robin's chores just to ride their wrist.
2. **The paw in the air.** Add volley chains and slight aim help: hitting a batted prop again before its speed drops below 0.15 m/s adds 1.5 m/s (cap 12 m/s), pitches the hit up 2 semitones, and nudges it 15 degrees toward Robin or nearby glass within 4 m. On the third volley ("Rally x3"), Robin ducks with both hands up and drops whatever they hold (`hands.let_fall`). Pair with the toaster or sofa bounce for kitchen ping-pong.
3. **The tablecloth.** Make the pulled cloth a 2.5 s trailing cape and let Robin reset it 30 s later (`MindChores`) so it is not a once-a-day gag. Releasing `mouth` mid-jump within 1.0 m of Robin drapes the cloth over their head for 3.0 s (`curtain` rustle, "Where did the lights go?"), turning them blind so they walk into any puddle or rolling ball. Put a cucumber under the cloth first for a self-launching magician trick.
4. **The thread — weak, replace it.** Unrolling 12 m of yarn around legs is brittle to wrap and gives one Robin trip a day. Replace it for the same cost with an **elastic yarn bungee**: hold `mouth` 0.3 s near a door handle, chair, or the robot to knot one end, then bite the ball and run up to 4 m. The line stretches with rising `bass` pluck notes and snaps the lighter side across the room, slamming doors on Robin or flinging a sled backwards.

### G6. Lost bells and charms

1. **Nine lost bells.** Make every uncollected bell a loose physical prop that answers `meow` within 3.5 m with a quiet chime 0.4 s later, so you hunt by ear without holding `senses`. Knocking a bell down with Thunder Meow or a swinging lamp makes it bounce across the floor; if Robin hears it first, Robin picks it up ("Minka's bell?") and puts it in the hall key bowl so you can steal it from there.
2. **Wearing charms.** Play a 0.15 s soft sound preview (`can_chime`, `crackle`, `boing_big`) while cycling charms on hold so players swap blind in mid-air. When nine bells unlock two slots, tapping `charm` fires a paired rule rather than two separate calls: Thunder Meow plus Static Fur fires all 12 stuck items in a 3 m shotgun blast, and Buttered Toast plus Red Dot paints a spinning floor ring that makes Robin twirl until dizzy.
3. **Thunder meow.** Give the blast room resonance and vertical recoil. In the small tiled bathroom, the boom echoes 0.6 s longer, stretches to 4.5 m, and unrolls 3 m of `PaperRoll` at once. Firing straight down (`pitch > 0.7`) at the peak of a toaster or sofa bounce adds 3.5 m/s upward lift to reach ceiling lamps, and firing backwards in `FLOP` rockets Smokey through two doorways like a squid.
4. **Static fur.** Rolling in `FLOP` or sliding on a rug doubles pull range to 2.6 m, and `crackle` steps up 1 semitone per stuck item (1 to 12) so you hear a full load. Discharging `zap` into Robin or the fridge chains 0.15 s later to any appliance within 2.5 m: popping the toaster, toggling the TV, or pushing `RobotVac` straight into rage mode without three taps.
5. **Buttered toast.** Holding `run` during the hover revs `toast_hover` up a fifth and spins a 1.2 m updraft that swirls papers and water drops around you. Hovering within 0.8 m of Robin blows desk papers off and makes Robin crouch clutching their hair, while tapping `flop` mid-hover cancels lift and shoots Smokey horizontally at 8 m/s like a furry drill into a shelf of mugs.
6. **The red dot.** Let the dot sit on vertical walls, breakables, and cucumbers. Put the dot on a table edge or fridge door and Robin lunges with both hands, shoving whatever stands there (`prop.touch(&"cat")`), then stares at their own hands for 1.5 s ("Why did I do that?"). Drag the dot over a puddle or across an angry robot's path for guaranteed slapstick.
7. **Moon paws — weak, replace it.** Non-breaking slow float repeats Catnip (G7.4) without the crash punchline. Replace it at the same cost with **Heavy Cat** (a tiny brass fishing weight on the collar): for 10 s Smokey weighs 40 kg in `CatFlop`, `CatGround._push`, and `FirTree`. Steps play `floor_creak`, drops over 0.5 m hop nearby props in a 1.8 m ring, a sofa compresses extra deep for a huge bounce when toggled off, and Robin strains for 1.5 s failing `take_cat` ("What did you EAT?").
8. **Rubber bones.** Play `boing_soft` climbing a pentatonic scale on each bounce and let the left stick bend the exit angle by up to 35 degrees for 0.25 s after wall contact. On try twenty you aim bank shots off hall walls into Robin's ankles, the toaster, or the living room lamp instead of bouncing at random. Bounce four into a shelf triggers 0.35 s slow motion.

### G7. What the house hides

1. **The cat orders things.** Cut repeat delivery waits to 45–75 s and split the keyboard into three crude picture zones (`left` = ducks/balls/confetti, `middle` = cucumbers/chips, `right` = balloons/trampoline). That lets players deliberately order a fresh crate of 12 cucumbers while Robin is still sweeping the ducks. On order three Robin mutters "Changing my password," sits down, and immediately forgets.
2. **The roast chicken.** Drop tiny grease spots every 1.2 m while Smokey drags it; each spot acts as a 50% slip puddle during `chase`, so Robin's pursuit writes its own pratfall. Let Smokey drop the chicken onto `RobotVac` or hammer-throw it (G5.1) onto a swinging ceiling lamp so Robin jumps under the shade while Smokey grooms on the table.
3. **The talking can.** Let the living room and kitchen cans hear each other when triggered from the arch or by Thunder Meow. Can A answers "Playing: METAL" and 1.5 s later Can B replies "Ordering: CUCUMBERS," escalating every 4 s while Robin sprints between rooms yelling "STOP!" ("Adding stop to your list."). Pair "Vacuum: REVENGE" with a soap bar in the hall for full house mutiny.
4. **Catnip.** Play a 2 s rising warning hum (`toast_hover` reversed) at `t = 23 s` before gravity returns, and let mid-air batted props stall in place like floating mines. On try twenty you herd 20 mugs, eggs, and books into one tight cloud over the kitchen arch as Robin walks in to check a noise, drop to the floor, and hit `groom` 0.5 s before it rains down.
5. **The council of cats.** Confirm each valid gift dropped on the living room rug with a 0.6 s `crowd_purr` pulse and a soft ring mark (1 to 5 notches) so players know what counted. While crowned until 5:00, every `meow` blinks all eight eye pairs open in the dark for 1.2 s and makes Robin pause mid-chore to bow instead of scold, letting you slow-push the last vase while they applaud in pyjamas.

### G8. Sound and toys two

1. **The sounds.** Add a 0.35 s music dropout right when `Bus.moment` fires above 0.7 so `slip_whistle`, `bonk`, and breaking glass ring naked in the room, then slam `drum_crash` back in on the sticker slap. Pitch-shift `boing_soft`, `boing_big`, and `run_tick` up 1 semitone per trick (cap +14) so a long combo sounds like an accelerating pinball machine.
2. **Surfing carpets.** When a surfed runner slams a wall or sofa, keep its bunched nose curled for 15 s as a 25-degree ramp that launches a running cat or box sled 1.4 m high (`cat_launched(&"rug")`). Spill water or shoot soap ahead of the runner first to stretch the slide from 6 m to 10 m right through the kitchen arch with `soap_zing` over `rug_slide`.
3. **The robot in a rage.** If the robot is jammed with a sock (`jam != null`) and you rage-trigger it, it spits the sock at 9 m/s (`toaster_pop` + `robot_rage`) straight at whatever moves, including Robin. During rage, a single `meow` turns its target toward your spot so you can matador-dodge with `flop` and steer it straight into the fir tree or Robin's ankles.
4. **Swinging lamps.** Add a 0.3 s creak peak (`lamp_creak` high) past 40 degrees where `jump` grants +2.0 m/s extra fling straight onto curtain rods or top of the wardrobe. When the cord slips crooked, the warm floor pool shifts 0.8 m sideways, drawing Robin to stand directly under the lamp squinting upward—right beneath any prop perched on the shelf.
5. **Soap.** When a kicked 8 m/s soap bar hits Robin's feet, force the 1.0 m *skating* pratfall immediately (`slip_whistle`). While `cat.slick > 0.3`, holding `sneak` (`belly slide`) cuts floor drag to near zero so Smokey drifts up to 8 m around hall corners like an air-hockey puck into the living room.

---

## Part 2. Round three

### 1. Nine Lives (The Backup Cat)
- **Saying:** Cats have nine lives.
- **Keys:** `flop` (or high `jump` + `stalk` into a hard `splat`), then `move`.
- **First 3 s:** Crash at more than 5.5 m/s in `FLOP`, or stay limp for 3 s after any big fall. The camera glides smoothly off limp Smokey #1 as an identical Smokey #2 casually walks out from behind the nearest sofa or doorframe and hands you control.
- **After 10 s:** Smokey #1 stands up on its own, washes one paw, and trots behind a corner to vanish. Chain two crashes fast and up to three Smokeys sit in the same room while Robin freezes for 2.5 s, takes off their glasses to wipe them ("I need more sleep"), and ignores all mischief for 15 s.
- **Twentieth try:** Deliberately stage a three-Smokey pileup right in front of Robin's 10:00 video call, or drop Smokey #1 on a puddle to trip Robin while Smokey #2 steals breakfast. A quiet counter ticks 9 to 1, then flips to "Nobody counts."
- **Combines with:** G4 (`toaster` or `chair` launch guarantees > 5.5 m/s crashes on demand) and G2 (`Human.slip`: Robin trips over your discarded limp double while you walk past upright).
- **Files & hardest part:** `game/src/cat/cat_stunt.gd`, `game/src/cat/cat_body.gd`, `game/src/human/mind_acts.gd`. Hardest part: pooling at most two lightweight clone `CatBody` nodes (with fur shells reduced to 8 layers) so spawning a double never breaks the 50 ms frame cap or spikes `MoverLamps`.
- **Size:** L.

### 2. Under the Door
- **Saying:** Cats are a liquid. (Needs no skill at all.)
- **Keys:** Hold `sneak` and press `move` against any closed door; tap `paw` or hold `mouth` while flat underneath.
- **First 3 s:** One gray front paw shoots under the 8 mm `Door.GAP` (`door.gd`) and swipes blindly across the floor on the far side. Keep holding `sneak` + `move` and Smokey flattens to 4 cm (`scale.y = 0.24`), squishes silently under the wood in 1.1 s, and pops back up in the next room.
- **After 10 s:** Works on `locked` doors too. You break out of Robin's `carry_out` timeout in one second flat, or stop halfway under the closed bathroom door during `shower` with only head and paws poking in ("SMOKEY?! HOW?!").
- **Twentieth try:** Stay hidden in the hall, swipe blindly under the shut office door to bat Robin's slippers away, or drag a bath towel out through the gap while Robin stares at the moving cloth.
- **Combines with:** G5 (`mouth` bite: reach under a shut door, latch onto Robin's sock or the end of `PaperRoll`, and yank it through the crack) and G8 (`soap`: kick a soap bar under the closed bathroom door straight into Robin's shower exit).
- **Files & hardest part:** `game/src/house/door.gd`, `game/src/cat/cat_ground.gd`, `game/src/cat/cat_motion.gd`, `game/src/human/mind_acts.gd`. Hardest part: disabling `Door` collision cleanly only for the cat during the 1.1 s crawl while keeping `CatCamera` smoothly crossing the wall without clipping into plaster.
- **Size:** M.

### 3. The Rival Behind the Glass
- **Saying:** The neighbour's cat is a sworn enemy. (Second living being.)
- **Keys:** `move`, `jump`, `stalk`, `paw`, `meow`, `flop`.
- **First 3 s:** Once a day—or whenever you `meow` three times at any window—a chunky marmalade tabby trots across the snow in `Garden` and hops onto the outer sill. Its ears pop above the snow cushion, its tail puffs, and it slaps the glass (`hit_glass_s`).
- **After 10 s:** Staring (`stalk`) or batting the glass starts a house-wide window duel. The rival bolts across the snow leaving paw tracks and pops up at another room's window (`porch`, `living_south`, `kitchen_west`, `office_east`). Both cats yowl through the glass; Robin rushes over to shoo the stranger away, leaving the counter or table unguarded.
- **Twentieth try:** Herd the rival to `office_east` right during Robin's 10:00 video call so two screaming cats hijack the meeting, or flop in front of the glass so the rival sits down looking smug and gives you a free photo moment.
- **Combines with:** G5 (`Curtain`: climb and tear the curtain down over the window to scare the rival into a vertical snow-flinging panic leap) and G6 (`Thunder Meow`: blast the glass to shake the outer snow cushion straight onto the rival's head).
- **Files & hardest part:** `game/src/house/garden.gd`, `game/src/house/openings.gd`, `game/src/cat/cat_body.gd`, `game/src/human/mind_acts.gd`. Hardest part: building a clean path around `Plan.BOUNDS` on `Garden.height(x, z)` so the rival hops smoothly between windows of different sill heights (`0.45 m` to `1.20 m`) without sinking into bushes or snow.
- **Size:** L.

### 4. Three in the Morning
- **Saying:** At 3 a.m., a small cat sounds like a herd of horses. (Changes the whole house for 3 minutes.)
- **Keys:** `paw` or `move` (knock down two clocks, or swat `alarm_clock` three times in 10 s, or wait for 3:00 `cat_hour`), then `move` and `jump`.
- **First 3 s:** All house lights dip into cool 3 a.m. blue (`HouseLight`), an owl hoots outside, and every running paw step booms like horse hooves (`thud_wood` down an octave plus `floor_creak`).
- **After 10 s:** For 3 minutes, zoomies recharge every 12 s. Galloping within 1.4 m of any shelf vibrates loose props 3 cm toward the edge until they fall on their own, doors drift ajar, and Robin shuffles out in pyjamas holding a pillow ("It is three in the—wait, the sun is out?") with doubled slip chance (`clumsy = 0.9`).
- **Twentieth try:** Trigger daytime 3 a.m. right before Robin's 10:00 call or 18:00 dinner, then sprint laps around the kitchen-hall-living loop so twelve shelves empty themselves without a single paw touch.
- **Combines with:** G1 (each wall kick shakes frames on both sides of the inner wall, dropping pictures in the next room) and G8 (carpet surfing at gallop speed shakes winter shoes off the hall rack as you pass).
- **Files & hardest part:** `game/src/house/light.gd`, `game/src/sim/director.gd`, `game/src/house/furniture/living_clock.gd`, `game/src/cat/cat_ground.gd`, `game/src/human/mind_acts.gd`. Hardest part: keeping the temporary moonlit override clean with `HouseLight.automatic` and saving/loading so the real clock hour never drifts.
- **Size:** M.

### 5. Greebles in the Walls
- **Saying:** Cats see ghosts nobody else can see. (Changes the whole house for 3 minutes.)
- **Keys:** Hold `senses` and tap `meow` at any blank wall corner; then `stalk`, `jump`, `paw`.
- **First 3 s:** Smokey's pupils go wide (`pupil = 1.0`), ears flatten, and tiny air ripples with shimmering dust motes dart across the bare plaster with faint dry ticks.
- **After 10 s:** For 3 minutes, 15 invisible-to-Robin greebles scurry across baseboards, curtains, bookshelves, and ceilings in all rooms. They rattle hanging pictures, sway lamps, and twitch spoons; pouncing or swatting one scores `"Caught nothing" +35` and gives a 1.5 s speed burst. Robin sees only a frantic cat leaping at blank walls ("Smokey, there is NOTHING there!") and nervously switches on every lamp in the house.
- **Twentieth try:** Wait for a greeble to perch behind a fragile vase or atop the fir tree, then pounce "the ghost" so Robin watches you destroy the mantel and sigh "Fine, maybe there was a bug."
- **Combines with:** G1 (chaining four wall kicks up bare walls to catch ceiling greebles) and G6 (`Thunder Meow` blasts four greebles off the living room bookcase at once, sending twenty real books flying as collateral).
- **Files & hardest part:** `game/src/ui/scents.gd`, `game/src/cat/cat_acts.gd`, `game/src/house/light.gd`, `game/src/human/mind_acts.gd`. Hardest part: making greebles readable through `senses` and subtle dust refraction without breaking realism with glowing cartoon ghosts.
- **Size:** M.

### 6. Can-Opener Warp
- **Saying:** Cats know from three rooms away when you open a can. (Needs no skill at all.)
- **Keys:** `paw` on any `tin_can` (or wait for Robin's meal prep / `can_open` sound), then tap `meow` or `jump` within 4 s.
- **First 3 s:** A puff of loose gray fur hangs where Smokey stood (`Grains.burst(&"fluff")`), a crisp zip plays, and Smokey lands straight on the kitchen bar or counter staring at the tin—bringing along whatever is in `CatMouth` or stuck to your fur.
- **After 10 s:** Robin jumps in surprise ("You were just in the BEDROOM!"), walks to the arch to check the empty hall, then slowly closes the tin. Works from any room in the house with a 15 s cooldown.
- **Twentieth try:** Kick a soap bar into the utility `tin_can` on a delay, run to the bedroom to grab a slipper or cucumber, and warp straight back onto a ticking toaster mid-run ("Quantum appetite" +70) to stitch two distant rooms into one combo.
- **Combines with:** G6 (`Static Fur`: gather 12 letters and socks in the office, warp straight onto the kitchen counter, and `zap` Robin's breakfast) and G4 (`toaster`: warp directly onto the warm slots 0.3 s before `DING` for an instant launch).
- **Files & hardest part:** `game/src/cat/cat.gd`, `game/src/props/prop.gd`, `game/src/human/mind_acts.gd`, `game/src/audio/names.gd`. Hardest part: carrying `CatMouth.holding`, `Static Fur` attachments, and `Props.follow_room` cleanly across a single-frame teleport without `CatCamera` snapping through a wall.
- **Size:** S.

### 7. The Sacred Threshold
- **Saying:** Cats hate closed doors, and never want to go through once you open them. (Needs no skill at all.)
- **Keys:** `meow` beside any closed door, then `rest` (or stand still), then `move` backwards.
- **First 3 s:** Two pitiful `meow_lost` cries beside a shut inner door summon Robin from anywhere in the house (`MindActs`), sighing "Coming, coming."
- **After 10 s:** Robin swings the door open and holds it. Sit (`rest`) right on the sill for 3 s, look calmly into the other room, then walk back into the room you came from. Robin stares, shuts the door—and every repeat escalates Robin's exasperation until loop four, when Robin props the door open with a shoe or sits on the floor in defeat.
- **Twentieth try:** Use door service as a guaranteed Robin delivery system—summon them to any closed door in the house on command, then spring whatever trap you built on their side of the wood.
- **Combines with:** G2 (`Human.slip`: pour milk or drop soap right behind the door so Robin opens it and instantly skates across the hall) and G4 (`cucumber`: place a cucumber on the far sill so the door swings open, Smokey spots it, and rockets straight over Robin's head).
- **Files & hardest part:** `game/src/house/door.gd`, `game/src/human/mind_acts.gd`, `game/src/human/mind_words.gd`. Hardest part: keeping the door-service loop high enough priority to interrupt `MindDay` work without soft-locking `shower` or `bath_day`.
- **Size:** S.

### 8. The Deed to the House
- **Saying:** Cats own the house; humans are staff. (Changes the whole house for 4 minutes.)
- **Keys:** Hold `groom` for 0.8 s beside furniture, a prop, or Robin's shin (`pose = &"rub"`), then `rest` or `move`.
- **First 3 s:** Smokey rubs cheeks and chin along the corner with a deep purr (`purr_deep`), stamping a small sticker ("Mine now.") and a subtle mark visible in `senses`.
- **After 10 s:** Robin obeys Cat Property Law on claimed seats: claim the office chair, sofa, or bed and Robin refuses to move you, sitting cross-legged on the oak floor beside their own desk instead. Claim five major spots (chair, sofa, bed, fridge, coffee table) and the whole house enters **Staff Mode** for 4 minutes: Robin tiptoes around you ("Excuse me, your majesty"), drops an unasked treat, and stops shooing you off counters.
- **Twentieth try:** Claim the kitchen counter before dinner, then casually knock off every spice jar while Robin apologizes for standing in your way.
- **Combines with:** G4 (`OfficeChair`: claim the chair, spin it out into the hall, and watch Robin sit on the bare office floor typing at thin air) and G7 (`roast chicken`: claim the fridge first so Robin politely asks for the chicken back for 3 s before snapping into the chase).
- **Files & hardest part:** `game/src/cat/cat_acts.gd`, `game/src/human/mind_acts.gd`, `game/src/human/mind_day.gd`, `game/src/ui/scents.gd`. Hardest part: giving `MindDay` stations clean floor-sit fallbacks so Robin never gets stuck in `HumanTrip` when their chair or sofa is claimed.
- **Size:** M.

### 9. The Neighbourhood Choir
- **Saying:** When one cat sings at the window, every cat on the street sings back. (Changes the whole house for 2 minutes; needs no skill at all.)
- **Keys:** `jump` onto any window sill (`living_south`, `bedroom_south`, `kitchen_west`), tap `meow` four times within 6 s.
- **First 3 s:** Smokey belts a long `meow_yowl` against the glass. Across the snow fence, a neighbour's window lights up (`Garden._window_mat`) and a distant cat yowls back.
- **After 10 s:** Five off-key cat voices answer from the neighbouring houses in a terrible polyphonic jazz chorus (`MakeMeow` pitched across five voices). Window lights blink on down the street, `Music` swaps the jazz trio for the 2-minute cat choir, every `meow` you tap conducts a louder bar that rattles nearby glasses, and Robin shuffles to the window clutching a pillow ("Please! The NEIGHBOURS!").
- **Twentieth try:** Conduct the choir during Robin's 10:00 video call ("No, that is not a siren, that is my cat"), or trigger it while the Rival Behind the Glass (#3) sits on the sill so both cats sing duet harmony.
- **Combines with:** G7 (`talking can`: the loud choir sets off the kitchen speaker, which tries to play "METAL" over the cats while Robin argues with both) and G6 (`Thunder Meow`: belt one thunder note at the choir's peak to shatter two wine glasses on the sill and make every neighbour window switch off at once).
- **Files & hardest part:** `game/src/house/garden.gd`, `game/src/audio/music.gd`, `game/src/audio/names.gd`, `game/src/human/mind_acts.gd`. Hardest part: layering five procedural `MakeMeow` voices on the audio thread in rhythm with `Band` without stalling speech rendering.
- **Size:** S.

### 10. The Mirror Cat
- **Saying:** A cat meets its reflection once, decides it is an enemy, and never speaks of it again. (One-time joke told to friends; needs no skill at all.)
- **Keys:** `jump` onto the bathroom basin (`y >= 0.84`) and look at the mirror; optional `paw`, `meow`, or `flop`.
- **First 3 s:** Only once in a save file: your reflection copies Smokey for 1.5 s, then lags 0.25 s behind your head turn, puffs its fur first, and swats the glass from inside (`hit_glass_s`).
- **After 10 s (seconds 4–6):** Whether you hiss back or freeze, the reflection licks one paw, turns its back on you, and walks clean out the left edge of the mirror frame—leaving an empty bathroom reflection behind you. One second later, normal reflection snaps back forever and Smokey thinks: "You saw nothing. The bathroom is fine."
- **Twentieth try:** Nothing ever happens again; it is a completely normal mirror for the rest of the save, so players immediately tell a friend who refuses to believe them until they hop on the sink.
- **Combines with:** G1 (`flop`: go limp on the counter while the reflection watches—it pauses, slowly shakes its head in judgement, and walks out, banking `"Judged by yourself" +120`) and G6 (`Thunder Meow`: blast the mirror during the 5 s window and the reflection ducks, then shoves a real bathroom `soap` bar off the counter before leaving).
- **Files & hardest part:** `game/src/house/furniture/bath_basin.gd`, `game/src/cat/cat_body.gd`, `game/src/sim/sim.gd` (`keepers`). Hardest part: the office sits right behind the bathroom's east wall (`x = 2.9`), so the 6 s gag must render the mirror cat through a temporary `SubViewport` mapped to the mirror quad and free it immediately afterward for 0 ms lasting cost.
- **Size:** S.

---

## Part 3. The first ten minutes

Start state after round two: 7:12 a.m. (`sim.gd`), Day 1, loafing in the living room cat bed (`ui.gd`, `living.gd`), facing the armchair and coffee table. Day 1 wishes (`wishes.gd`) are: `mug`, `pushslow`, `sip`, `box`, `laps`. Real clock runs 1 game hour per real minute.

- **Minute 1 (7:12–8:12).** Player sees sunlit oak, the `"Show a mug the floor"` note, and `HINTS[0]` (`WASD`). They hop onto the coffee table and swat the favourite mug—first shatter, first dry sticker, laugh. At 8:00 (0:48), Robin walks from breakfast to the kitchen bowls calling `"SMOKEY! FOOD!"`
  - *Confusion / boredom:* Robin is hidden in the kitchen at 7:12, then walks straight into the closed bathroom at 8:20 (`mind_day.gd`). A player who stays in the living room misses Robin for three minutes.
  - *Smallest fix:* Route Robin across the living room arch at 7:25 to drop a morning mug on the coffee table so the player sees Robin's wool socks within 20 seconds.
- **Minute 2 (8:12–9:12).** Player follows hints (`Space`, `V`, `Left mouse`) into the kitchen and discovers slow-push (`hold Left mouse`). Pushing a glass centimetre by centimetre while Robin walks out of the bathroom triggers `stare`—laugh #2. Around 90 s, G3's `flop` (`X`) hint fires; player taps `X` mid-run and bowls through three hall shoes, crying laughing.
  - *Stuck / confused:* In `game/src/ui/hud.gd`, `HINTS` is strictly linear: `sense` needs `scents.held > 0.9` and `notes` waits forever for `Tab`. Any player who taps `V` quickly or skips `Tab` never reaches the `flop` (`X`) or air-flip hints. Also `hud.gd` marks `"pushes"` learned on a quick tap release (`is_action_released("paw")`), hiding `"Hold: push"` before they ever slow-push.
  - *Smallest fix:* Lower `scents.held` threshold to `0.35 s`, let the `flop` hint fire at 90 s even if `notes` is unfinished, and count `_learn("pushes")` only when `paw._held > 0.35`.
- **Minute 3 (9:12–10:12).** Player experiments with `X` and jumps onto the living room sofa or bedroom bed, discovers the trampoline bounce, chains a backflip (`Right mouse` + `S` in air), and sees the torn paper run strip slide in with climbing `vibes` notes.
  - *Confused:* G1.4 requires holding `Space` *at touchdown* to bounce, which nobody tries on their first jump onto soft furniture. Worse, G3's air-flip hint triggers on any jump, but a flat floor `hop` (`CatLeap.HOP = 0.32 m`) lasts only 0.40 s—shorter than a 0.50 s flip—causing instant splats and frustration.
  - *Smallest fix:* Trigger a half-height automatic spring bounce on landings from `> 0.75 m` onto sofa/bed with a one-time `"Hold Space to bounce higher"` prompt, and show the air-flip hint only when `cat.air_left > 0.48`.
- **Minute 4 (10:12–11:12).** Robin is in the 10:00 video call in the office (`mind_day.gd`). Player trots in, walks over the keyboard (triggering the shop screen on pass two!), jumps on the spinning office chair, and flings off into the bookshelf. At 11:00 (3:48), `RobotVac` chimes and leaves its utility dock.
  - *Stuck / confused:* Wish #4 (`box`: `"Sleep in a box"`) rotates onto the HUD, yet the `big_parcel` box does not arrive until 14:00 (minute 7). Only the office moving box exists before then, and pressing `E` in a box runs `Uses.Nest` (auto-sleeping after 2.2 s), clashing with G4's box sled (`E` to enter and paddle).
  - *Smallest fix:* Put one open parcel box in the hall at start (or move Day 1 `big_parcel` to 10:30), and change box `Interact` so `E` sits sled-ready while holding `C` (`rest`) sleeps.
- **Minute 5 (11:12–12:12).** Player returns to the kitchen, steps on the toaster lever, hears the accelerating tick, and rockets onto the wall cupboards with two slices of toast. Spots the cucumber on the counter, carries it (`F`) to the hall, walks away, turns round—*BOING!*—instant laugh.
  - *Confused:* `Pages.KEYS` (`game/src/ui/pages.gd`) omits `flop` (`X`), `charm` (`G`), air-flip (`stalk`), belly slide (`sneak`), and hold-`mouth` (`F`) to bite. On a gamepad, `controls.gd` binds `charm` to `JOY_BUTTON_MISC1` (Share button) which is missing from `KeyCap.PAD` (`key_cap.gd`), drawing `[?]`.
  - *Smallest fix:* Add the five stunt bindings to `Pages.KEYS`, move gamepad `charm` to `RB` (and `zoomies` to `L3+R3`), and map every button in `KeyCap.PAD`.
- **Minute 6 (12:12–13:12).** Robin chops lunch in the kitchen (`12:30`), carrying a mug. Player spills milk, lures Robin with `Q`, and triggers their first slow-motion pratfall—coffee flies, Robin sits down, pauses 1.5 s, says "I am FINE." Player laughs hardest here.
  - *Missed joke:* Nobody knows `R` (`groom`) within 3 s triggers G3's `"Nothing happened."` bonus because `hud.gd` never hints `R`. Also holding `F` (`mouth`) to bite Robin's sock or drag the tablecloth has no HUD prompt when `mouth.near == null` (non-`can_carry` props).
  - *Smallest fix:* Show a 2.5 s prompt `[R] Act innocent` the first three times Robin looks at Smokey after a `>= 60` run or `>= 12` crime, and show `[F] Hold: bite` within 0.35 m of heavy biteable targets until done twice.
- **Minute 7 (13:12–14:12).** Player spots a lost bell glinting atop the kitchen cupboards (or hears it answer their collar bell), grabs Bell #1, and unlocks **Thunder Meow** (`G`). Fires `G` once in the kitchen—cupboards blow open, spoons fly, Robin ducks—and bursts out laughing.
  - *Bored / missed:* All nine bells in G6.1 sit very high; a new player who never climbed cupboards or held `V` can hit minute 10 with zero bells and never see Charms at all.
  - *Smallest fix:* Place Bell #1 on the lower visible kitchen open shelf (`y = 1.22` or `1.60`) in the morning sunbeam where players spot it from the toaster, and flash `[G] Use charm` once on unlock.
- **Minute 8 (14:12–15:12).** Doorbell rings at 14:00 (`mind_day.gd` + G7.1 parcel if ordered on the laptop). Robin carries in the box; player rips it open into 39 squeaking rubber ducks or paddles the box sled straight into Robin's legs.
  - *Confused:* Stepping onto the toaster or salad bowl works with paws/collision, but players instinctively press `E` (`use`) when facing a new toy and get nothing, assuming it is static decor.
  - *Smallest fix:* Give the toaster lever and salad bowl standard `Interact` prompts (`[E] Push lever`, `[E] Pour in`) alongside paw/step triggers.
- **Minute 9 (15:12–16:12).** Player finds the humming `RobotVac` in the hall, swats it, bites its bumper (`hold F`), hits `X` (`FLOP`), and waterskis across two rooms—or kicks bathroom soap (`G8.5`) and belly-slides (`Ctrl`) out through the hall runner.
  - *Confused:* Nothing tells a player that swatting `RobotVac` three times in 2 s starts rage mode (G8.3), or that `Ctrl` while running triggers belly slide (G1.6).
  - *Smallest fix:* Make `RobotVac` blink amber + higher beep on swat 1 and fast orange on swat 2 so players always swat a third time, and show `[Ctrl] Belly slide` once when sprinting above 4 m/s on tile or wood.
- **Minute 10 (16:12–17:12).** Dusk falls (`16:30`); warm lamps and fir tree lights come on. Player bounces off the sofa onto the swinging living room lampshade, drops onto the fir tree, topples it in front of Robin, beats the living room record on the strip, opens `Tab`, and sees three fresh dares waiting.
  - *Stuck:* On `Tab` (`pages.gd`), the new second leaf (records, dares, bells, secrets) can be missed if the page tab looks like decoration.
  - *Smallest fix:* Draw a clear red paper-clip tab labelled `Dares & records (Q/E)` on the right edge of the `Tab` sheet and highlight it once after the first room record breaks.

---

## Part 4. Thirty dares

1. **Bones are optional** — Flop and bowl over three things at once.
   - *Test:* `Bus.trick(&"bowling", ...)` with prop count `>= 3` in a single `Cat.Mode.FLOP`.
2. **Sofa says no** — Bounce twice on the sofa without touching the floor.
   - *Test:* `2x` `Bus.cat_launched(&"sofa", ...)` in `living` with zero `Bus.cat_did(&"land", floor)` between them.
3. **Nothing to see here** — Wash a paw right after trouble while Robin looks.
   - *Test:* `Bus.cat_did(&"groom", ...)` held `>= 0.5 s` within `3.0 s` of `Bus.run_banked(>= 60)` or `Bus.mischief(>= 12)` while `World.human.sees(cat)`.
4. **First class breakfast** — Launch off the kitchen toaster past two metres.
   - *Test:* `Bus.cat_launched(&"toaster", ...)` in `kitchen` reaching `cat.global_position.y >= 2.0`.
5. **The green traitor** — Get launched by a cucumber outside the kitchen.
   - *Test:* `Bus.trick(&"cucumber", ...)` with `Plan.room_at(pos) != &"kitchen"`.
6. **Soup with ears** — Roll off a table inside a bowl and break nothing.
   - *Test:* `Bus.trick(&"bowl", "Rolled out", ...)` starting `y >= 0.70` to `y <= 0.15` while bowl `is_broken == false`.
7. **Office carousel** — Ride the spinning chair five seconds, then fling off.
   - *Test:* `Bus.trick(&"ride", ...)` (`>= 5.0 s` on `OfficeChair`) followed within `1.0 s` by `Bus.cat_launched(&"chair", v)` with `v.length() >= 5.0`.
8. **Express laundry** — Sled three metres down the hall in a box or basket.
   - *Test:* `Bus.trick(&"sled", ...)` distance `>= 3.0 m` with `Plan.room_at(pos)` in `[&"hall", &"entry"]`.
9. **Wrong number** — Make the talking can misunderstand you three ways today.
   - *Test:* `3x` `Bus.trick(&"can", ...)` with three distinct command ids before `Bus.day_started`.
10. **Gravity is a rumour** — Land a clean backflip on four paws.
    - *Test:* `Bus.trick(&"flip", "Backflip", ...)` followed by `Bus.cat_did(&"land", ...)` without `Bus.trick(&"splat", ...)`.
11. **Floor is overrated** — Chain three wall kicks in one flight.
    - *Test:* `Bus.trick(&"wall_kick", "Three walls", ...)` in one continuous airborne stretch (`Mode.GROUND` count `0`).
12. **Toast to fridge** — Fly straight from the toaster onto the fridge.
    - *Test:* `Bus.cat_launched(&"toaster", ...)` in `kitchen` ending with `Bus.cat_did(&"land", fridge)` at `y >= 1.78`, zero floor landings between.
13. **Robin sits down** — Trip Robin on a puddle you poured yourself.
    - *Test:* `Bus.spilled(..., by_cat == true)` followed within `120.0 s` by `Bus.human_slipped(&"puddle", ...)` within `0.8 m` of that spill.
14. **Air mail** — Swat a flying thing while airborne yourself.
    - *Test:* `Bus.trick(&"midair_bat", ...)` while `cat.mode in [Cat.Mode.LEAP, Cat.Mode.FALL]`.
15. **Look, no hands** — Pull the tablecloth cleanly and break nothing.
    - *Test:* `Bus.trick(&"tablecloth", "Magician", ...)` with `0` `Bus.prop_broke` events in the next `2.0 s`.
16. **Waterskiing indoors** — Bite the robot, go limp, and tour two rooms.
    - *Test:* `Bus.trick(&"tow", ...)` in `Cat.Mode.FLOP` attached to `RobotVac`, travel `>= 4.0 m` across `>= 2` distinct `Plan.room_at` rooms.
17. **Steer the tall one** — Ride Robin's shoulders into a door or the tree.
    - *Test:* `Bus.trick(&"shoulder", ...)` ending with `Door` or `FirTree` shoved within `0.5 m` of `World.human` during `Cat.Mode.RIDE`.
18. **Clean getaway** — Step on soap, then belly-slide five metres into another room.
    - *Test:* `Bus.trick(&"soap", ...)` followed within `5.0 s` by `Bus.trick(&"slide", ...)` `>= 5.0 m` crossing a `Plan.room_at` boundary.
19. **A polite hurricane** — Bank a 400-point run without breaking anything.
    - *Test:* `Bus.run_banked(points >= 400, ...)` with `0` `Bus.prop_broke` signals during that run.
20. **Dinner for one** — Stash the roast chicken under the sofa during a chase.
    - *Test:* `Bus.trick(&"chicken", "Dinner for one", ...)` with `cat.is_hidden() == true` in `living` while `HumanMind` scene `&"chase"` ran.
21. **Return to sender** — Make Robin drop a mug and swat it mid-air.
    - *Test:* `Bus.human_slipped(_, dropped, _)` containing a `&"mug"`, followed within `1.5 s` by `Bus.trick(&"midair_bat", "Caught the coffee", ...)`.
22. **Two slips, one minute** — Drop Robin twice in sixty seconds using different tricks.
    - *Test:* `2x` `Bus.human_slipped(cause, ...)` within `60.0 s` where `cause_1 != cause_2`.
23. **Chandelier express** — Swing off the living room lamp onto curtains or the tree.
    - *Test:* `Bus.trick(&"lamp", ...)` in `living` followed with zero floor touches by `Cat.Mode.CLIMB` on `Curtain` or `FirTree` at `y >= 1.5`.
24. **Static shotgun** — Stick eight items to your fur and zap Robin.
    - *Test:* `Bus.trick(&"charm", "Static", points >= 64, pos)` within `1.2 m` of `World.human` while `World.human.sees(cat)`.
25. **Fetch, human** — Lead Robin into a puddle with the red dot.
    - *Test:* With charm `&"red_dot"` active, `Bus.human_slipped(&"puddle", ...)` fires within `1.0 s` of the dot resting within `0.6 m` of that puddle.
26. **Four walls, no floor** — Hit four wall kicks and a corkscrew, then land in a box.
    - *Test:* Single run containing `Bus.trick(&"wall_kick", "Four walls", ...)` and `Bus.trick(&"corkscrew", ...)`, ending inside a `gift_box` or `OpenMovingBox` with `0` floor lands between.
27. **Rodeo grand slam** — Ram Robin with the enraged robot, eject, and double-flip.
    - *Test:* Same run triggers `Bus.human_slipped(&"robot", ...)`, then `Bus.trick(&"robot", "Rodeo", ...)` within `0.5 s`, then `Bus.trick(&"flip", "Double backflip" or "Double front flip", ...)` before `land`.
28. **Catnip avalanche** — Float fifteen items in catnip, then groom before they smash.
    - *Test:* `Bus.trick(&"catnip", ...)` followed by `cat.pose == &"groom"` on the floor before `>= 15` `Bus.prop_fell`/`prop_broke` events land within `2.5 s` of gravity returning, earning `"Nothing happened"`.
29. **The midnight monarch** — Summon the Council, then bank 1,500 points before sunrise.
    - *Test:* `Bus.trick(&"council", ...)` followed while `World.clock.hour >= 22.0 or < 5.5` by `Bus.run_banked(points >= 1500, ...)`.
30. **The seven-room line** — Keep one unbroken trick run alive through every room.
    - *Test:* Single `Bus.run_banked(points >= 2000, ...)` recording `>= 1` `Bus.trick` in each of `kitchen`, `utility`, `bath`, `office`, `hall`/`entry`, `living`, and `bedroom`.
