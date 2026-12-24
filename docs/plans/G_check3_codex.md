# Codex (GPT-6-Astra) has checked the briefs G10 to G14 against the code, 2026-12-24

For the agents of round three: read your section before you begin. Where it disagrees with your brief, it is right. The four agents P1 to P5 have changed the code since, so line numbers may have moved.

Read-only review. Nothing changed or executed. Paths below are relative to `game/`. I checked HEAD where repairs were incomplete. “Proof” names an existing test pattern, not a passing test of these new features.

## G10

**1. Under the door**

- **Uses:** `Door.pose_at()` in `src/house/door.gd:126`; movement in `src/cat/cat_ground.gd:99`; camera collision checks in `src/cat/cat_camera.gd:225`.
- **Wrong:** The gap is **8 mm**, not 4 cm (`door.gd:10`). The crouched cat is **155 mm** (`src/cat/cat.gd:18`). A collision exception does not disable ground probes (`cat_ground.gd:565`), burial rescue (`cat.gd:450`), or the door’s geometric cat push (`door.gd:195`). The existing shower reaction requires an opened door (`src/human/mind_day.gd:193`). “One line” is insufficient.
- **Trap:** Use a dedicated squeeze movement state with validated endpoints and reversible progress. Suspend those three mechanisms only for its selected leaf. Pin both rooms visible during passage: `src/house/visible_rooms.gd:62` treats the shut door as opaque. Use a brief camera occlusion cover during the wall crossing. The sofa already has 172 mm clearance (`src/house/furniture/living_sofa.gd:14`); leave it alone.
- **Proof:** `tests/t_gym.gd:228` for tight passages; `tests/t_stunt.gd:524` for camera clearance. Hold halfway longer than the rescue timeout.

**2. One paw**

- **Uses:** `CatPaw.swatted` and `swat()` in `src/cat/cat_paw.gd:8,81`; tissue and sock grips in `src/cat/cat_grips.gd:308,336`; `bare_0/bare_1` metadata at `cat_grips.gd:404`.
- **Wrong:** Ordinary paw selection excludes the far side of walls (`cat_paw.gd:151,176`). Paper is a `PaperRoll` grip with a growing trail, not a loose paper prop. Robin’s worn sock is a human grip.
- **Trap:** Give this action a short query starting beyond the selected leaf. Never relax ordinary paw or mouth visibility globally. Move loose props through a controlled passage; retain the existing grip/trail logic for paper and worn socks.
- **Proof:** `tests/t_bite.gd:555,611` checks sock removal and paper consumption. Add assertions that unrelated walls still block grabbing.

**3. Door service**

- **Uses:** `HumanMind.add_scene()`/`want()` in `src/human/mind.gd:142,158`; door approach and timeout cleanup in `src/human/mind_acts.gd:551,613`; `Door.open_to()` at `src/house/door.gd:136`.
- **Wrong:** “Anywhere” cannot mean immediately during every higher-priority scene. `want()` has a default five-second expiry. A shoe does not mechanically prop this scripted door: its movement only handles the cat explicitly (`door.gd:162,195`). Six stages have only four specified rewards.
- **Trap:** Register a separate, cancellable service scene. Route to a reachable side. Hold the door through an explicit owned request; the shoe is its visible explanation. Proposed rewards: 20, 30, 45, then 70 for stages four through six.
- **Proof:** `tests/t_goat.gd:125` interrupts registered scenes; `tests/t_human_way.gd:261` traverses doors from both sides.

## G11

**1. The can**

- **Uses:** `Cat.teleport()` in `src/cat/cat.gd:155`; `Cat.holding` at `cat.gd:47`; `Props.follow_room()` in `src/props/props.gd:55`; `can_open` sound at `src/audio/names.gd:184`.
- **Wrong:** There is no `can_open` gameplay signal (`src/core/bus.gd:7`). Cooking never plays it (`src/human/mind_day.gd:285`). The existing tin is on the utility shelf (`src/house/furniture/utility_things.gd:33`), not necessarily a counter. `CatMouth.holding` is wrong. Gemini’s `Grains.burst(&"fluff")` lacks required arguments (`src/props/grains.gd:39`).
- **Trap:** Add one explicit can event, shared by cooking and tin impacts. Validate nearby standing space before accepting it. Release the vehicle through its `get_off(cat)` callback before teleporting (`src/cat/cat_stunt.gd:370`). Move carried and attached props and update room ownership immediately: static fur normally refreshes rooms only every twentieth tick (`src/goat/charms/static_fur.gd:140`). Consume the jump buffer.
- **Proof:** `tests/t_charms.gd:361` checks attachments; `tests/t_stunt.gd:499,524` covers rides/camera; `tests/t_run.gd:138` checks combo grace.

