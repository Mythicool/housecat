**Round four should make the house remember—and give Robin better material.** There are already enough verbs for ten hours. What is less established is ten hours of changing situations, readable consequences, and stories worth showing someone.

I read the requested documents and relevant code. This is a plan, not a playtest report; no files changed and no shell commands ran.

**1. Diagnosis: repair these before adding more**

- **Some achievements are theoretical.** G9 reports 11 dares never completed through actual play. Smallest fix: complete each using ordinary controls; remove impossible conditions from the offered pool until repaired. A signal test proves accounting, not fun.
- **The camera can erase the punchline.** `open_faults.md` records fur filling the screen, cupboard interiors hiding the cat, and a minute of floor beneath a bed. Fix minimum fur clearance and obstructed views before adding camera-dependent jokes.
- **Robin’s reactions need consequences that last.** Applause and reprimands acknowledge events; tomorrow largely offers the same opportunities. Remember three specific incidents and let them change a prop arrangement or reaction next morning. No general-purpose learning system.
- **The diary names moments but cannot show them.** Its “Somebody should have filmed…” line describes a real missing feature. Add short replays accessible through existing notes.
- **More hints would become noise.** The first mug, bounce, box, bell, and contextual hints already address onboarding. Introduce round-four features through visible events, with one contextual prompt at most.
- **Thirty repetitions are not thirty discoveries.** Replace repetitive long-plan requirements with three materially different solutions: different rooms, objects, or witnesses. Preserve completed progress.
- **The quiet-life promise needs testing.** Run ten minutes of walking, eating, grooming, and sleeping. New events may provide background life, but must not force launches, camera changes, or scoring overlays.
- **Performance evidence needs refreshing.** LOG explicitly says speed was not remeasured after one join. Compare identical routes and seeds on the specified i7/RX machine; old frame-rate figures are a baseline, not proof.

**2. Twelve features, ranked by expected laughter per implementation hour**

Sizes: **S** ≤1 hour; **M** one 2–3-hour package; **L** multiple packages. Estimates include verification. Paths below are relative to `game/src`; new files and APIs are explicitly proposals.

**1 — Robin has only two hands — M**

**Beat:** 0–2s: slow-push an object; Robin reaches beneath it. 2–5s: push another; the second hand catches it. 5–9s: threaten a third; Robin looks between both occupied hands and the falling object. Clink, intake of breath, resigned babble.

**Joke:** You have discovered the human’s hardware limit.

**Twentieth time:** Choose the order, distract Robin, save the third object yourself, or cause a simultaneous fall. Multiplies eye contact, slow push, airborne rallies, innocence, slips.

**Build:** New `social/two_hands.gd`; existing `CatPaw.pushing/swatted`, `HumanMind.add_scene`, `Human.reach`, `HumanHands.grab`, `Bus.trick`.

**Risk/proof:** Catching must feel physical, never deny every smash. Real-control test: two reachable catches, one unreachable miss, third-object dilemma, interruption without stuck props.

**2 — Bubble-wrap breakfast — M; automatic introduction**

**Beat:** At 120 seconds of a new life, Robin drops packing wrap beside the hall box. Footstep: pop. Second footstep: pop-pop. Sprint: a rapid crackle; Robin checks the ceiling, then sees the cat.

**Joke:** The smallest feet make the most suspicious noise.

**Twentieth time:** Quiet stepping versus deliberate popping; push wrap beneath Robin or a sled. Multiplies boxes, slides, robot, stealth.

**Build:** New `things/wrap.gd`; `Kit`, `Interact`, existing landing/paw signals, `Bus.noise`. A 6×8 bitfield replaces 48 bodies. Existing synth impact/pop sounds.

**Risk/proof:** Avoid gunfire-like volume. Prove one sound per cell, persistent flattened cells, no forced cat reaction, and introduction before five minutes.

**3 — Blame the robot — M**

**Beat:** 0–4s: leave a stolen sock on the robot. 4–8s: it carries the evidence past Robin. Robin looks from sock to robot: “Again?” The cat washes.

**Joke:** Circumstantial evidence has wheels.

