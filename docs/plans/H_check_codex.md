# Codex (GPT-6-Astra) has checked the briefs H2 and H5 to H9 against the code, 2026-12-24, 15:25

For the agents of round four: read your section before you begin. Where it disagrees with your brief, it is right. Others change the code at this moment, so line numbers may have moved.

Paths are relative to `game/`. This is a read-only review; I ran no tests. HEAD advanced during review to `ff81592`. H1’s visitor code remains provisional. Proposed interfaces below are recommendations, not existing APIs.

## H6

**1. Door and porch**

- **Uses:** `Leaf.slide/open` in `src/house/furniture/leaf.gd:59,109`; `Human.open` in `src/human/human.gd:671`.
- **Wrong:** `Slider_porch` is merged geometry, with a full-width static collider (`src/house/openings.gd:136,160`). Glass is merged by parent (`:92`). Garden snow and fences have no collision (`src/house/garden.gd:58,75`). The handle is about one metre high (`openings.gd:157`), beyond a floor-standing bite.
- **Trap:** Split the moving sash, glass, handle and collider together. Give its glass a separate merge parent and a reachable grip. Build a bounded collision deck. Replace indoor-only recovery with an indoor-or-porch predicate in `src/props/props.gd:139` **and** `src/goat/toys/toy_body.gd:247`; fix `Props.room_of:46` too. Add a porch visibility connection: sliders are excluded, and outside currently reveals every room (`src/house/visible_rooms.gd:24,85`). Keep the sun’s 22 m range and room shadow masks (`src/house/light.gd:73`; `room_shadows.gd:264`); gate extra porch casters, not the whole lighting system. Use a scripted sill step: Robin’s map ends at `Plan.BOUNDS`. Zero idle script work fits; visible scenery cannot cost literally nothing.
- **Proof:** `tests/t_bite.gd:267` tests real handle pulling; `tests/t_props.gd:474` tests lost-object recovery.

**2. Snow**

- **Uses:** `Garden.height` (`src/house/garden.gd:51`), `CatMotion.paw_target` (`src/cat/cat_motion.gd:31`), bounded footprints (`src/props/prints.gd:5,50`).
- **Wrong:** Neither ground traction table contains snow (`src/cat/cat_ground.gd:22,26`). Prints detect dirt through `Spills.at_paw`, not snow; their fixed drawing bounds exclude much of the porch (`prints.gd:33,51`).
- **Trap:** Keep collision under the visual snow. Use capped trench strips and visual body lowering; do not push the cat collider through the floor. Add snow loading to footprints explicitly. Coordinate paw shaking with H3’s label animation.
- **Proof:** `tests/t_props.gd:474` covers puddles; `tests/t_stunt.gd:524` supplies camera assertions. Neither proves snow burial.

**3. Snowball**

- **Uses:** `Cat.flop/ride` (`src/cat/cat.gd:196,200`), `Prop.claim/unclaim` (`src/props/prop.gd:151,162`), `HumanFall.slip` (`src/human/human_fall.gd:149`).
- **Wrong:** Specify **diameter**, not radius, for 0.75 m. Inner openings are 0.85 m (`src/house/plan.gd:45`); Gemini’s 0.55 m slider opening cannot pass that ball. The existing limp collider is a thin capsule (`src/cat/cat_flop.gd:47`).
- **Trap:** A bigger mesh alone still collides like a thin cat. Use one sphere body with a rider adapter, disabling the competing limp body. Claim only eligible props; cap attachments. Score measured travel, excluding teleports and recovery.
- **Proof:** `tests/t_stunt.gd:499` tests moving riders; `tests/t_charms.gd:369` tests attachment ownership and release.

**4. Other outdoor toys**

- **Uses:** Sled drag in `src/goat/toys/sled.gd:378`; thunder tests exercise real impulses (`tests/t_charms.gd:307`).
- **Wrong:** Snow currently receives ordinary hard-floor sled drag. `slip()` can refuse a seated human, a recent fall, or a fall near a doorway (`src/human/human_fall.gd:85`).
- **Trap:** Halve coasting deceleration for snow; doubling speed does not mean twice the distance. Make the roof heap one bounded event. Detachable carrot, head and icicles need separate objects before mesh merging.
- **Proof:** `tests/t_toys2.gd:943` supplies the sled driving pattern; `tests/t_charms.gd:307` supplies thunder activation.

