Reviewed the revised briefs, including “Sharper”. Nothing changed; no tests run. Code paths below start at `game/src/`; test paths start at `game/`. **WIP** marks unfinished round-one dependencies. Proof entries identify test patterns, not passing results.

## G5

**1. Bite**

- **Uses:** `cat/cat_mouth.gd:84` mouth position; `props/prop.gd:134` impulse and attribution; `house/furniture/leaf.gd:158` pry; `goat/toys/toy_body.gd:135` wake and shove.
- **Wrong:** Not every target is rigid. Curtains use an area and simulated points; `shove()` does not tear rings (`props/set/curtain.gd:157,239`). `PaperRoll.pull(more)` adds speed, not force, and draws a local heap (`props/set/paper_roll.gd:109,191`). Robin-held props are frozen (`human/human_hands.gd:131`). Robin has no `launch()` API.
- **Trap:** Delay pickup until tap release. Store the attachment in target-local coordinates. Apply force × timestep to physical bodies; use adapters elsewhere. Preserve Robin’s hold and animate their reaction.
- **Proof:** `tests/t_props.gd:295,352`; `tests/t_set.gd:201,319`.

**2. Air paw**

- **Uses:** `cat/cat_paw.gd:183` hit attribution and `swatted`; `cat/cat_motion_acts.gd:440` contact timing.
- **Wrong:** Current selection requires ground and speed below 1.2 (`cat/cat_paw.gd:81`). `Bus.moment` needs `.emit(weight, pos)` (`core/bus.gd:51`). An 8 m/s hit multiplied by three exceeds the plan’s 12 m/s limit.
- **Trap:** Give airborne hits their own physics timer; airborne animation does not run the ordinary swat callback. Apply mass × desired velocity change once. Reset rally count on rest; wall-check assisted aim.
- **Proof:** `tests/t_props.gd:323` counts actual strikes.

**3. Tablecloth**

- **Uses:** `props/props.gd:69` nearby props; `props/set/curtain.gd:228` cloth response.
- **Wrong:** The existing kitchen runner is on the floor (`house/furniture/kitchen_places.gd:345`), not beneath tableware. No head-covering interaction exists.
- **Trap:** Add a separate decorative tabletop sheet. Keep the table collider. Snapshot supported props; move only those on slow pulls. Make the head-covering sequence cancellable. Restore after release, never while someone still holds it.
- **Proof:** `tests/t_set.gd:241`; `tests/t_props.gd:295`.

**4. Bungee**

- **Uses:** `goat/toys/toy_body.gd:135`; `props/prop_kinds.gd:50` yarn ball.
- **Wrong:** Reusing bite unchanged breaks at 0.9 m, before the proposed 4 m stretch. Its 0.2 s activation also precedes the 0.3 s tying gesture.
- **Trap:** Resolve tying before biting. Share the spring calculation, not its state or limits. Keep separate slack, stretch, release and break states; clamp the release speed.
- **Proof:** `tests/t_goat.gd:30`; `tests/t_props.gd:352`.

## G6

**1. Bells**

- **Uses:** `ui/scents.gd:62` marks; `cat/cat_finder.gd:9` reach limits; `core/bus.gd:47` discovery.
- **Wrong:** Cupboard top is 2.13 m; ground catch limit is 2.02 m (`house/furniture/kitchen_cabinets.gd:13`). The tub’s central underside is 0.145 m, below `Cat.FLAT = 0.155` (`house/furniture/bath_fixtures.gd:12`; `cat/cat.gd:17`). `Whereabouts` filters out props above 1.75 m (`sim/whereabouts.gd:74`).
- **Trap:** Keep a dedicated bell registry. Replace one location with the starter shelf; do not add a tenth bell. Put the bath bell near its edge. Parent moving bells to their moving supports.
- **Proof:** `tests/t_cat_house.gd:12`; `tests/t_set.gd:100`. Require key routes without rescue teleports.

**2. Wearing**

- **Uses:** `sim/gifts.gd:173` bone attachments; `ui/pages.gd:107` clothes; `sim/sim.gd:106` keepers.
- **Wrong:** fits.
- **Trap:** Own a separate attachment; `Gifts.dress()` deletes its existing hat attachment. Dispatch a sorted pair of charm IDs to one handler. Give that handler one cooldown and one cleanup path.
- **Proof:** `tests/t_goat.gd:52` JSON round-trip and new-life reset.

**3. Thunder**