**2. Three in the morning**

- **Uses:** `cat_hour` in `src/sim/director.gd:9`; existing keyed `HouseLight.mood()` in `src/house/light.gd:272`; `Cat.stepped` at `src/cat/cat.gd:7`; `Bus.prop_fell` at `src/core/bus.gd:12`.
- **Wrong:** The requested light function already exists. `cat_hour` lasts one game hour, not 180 seconds. The wall clock is fixed geometry (`src/house/furniture/living_clock.gd:2`); loose alarm hands are baked at fixed angles (`src/props/shapes_living.gd:81`). Editing only `living_clock.gd` cannot change all clocks. Zoomies last 15 seconds and reject restart while active (`cat.gd:247`). `clumsy = 0.9` does not double puddle slips (`src/human/human_fall.gd:344`).
- **Trap:** Own a separate 180-second effect timer. Cache shelf support surfaces and outward directions; a radius alone also catches floor props and things through walls. Tag each nudged prop and reward its actual fall once. Define the 12-second refresh behaviour explicitly.
- **Proof:** `tests/t_goat.gd:559` checks mood composition without clock changes; `tests/t_shadows.gd:20` measures shadow draws.

## G12

**1. Second body**

- **Uses:** Body construction in `src/cat/cat_body.gd:68`; motion inputs in `src/cat/cat_motion.gd:24`; snow height in `src/house/garden.gd:51`.
- **Wrong:** Fur geometry is built with 32 layers (`src/cat/cat_body_make.gd:7,25`). Changing the shader uniform to eight does not remove geometry. `CatMotion` requires a `Cat`, not a generic path node. Hiding the body does not stop its scripts (`cat_body.gd:123`, `cat_motion.gd:118`). Garden snow is a generated surface, not a walking collision floor (`garden.gd:58`). The graphics target is unproved.
- **Trap:** Build one reusable NPC body/controller adapter. Separate eight-layer cache keys; keep the player’s 32-layer mesh. Disable body, motion and hearing callbacks offscreen: `src/cat/cat_motion_face.gd:60` otherwise hears every player meow.
- **Proof:** `tests/t_motion.gd:332` drives poses; `tests/t_shadows.gd:20` supplies rendering measurements. Add a player-plus-rival comparison.

**2. Duel**

- **Uses:** Window records in `src/house/plan.gd:52`; glass colliders in `src/house/openings.gd:45`; stalk targeting in `src/cat/cat_acts.gd:162`.
- **Wrong:** There are eight windows, not a predefined five. Gemini’s `porch` is a slider (`plan.gd:51`). Bathroom glass is frosted (`openings.gd:25`). Outer ledges and snow are mesh pieces, not movable bodies (`openings.gd:37`). Ordinary paw targeting does not select this glass.
- **Trap:** Choose five named clear windows and test both sides. Drive the rival’s outside jumps analytically to ledge anchors. Use a dedicated glass gesture and a transient snow effect. Do not attempt to detach the baked snow mesh.
- **Proof:** `tests/t_gym.gd:171` tests jump destinations and settled height. Apply it to the actual five indoor approaches, including radiator obstacles.

**3. Choir**

- **Uses:** Existing yowl entry in `src/audio/names.gd:66`; neighbour-window material in `src/house/garden.gd:285`; queued audio work in `src/audio/music.gd:83`.
- **Wrong:** Neighbour windows are merged geometry sharing one material, not individually switchable lamps (`garden.gd:288`). `_evening()` overwrites their light setting (`garden.gd:358`). Three meows already summon the duel before the fourth can request the choir.
- **Trap:** Give four-meow choir recognition precedence within the six-second window. Add a temporary window-emission override that composes with the current hour. Bound concurrent voices and queued audio work; do not rebuild audio or geometry per meow.
- **Proof:** `tests/t_sound.gd:173` stresses sound alongside speech; `tests/t_goat.gd:480` demonstrates interrupted-effect cleanup.

## G13

**1. Nine lives**

- **Uses:** Impact signal in `src/cat/cat_flop.gd:184`; airborne landing handling in `src/cat/cat_stunt.gd:71`; teleport in `src/cat/cat.gd:155`.
- **Wrong:** A head-first landing is not a named event; landing code distinguishes clean versus rotated landings. Removing glasses does not disable sight (`src/human/human.gd:518,534`). Forty-second cooldown plus copies lasting “some seconds” normally prevents two copies coexisting. Combo grace is only 2.6 seconds (`src/goat/tricks/run.gd:18`).
- **Trap:** Keep `World.cat` and its existing references. Leave a visual copy behind; move the real player. Transfer control promptly and emit `life` at transfer. Add a real keyed blindness condition to sight checks. Do not simulate blindness with sleep.
- **Proof:** `tests/t_stunt.gd:112` checks limp recovery; `tests/t_run.gd:138` checks combo timing. Force overlapping copies through the test harness to exercise the cap.