**5. Magpie**

- **Uses:** Collision-aware flight in `src/sim/fly.gd:55`; prop ownership in `src/props/prop.gd:151`.
- **Wrong:** Reusing `Fly` unchanged violates “never hurt”: it is eaten and freed (`src/sim/fly.gd:72`).
- **Trap:** Use fixed perches, short checked flights and one carried object. Give it an escape path before accepting theft. Do not build general bird navigation.
- **Proof:** `tests/t_charms.gd:369` covers carried-object restoration. No existing test proves bird behaviour.

## H7

**1. Cameras**

- **Uses:** Exact signal signatures are in `src/core/bus.gd:44,48,53`; movable objects start at `Props.make` (`src/props/props.gd:25`).
- **Wrong:** The introduction says two cameras; part 1 places three. Triggered capture cannot show the preceding accident without pre-recording. Ten frames at 4 Hz span 2.25 seconds between first and last.
- **Trap:** Decide whether these are aftermath clips or buffered clips. Render one extra view only when due. Main-camera room hiding otherwise removes scenery from the recording (`src/house/visible_rooms.gd:67`). Temporarily include both views’ rooms; do not globally disable culling.
- **Proof:** `tests/t_toys2.gd:972` demonstrates timed capture alongside real actions.

**2. Television and evidence**

- **Uses:** `Television.switch` (`src/props/set/television.gd:64`); `Mischief.happened/reward` (`src/sim/mischief.gd:41,137`).
- **Wrong:** TV switches on at 19:27; sofa watching starts at 19:45 (`src/human/mind_day.gd:36`). Destroying a camera cannot erase earlier recordings automatically. `t_set --only=tv` is not a test part.
- **Trap:** Preserve a crime ID, original witness status and awarded amount before aggregation; `judged` discards identity (`mischief.gd:132`). Credit evidence once without emitting the crime again. Add a TV channel and interaction; do not replace remote or bird behaviour.
- **Proof:** `tests/t_set.gd:418` is `machines`; `tests/t_run.gd:176` covers crime scoring.

**3. Diary**

- **Uses:** `Pages.diary` (`src/ui/pages.gd:280`); save extensions through `Sim.keepers` (`src/sim/sim.gd:20,118`).
- **Wrong:** fits.
- **Trap:** Save image filenames and captions, not textures or instance IDs. Keep a bounded manifest; tolerate missing images. Reserve page space instead of drawing over existing diary text. H4 needs the same snapshot service.
- **Proof:** `tests/t_sim.gd:154` tests save recovery; `tests/t_ui.gd:182` checks layout overlap.

**4. Full replay**

- **Uses:** `SlowTime.stop` (`src/goat/tricks/slow.gd:68`); state cleanup in `src/core/spells.gd:15`.
- **Wrong:** **Exact live rewind cannot be guaranteed with this code.** `Props.smash` removes the object from registries, creates shards and frees it after six seconds (`src/props/props.gd:175`); that is neither a replay pool nor seven seconds of history. Pausing releases temporary state. Transforms, bones and velocities omit claims, timers, callbacks and physics contact state.
- **Trap:** **Leave part 4 out.** A 1 mm comparison cannot prove exact restoration. H_PLAN’s visual-copy approach can avoid changing live bodies, but requires separate rendering and explicit pause semantics; it is a different implementation, not exact live rollback.
- **Proof:** `tests/t_bite.gd:509` proves pause releases grips; `tests/t_run.gd:437` proves pause resets slow motion.

## H5

**1. Visitor framework**