- **Uses:** `props/prop.gd:134`; `house/furniture/leaf.gd:158`; `props/set/paper_roll.gd:191`.
- **Wrong:** Ordinary rays omit areas, including curtain interaction areas (`core/world.gd:58`; `props/set/curtain.gd:102`). Locked doors reject shoves (`house/door.gd:146`).
- **Trap:** Query bodies and areas, deduplicate owners, then check walls. Use one discrete paper pull. Route recoil through cat movement; do not overwrite `cat.velocity` from a separate processor. Passing two doors requires opening them.
- **Proof:** `tests/t_use.gd:124`; `tests/t_set.gd:52`.

**4. Static**

- **Uses:** `cat/cat_mouth.gd:125,148` capture/restoration pattern; radiator `warm` metadata at `house/fixtures.gd:38`; `goat/toys/toaster.gd:140`.
- **Wrong:** `body.puff` is rewritten every frame (`cat/cat_motion_face.gd:204`).
- **Trap:** Attach objects to skeleton bones, not merely the cat node. Preserve each object’s layers, freeze state and room membership. Reserve captured objects against bite/catnip. Bound appliance discharge to one visit per appliance.
- **Proof:** `tests/t_props.gd:405`; `tests/t_stunt.gd:55`.

**5. Toast**

- **Uses:** `cat/cat.gd:184` ride; committed `cat/cat_stunt.gd:112` rider following.
- **Wrong:** Ordinary falling rescues a stationary cat after 0.2 s and forces recovery after four seconds (`cat/cat_leap.gd:321,327`), conflicting with eight-second hover.
- **Trap:** Use a swept moving ride carrier. Bare `tick_ride()` teleports without collision checks. Intercept the hover-flop action once, leave hover, then launch; prevent generic flop from consuming it first.
- **Proof:** `tests/t_goat.gd:41` steering, departure and recovery.

**6. Dot**

- **Uses:** `human/mind_scene.gd:89` approach; `human/mind.gd:140` scene request; `core/world.gd:58` ray.
- **Wrong:** Default rays exclude loose vases. `want(...,15)` means queue expiry, not scene duration. Robot following needs a new adapter.
- **Trap:** Include prop layers in the aiming ray. Project pursuit onto Robin’s walkable floor; use hand reach for elevated targets. Give the scene its own deadline and check `s.over` after waits.
- **Proof:** `tests/t_mind.gd:198,242`.

**7. Heavy cat**

- **Uses:** `cat/cat.gd:14` mass; `cat/cat_ground.gd:371` collision push; WIP `cat/cat_flop.gd:30` rigid mass.
- **Wrong:** `cat.mass_scale` does not exist. Ground pushing uses the fixed 4.2 kg constant. Changing rigid mass alone leaves upright pushing unchanged. “Cannot be stopped” conflicts with collision and speed limits.
- **Trap:** Add one effective-mass interface covering ground pushes and flop mass. Use 40 kg as the effective mass, not a multiplier of 40. Restore it on every exit.
- **Proof:** `tests/t_goat.gd:30`; `tests/t_props.gd:203`.

**8. Rubber**

- **Uses:** `cat/cat.gd:62`; WIP `cat/cat_flop.gd:108,123` restitution and contacts.
- **Wrong:** Restitution 0.85 loses speed; it does not implement three accelerating wall hits. The cat remains capped at 11 m/s.
- **Trap:** Count new wall contacts, not contact frames or floor contacts. Apply steering and acceleration once per contact; reset the first-three counter per activation.
- **Proof:** `tests/t_goat.gd:30`; `tests/t_cat_house.gd:40` wild-input recovery pattern.

## G7

**1. Orders**

- **Uses:** `props/set/typing_cat.gd:128`; `human/mind_day.gd:312` delivery scene; `props/props.gd:25`.
- **Wrong:** Keyboard glyphs lack digits (`typing_cat.gd:7`). Overlapping `PawPlaces` registrations lose to the first match (`props/paw_places.gd:46`). Adding `shapes_secrets.gd` alone does nothing: dispatch is explicit (`props/prop_looks.gd:100`).
- **Trap:** Extend the existing keyboard handler. Count separate visits, not four paws. Keep one global order deck; exhausted zones wait until it resets. Save pending delivery and retained duck/trampoline identities. Existing parcel creation is not an order queue.
- **Proof:** `tests/t_set.gd:434`; `tests/t_sim.gd:173,188`.

**2. Chicken**

- **Uses:** Mouth `took/dropped` at `cat/cat_mouth.gd:5`; `cat/cat.gd:131` hiding; `sim/sim.gd:50` needs.
- **Wrong:** Fridge food is fixed geometry (`house/furniture/kitchen_machines.gd:310`). Backward input turns the cat; setting pace to 0.6 is overwritten (`sim/needs.gd:102`). Every second fat spot cannot guarantee a slip: WIP `human/human_fall.gd:13,85` enforces cooldown and exclusions.
- **Trap:** Create a real chicken prop. Use a separate carry-speed factor. Start G2’s chase through `want`, not direct `MindActs.chase`; its implementation is still moving.
- **Proof:** `tests/t_props.gd:339`; `tests/t_mind.gd:242`.