**Twentieth time:** Different evidence, witnesses, delivery routes, and attempted alibis. Multiplies towing, gifts, robot rage, innocence.

**Build:** New `social/blame.gd`; `RobotVac.now`, prop ownership, `Human.sees`, registered Robin scene. Track witnessed placement, not supernatural knowledge.

**Risk/proof:** Contradictory attribution. Prove witnessed planting blames the cat; unseen planting permits the gag; ordinary score is paid only once.

**4 — Adhesive evidence — M**

**Beat:** 0–2s: paw a parcel label. It sticks to the paw. 2–5s: shake it onto the tail. Brush Robin: it transfers to their sock. Paper crackles; both inspect the wrong limb.

**Joke:** Everyone has removed it successfully—onto somebody else.

**Twentieth time:** Deliberate transfers among cat, furniture, robot, visitor. Multiplies grooming, rubbing, biting, chases.

**Build:** New `things/label.gd`; `Kit`, existing paw/body attachment points, `Bus.cat_did`, owned attachment state.

**Risk/proof:** Looking like injury or restricting movement. Label never binds limbs. Test every transfer, grooming removal, pause, save, and deleted host.

**5 — Fresh laundry geology — M**

**Beat:** 0–3s: Robin finishes a towel stack. 3–6s: cat burrows underneath; a gray head appears above the top towel. 6–10s: jump out; the stack settles in successive soft collapses. Robin counts towels, then paws.

**Joke:** The laundry has developed a geological fault.

**Twentieth time:** Stack height and exit direction change the spill; carry socks inside first. Multiplies hiding, heavy cat, rubber bones, basket sled.

**Build:** New `things/laundry.gd`; `Kit.pillow`, contextual `Interact`, existing cat poses, six reusable towel bodies.

**Risk/proof:** Cloth simulation scope. Use rigid soft-looking layers. Test ordinary exit, launch, heavy charm, zero trapped cat, six-body cap.

**6 — One nice photograph — M after replay infrastructure**

**Beat:** 0–3s: Robin sets a camera’s timer. 3–7s: they pose. The player has four seconds to sit beautifully—or arrange disaster. At 7s: shutter. Robin examines the result.

**Joke:** Technically, everyone’s eyes are open.

**Twentieth time:** Player-authored tableaux with every existing toy; visitors join when present. Multiplies flips, chicken, charms, lamps, innocence.

**Build:** New `memories/portrait.gd`; existing camera prop, `Sfx.play("camera")`, registered scene, replay pose snapshots.

**Risk/proof:** Stealing camera control. Never do so during countdown. Test good portrait, photobomb, obstruction, ignored countdown, and reopening the captured tableau.

**7 — December 24: the gift was the packaging — M**

**Beat:** Robin presents an expensive-looking procedural cat bed. Cat approaches its discarded paper sleeve; Robin watches. Cat settles in the sleeve. Robin slowly puts the bed under the sleeve.

**Joke:** The gift is now supporting the actual gift.

**Twentieth time:** Once per December 24 per life; repeatability comes from different responses: inhabit bed, wrapper, lid, or leave carrying the ribbon.

**Build:** New `social/christmas_eve.gd`; `Uses.Nest`, `Kit`, keeper date stamp, Robin scene, paper sounds.

**Risk/proof:** Clock ambiguity. Use local calendar date, not simulation day; test-date override only in tests. Verify December 23/24/25 and reload without duplicate gifts.

**8 — Snow belongs indoors — M**

**Beat:** 0–3s: scoop snow from an exterior window ledge using contextual “Paw the snow.” 3–7s: roll the resulting snowball inside. 7–15s: Robin retrieves it; it melts in their hands. Drip. Long look.

**Joke:** You have delivered winter, and Robin has misplaced it.

**Twentieth time:** Choose destination, recipient, or objects to bowl over before melting. Multiplies soap, puddles, airborne batting, robot cargo.

**Build:** New `things/snow.gd`; attach a small snowy ledge outside existing glazing, `Garden.mat`, `Interact`, one body, `Spills.pour`.

**Risk/proof:** Accidentally promising a playable garden. Interaction stays at the sill. Verify access, indoor transport, melting, water cap, and no exterior fall.

