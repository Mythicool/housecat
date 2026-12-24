# Round Four Plan: Guests, Snow, Tapes, and New Ways to Ruin December

---

## 1. Diagnosis

### What is still missing for 10 hours and word-of-mouth
Rounds 1–3 gave Smokey an extraordinary physical toybox, yet four structural gaps stop a player from playing ten hours and dragging a friend to the desk:
1. **Robin is still alone inside.** [director.gd](game/src/sim/director.gd#L15) already lists `plumber` and `guest` (with cat thoughts written) and [garden.gd](game/src/house/garden.gd#L153) promises birds at the feeder, yet after three rounds no other human or animal ever sets foot inside the house. Social embarrassment—ruining Robin's day *in front of a stranger*—is comedy's highest multiplier.
2. **December snow is painted wallpaper.** [openings.gd](game/src/house/openings.gd#L127) seals the porch slider solid. All 400 lines of snow outside cannot be touched, tracked across the duvet, or weaponized against Robin.
3. **Best disasters vanish in 3 seconds.** A toaster launch into a mid-air coffee bat happens once, from a tight cat-height angle that often cuts Robin's head off, and is gone forever. Players need to rewatch their crimes from a better angle—and show them to a friend.
4. **The camera, UI clutter, and flat comedic payoffs rob jokes you already built.** The film sheets prove that half the slapstick is currently obscured, mistimed, or visually unreadable.

### Film-sheet autopsy (what disappoints in `film/`)
- **`great_cloth.jpg`**: Row 1 frame 2 is a wall of back fur (`CatCamera._show_cat` only hides below `0.19 m`). Frames 4–5 turn the tablecloth into a giant origami tent clipping straight through the table leg and hiding the table; you never see the untouched dishes punchline.
- **`great_towed.jpg`**: Row 3 frames 1 and 3–5 trap the camera in table slats and stare blindly at bare floorboards for two whole frames with neither cat nor robot visible—wasting the funniest tow gag in the game.
- **`great_carpet.jpg`**: The oversized `"Edison"` bell card sits dead-center across all 9 frames blocking the hallway; frame 2 is a black silhouette; frames 4–6 blow out in glare and overlap `"Carpet surfer"` directly on top of `"Off the chandelier"` in the run strip.
- **`great_lamp.jpg`**: Frame 3 looks glued rather than swinging; frame 4 stares at an empty white ceiling behind `"Ed..."` while Smokey drops out of frame. No pendulum arc reads.
- **`great_robot.jpg`**: Rows 2–3 contain **ten straight frames** of Smokey sitting still watching a tiny dot across the living room while `"Kitchen record. 113."` lingers; row 4 frame 3 jails Smokey behind black bar-stool legs.
- **`great_toaster.jpg`**: Nine frames jam the camera into the dark crack between cabinet and toaster; launch frames bonk into the upper cupboard overhang and splat awkwardly onto the counter instead of arcing cleanly across the kitchen.
- **`great_chair.jpg`**: `"Edison"` still blocks frames 1–6; frames 7–10 hide Smokey completely behind the spinning chair backrest; `"A big plan is done"` blocks the fling climax.
- **`great_box.jpg`**: Frames 8–14 build a great setup sliding straight into Robin's ankles at the sink—and **Robin never slips, flinches, or turns around** (`Sled._hit` ignores bumps below `1.8 m/s`). Frame 16 jams the camera inside the cardboard wall.
- **`great_soap.jpg`**: Frames 5–8 score `"Pirouette 55"` on dry-looking oak with **no visible soap bar, wet streak, or suds**—it reads like a physics twitch.
- **`charm_thunder.jpg`**: `"The Duchess"` covers Robin's face across all 12 frames; the blast has no readable shockwave cone, mugs barely budge, and Robin barely twitches.
- **`charm_static.jpg`**: Four stacked stickers flood the right third of the screen; `ZAP × 8` (frames 9–10) has no visible electric arc and Robin has wandered off-frame; `"Walk. The mouse looks around"` is still showing on a 4-bell save.
- **`charm_toast.jpg`**: Frame 3 and row 2 frame 1 paint an **ugly opaque black target ring** (`ShockRing.flat`) onto the wool rug; frame 4 hides Smokey behind the sofa back; row 3 loses `"Furry drill"` completely behind the kitchen peninsula.
- **`charm_dot.jpg`**: The red dot is an almost invisible speck on sunlit wood; Robin's head is cropped above the frame so you never see their manic eyes or hand-stare.
- **`first_minutes.jpg`**: Frame 4 buries the lens in Robin's grey sweater; frame 6 turns a brand-new player's realistic morning house into a **neon magenta disco** (`Lights: PARTY` from `TalkingCan`) before they have broken their first mug; frame 10 wedges the camera inside a doorjamb; frames 11–18 stall in a hall-box loop.

### Six weakest existing parts & smallest fixes
1. **Camera occlusion & framing** ([cat_camera.gd](game/src/cat/cat_camera.gd#L261)): Raise cat hide threshold to `0.30 m`, softly fade `HumanBody` within `0.55 m` of lens, raise `_high` to `0.42 m` during `FLOP`+`bite` or `SwivelChair`, swing 35° off the cabinet during `Toaster` countdown, and double `_follow` gain during `Toast.drills`.
2. **UI banners & sticker noise** ([charm_paper.gd](game/src/goat/charms/charm_paper.gd#L55), [hud.gd](game/src/ui/hud.gd#L117), [run_strip.gd](game/src/ui/run_strip.gd#L106)): Shorten `CharmPaper.slip` from `7.0 s` to `3.8 s`, shrink 25%, pin top-left below wish note; cap HUD stickers at **2**; suppress `walk`/`jump`/`paw` hints once any trick/charm fires; force synchronous `_fit()` row heights in `RunStrip` so words never overlap.
3. **Black `ShockRing` & weak charm/soap VFX** ([shock_ring.gd](game/src/goat/charms/shock_ring.gd), [red_dot.gd](game/src/goat/charms/red_dot.gd), [soap.gd](game/src/goat/toys/soap.gd)): Change `shock.gdshader` from dark ring to translucent air-shimmer; give `RedDot` a hot bright core + `0.08 m` halo and make Robin drop to `crouch(55, 0.7)` on pounce so their face enters frame; emit white `foam` grain trails behind shot soap and slick paws.
4. **Day-1 `TalkingCan` disco ambush** ([talking_can.gd](game/src/goat/secrets/talking_can.gd)): Ignore meows during the first `120 s` of Day 1 (or until `Sim.mischief.count >= 1`) so morning realism lands before absurd lights fire.
5. **No-sell `Sled` bump on Robin** ([sled.gd](game/src/goat/toys/sled.gd#L391)): Lower `Human.slip(&"sled")` trigger from `1.8` to `1.1 m/s`, and trigger a startled `look_down` + `"Oh! Box."` flinch at `0.45 m/s` so nudging Robin's heels always pays off.
6. **Tablecloth tent & toaster bonk** ([cloth_trick.gd](game/src/goat/toys/cloth_trick.gd), [toaster.gd](game/src/goat/toys/toaster.gd#L10)): Fade cloth alpha within `0.45 m` of `World.cam` and damp upward velocity after `Magician` so the untouched dishes show; raise `Toaster.OUT` from `0.6` to `0.95 m/s`.

---

## 2. Twelve Features, Ranked by Laughter per Hour of Work

### 1. The Paper Bag Missile *(Starts automatically in first 5 minutes)* — Size **S**
- **Second by second:** At `7:35` (minute 2:30 of Day 1), Robin sets groceries on the counter and drops an empty brown paper grocery bag beside the kitchen arch (`"Stay out of the bag."`). It crinkles softly (`crinkle_bag`) and rocks. Walk in or press `use`: `0.2 s` later the bag jams over Smokey's head/shoulders. For `5.5 s`, Smokey blasts blindly at `6.4 m/s` in frantic crinkling zig-zags (left/right stick nudges the arc) while Robin yells `"SMOKEY! THE BAG!"`, bowling shoes, bowls, and Robin's ankles until `flop` or a `> 3.5 m/s` wall hit tears it into kraft-paper confetti (`Grains.burst`, `"Paper Tiger" +65`). A `0.6 m` crusty baguette stays on the counter; carrying it (`mouth`) wedges Smokey horizontally across every doorway until you spin sideways.
- **One-line joke:** One sniff into a grocery bag turns a dignified cat into a blind brown-paper torpedo.
- **Still fun on try 20:** Deliberately put the bag on as a blind battering ram to hit the bunched carpet ramp, fell the fir tree in one charge, or wedge Robin's doorway with the baguette during a chase.
- **Multiplies:** `Human.slip`, `RugSurf` ramp, `FirTree`, `CatBite` (hammer-throw the baguette), `Tricks` runs.
- **How to build:** New `src/goat/gadgets/paper_bag.gd` registered in `src/goat/boot.gd`. Triggered once on Day 1 at `hour >= 7.58` via `HumanMind.add_scene(&"drop_bag")`, repeatable via `OrderShop` or morning counter respawn. Attach folded `Kit` bag mesh to `CatBody.skel` `spine2`; steer via `CatGround.start_with` + `cat.pace_by(&"bag", 1.35)`; clean up on `Bus.spells_end`.
- **Risk:** Bag clipping camera. Fix: keep camera outside bag (`_boom >= 0.85 m`) and offset slightly high.
- **Test proof:** `t_gadgets --only=bag --mind`: triggers automatically before minute 5 on Day 1, enters bag via walking, exceeds `5.5 m/s`, tears clean on wall hit or `spells_end`, baguette collides with doorway jamb.

### 2. Sticky-Paw Tape & Post-It Curse — Size **S**
- **Second by second:** On the office desk ([office_things.gd](game/src/house/furniture/office_things.gd#L31)) sit existing `tape` and `sticky_notes`. Step on or `paw` the tape: a curled translucent ribbon sticks to Smokey's right front paw (`hand_r`). For `9 s`, every right-paw step flicks `0.26 m` sky-high (`crinkle_bag` high pitch), involuntarily punting any loose prop within `0.42 m` at `5.5 m/s` and making Smokey crab-walk sideways (`"Get It Off" +45`). Swatting near Robin transfers the strip to Robin's sock—Robin hops on one foot shaking it (`"What is—WHO left tape—"`), skating straight into the swivel chair. Walking over `sticky_notes` pastes 5 bright yellow squares onto Smokey's fur (`"Office Memo" +35`).
- **One-line joke:** Three centimetres of Scotch tape disable an apex predator's entire nervous system.
- **Still fun on try 20:** Chain sticky-paw high-kicks across a desk full of mugs during zoomies, or pass the curse to Robin right beside a milk puddle or the plumber.
- **Multiplies:** `Zoomies`, `Static Fur` (zaps sticky notes off onto Robin), `SwivelChair`, `Human.slip`, `CatPaw` midair bat.
- **How to build:** New `src/goat/gadgets/sticky_paw.gd`. Listen to `CatPaw.swatted` and paw proximity to `Prop.kind in [&"tape", &"sticky_notes"]`; attach tiny `Kit` ribbon to `CatBody.skel` `hand_r`; add a small additive leg-lift hook in `CatMotion` or `cat.look`; register Robin's hop scene via `HumanMind.add_scene(&"tape_foot")`.
- **Risk:** Additive bone rotation fighting `CatMotion` IK. Fix: drive flick cleanly on `CatMotion.paw_target` upward pulse rather than raw bone overwrite.
- **Test proof:** `t_gadgets --only=tape --mind`: pawing `tape` attaches ribbon, launches desk props > `4 m/s`, transfers to Robin, cleans up on `Bus.spells_end`.

### 3. Laser Printer "Cat Scan" Avalanche — Size **S**
- **Second by second:** Jump onto the office printer ([office_things.gd](game/src/house/furniture/office_things.gd#L8)) and press `use` or `paw` its green button (`"Copy"`). A bright cyan LED bar glides under Smokey's belly (`0.9 s`, `printer` hum); 2 seconds later, crisp monochrome A4 sheets shoot from the tray printed with a procedurally shaded **squashed belly, four toe-beans, and splayed whiskers** (`"Cat Scan" +55`). Tap three times fast: **Queue Overflow** spits 20 belly-prints across the office at 4/sec; each sheet slides underfoot (`Human.slip(&"paper")`). Robin picks one up, stares `2 s`: `"Why did I print nineteen copies of your stomach?"`
- **One-line joke:** The office printer now produces high-resolution photocopies of Smokey's underside on demand.
- **Still fun on try 20:** Flood the hall with slippery cat-butt sheets before `14:00 parcel`, stick 12 copies to yourself with `Static Fur`, or blast a blizzard of belly scans with `Thunder Meow`.
- **Multiplies:** `Static Fur`, `Thunder Meow`, `Human.slip`, `MindDay.paper`, `Video Call Hijack`.
- **How to build:** New `src/goat/gadgets/cat_scan.gd` + `shaders/props/cat_scan.gdshader` (procedural toe-bean/belly SDF). Add `PawUse` on office printer top; spawn capped `Prop` sheets (`max 20`, pooled/tidied on `Bus.morning`); `HumanMind.add_scene(&"cat_scan_found")`.
- **Risk:** 20 sheet bodies spiking physics. Fix: stagger 1 sheet per `0.25 s`, cheap box collider, freeze when still (`RestingShadows`).
- **Test proof:** `t_gadgets --only=scan --mind`: spawns belly-printed sheets within 50 ms frame cap, triggers Robin scene, tidies at `Bus.morning`.

### 4. Toilet Flush & Plumbing Geyser — Size **S**
- **Second by second:** Open `ToiletLid` ([bath_fixtures.gd](game/src/house/furniture/bath_fixtures.gd#L77)), drop any carried item (`mouth`) or drag `PaperRoll` into the bowl, and `paw`/`use` the brass flush lever. Empty flush: swirling water shader + mesmerized stare (`"Hypnotized" +15`). **Flush during Robin's `8:40 shower`:** pipes shriek, Robin yelps `"COLD! FREEZING! WHO FLUSHED?!"` (`"Thermal Shock" +70`). **Clogged flush (2+ items, a sock, duck, or toilet paper inside):** `2.8 s` ominous pipe rumble, then a sparkling `1.8 m` vertical geyser shoots straight up—launching a rim-perched Smokey out into the hall dripping wet (`"Old Faithful" +85`), rocketing ducks onto the mirror shelf, and flooding the hex tile (`Spills.pour`).
- **One-line joke:** Every cat wants to flush the toilet; this one discovers hydraulic propulsion.
- **Still fun on try 20:** Launch ducks/cucumbers out of the toilet into Robin's hallway path, flood the bath + kick soap for an `8 m` hall drift, or flush during shower and squish out under the locked door (G10).
- **Multiplies:** `SoapSlide`, `PaperRoll`+`CatBite`, `OrderShop` (ducks), `MindDay.shower`, `Under the Door` (G10).
- **How to build:** New `src/goat/gadgets/toilet_geyser.gd`; expose bowl/lever transforms in `bath_fixtures.gd`. Track props inside bowl AABB; launch cat via `cat.launch(Vector3(0, 6.2, 1.4), &"toilet")`; notify shower scene via `World.human.mind.want(&"cold_shower", HumanMind.REACT)`.
- **Risk:** Props trapped inside hollow bowl mesh. Fix: eject all bowl props upward at `4.5 m/s` on geyser pop and clear `carried`.
- **Test proof:** `t_gadgets --only=toilet --mind`: empty flush, shower scream during `8:40`, clogged flush launches cat > `1.6 m` and ejects duck cleanly.

### 5. The Plumber Under the Sink *(Person #1 entering the house — full spec in Part 3)* — Size **M**
- **Second by second:** Scheduled via `Director.SPECIAL[&"plumber"]` (`9:30–11:00`) or summoned `60 s` after flooding kitchen/bath. A grumpy plumber in a high-vis vest enters with a clanking red toolbox (`wrench`, `bolt`, `washer`, `plunger`), opens `SinkLeft`/`SinkRight`, and slides waist-deep under the kitchen sink (`x = -4.20, z = -4.85`) with boots sticking out. Sit on his stomach (`warm` nest): he bangs his head on the pipe (`bonk`, `"Ow—cat!"`). Steal his wrench (`mouth`) and drop anything into his blindly groping hand—a cucumber, soap, duck, or slipper (`"Wait, this is squashy..."`). Bat the under-sink red valve: pressurized water jet slides him out on his back like a toboggan straight into Robin's ankles (`"Master Plumber" +110`).
- **One-line joke:** You are helping under the sink, and nobody asked for your help.
- **Still fun on try 20:** Infinite blind-hand prop-swap comedy (hand him a rubber duck, a cucumber, or Robin's keys), stealing his suction plunger to stick onto Robin's back or the floor, and rolling 10 brass bolts across the kitchen tile.
- **Multiplies:** `CatBite`, `Cucumber`, `SoapSlide`, `OrderShop`, `Human.slip`, `Toilet Geyser` (triggers his visit!).
- **How to build:** Shared `VisitorBody` (R4-0) + `src/goat/visitors/plumber.gd`. Uses `Director.SPECIAL[&"plumber"]`, `SinkLeft`/`SinkRight` `Leaf` nodes, `Voice.say` with `{base: 112.0}`, `Spills.pour`. Zero cost when absent.
- **Risk:** Legs blocking Robin's `HumanMap`. Fix: register temporary obstacle box in `Human.learn_house()` only while plumber lies out, remove on departure.
- **Test proof:** `t_plumber --mind`: enters via `front_door`, slides under sink, reacts to chest sit, blind-hand swap, valve toboggan, exits cleanly on timeout or `Bus.spells_end`.

### 6. The Video Call Hijack ("Your Mic Is On") — Size **M**
- **Second by second:** During `10:00` `meeting` (or anytime Smokey steps on the laptop to "Rejoin"), the office screen (`set_screen.gdshader`) displays a crisp 4-tile video call (`BOSS`, `DEV`, `HR`, `ROBIN`) with speaking rings and distinct `Voice` pitches from the monitor. Sit on the keyboard blocking the camera: Boss melts (`"WHO IS THAT? SHOW THE PAWS!"`), derailing the meeting into chorus `"pspsps"` (`"Hostile Takeover" +50`). Step on the red `MUTE` key zone right as Robin scolds you (`"GET OFF—oh, I am unmuted"`), or hit `SHARE` while `OrderShop` ("39 ducks") is open (`"Reply All" +85`). Stage *any* stunt behind Robin's chair (chair fling, angry robot, Rival Cat at `office_east`, Thief Magpie): all three coworkers gasp/laugh live. Swat the laptop lid shut mid-sentence (`"Meeting Adjourned" +75`).
- **One-line joke:** Your cat hijacked a quarterly review and the board likes the cat better than Robin.
- **Still fun on try 20:** The office becomes a live comedy broadcast stage—orchestrate absurd background cameos (39 ducks + catnip + plumber) to hear escalating coworker reactions.
- **Multiplies:** `SwivelChair`, `OrderShop`, `Cat Scan`, `RobotVac` rage, `Rival Cat` (G12), `Magpie`, `Nine Lives` (G13).
- **How to build:** New `src/goat/replay/video_call.gd` + 4-tile UI mode in `shaders/props/set_screen.gdshader` + zone hooks in [typing_cat.gd](game/src/props/set/typing_cat.gd). Listens to `Bus.trick`, `Bus.human_slipped`, `Bus.cat_launched` when `Plan.room_at(pos) == &"office"`.
- **Risk:** Overlapping voices from monitor and Robin. Fix: `Voice.say(..., monitor_node, db, opts)` already supports independent speakers (`G0b`), duck coworker lines while Robin speaks.
- **Test proof:** `t_replay --only=call --mind`: triggers on `10:00`, tests camera block, unmute, screen-share ducks, background stunt applause, lid shut.

### 7. Robin's Giant Yoga Ball — Size **M**
- **Second by second:** A `0.65 m` matte teal rubber exercise ball sits in the bedroom/office (`"I am starting core work this week."`). Swat it: deep hollow `boing_big` bounce bowling through hall shoes and Robin (`Human.slip(&"ball")`). Jump on top (`Mode.RIDE`): Smokey backpedals like a circus cat steering the giant rolling sphere through rooms (`"Circus Cat" 10/m`). Slam a wall at `> 3.5 m/s`: elastic rebound launches Smokey backward at `7 m/s` (`"Ricochet" +60`). Hold `paw`/scratch claws into it: *NOT* destroyed—a tiny slow-leak valve whistles (`pfffft`) for `4 s`, **jet-propelling the wobbling ball wildly around the house like a whoopee cushion** before settling half-flat; Robin re-pumps it as a chore (`"My back ball!"`).
- **One-line joke:** A 65 cm rubber sphere turns every hallway into Indiana Jones meets Cirque du Soleil.
- **Still fun on try 20:** Wear `Heavy Cat` (40 kg) to squash the ball flat and release for a ceiling-slap mega-bounce, roll it onto the snow porch, or release the jet-deflation rocket during Robin's video call.
- **Multiplies:** `Heavy Cat`, `Human.slip`, `LampSwing` (bounce off ball to ceiling lamp), `Back Porch`, `Video Call`.
- **How to build:** New `src/goat/toys/yoga_ball.gd` inheriting `ToyBody` with one `SphereShape3D(0.325)`, high bounce (`0.88`), squash shader/scale, `CatStunt` ride seat on top apex, `HumanMind.add_scene(&"pump_ball")`.
- **Risk:** Sphere wedging in `0.85 m` doorways. Fix: radius `0.31 m` (`0.62 m` dia < `0.85 m` door) + `ToyBody.way_out` nudge.
- **Test proof:** `t_toys --only=yoga`: 15 rides through doorways, 0 stuck, jet-deflation stays inside `Plan.BOUNDS`, Robin slips and re-pumps.

### 8. The Back Porch & Snowball Crime Wave *(Uses the snow outside)* — Size **M**
- **Second by second:** Bite-pull or `use` the living-room glass door (`Slider_porch`, `x = -5.6..-3.2, z = 5.0`) open `0.55 m`: crisp `wind_gust`, flakes blow inside, Robin yells `"WE ARE NOT HEATING THE STREET!"`. Step onto the fenced snow-drifted timber porch (`x = -6.4..-0.6, z = 5.0..8.6`, enclosed by snowbanks and the feeder rail): Smokey leaves deep blue snow-trenches, dramatically shakes one freezing hind paw every 3 steps (`shake_paw`), and collects snow on paws (`snowy` fades over `18 s`, stamping cold wet tracks onto Robin's clean duvet!). Swat a snow clump across the deck: it **rolls and grows from `0.08 m` to `0.36 m` radius** (`snowball` prop)—roll it right through the slider into the living room to bowl Robin down or melt into an ice-rink puddle beside the fire! Jump on the porch rail or `Thunder Meow`: a roof snow-slab drops straight onto Robin's head when they step out to fetch you (`"DOWN MY SWEATER!"`, instant `Human.slip`).
- **One-line joke:** Demanding to go outside, immediately regretting the cold paws, and bringing winter inside anyway.
- **Still fun on try 20:** Ride a `Sled` box or `SaladBowl` straight out the slider onto frictionless snow for a `7 m/s` drift, build a giant snowball indoors beside the fireplace, or trap Robin under the roof avalanche.
- **Multiplies:** `Sled`, `SaladBowl`, `Thunder Meow`, `SoapSlide`, `LivingFire` (melts snowball into huge puddle), `Rival Cat` (G12), `Thief Magpie`.
- **How to build:** Split `Slider_porch` moving sash in [openings.gd](game/src/house/openings.gd#L127); add fenced snow-deck colliders + snow height surface in [garden.gd](game/src/house/garden.gd); new `src/goat/porch/porch_snow.gd` & `snowball.gd` (scales mesh + sphere shape smoothly with distance rolled on `surf == &"snow"`). Zero script cost when slider is shut and cat is indoors.
- **Risk:** `Props._find_lost()` (`INSIDE` AABB) teleporting porch props back indoors. Fix: widen `Props.INSIDE` check to include porch rect when `z <= 8.6` or mark porch props `"outside_ok"`.
- **Test proof:** `t_porch --only=snow,ball,avalanche --mind`: slider opens/closes cleanly, cat stays within fenced porch bounds, snowball grows `>= 0.30 m` and melts by fire, avalanche slips Robin.

### 9. Crime-Scene Tape: TV Action Replay & Diary Polaroids *(See your best moments again)* — Size **M**
- **Second by second:** Silently records a lightweight `6 s @ 30 Hz` transform ring (`< 0.08 ms/tick`, cat + Robin + up to 24 moving props—zero video encoding). Whenever `Bus.moment(>= 0.7)`, `Bus.human_slipped`, or a `>= 400` run fires, it bookmarks a `4.5 s` clip (up to 5 per day) and grabs one single-frame `320×180` viewport Polaroid (`get_image()`, zero ongoing cost). Press `use` on the living-room TV or open **Tab → Best moments** (or the Evening Diary): watch any saved clip in crisp `0.4×` slow motion from a **cinematic spectator angle you missed live** (wide security-cam or **"Robin's-Eye Cam"**!) with VHS date stamp and dry subtitle `"Exhibit A. Still not sorry."` Better yet: at `19:30` (`MindDay.watch`), Robin turns on the TV and **accidentally plays your biggest disaster of the day** (`"Wait—is that my kitchen? WHO FILMED THIS?!"`).
- **One-line joke:** Every slapstick masterpiece gets an instant sports replay—and Robin watches it on prime-time TV.
- **Still fun on try 20:** Rewatching a 1,500-point combo from Robin's horrified POV, comparing your 5 daily Polaroids in the diary, and intentionally staging highlights for Robin's 19:30 broadcast.
- **Multiplies:** Every single trick, charm, pratfall, and secret in Rounds 1–4.
- **How to build:** New `src/goat/replay/replay_tape.gd`, TV channel-2 hook in [television.gd](game/src/props/set/television.gd) + scanline pass in `set_tv.gdshader`, Polaroid strip + `[Replay]` button in [pages.gd](game/src/ui/pages.gd). During replay: pause physics (`get_tree().paused`), snapshot live transforms, scrub visual transforms only with detached `ReplayCam`, restore exact snapshot on exit.
- **Risk:** Broken props (`queue_free`'d) missing during replay. Fix: keep a `6 s` hidden replay pool for recently smashed props (`Props.smash` already keeps broken nodes `6.0 s` before `queue_free`—[props.gd](game/src/props/props.gd#L190)!).
- **Test proof:** `t_replay --only=tape,tv,restore --ui --mind`: records slip + break, plays 4.5 s clip, proves every prop/cat/Robin transform restores within `1 mm` afterward, < `0.10 ms/tick` idle.

### 10. The Thief Magpie *(Animal entering the house)* — Size **M**
- **Second by second:** Whenever `Slider_porch` is open or Robin opens `front_door` for a parcel (or once per afternoon at `Garden.FEEDER`), a plump black-and-white **Magpie** hops inside, cocks its head (`bird_magpie` chatter), and **steals shiny small props**—Robin's keys, brass bells, watch, spoons, Christmas baubles—flapping clumsily between ceiling lamps, curtain rods, and the fir tree! Robin chases it waving a dish towel (`"OUT! THE DOOR IS RIGHT THERE!"`). If Smokey swats or pounces it mid-air, it explodes in a harmless burst of 10 feathers (`Grains.burst`), drops its loot straight into a mid-air bat (`"Air Intercept" +75`), squawks, and perches higher. No injury ever; it flies cleanly back out the open slider after `75 s` or 3 shooes.
- **One-line joke:** Another chaotic thief broke into your house and is stealing *your* things to break.
- **Still fun on try 20:** Let the magpie steal Robin's keys so Robin sprints after the bird while you heist the roast chicken, lure it onto the swinging lampshade, or blast it and twenty baubles off the fir tree with `Thunder Meow`.
- **Multiplies:** `Back Porch` slider, `LampSwing`, `FirTree`, `CatPaw` air-bat, `RoastChicken` heist, `Video Call` cameo.
- **How to build:** New `src/goat/porch/magpie.gd` built with `Kit` body + 6-bone wing/head rig (`< 0.15 ms`), perched waypoints on `LampSwing.all`, curtain rods, `FirTree`, and `Garden.FEEDER`. Uses `prop.claim(&"magpie")` (`G0b`), `HumanMind.add_scene(&"shoo_bird")`.
- **Risk:** Bird clipping into ceiling or getting trapped when slider shuts. Fix: analytical curved flight arcs between tested room waypoints; if slider shuts while inside, Robin opens it during `shoo_bird`.
- **Test proof:** `t_porch --only=magpie --mind`: enters via porch, steals a shiny prop with `claim`, drops it on swat with feather burst, exits cleanly without trapping.

### 11. Alex, the "Not-a-Cat-Person" Guest *(Person #2 entering the house)* — Size **M**
- **Second by second:** Scheduled via `Director.SPECIAL[&"guest"]` (`15:00–17:00`). Doorbell rings; Robin welcomes Alex (`VisitorBody` in crisp **jet-black corduroy trousers**, cream cardigan, carrying a boxed frosted `cake`). In `sense`, Alex radiates a faint `"dog"` scent cloud. Alex sits nervously on the armchair holding a teacup (`"Oh—yes, lovely cat. Very... close."`). Jump onto Alex's lap or rub their shins (`G14`): **visible pale-grey fur patches stamp onto the black trousers** (`fur_mask` shader param) while Alex freezes arms-up (`"Robin? It is on me. Robin?"`, `"Black Trousers" +70`). Stay `4 s` or `flop` on their lap: Alex sneezes (`sneeze_human`), launching their teacup/cake slice `1.6 m` into the air for a mid-air bat!
- **One-line joke:** The person in black trousers who politely avoids cats is magnetically irresistible.
- **Still fun on try 20:** Activate `Heavy Cat` (40 kg) on Alex's lap so they physically fail to stand up (`"I suppose I live here now"`), `Static Fur` zap 12 socks onto their cardigan, or steer the enraged robot under their knees.
- **Multiplies:** `Heavy Cat`, `Static Fur`, `CatPaw` midair bat, `Deed to the House` (G14 rub), `RobotVac` rage, `Crime-Scene Tape`.
- **How to build:** New `src/goat/visitors/guest.gd` reusing `VisitorBody` (R4-0) + `cake` prop + trouser fur-patch uniform on `VisitorBody`'s cloth material + `HumanMind.add_scene(&"guest_visit")`.
- **Risk:** Two people fighting over the armchair. Fix: Alex claims `armchair`, Robin uses `sofa` during `guest_visit`; `Bus.spells_end` ends visit cleanly.
- **Test proof:** `t_visitors --only=guest --mind`: enters, sits, fur-patch counter rises on rub/lap, sneeze launches teacup, `Heavy Cat` pins Alex, clean exit.

### 12. December 24th: Wrapping Ambush & Chimney Boots *(Just for Dec 24)* — Size **L**
- **Second by second:** Active automatically when system date is **December 24** (or via `"Christmas Eve"` toggle in New Life / `--eve` test flag). **16:30:** Robin spreads glossy red wrapping paper and 4 unwrapped gifts on the living room rug (`"wrapping"`). Sit dead-center on the paper: Robin tries wrapping *around* you, sighs `"Fine. You are a present."`, and ties a **red satin bow onto Smokey's back** (`"Gift Wrapped" +50`). **18:00:** Six ribbon-wrapped presents sit under `FirTree` (`Living.TREE`); `CatBite` unspools curling ribbon across rooms and claws rip boxes open early (`OrderGoods.Wrap`, revealing a wind-up mouse, wooden blocks, and catnip sock—`"It is NOT midnight yet!"`). **23:55:** Robin sets **two biscuits and milk** on the coffee table and goes to bed. At `23:58`, roof bells jingle, embers dim (`LivingFire.strength = 0.08`), soot puffs (`Grains.burst`), and **two realistic snow-dusted black boots with red velvet cuffs dangle down the brick firebox (`OPEN = 0.74 × 0.65`)** for `12 s`. Swat or bite a boot (or steal the biscuits first!): booming chimney `"HO—WHOA!"` (`Voice` `base: 92`), boots kick showering soot and 12 jingle bells, a sack dumps 4 wrapped boxes onto the rug, and the boots yank back up leaving **one giant fuzzy red mitten** on the hearth (a permanent warm cat bed!). Robin stumbles out in pyjamas: `"Did you just chase Santa up the chimney?"` (`"Naughty List" +250`).
- **One-line joke:** You sat on the wrapping paper, opened every gift early, and fought two boots out of the chimney.
- **Still fun on try 20:** Setting a cucumber or soap bar under the chimney flue, using `Thunder Meow` straight up the chimney when the boots appear, or towing the giant red mitten behind the robot.
- **Multiplies:** `FirTree`, `LivingFire`, `CatBite`, `OrderGoods.Wrap`, `Thunder Meow`, `Crime-Scene Tape`.
- **How to build:** New `src/goat/eve/dec24.gd`; expose hearth/flue anchor in [living_fire.gd](game/src/house/furniture/living_fire.gd); boots built in `Kit` (zero cartoon face!), wrapping paper sheet reuses `TableCloth` point mesh, gifts reuse `OrderGoods.Wrap`, mitten registers as `Uses.Nest` (`warm = true`). Zero cost on other dates.
- **Risk:** Midnight `Bus.day_started` resetting event mid-chimney. Fix: gate the `23:55–00:10` sequence on elapsed seconds (`15 s` window), never raw `hour` wrap; clean up on `Bus.spells_end`.
- **Test proof:** `t_eve --eve --mind`: tests wrapping bow, early unwrap, `23:58` chimney boots kick + mitten spawn + Robin reaction, and proves 0 active nodes without `--eve` on non-Dec-24 dates.

---

## 3. Full Detail: Feature #5 — The Plumber Under the Sink

### Places & Exact Numbers
- **Entry:** `Plan.OPENINGS[&"front"]` (`x = 1.40, z = 5.0`), wait spot `Vector3(1.40, 0.0, 3.55)`.
- **Worksite:** Kitchen north run, `KitchenCabinets.SINK` (`x = -4.20`, wall `z = -5.0`, cabinet face `z = -4.39`, under-sink doors `SinkLeft` and `SinkRight`, opening `x = -4.68..-3.71`, height `0.105..0.652`).
- **Plumber supine pose (`UNDER`):** Head/shoulders inside hollow sink cabinet `(x = -4.20, y = 0.24, z = -4.68)`; chest/stomach warm nest `(x = -4.20, y = 0.26, z = -4.08)` (`radius = 0.22 m`, `warm = true`); boots sticking into kitchen floor `(x = -4.20, y = 0.14, z = -3.32)`.
- **Open Red Toolbox (`ToolBox`):** Placed at `Vector3(-3.45, 0.0, -3.95)` (`0.42 × 0.20 × 0.22 m`), containing loose `Prop`s registered via `PropKinds.register`: 1 chrome `wrench` (`0.45 kg`), 1 rubber `plunger` (`0.38 kg`, sticks upright to flat surfaces when batted!), 1 `teflon_tape` roll (`0.08 kg`), and 8 brass `bolt`s (`0.04 kg`, rolling—`HumanFall` slips Robin like marbles!).
- **Blind Groping Hand anchor:** Right hand extends out right edge of `SinkRight` at `Vector3(-3.68, 0.20, -4.18)`, palm up (`reach radius 0.28 m`).
- **Red Main Valve (`Valve`):** Mounted inside cabinet left wall at `Vector3(-4.56, 0.34, -4.58)`, `PawUse` + collision trigger (`impulse > 0.15`).

### Order of Events
1. **Trigger (0 s):** Either `Director.SPECIAL[&"plumber"]` fires (`9:30–11:00`, sets `director.can[&"plumber"] = true`) OR `60 s` after any kitchen/bath `flood` (`Bus.mischief(&"flood")`, once per day). Doorbell rings (`doorbell`, `Vector3(1.4, 1.8, 4.9)`).
2. **Arrival (0–18 s):** Robin runs `plumber_greet` (`HumanMind.REACT`, 22 s cap): opens `front`, greets **Pat the Plumber** (`VisitorBody`: navy overalls, reflective high-vis yellow vest, flat cap, `Voice` `{base: 112.0, size: 1.08}`), walks Pat to kitchen arch (`(-2.3, 0, -2.5)`), then resumes `MindDay`. If Robin is busy/asleep after 15 s, Pat enters directly (`"Door was unlocked!"`).
3. **Under the Sink (18–150 s):** Pat sets down `ToolBox`, swings `SinkLeft` and `SinkRight` open (`Leaf.open_to(1.0)`), adds temporary `0.6 × 1.1 m` floor blocker to `Human.learn_house()`, lies supine, and slides into `UNDER`. Clanking wrench audio (`metal_clank` every `4–7 s`) + muffled humming.
4. **Interactive Comedy Loops (any order, repeatable while in `UNDER`):**
   - **A. Sit on the Warm Stomach (`Uses.Nest` or landing on chest):** After `0.8 s`, Pat freezes, lifts head `0.09 m` straight into the sink trap—**BONK!** (`bonk` + `metal_clank`). Boots kick `0.15 m`. Trick: `plumber_bonk` `"Plumber's Helper"` **+55**. (`12 s` cooldown.)
   - **B. Blind-Hand Prop Swap:** Every `16 s` (or `2.5 s` after Smokey steals `wrench` via `mouth`), Pat's right hand gropes blindly at `(-3.68, 0.20, -4.18)`: *"Pass me the wrench... no, the ten-millimetre."* Any `Prop` dropped or pushed within `0.28 m` is grabbed (`prop.claim(&"plumber")`) and pulled inside the cabinet for `2.2 s`:
     - *Wrench:* `"Cheers."` (normal clank).
     - *Cucumber / Duck / Sock / Bread / Soap / Slipper:* `1.5 s` dead silence, then `"Wait. Why is my wrench... wet?"` / `"This is a cucumber. I cannot tighten brass with a cucumber."` Hand flings the prop out at `4.2 m/s` (`prop.unclaim`, `prop.touch(&"cat")`, instant `midair_bat` feed!). Trick: `plumber_swap` `"Wrong Tool"` **+70** (`Bus.moment(0.55)`).
   - **C. Red Valve Toboggan (`paw`/`use` on `Valve`):** `0.4 s` hiss, then a pressurized sparkling water jet arcs out of the cabinet (`Spills.pour(&"water", ..., 0.6 L)` + spray grains) for `2.5 s`. Pat yelps, pushes off the pipes, and **slides supine out of the cabinet `1.8 m` across the wet checker tiles** (`z = -4.08 -> -2.28`, `slip_whistle` + `splash`). If Robin is within `1.2 m` of the slide path, Pat's boots sweep Robin into a sit-down pratfall (`Human.slip(&"plumber")`). Trick: `plumber_geyser` `"Hydraulic Assist"` **+110** (`Bus.moment(0.85)`). Pat scrambles up, shuts the valve (`6 s`), and mutters before resuming or packing up.
   - **D. Toolbox Raid:** Swatting the open `ToolBox` tips all 8 rolling brass bolts onto the tile; Robin crossing the kitchen rolls `HumanFall` (`"marble"`/`"ball"`). Batting the `plunger` hard (`> 3 m/s`) sticks it vertically to floor, fridge door, or wall with a crisp `plunger_pop` (`"Plunger Art" +35`).
5. **Departure (at `150 s` or after 2 valve blasts):** Pat collects toolbox (leaving 1 stray `bolt` or `plunger` if hidden by Smokey), shuts `SinkLeft`/`SinkRight`, removes floor blocker (`Human.learn_house()`), walks to `front`, says goodbye, and frees `VisitorBody` (0 ms cost afterwards).

### Words of Robin & Pat
- **Robin:** `"The sink is just... weeping."` · `"Ignore the cat. They think they own the pipes."` · `"SMOKEY! Get off his CHEST!"` · `"I am so sorry. That is my slipper."` · `"Are you—are you BOTH on the floor?"`
- **Pat:** `"Right. Let's have a look."` · `"OW! Pipe! Who's on my ribs?!"` · `"Hand me the wrench, love."` · `"Why is this wrench squeaking?"` · `"COLD! VALVE! WHO TOUCHED THE VALVE?!"` · `"Lovely cat. Never calling me back, are you?"`

### Sounds, Camera & Points
- **New synth sounds (in `R4-0` `make_nonsense.gd`):** `metal_clank`, `valve_hiss`, `plunger_pop`, `toolbox_rattle`. Reuses `doorbell`, `bonk`, `slip_whistle`, `splash`, `squeak`.
- **Camera:** Standard cat camera; when `plumber_geyser` fires, `Bus.moment(0.85)` triggers `SlowTime` and `ReplayTape` bookmarks the toboggan slide; during chest-nest, camera pulls `0.25 m` wider so both Smokey and the bumping head under the sink stay framed.
- **Points:** `plumber_bonk` 55, `plumber_swap` 70, `plumber_geyser` 110, `plunger` 35, `bolts_slip` 70 (via `Human.slip`).

### Interruption, Saving & Failure Rules
- **`Bus.spells_end(why)` (`title`, `bath_day`, `vet`, `quit`):** Immediately releases any `claimed` prop (`prop.unclaim(&"plumber")`), stops water jet, removes `HumanMap` blocker, snaps Pat out and frees `VisitorBody`. On `paused` or `sleep`: Pat pauses in place (or finishes cleanly if sleep jumps the clock > `0.4 hr`).
- **Save/Load mid-visit:** Keeper `"visitors"` saves only `{"plumber_day": day, "visited": true}`. Loading mid-visit starts clean with Pat already gone and sink doors closed—never saves half-way supine state.
- **Broken off mid-arrival:** If Robin is interrupted during `plumber_greet`, Pat still completes arrival to kitchen on a `12 s` fallback timer; never soft-locks `front_door`.

---

## 4. Work Packages (4 Claude Agents Side by Side)

### Build FIRST — One Agent Alone (`R4-0`, ~2.5 hrs)
Must merge before Agents 1–4 start so nobody touches another agent's file:
- **Film-sheet fixes:** [cat_camera.gd](game/src/cat/cat_camera.gd), [charm_paper.gd](game/src/goat/charms/charm_paper.gd), [shock_ring.gd](game/src/goat/charms/shock_ring.gd), `shaders/goat/shock.gdshader`, [red_dot.gd](game/src/goat/charms/red_dot.gd), [charm_scenes.gd](game/src/goat/charms/charm_scenes.gd), [hud.gd](game/src/ui/hud.gd), [run_strip.gd](game/src/ui/run_strip.gd), [cloth_trick.gd](game/src/goat/toys/cloth_trick.gd), [toaster.gd](game/src/goat/toys/toaster.gd), [sled.gd](game/src/goat/toys/sled.gd), [soap.gd](game/src/goat/toys/soap.gd), [talking_can.gd](game/src/goat/secrets/talking_can.gd).
- **Shared Round-4 hooks:** `src/human/visitor_body.gd` *(new pooled second-human renderer/rig using cached `HumanMake` meshes + tint/fur-patch uniform + `MoverLamps` slot)*; `PropKinds.register()` & `PropLooks.register()` in `src/props/prop_kinds.gd` & `prop_looks.gd` (eliminates prop-file collisions!); `World.cam_override` hook in `cat_camera.gd`; all Round-4 synth sound entries in `src/audio/names.gd` + `make_nonsense.gd`; register `["gadgets", "visitors", "porch", "replay", "eve"]` in [boot.gd](game/src/goat/boot.gd).

### Parallel Wave 4A — Four Agents Side by Side (Zero File Overlap, 2.5–3 hrs each)

| Agent | Features | Exclusive File Ownership |
|---|---|---|
| **R4-1** | **#1 Paper Bag Missile** (auto first 5 min), **#2 Sticky-Paw Tape**, **#4 Toilet Geyser** | `src/goat/gadgets/` *(new: `boot.gd`, `paper_bag.gd`, `sticky_paw.gd`, `toilet_geyser.gd`)*, [bath_fixtures.gd](game/src/house/furniture/bath_fixtures.gd), `tests/t_gadgets.gd` |
| **R4-2** | **#5 Plumber Under the Sink** (full spec), **#12 Dec 24 Wrapping & Chimney Boots** | `src/goat/visitors/` *(new: `boot.gd`, `plumber.gd`)*, `src/goat/eve/` *(new: `boot.gd`, `dec24.gd`)*, [living_fire.gd](game/src/house/furniture/living_fire.gd), `tests/t_plumber.gd`, `tests/t_eve.gd` |
| **R4-3** | **#8 Back Porch & Snowball Crime Wave**, **#10 Thief Magpie** | `src/goat/porch/` *(new: `boot.gd`, `porch_snow.gd`, `snowball.gd`, `magpie.gd`)*, [openings.gd](game/src/house/openings.gd), [garden.gd](game/src/house/garden.gd), `tests/t_porch.gd` |
| **R4-4** | **#9 Crime-Scene Tape (TV Replay & Polaroids)**, **#6 Video Call Hijack** | `src/goat/replay/` *(new: `boot.gd`, `replay_tape.gd`, `video_call.gd`)*, [television.gd](game/src/props/set/television.gd), `src/props/set/typing_cat.gd`, `shaders/props/set_tv.gdshader`, `shaders/props/set_screen.gdshader`, [pages.gd](game/src/ui/pages.gd), `tests/t_replay.gd` |

*Optional Wave 4B (3 parallel agents, ~2 hrs each, zero overlap):* **#3 Cat Scan Printer** (`src/goat/gadgets/cat_scan.gd`), **#7 Giant Yoga Ball** (`src/goat/toys/yoga_ball.gd`), and **#11 Guest Alex** (`src/goat/visitors/guest.gd`).

---

## 5. What Not to Do

1. **Do not open the whole snowy neighbourhood beyond the porch rail.** [garden.gd](game/src/house/garden.gd#L58) has no walking collision and low-poly sightline props; free outdoor roaming breaks `VisibleRooms`, `RoomShadows`, and leaves Smokey alone in empty snow without Robin as the audience.
2. **Do not record video or run a continuous second `SubViewport` for replays.** On an i7-2600K at 1440p, a second viewport doubles draw calls (> 3,000) and breaks the 0 ms idle budget. Scrub the 6-second transform ring in the live scene instead.
3. **Do not give visitors a second full `HumanMind` / `HumanTrip` A* pathfinder.** A second nav grid + full 70-bone dynamic shadow caster blows the 5 ms CPU cap and causes two-human doorway deadlocks. Script visitors along fixed room anchors using pooled `VisitorBody`.
4. **Do not build a cartoon Santa walking around the living room.** A procedural Santa face in a photorealistic house looks like programmer art. Two snow-dusted black boots dangling in the brick firebox plus a muffled `"HO—WHOA!"` is realistic and ten times funnier.
5. **Do not add fire hazards, stove burns, electric shocks, or bird injury.** Slapstick thrives on cold water, soot, snow, feathers, and wounded dignity—never pain or cruelty.
6. **Do not add a single new keybinding.** [controls.gd](game/src/core/controls.gd) already fills two full columns of `Pages.KEYS`. Every new gag must fire from existing world actions (`walk in`, `paw`, `mouth`, `use`, `meow`, `flop`).