**3. Talking cans**

- **Uses:** `audio/voice.gd:18`; `props/set/television.gd:64`; `house/light.gd:291`; `core/bus.gd:19`.
- **Wrong:** `Voice` has one global mouth envelope (`audio/voice.gd:77`). Cans can interfere with Robin’s lip animation. Heating currently offers radiator `warm` metadata, not temperature control; the record player has no genre argument.
- **Trap:** Own one bounded conversation chain, capped at five messages. Cancel its timers and effects together on STOP. Keep package dialogue locally. Restore lights against current clock policy, not an obsolete snapshot.
- **Proof:** `tests/t_sound.gd:75`; `tests/t_mind.gd:41`.

**4. Catnip**

- **Uses:** `props/props.gd:69`; `props/prop.gd:139`; `core/cfg.gd:10`.
- **Wrong:** `moment` lacks its position argument. Twenty-five seconds exceeds fall recovery. Pupils are rewritten every frame (`cat/cat_motion_face.gd:242`). Cat attribution expires after seven seconds (`props/prop.gd:148`).
- **Trap:** Reuse the swept flight controller. Track owned objects, including ones crossing the arch. Refresh attribution before the final fall. Restore gravity/damping for surviving objects and reserve a two-second warning phase.
- **Proof:** `tests/t_props.gd:203,419`; `tests/t_goat.gd:41`.

**5. Council**

- **Uses:** `sim/gifts.gd:173` crown; `house/light.gd:149` sunrise; `sim/mischief.gd:129,136` awards.
- **Wrong:** There is no universal points multiplier. Multiplying both crime inputs and banked results compounds the bonus.
- **Trap:** Require five distinct props. Double credits once where they enter `today`; leave run inputs unscaled. Preserve prior headwear. Bow requests must respect scene priority; repeated meows must not indefinitely interrupt recovery.
- **Proof:** `tests/t_goat.gd:52`; `tests/t_sim.gd:173`.

## G8

**1. Sound**

- **Uses:** `audio/names.gd:25`; `audio/bank.gd:66`; `audio/sfx.gd:338`; `goat/tricks/run.gd:61`.
- **Wrong:** A maker file does not register names. `Bus.trick` carries no factor. “boing” is not the plan’s `boing_soft`/`boing_big`.
- **Trap:** Register every call-site name. Read the run’s factor. For the 0.35 s silence, control music output gain: `Music.on` requests a musical transition and leaves queued audio (`audio/music.gd:49`). Keep synthesis on the worker.
- **Proof:** `tests/t_sound.gd:41,88,113`; use its documented `--bank`, `--make`, `--tape`, not invented parts.

**2. Rugs**

- **Uses:** `house/furniture/hall_details.gd:26`; `house/furniture/kitchen_cloth.gd:85`; `cat/cat.gd:184`.
- **Wrong:** Both rugs have separate static colliders. Moving only the mesh leaves the floor collision behind. Six/ten metres cannot be guaranteed through intervening walls.
- **Trap:** Move mesh and collision under one owner. Sweep the whole footprint. Make the bunched ramp explicitly launch cats/sleds; changing its appearance alone cannot produce a 1.4 m jump.
- **Proof:** `tests/t_goat.gd:41`; `tests/t_cat_house.gd:12`.

**3. Robot**

- **Uses:** `props/set/robot_vac.gd:191` home; `:393` obstacle checks; `:585` existing ride.
- **Wrong:** It is an animatable body, not force-driven. `shove()` is a bumper reaction, not a button press (`:227`). Existing riding uses `Interact`, not the generic ride controller.
- **Trap:** Adapt that ride path instead of adding a competing one. Sweep at rage speed. Detach and restore the jammed sock before throwing it. Timestamp bumps for the 0.35 s launch window.
- **Proof:** `tests/t_set.gd:148,201`.

**4. Lamps**

- **Uses:** `house/fixtures.gd:77`; `house/plan.gd:80`; ride contract at `cat/cat_stunt.gd:8`.
- **Wrong:** Shades have neither collision nor climb attachment. Shade and light currently share their parent (`house/fixtures.gd:125`).
- **Trap:** Split a moving shade child from the fixed light. Give G6 a bell attachment there. Sweep the rider; return tangent velocity without adding the automatic jump impulse twice. Preserve the 11 m/s cap after the bonus.
- **Proof:** `tests/t_goat.gd:41`; `tests/t_shadows.gd:20`.