**9 — The plumber’s assistant — L: visitor base + M**

**Beat:** Visitor kneels at the kitchen sink. “Spoon—no, wrench.” Cat delivers a spoon. They examine it, attempt one turn, then politely request another tool. Deliver a duck; they finally look at Robin.

**Joke:** Professional courtesy survives increasingly unsuitable equipment.

**Twentieth time:** Six accepted object categories and different deliveries; correct help also earns a satisfying repair.

**Build:** New `visitors/plumber.gd`; enable existing `Director.can["plumber"]`; reuse `Human` without `wake_mind()`, `pick_up`, `crouch`, `Voice.say`, `Props`.

**Risk/proof:** Second-human singleton assumptions. Test Robin continues independently, all six deliveries work, blocked arrival exits cleanly, nobody uses a dangerous tool on the cat.

**10 — “I’m not a cat person” — M after visitor base**

**Beat:** Guest sits stiffly. Cat approaches; they avoid eye contact. Cat chooses their lap. Five seconds later, guest whispers to Robin: “Could you bring my tea? I can’t move.”

**Joke:** The least willing person becomes the most obedient furniture.

**Twentieth time:** Bring stolen goods onto the lap; leave just as service arrives; return at the wrong moment. Multiplies gifts, grooming, chicken, photography.

**Build:** New `visitors/guest.gd`; enable `Director.can["guest"]`; existing seated lap geometry, `Uses.Nest`, scene and voice APIs.

**Risk/proof:** Duplicate of riding Robin. No steering or riding mechanic: voluntary stillness is the game. Test entry, lap departure, visitor timeout, sleep, and save.

**11 — Flat-pack inspector — M after visitor base**

**Beat:** Robin and guest arrange three boards beside instructions. Cat sits on the instructions. They rotate a board, exchange a look, build a visibly upside-down little stool. Cat sits on it. Both accept the verdict.

**Joke:** The inspector withheld the documentation and approved the result.

**Twentieth time:** Move instructions, steal a safe wooden peg, occupy a board: three visibly different stable outcomes.

**Build:** New `visitors/assembly.gd`; `Kit`, `Prop` boards, `Interact`, scripted actor orders. Three authored configurations, no construction solver.

**Risk/proof:** A noninteractive cutscene. Every stage permits interference; abandonment completes a plain stool. Test all configurations and interruption after each board.

**12 — Evidence, regrettably — L: three packages**

**Beat:** Finish a remarkable run. A small notes tab appears: “Evidence.” Open it later; watch eight seconds of your actual movement and Robin’s reaction. Replay is silent initially.

**Joke:** “Nothing happened” now has supporting footage.

**Twentieth time:** The content is the player’s increasingly elaborate accidents. Multiplies everything.

**Build:** New `memories/recorder.gd`, `playback.gd`, `album.gd`; arm from stunt/paw events, finish from `Bus.run_banked`, rank using `Bus.moment`. Record transforms and bone poses; replay visual copies in a separate world, never physics.

**Risk/proof:** Cost and false reconstruction. Cap three clips, 16 MB, eight seconds at 30 Hz; reject incomplete recordings. Assert live-world state and score remain identical before/after viewing.

**3. Best feature in full: Robin has only two hands**

**Placement.** First version uses the existing coffee table: centre approximately `(-1.24, 0, 1.20)`, top `0.415 m`, yaw `1.5°`. Robin’s approach point is `FirstDay.STAND`, `(-1.75, 0, 0.52)`. Reuse nearby unclaimed objects; do not manufacture replacement valuables.

**Eligibility.** After the first-mug scene has finished, subscribe to `CatPaw.pushing`. A continuous push lasting 0.45s qualifies when Robin sees the cat, stands within 1.5m, has empty hands, and is not carrying, falling, riding, or in a higher-priority scene. Request `r4_two_hands` at `HumanMind.REACT`, expiry 4s, scene maximum 18s. Cooldown: 120s.

**Sequence.**