- **Uses:** Provisional `Visitor._ready/say` (`src/goat/visitor/visitor.gd:35,64`); scheduler gates (`src/sim/director.gd:19`); external scenes (`src/human/mind.gd:143`).
- **Wrong:** H1 is not yet a finished generic visitor contract. Its body is Santa-specific and `wear()` does nothing (`src/goat/visitor/visitor_body.gd:93`). `Mischief.twice` doubles all awards for the council, not witnessed crimes (`src/sim/mischief.gd:20,130`).
- **Trap:** Finish one reusable extra-actor slot with H1. Enable visitor scheduling before daily selection. Apply witness doubling per crime, without altering the council flag. Never replace `World.human`.
- **Proof:** `tests/t_visitor.gd:12` checks the body only; extend `tests/t_sim.gd:74` for scheduling and scoring.

**2. Plumber**

- **Uses:** Sink leaves (`src/house/furniture/kitchen_cabinets.gd:62`), hands (`src/human/human_hands.gd:131`), prop claims (`src/props/prop.gd:151`).
- **Wrong:** Gemini’s `PropKinds.register()` does not exist (`src/props/prop_kinds.gd:76`). Its three-argument `Spills.pour` is incomplete (`src/props/spills.gd:18`). Generic biting recognises only **Robin’s** held props (`src/cat/cat_grips.gd:82`).
- **Trap:** Give the wrench a visitor-aware transfer grip, or make it stealable while resting beside the hand. Never leave both a hand and a claim controlling it. Use a local lying pose and dedicated warm surface, not a rotated upright collision rig.
- **Proof:** `tests/t_bite.gd:509` covers interrupted ownership; `tests/t_set.gd:366` covers real water interactions.

**3. Alex**

- **Uses:** Warm lap metadata and collider (`src/human/human.gd:97`); `sit` (`:329`); `heaviness` (`src/cat/cat.gd:240`).
- **Wrong:** fits.
- **Trap:** Reserve the armchair against Robin and G14. Release the cat safely before departure. Fur should be a capped material effect, not accumulating meshes. “Forty kilograms” should use effective heaviness, not a literal property-name guess.
- **Proof:** `tests/t_stunt.gd:499` supplies attachment checks; `tests/t_charms.gd:556` covers the heavy charm.

## H8

**1. Printer**

- **Uses:** Printer geometry (`src/house/furniture/office_storage.gd:28`); pose points (`src/cat/cat_motion.gd:108,112`); `Props.make` (`src/props/props.gd:25`).
- **Wrong:** The printer is not built in the assigned `office_things.gd`. Two solid opaque boards cover its top (`office_storage.gd:49`). Paper is absent from Robin’s rolling-hazard list (`src/human/human_fall.gd:14,350`).
- **Trap:** Assign H8 `office_storage.gd`. Split the lid and expose glass before adding scan light. Generate one pose-derived picture per scan and share it across sheets. Add an explicit paper-slip event; ordinary paper will not cause one.
- **Proof:** `tests/t_set.gd:434` demonstrates paw-driven machinery; `tests/t_props.gd:474` demonstrates persistent mess.

**2. Call**

- **Uses:** Keyboard dispatch (`src/props/set/typing_cat.gd:135`), screen shader (`shaders/props/set_screen.gdshader:133`), `Voice.say` (`src/audio/voice.gd:22`), meeting (`src/human/mind_day.gd:249`).
- **Wrong:** `TypingCat.page` is an `OrderShop.Leaflet`, not a general page controller (`typing_cat.gd:15`). Built-in `meeting` cannot be replaced through `add_scene` (`src/human/mind.gd:145`).
- **Trap:** Add explicit call/shop/letter dispatch. Share-screen reads the basket without purchasing. Use six cheap faces and distinct speaker nodes; queue responses. Promotion must count completed qualifying calls, not repeated Join presses.
- **Proof:** `tests/t_set.gd:539` covers laptop closure; `tests/t_secrets.gd:77` covers shop input.

## H9

**1. Ball**

- **Uses:** Rider adapter pattern (`src/goat/toys/swivel_chair.gd:16`); riding (`src/cat/cat_stunt.gd:395`); toy lifecycle (`src/goat/toys/toy_body.gd:147`).
- **Wrong:** `ToyBody` uses support rays and upright suspension (`toy_body.gd:210`), not sphere rolling. Riding copies the complete mount transform (`cat_stunt.gd:428`): a spinning sphere turns the cat underneath.
- **Trap:** Use sphere physics with a separate upright mount. Override suspension, not just the mesh. Existing riding fixes paws; backward running needs a small animation hook. Preserve the ball’s velocity on dismount and sweep fast jet movement.
- **Proof:** `tests/t_stunt.gd:499` tests riders; `tests/t_toys.gd:323` exercises door passage.