**5. Soap**

- **Uses:** `props/prop_kinds.gd:47`; `props/spills.gd:17`; `props/puddle.gd:61`; `cat/cat.gd:60`.
- **Wrong:** Soap restitution is 0.05. Shampoo/detergent lack pouring flags and liquid mappings. `slip("soap")` does not guarantee skating (WIP `human/human_fall.gd:123`).
- **Trap:** Temporarily manage three distinct wall rebounds, then restore material properties. Add the complete bottle-to-puddle path. Request skating but accept refusal. Eight metres requires sustained sliding, not merely setting `slick`.
- **Proof:** `tests/t_props.gd:473`; WIP `tests/t_slapstick.gd:45`.

## Collisions

These are **proposed ownership rules**, not existing APIs:

- **G5 owns shared movement changes** in `cat.gd`, ground, leap, stunt and flop: impulse, carry-speed, effective-mass and wall-contact hooks. G6–G8 call those hooks.
- **G6 owns temporary-effect coordination**, flight control, and face overrides. G7 reuses these for catnip/balloons; G5 rejects reserved props. G8 supplies slick duration through the coordinator.
- **G8 owns robot, fixtures, floor runners and toys boot.** Provide robot rage/follow adapters for G6/G7; G5 follows attachment points. Register G5’s cloth and bungee in `goat/toys/boot.gd:4`.
- **G7 owns `prop_kinds.gd` and `prop_looks.gd`**, including G8’s bottle mappings. G8 owns spill/puddle additions.
- **G6 owns one external-scene dispatcher in `human/mind.gd`.** Other packages register callbacks and call `want`; nobody independently patches scene selection. Keep dialogue in package files.
- **G8 owns audio overrides**, including speaker-specific mouth tracking. G7 requests music effects. G6 owns `pages.gd`; G7 supplies diary hint text. G7 alone adds council scoring after G3 finishes.

## Speed

Threshold risks are unmeasured **(guess)**:

1. **Parcel bursts:** mesh/hull construction and many awake bodies can exceed 50 ms (`props/prop_looks.gd:89`). Cache appearances; stagger creation.
2. **First tree fall:** `props/set/fir_tree.gd:569` performs thousands of possible queries. Precompute incrementally before interaction.
3. **Repeated searches:** `Props.near` scans and sorts everything (`props/props.gd:69`). Cache capped candidates; never repeat it per captured object.
4. **Moving shadows:** newly awake props cast separately; static rug shadows may remain baked (`house/room_shadows.gd:79`). Exclude movable geometry before gathering; keep lights fixed.
5. **Mesh rebuilding/shader first use:** robot smears rebuild surfaces (`props/set/robot_vac.gd:659`). Reuse buffers; warm new effects behind loading.

Measure together using `tests/t_stutter.gd:35`, `--deep --twice --limit=50`. The old prop test allows **3 ms extra**, not this layer’s 1 ms budget.

## Saving, leaving, time

- `sim/sim.gd:99` does not save loose-prop state. Keep discovery, equipped IDs, delivery queue, retained gifts and absolute deadlines in keepers. Never serialize nodes, RIDs or live attachments.
- Autosave occurs every 90 seconds (`sim/sim.gd:153`). Packing must not throw held objects or finish tricks repeatedly. Restore a safe inactive effect state on load.
- Leaving currently quits (`ui/ui.gd:154`). Showing the title keeps the world alive and changes its clock (`ui/title_view.gd:24`). Explicitly cancel temporary effects on state changes.
- Sleep accelerates the clock ×24 (`sim/needs.gd:182`). Define delivery seconds separately from calendar time.
- Midnight emits `day_started`; morning is 06:30 (`core/clock.gd:18`; `sim/director.gd:8`). ToyBody currently resets at midnight (`goat/toys/toy_body.gd:101`). Do morning cleanup on the morning event, with an overdue check after loading.
- Cleanup must release tethers/riders, restore object physics and clothing, stop loops/voice, remove owned light/music overrides, and leave `Engine.time_scale` at one outside play.

## Cut list

Drop first to last:

1. Council: many systems for one rare payoff.
2. Heavy cat: several movement and interaction contracts.
3. Bungee: another attachment lifecycle.
4. Lamp repair and bonus launch window.
5. Balloons, sticking foam and confetti; keep ducks and balls.
6. Bespoke charm pairs beyond the two examples.
7. Cape blindness and Robin’s airborne lift gag.
8. Can-to-can escalation.

Keep bite/tow, air batting, thunder, robot rage, chicken and repeatable tablecloth play.