1. Robin faces the target: “I can see what you’re doing.” They extend the nearest hand beneath the table edge. Preparation takes 0.45s.
2. Only that object is monitored. Catch when its swept path passes within 0.12m of the prepared palm, speed ≤3m/s, mass ≤0.8kg. No catch through geometry; no teleport from across the table.
3. Use normal `HumanHands.grab` ownership and positioning. Robin raises the caught object: “Got it.”
4. A second eligible push prepares the other hand. Catch: “Also got it.” Hold both visibly.
5. A third threatened object makes Robin alternate gaze between hands and target over 0.8s. “I have TWO hands.”
6. The third object behaves normally. Robin makes one futile reach without releasing either catch. If the cat bats it back to safety: “Oh. Thank you?” Otherwise: sigh, then ordinary cleanup.
7. If nothing else happens for 3s, Robin puts caught objects down individually using normal orders. No forced spill.

**Scoring.** First catch: 20, “Helpful human.” Second: 35, “Both occupied.” Third object actually falls: 50, “Capacity exceeded.” Cat saves it: alternative 60, “Changed my mind.” Once per stage per encounter. Existing destruction points remain separate; never award both third-stage alternatives.

**Sound and camera.** Existing material impacts, cloth movement, sigh, synthetic speech. Keep the normal camera; no zoom, roll, or mandatory slow motion. Robin’s held objects must remain separated by at least 0.18m so the joke reads.

**Interruption.** Check `s.over` after every await. Stop only this scene’s reaches and watchers. Caught objects remain normal hand possessions, released by existing interruption handling; never overwrite another feature’s claim. Save only cooldown and awarded-stage flags; reload does not resume the catch routine. Deleted target, lost sight, missed catch, pause, carry, and duplicate cancellation must all be harmless.

**Acceptance.** Film six real-control attempts: ordinary sequence, hard swat miss, feint, airborne save, charm interruption, and pause/reload. A test passing only by emitting catch signals does not count.

**4. Four-agent work packages**

**First, one agent alone, 2–3 hours after round three merges:** register four new folders in the actual `goat/boot.gd` list; add one optional notes-page entry for the album; establish unique keeper IDs and a single foreground-scene reservation. Keep `Save.VERSION = 1`. These are new contracts, not existing APIs.

Then four concurrent lanes, each cell one 2–3-hour package:

| Wave | Agent A | Agent B | Agent C | Agent D |
|---|---|---|---|---|
| 1 | Two hands | Visitor foundation | Bubble wrap | Recorder |
| 2 | Robot blame | Plumber | Adhesive label | Playback |
| 3 | Christmas Eve | Guest | Laundry | Album/save/performance |
| 4 | Social integration tests | Flat-pack inspector | Snow | Photograph |

**Exclusive ownership:** A `goat/social/**`; B `goat/visitors/**`; C `goat/things/**`; D `goat/memories/**`. Each owns correspondingly prefixed test files. B alone owns any necessary second-actor fixes in `human/**`. No agent edits another lane, round-three folders, shared audio, or shared UI during parallel work; requests go to the integrator.

Visitor foundation must prove a second `Human` leaves `World.human`, Robin’s schedule, hands, dialogue, and cleanup intact. Share generated meshes; do not duplicate a full autonomous mind.

Finally, one integration package: camera repairs, actual-control dare verification, old-save loading, interruption matrix, quiet-life run, and identical-route performance comparison. Reserve additional repair packages if those fail.

Absent features have processing disabled. Recording runs only during eligible action; no permanent scene scans. Target added active script cost below 1ms average, no new shadow lights, no frames above the existing 50ms ceiling.

**5. What not to do**

- **Another charm collection:** more selection overhead before discovering existing combinations.
- **A whole neighbourhood:** navigation, boundaries, lighting, and actor budgets dwarf the jokes.
- **Fully simulated cloth, snow, or assembly:** unstable expensive systems where six convincing pieces suffice.
- **Deterministic physics replay:** rebuilds the accident differently and risks touching the live game.
- **Automatic camera direction:** the player’s missed landing becomes the camera’s fault.
- **Permanent crowds or escalating chaos without consent:** destroys the quiet cat simulator.
- **Calling all twelve one round of four short jobs:** this is sixteen parallel-lane packages plus foundation and integration. Ship the first three features first; let observed laughter decide the next wave.