**2. Greebles**

- **Uses:** Keyed pupil and speed changes in `src/cat/cat.gd:215,226`; pounce aim in `src/cat/cat_acts.gd:182`; `sense` input in `src/ui/scents.gd:38`.
- **Wrong:** Gemini names `senses`; the action is `sense`. Scents rebuilds and clears its markers (`scents.gd:57,62`). Invisible greebles have no body for ordinary prey selection (`cat_acts.gd:194`). Switching every lamp conflicts with darkness ownership and power cuts (`src/goat/secrets/secrets.gd:56`).
- **Trap:** Store fifteen positions, not fifteen full actors. Resolve catches from the pounce path and distance. Give visible dust an owned overlay. Add a temporary lamp request with darkness/power-cut precedence; never restore an old snapshot blindly.
- **Proof:** `tests/t_goat.gd:480,559` covers cleanup and overlapping effects; extend it with interrupted speed boosts and competing lamp requests.

**3. Mirror**

- **Uses:** `BathParts.BASIN` and `COUNTER` in `src/house/furniture/bath_parts.gd:6,14`; mirror geometry in `src/house/furniture/bath_basin.gd:81`; save keepers in `src/sim/sim.gd:20`.
- **Wrong:** The mirror is a smooth metal box using house reflections, not an existing viewport quad (`bath_basin.gd:86`). Height ≥0.84 alone also matches unrelated elevated locations. “When G12 is done” conflicts with simultaneous starts.
- **Trap:** Test basin-local bounds and viewing direction. Cover the mirror face with a temporary viewport surface using an isolated world and minimal bathroom backdrop. Record poses in a short ring buffer for the delay. Persist the consumed flag when the gag starts; interruptions must not replay it.
- **Proof:** `tests/t_charms.gd:732` demonstrates JSON round-trip and new-life reset; `tests/t_exit.gd:5` checks resource teardown.

## G14

**1. Rubbing**

- **Uses:** Custom action/pose support in `src/cat/cat_acts.gd:217`; rub pose in `src/cat/cat_motion.gd:20`; deep purr entry in `src/audio/names.gd:52`.
- **Wrong:** Groom starts on press, before 0.8 seconds (`src/cat/cat.gd:297`). It immediately emits a groom action (`cat_acts.gd:130`), which banks the run (`src/goat/tricks/run.gd:53`). `Prop.claim()` means physical possession, not ownership decoration (`src/props/prop.gd:151`).
- **Trap:** Delay ordinary grooming while a nearby rub candidate exists. Start a distinct `rub` action. Store deeds under stable logical object IDs; compound furniture has several colliders, and a moved chair must keep its identity.
- **Proof:** `tests/t_motion.gd:326` supplies a custom pose target; `tests/t_run.gd:161` proves why emitting `groom` is wrong here.

**2. The law**

- **Uses:** Station handling in `src/human/human.gd:181`; floor pose in `src/human/human_motion_falls.gd:79`; daily actions in `src/human/mind_day.gd:135,218,235,323,441,460`.
- **Wrong:** There is no single seating question. Eating, work, meetings, reading, television and sleep have separate paths. Lowering a seated station to the floor retains chair animation (`human.gd:329`). Sleep later changes its pose again.
- **Trap:** Centralize station policy and fallback execution. Use actual floor posture for work, standing for meals, and a fixed bed-edge pose. Every successful fallback must mark the daily row reached, as `MindScene.use()` does (`src/human/mind_scene.gd:82`).
- **Proof:** `tests/t_mind.gd:87` checks daily destinations, but its default interval is only morning. Extend through a complete day and midnight.

**3. Staff**

- **Uses:** Tiptoe routing in `src/human/mind_scene.gd:75`; treat scene in `src/human/mind_acts.gd:331`; glass-break signal in `src/core/bus.gd:13`.
- **Wrong:** A default scene cannot last four minutes: its limit is 75 seconds (`mind_scene.gd:20`). Five named possessions need logical IDs, not five arbitrary colliders.
- **Trap:** Keep staff status in a 240-second effect controller. Use short, interruptible reactions and a walking-policy override. Delegate door holding to G10. Check `s.over` after waits before changing props, doors or clothing.
- **Proof:** `tests/t_goat.gd:125` tests scene interruption and removal; `tests/t_mind.gd:87` checks that normal daily work resumes.

## Collisions