**2. Toilet**

- **Uses:** Toilet/lid construction (`src/house/furniture/bath_fixtures.gd:71,89`); `Spills.pour` (`src/props/spills.gd:18`); `Cat.launch` (`src/cat/cat.gd:192`).
- **Wrong:** Lever and water are merged geometry (`bath_fixtures.gd:79,87`). `8.40` means **08:24**, not 08:40 (`src/human/mind_day.gd:12`). Gemini’s 6.2 m/s launch rises only about 1.2 m under normal cat gravity (`src/cat/cat_arc.gd:5`). Toilet paper is a trail, not simply a loose Prop (`src/cat/cat_grips.gd:311`).
- **Trap:** Split lever/water; test catch positions in toilet-local coordinates. Detect Robin’s actual shower activity. Cap spill volume and patches. Choose launch speed from available headroom.
- **Proof:** `tests/t_set.gd:366` and `tests/t_props.gd:474`.

## H2

**1. Measurement**

- **Uses:** Head and paw positions (`src/cat/cat_motion.gd:112,41`); actor visibility (`src/cat/cat_camera.gd:388`).
- **Wrong:** Twelve physics rays cannot measure rendered fur coverage. Every-sixth-frame sampling cannot certify the 0.2-second limit at low frame rates.
- **Trap:** Define visibility precisely. Use test-only depth/object masks for coverage, with continuous elapsed-time tracking. Deliberate snow burial needs an explicit exception, or H6 automatically fails.
- **Proof:** `tests/t_toys2.gd:972`, `tests/t_charms.gd:756`, and camera assertions in `tests/t_stunt.gd:524`.

**2. Camera**

- **Uses:** Input quiet timer (`src/cat/cat_camera.gd:170`), alternate views (`:308`), turn-around logic (`:350`).
- **Wrong:** Current close-range hiding is binary (`:388`). Gemini’s `World.cam_override` is not an existing interface; its larger suggested swings exceed the brief’s 12°.
- **Trap:** Own one framing-request interface. Honour manual input first. Fade per view, including skin and sweater, so H7’s camera does not inherit main-camera invisibility. Some enclosed spaces cannot show both complete actors; choose the opening view before increasing distance.
- **Proof:** `tests/t_stunt.gd:524` checks roll, framing and obstruction.

**3. Papers**

- **Uses:** Sticker queue (`src/ui/hud.gd:117`), wish notices (`:281`), strip layout (`src/ui/run_strip.gd:114`), charm card (`src/goat/charms/charm_paper.gd:25`).
- **Wrong:** fits. However, `_fit()` already runs; missing layout calculation is not the strip bug.
- **Trap:** Row targets are calculated before animated positions arrive (`run_strip.gd:140,197`). Make transitions non-overlapping. Rank stickers before retaining two; defer notices until banking. Test projected actor bounds too.
- **Proof:** `tests/t_run.gd:247`; `tests/t_ui.gd:182` checks UI rectangles only.

**4. Effects**

- **Uses:** Current shock shader (`shaders/goat/shock.gdshader:24`), dot shader (`shaders/goat/dot.gdshader:11`), cloth material (`src/goat/toys/cloth_trick.gd:105`).
- **Wrong:** The committed shock already refracts the scene; the dot already has core and halo. Old film sheets are not proof of current defects.
- **Trap:** Capture current noon footage first. Adjust the visible halo’s physical size, not merely its quad. Use view-local cloth fading; do not change dish physics to reveal them.
- **Proof:** `tests/t_charms.gd:756`; `tests/t_toys2.gd:1007` exercises the cloth.

**5. Numbers**