These are proposed contracts, not existing APIs.

- **Boot:** G10 owns `src/goat/boot.gd`. Add all five folders to `PARTS`; it currently lists only four old packages (`:7`). New folders are not automatically discovered.
- **Input and movement:** G10 owns shared changes to `cat.gd`, `cat_ground.gd`, `cat_camera.gd` and door-paw interception. Provide ordered input callbacks returning “consumed.” Priority: active transition, can warp, contextual wall/window/door action, ordinary input. G14 supplies grooming handling; other packages register callbacks.
- **Body:** G12 owns `cat_body*`, NPC motion adaptations and `mover_lamps.gd`. Publish body creation, pose-copy and activation interfaces first. G13 uses these; it must not fork body code. Duplicate `SEE_CAT` registrations overwrite each other’s light masks (`src/house/mover_lamps.gd:92`).
- **Robin:** G14 owns `mind_day.gd`, including G11’s cooking-event call. Other reactions use uniquely named `HumanMind.add_scene()` entries. G13 owns the narrow blindness hook in `human.gd`.
- **Lighting and saves:** G11 owns shared light arbitration and any save notification added to `sim.gd`. G13 requests lamp overrides through it. G12 alone owns garden emission.
- **UI and targeting:** Keep G13/G14 overlays in their package folders. G14 owns any necessary `cat_acts.gd` extension; G13 supplies an optional target callback.
- **Doors:** G10 owns hold/release requests. G11 creaks and G14 staff request them; neither writes `_goal` or restores `locked` independently.

## Speed

No timings were measured. These five threshold risks are **(guess)**:

1. **First extra cat: >50 ms frame.** `cat_body_make.gd:44,64` waits for workers and may bake missing data. Prebuild/cache and warm behind loading; pool copies.
2. **Several furry cats plus mirror: >50 ms frame.** Full coats, shadows and another viewport multiply work. Use actual eight-layer geometry, bounded viewport resolution and isolated contents. Measure with `tests/t_shadows.gd:20`.
3. **All lamps plus extra movers: >1 ms script.** `mover_lamps.gd:64,100` scans lamps and casts visibility rays. Skip inactive movers, stagger work, and avoid new shadow lights.
4. **Shelf/greeble searches: >1 ms script.** `Props.near()` scans and sorts (`src/props/props.gd:69`). Cache local candidates; stagger fifteen agents instead of scanning the house per frame.
5. **Repeated Robin routing: >1 ms script.** `src/human/human_trip.gd:20` already permits 1500 μs per search slice. Choose reachable fallback anchors once; avoid repeated replanning.

Use `tests/t_stutter.gd:160,214` for frame/script attribution. Its final threshold is 100 ms (`:257`); that does not prove a 50 ms requirement.

## Saving, leaving, time

- Saving explicitly does **not** emit `spells_end` (`src/core/bus.gd:55`; `tests/t_goat.gd:487`). G11 needs its own save cleanup notification. Do not change this globally and silently cancel charms.
- Title, pause, sleep, carrying, bath/vet and quit already end effects (`src/core/spells.gd:14`; `src/cat/cat.gd:416`). Cleanup must tolerate repeated calls. Ordinary special events are not all covered.
- G10 must finish or reverse a half-squeeze before restoring collisions. G11 releases its mood, clock faces and door requests. G12 stops choir/duel control. G13 frees copies/viewport and clears blindness/speed. G14 clears staff overrides.
- Restore **current** scheduled clothing through `src/human/mind.gd:336`, and current lighting rules—not snapshots from before a clock advance.
- Midnight and morning differ. Clear deeds and daily duel rewards on `Bus.morning`, at 06:30 (`src/core/bus.gd:31`; `tests/t_goat.gd:508`). Keep them across midnight.
- Save primitive IDs, daily reward records and mirror consumption through keepers. Physical prop transforms are not generally saved (`src/sim/sim.gd:111`). Discard stale object IDs safely.
- Use gameplay elapsed time consistently. Test slow motion and clock jumps; do not change `Clock.hour` to implement pretend night.

## Cut list

Drop in this order:

1. G13 mirror: expensive rendering, one use.
2. G12 choir: audio, windows and another Robin scene.
3. G12 optional tracks, ear-notch detail and falling snow.
4. G13 greebles: substantial targeting and presentation work.
5. G14 staff extras: retain rubbing and basic seat responses.
6. G10 paper/sock extraction and optional refrigerator passage.
7. G12 five-window race: retain a single-window rival encounter.
8. G13 nine lives if the shared body is late.

Build **G11** first. The can warp gives players a reusable way to connect traps and combos across rooms. The gallop adds repeatable destruction while reusing existing props, footsteps and light moods.