- **Uses:** Sled impacts (`src/goat/toys/sled.gd:391`), toaster launch (`src/goat/toys/toaster.gd:181`), persisted playtime (`src/sim/sim.gd:137,163`).
- **Wrong:** Slipping at 1.1 m/s cannot be unconditional: `HumanFall.can` applies safety limits (`src/human/human_fall.gd:85`). Sled impacts currently call Robin even when another human was hit (`sled.gd:396`).
- **Trap:** Resolve the actual hit actor. Gate both can triggers—meow and falling (`src/goat/secrets/talking_can.gd:127,135`)—using saved `life_seconds < 120`. Verify toaster clearance through flight, not one constant.
- **Proof:** `tests/t_toys2.gd:1029,943`; `tests/t_sim.gd:154`.

## Collisions

Assign these boundaries before work:

- **H2 owns camera, HUD and shared pose hooks.** H3 labels, G10 squeezing, H6 snow and H9 riding submit requests. H3’s new `Cat.driver` is one callable (`src/cat/cat.gd:60`); use exclusive ownership and owner-checked release.
- **H6 owns porch geometry, visibility and recovery changes.** G10 owns internal doors and service logic. Share an opening adapter; never treat `Leaf.amount` as `Door.angle`.
- **H7 owns capture, album and TV APIs.** H4 calls its snapshot API. H8 owns keyboard/screen modes and printer geometry.
- **H4 owns shared crime attribution; H5 supplies witnesses; H7 supplies evidence IDs.** All use one ledger. **G14 owns seating permission**; H5, H7 and H8 consult it. Keep scene names unique; do not overwrite built-ins.
- **H1 owns visitor-body generalisation; H5 owns visits. H3 owns shared prop dispatch edits; H9 owns the plunger implementation.** Other packages supply shapes and rows. One integration owner applies `goat/boot.gd` and `t_chaos.gd` registrations.

## Speed

These are risks, **not measurements**:

1. **H7 capture/readback/PNG writing:** >50 ms frame risk (guess). Stagger captures; encode saved images away from active play.
2. **Porch exposure:** >50 ms GPU risk (guess). Avoid revealing every room or expanding sun shadows; retain bounded casters.
3. **Visitor lighting:** >1 ms script risk (guess). `MoverLamps` already budgets rays (`src/house/mover_lamps.gd:51,100`). Two actors sharing one bit overwrite each other’s lamp masks (`:93`); use grouped selection or a separate bit.
4. **Navigation rebuilds:** >1 ms risk (guess). `Human.learn_house` has a 1500 µs budget (`src/human/human.gd:312`). Rebuild once on arrival/departure, not while limbs move.
5. **Snow, paper and water accumulation:** >1 ms script risk (guess). Bound bodies, attachments, trench vertices and puddles. `Spills` performs multiple raycasts per pour (`src/props/spills.gd:35`). Batch water events.

Measure on the owner’s GTX 1080 and Sandy Bridge CPU.

## Saving, leaving, time

- `Sim._pack` saves registered data, not world physics (`src/sim/sim.gd:111`). Persist promotion, photographs, fridge copy, visited-day flags and evidence credit IDs. Recreate decorations; finish transient rides and visits safely.
- Pause/title/sleep can end spells. Cleanup must release claims, grips, riders, camera requests and sound loops exactly once. Guard delayed callbacks against an expired session.
- Sleep advances the clock (`tests/t_sim.gd:138`). Use crossed deadlines and active scenes, never exact-hour equality.
- Scoring resets at bedtime (`src/sim/sim.gd:198`); midnight and morning are separate signals (`src/core/bus.gd:31,33`). Archive before resetting; tag recordings with their scoring day.
- Use `tests/t_bite.gd:509`, `tests/t_run.gd:518`, `tests/t_sim.gd:154` and `tests/t_exit.gd:5` as interruption patterns.

## Cut list

Drop in this order:

1. H7.4 live rewind.
2. H6.5 magpie.
3. H6.4 roof, snowman and icicles.
4. H9 ball jet, pancake and pumping aftermath; retain ordinary riding.
5. H5.3 Alex.
6. H8 promotion cosmetics and elaborate call backgrounds.
7. H6 elaborate snow gestures and branch interaction; retain trench, melting and snowball.
8. H7 album decoration beyond one saved daily snapshot.

Keep H2 measurement/camera/papers, porch access and recovery, plumber tool swapping, printer copying, basic call reactions, and toilet flushing.