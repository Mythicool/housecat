**1. Pitch**

Smokey discovers that dignity is optional. One button turns a carefully animated cat into a tumbling bundle of fur, and familiar cushions become launch pads. Air tricks, flying clutter and Robin’s desperate attempts to remain upright turn ordinary rooms into places for experiments. Hidden bells unlock three absurd powers, each useful for revisiting something you already understand. Release the nonsense, groom one paw, and everyday cat life continues.

The first ten minutes, taking the playful route:

| Minute | The player’s experience |
|---|---|
| 0–1 | Sprint, tap **X**, slide sideways beneath a chair; press **Space** and spring upright. The bell keeps jingling after everything stops. |
| 1–2 | Hold X on a cushion. It compresses, squeaks, then launches Smokey when released. |
| 2–3 | Steer a barrel roll and land in a box. Inside is the first lost bell, unlocking Thunder Meow. |
| 3–4 | Hold **G**, release: one enormous meow sends nearby objects skittering. A ball starts a second accident. |
| 4–5 | Robin investigates. Your next tumbling pass catches their socks; they windmill, slide and recover against the sofa. |
| 5–6 | Press **R** immediately afterward. Smokey washes a paw while Robin looks between cat and wreckage: “Nothing happened.” |
| 6–7 | A clue beneath the sofa suggests gathering two toys in a box. Loaf between them; its concealed bell rattles loose. |
| 7–8 | Three bells unlock Static Fur. Papers cling to Smokey, producing a ridiculous, rustling silhouette. |
| 8–9 | Ride the vacuum, deliberately arm its new ejector, and launch into another cushion. The papers continue without you. |
| 9–10 | Retry the first cushion from a different angle, beat its landing challenge, then eat breakfast while the final ball rolls past. |

**2. Diagnosis**

My reading of Goat Simulator’s lasting appeal: accessible physical comedy, expressive movement, combinable powers, discoveries that change play, and quick opportunities to retry. The original explicitly sells destruction scoring; its successor adds ability-bearing equipment, secrets and collectables. Those support experimentation rather than merely increasing the number of interactions. [Original developer description](https://store.steampowered.com/app/265930/Goat_Simulator/), [Goat Simulator 3](https://www.goatsimulator3.com/).

Housecat already has an unusually strong substrate: readable objects, causal accidents, expressive animation, goals and a human audience. It lacks **player-controlled loss of dignity**, reusable physical transformations and discovery that changes previous spaces.

Relevant seams, with paths relative to `game/src`:

| Present code | Required opening |
|---|---|
| [cat.gd:12](<D:/CLAUDE PROJECTS/housecat/game/src/cat/cat.gd:12>), dispatch at 234 | Add one exclusive `STUNT` movement owner. Route it before ordinary actions and jump buffering. |
| [cat_leap.gd:196](<D:/CLAUDE PROJECTS/housecat/game/src/cat/cat_leap.gd:196>) | Targeted jumps write transforms directly. Expose their instantaneous velocity before transferring to stunt motion. |
| [cat_leap.gd:278](<D:/CLAUDE PROJECTS/housecat/game/src/cat/cat_leap.gd:278>), landing at 371 | Falls forcibly right the cat; landing clears velocity. Keep those rules for ordinary movement; stunt recovery hands momentum back explicitly. |
| [cat_ground.gd:250](<D:/CLAUDE PROJECTS/housecat/game/src/cat/cat_ground.gd:250>), collision handling at 347 | Grip and collision responses dissipate momentum. Bypass them during tumbles; resume through `start_with()`. |
| [cat_motion.gd:110](<D:/CLAUDE PROJECTS/housecat/game/src/cat/cat_motion.gd:110>) | Ground paw solving would fight rolling. Add a stunt pose branch and one visual transform shared by mouth, paws and body. |
| [prop.gd:134](<D:/CLAUDE PROJECTS/housecat/game/src/props/prop.gd:134>), attribution at 177 | Extend existing blame propagation with an expiring stunt cause ID; retain bounded impulse application. |
| [human.gd:740](<D:/CLAUDE PROJECTS/housecat/game/src/human/human.gd:740>), path placement at 789 | Robin is a `Node3D` following a path, not a dynamic body. Balance recovery must temporarily own movement and then replan from the actual endpoint. |
| [mischief.gd:92](<D:/CLAUDE PROJECTS/housecat/game/src/sim/mischief.gd:92>) | Events on one object merge; tags multiply the whole batch. Tricks need their own ledger, feeding one bonus into the existing score. |

Two corrections: Robin **already stumbles**—[human.gd:237](<D:/CLAUDE PROJECTS/housecat/game/src/human/human.gd:237>)—but only briefly; props **already enable CCD**, at `prop.gd:63`. Also, the documented 64 ms gift frame means the 50 ms gameplay ceiling is an unresolved acceptance gate, not an established baseline.

**3. Features, ranked by fun for the work**

Sizes are incremental after the shared movement/impulse foundation. All sounds below reuse existing synth cues. Camera rule throughout: retain player aim and existing collision sweeps; never inherit body roll.

1. **Go boneless — M.** Tap X: within 0.15 s the legs fold; momentum rolls and slides the body with cloth scuffs and bell chatter. Space rights Smokey over 0.18 s. Joke: immaculate cat, abandoned dignity. Twentieth time: different entry speed, furniture and recovery timing. Multiplies every launcher, power and vehicle. Build `cat_stunt.gd` plus the motion branch; one swept body, procedural limbs. Risk: clipping during shape changes. Proof: 100 toggles beside furniture, no rescue teleport or duplicate landing.

2. **Loaded cushions — M.** Hold X on a registered cushion for 0.4 s: compression and fabric creak; release launches upward at 6 m/s, with up to 3 m/s aimed sideways. Under existing gravity 16, that adds 1.125 m of height. Joke: domestic upholstery has opinions. Repeat value: angle and destination. Multiplies tricks, cargo and secrets. Build `goat_springs.gd`, supported-surface checks and `Cat.launch()`. Risk: ceilings. Proof: sweep-limited launches beneath every room’s lowest relevant ceiling.

3. **Air tricks — S.** During a tumble, W/S pitches; A/D rolls. About 0.55 s completes one rotation; Space commits to righting. Bell and landing cues punctuate success. Joke: aerial confidence followed by questionable arrival. Repeat value: combining axes and precise landings. Multiplies cushions, ejector and combos. Build quaternion accumulation in `cat_stunt.gd`; award only completed rotations followed by valid landing. Risk: Euler wrap errors. Proof: 359° scores zero; 360° scores once, at several render rates.

4. **Thunder Meow — M.** Hold G for 0.5 s: chest expands; release produces `meow_demand`, rattles six light objects within a visible 1.8 m cone and recoils Smokey. Joke: tiny animal, unreasonable authority. Repeat value: aim, payload and recoil routes. Multiplies Static Fur, cargo and bowling. Build `cat_powers.gd` through the shared impulse service; 8 s cooldown. Risk: through-wall forces. Proof: closed-door targets remain still; activation never selects more than six bodies.

5. **Nothing happened — S.** Within 2 s of recovery, press R; maintain grooming for 0.75 s while Robin sees you. Licking replaces clatter; a dry caption banks the performance. Joke: instantaneous innocence. Repeat value: risky timing before Robin arrives. Multiplies every visible accident. Build a recognizer in `stunt_score.gd` using `cat_did(groom)` and witnessed state. Risk: idle farming. Proof: no preceding stunt means no bonus.

6. **Robin versus socks — L.** Tumble across Robin’s walking feet: 0.2 s surprise, 0.8 s sliding and windmilling, then a braced recovery by 2 s. Hear sock squeaks and `gasp`, never pain. Joke: composure takes longer to recover than balance. Repeat value: direction, nearby support and held objects. Multiplies sleds and airborne clutter. Build `human_balance.gd`, swept displacement capped at 0.8 m, procedural arm targets. Risk: scenes and navigation. Proof: interrupt every eligible walking order; each resumes or cleanly cancels.

7. **Carry the catastrophe — S.** Launch, roll, scatter something, recover: a small paper strip names each distinct act as it happens, then folds into one score sticker after 8 quiet seconds. Joke: an accident receives professional accreditation. Repeat value: inventing longer, varied sequences. Multiplies everything. Build `stunt_score.gd`; subscribe to completed stunt events and existing mischief. Risk: double awards. Proof: fall-plus-break retains exactly its old destruction score.

8. **Static Fur — M.** Press G: fur rises; over 1 s up to six nearby papers, feathers or socks drift toward the coat, rustling. After 8 s—or another G—they fall away. Joke: the cat becomes the household’s filing system. Repeat value: collection routes and release timing. Multiplies meow, tumbles and delivery challenges. Build bounded spring forces in `cat_powers.gd`, retaining rigid bodies. Risk: unstable attraction. Proof: six-object cap, occlusion checks, release on carry, teleport and disable.

9. **Room pinball — M.** Select Rubber Rules, press G near a toy: it rattles; for 10 s its rebounds become unusually lively. Swat it, then chase its consequences. Joke: a completely ordinary duck refuses to stop. Repeat value: bank shots and furniture geometry. Multiplies meow, cargo and combos. Build `goat_physics.gd`; temporary material override, restitution ≤0.85, speed ≤10 m/s. Risk: endless energy. Proof: energy decays and original material returns on every exit path.

10. **Box sled — M.** E enters a shallow gift box; W paddles to 4 m/s, A/D leans, Space jumps out. Cardboard scrapes; after dismount the box continues into its own accident. Joke: superior transport discovered in packaging. Repeat value: routes, braking and cargo. Multiplies springs and Robin. Build `set/box_sled.gd`, one swept carrier with explicit rider velocity transfer. Risk: two movement owners. Proof: jump, carry and pause transitions always leave exactly one owner.

11. **Vacuum emergency eject — M.** While riding, hold E for 0.6 s; its familiar chime sounds twice, then a 0.2 s lid recoil launches Smokey forward/upward. Cleaning resumes immediately. Joke: the appliance resigns from taxi duty. Repeat value: moving launch positions. Multiplies tricks, cushions and paper cargo. Extend `robot_vac.gd` and its existing `Ride`; add `eject(cat, cause)`. Risk: stale `_rider` state. Proof: twenty eject/remount cycles retain normal cleaning and jam recovery.

12. **Cushion cargo — S.** Drop a toy onto a cushion with F; land heavily beside it. Within 0.15 s the cushion launches the payload with a spring creak. Joke: the cat has invented artillery without understanding it. Repeat value: object mass, placement and targets. Multiplies pinball, meow and secret recipes. Extend `goat_springs.gd` to select at most three supported props and apply mass-aware impulses. Risk: neighbouring objects launched accidentally. Proof: objects outside the cushion footprint receive none.

13. **Nine lost bells — S.** Approach a hiding place; one faint jingle answers movement. E collects its small brass bell in under a second. Joke: evidence of eight previous “perfectly good” collars. Repeat value comes from the abilities and routes unlocked, not respawning tokens. Multiplies all three powers and exploration. Build `goat_progress.gd`, six authored hiding places plus three recipe rewards, using Kit. Risk: inaccessible placement. Proof: all nine reached through real controls; reload cannot duplicate one.

14. **Three household secrets — M.** Deliver a sock beside the idle washer and Thunder Meow; loaf between a ball and toy mouse inside a box for 2 s; bring three statically attached papers back to the desk. Each produces a physical rattle and reveals one bell. Joke: the house has extremely specific rules. Repeat value: recipes remain small challenge venues afterward. Multiplies mouth, rest and powers. Build `goat_secrets.gd` state machines. Risk: unavailable ingredients. Proof: every recipe works from a fresh life with reachable ingredients.

15. **Same corner, new problem — M.** E accepts a 20 s paper challenge: cushion-to-box landing, duck bank shot or sled stopping distance. A pencil tick starts it; the result shows your previous best. Joke: prestigious domestic sporting events. Repeat value: seven venues, three variants each, daily seeded selection and immediate retries. Multiplies existing physics. Build `goat_lines.gd`; measure events and endpoints. Risk: setup obliterates ordinary mess. Proof: retry resets only challenge-owned objects, never Robin, time or household props.

16. **Portable bad ideas — M; first cut if over budget.** Completing a four-kind combo earns a small carryable spring cushion; three venue records earn the sled box. F places the cushion; the next launch starts wherever you chose. Joke: Robin rewards chaos with better equipment. Repeat value: player-authored routes. Multiplies every movement feature. Extend `gifts.gd` through stable gift IDs and spring registration. Risk: blocked doorways and repeated construction. Proof: reload creates one of each; placement rejects doors and occupied volumes.

**4. The glue**

Loop: **notice a clue → experiment → complete a trick → connect an accident → bank a performance → unlock a new physical possibility → revisit the clue.**

Proposed base stunt points:

| Event | Points |
|---|---:|
| Completed flip / barrel roll | 25 / 25 |
| Different spring / different banked surface | 10 / 15 |
| Clean box landing | 35 |
| Robin’s completed balance recovery | 40 |
| Three-metre sled run / vacuum eject | 20 / 20 |
| Cushion cargo / innocent finish | 15 / 20 |
| Bell / secret completion, once per life | 25 / 100 |

Flopping or activating a power alone scores zero. Deduplicate by move and subject within a combo; repeating that pair within 30 s earns no stunt points.

Keep existing destruction scoring unchanged. Separately sum stunt values with witness and zoom captured **when each happens**: witness ×1.6, eye contact ×3 instead, zoom ×2; their combined factor caps at ×4. Multiply by `1 + 0.25 × (distinct move kinds − 1)`, capped at ×2; cap the final bonus at 200. A witnessed flip plus box landing earns `60 × 1.25 × 1.6 = 120`.

Bells unlock Meow/Static/Rubber at 1/3/6; one power equipped through Tab. Reserve at most one daily wish slot for enabled, unlocked stunt content; preserve day-one’s existing five wishes. Diary records the best named sequence, discoveries and venue records. Cosmetic rewards and physical gifts remain separate from power selection.

**5. Work packages**

Ten packages total: one coordinator preparation, eight implementation packages, one integration gate.

**Preparation, one owner only:** `bus.gd`, `controls.gd`, `world.gd`, `cat.gd`, `sim/boot.gd`, new `core/goat.gd`. These files remain exclusively theirs.

- Controls: add `flop` X and `power` G; retain all existing bindings.
- World: nullable `goat` service registry, `service(id: StringName) -> Node`, `new_cause() -> int`.
- Cat: add STUNT dispatch, `launch(v: Vector3, cause: int) -> bool`; cancellation on carry/teleport; input interception before ordinary actions; keep safety checks.
- Boot: install services at step 720 through the existing sim boot. `main.gd` has a fixed module list: a new folder alone will not boot.
- Bus: `stunt_event(event: Dictionary)`, `stunt_banked(points: int, summary: Dictionary)`, `power_changed(id: StringName, seconds: float)`, `secret_found(id: StringName)`.
- Event schema: `{serial:int, cause:int, kind:StringName, subject:StringName, pos:Vector3, amount:float}`. Copy values; never retain object references in scoring queues.

| Round one | Exclusive files and public contract |
|---|---|
| **A: cat motion** | `cat_leap.gd`, `cat_ground.gd`, `cat_motion.gd`; new `cat_stunt.gd`, `cat_motion_stunt.gd`. `launch(v,cause)->bool`, `physics(dt)->void`, `input(event)->bool`, `cancel(reason)->void`, `visual()->Dictionary`; leap adds `take_velocity()->Vector3`. Features 1,3. |
| **B: prop physics** | `prop.gd`, `props.gd`; new `goat_physics.gd`, `goat_springs.gd`. `impulse(body,at,dv,cause)->bool`, `spring(id,body,bounds:AABB,speed:float)->void`, `rubber(prop,seconds)->bool`. Features 2,9,12. |
| **C: Robin** | `human.gd`, `human_trip.gd`, `human_motion.gd`, `human_motion_plays.gd`, `mind.gd`; new `human_balance.gd`. `try_stumble(v,at,cause)->bool`, `cancel()->void`; trip adds `resume_from_here()->void`. Feature 6. |
| **D: judging** | `mischief.gd`; new `stunt_score.gd`. `observe(event)->void`, `settle()->Dictionary`; `Mischief.award_stunt(points:int,words:String,tags:Array)->void`. Features 5,7. |

Round-one methods use `Vector3` for vectors/positions, `int` for causes, `Node3D` for bodies, `StringName` for IDs/reasons and `float` for seconds/delta.

| Round two | Exclusive files and public contract |
|---|---|
| **E: powers** | New `cat_powers.gd`. `equip(id:StringName)->bool`, `activate()->bool`, `clear()->void`. Features 4,8; invokes B’s Rubber Rules. |
| **F: vehicles** | `set/robot_vac.gd`; new `set/box_sled.gd`. `eject(cat:Cat,cause:int)->bool`, `mount(cat:Cat)->bool`, `dismount()->void`. Features 10,11. |
| **G: progression** | `sim.gd`, `save.gd`, `wishes.gd`, `wish_list.gd`, `gifts.gd`, `diary.gd`; new progress/secrets/lines files. `collect(id)->bool`, `unlocked(id)->bool`, `start_line(id)->bool`, `pack()->Dictionary`, `unpack(data:Dictionary)->void`; IDs are StringNames. Features 13–16. |
| **H: presentation** | `cat_camera.gd`, `core/cfg.gd`, `ui/hud.gd`, `ui/pages.gd`; new `ui/goat_hud.gd`. Consumes Bus signals and motion’s `visual()`. Owns prompts, controller bindings display, comfort settings and paper feedback. |

Each package owns a separate test file. No agent edits another package’s paths or shared documentation. At most three Godot tests run together; performance tests run alone with `QUIET=1`.

**6. Traps**

- **Exploding physics:** one swept cat body, procedural limbs, no joint ragdoll. Cap cat speed at 8 m/s, enhanced props at 10; six targets per activation, twelve simultaneous enhanced props. Prop cause IDs expire after seven seconds without renewal through collisions. Process collision notifications outside `_integrate_forces`.
- **Small-room camera:** rotate the visual cat around its body centre, not the camera pivot. Retain sphere sweeps; extend the boom only where clear. No automatic reaction cutaways.
- **Motion sickness:** add zero-shake, fixed-FOV and reduced-motion settings. First-person keeps a level horizon. Never slow global time.
- **Script cost:** budgets in milliseconds: motion .40, props .25, Robin .20, powers .15, scoring/progression .10, camera/UI .15, reserve .25. Use bounded nearby queries rather than per-frame `Props.near()` scans/sorts.
- **Stutters:** construct meshes and genuinely render material warm-ups during loading. Stage gift placement and burst work. Test first activation, not merely warmed repeats; require gameplay frames ≤50 ms on the specified PC.
- **Saves:** add optional `goat:{version:1,...}` data to the existing save format. Store authored IDs, unlocks and records; discard transient forces and incomplete tricks. Do not simply raise `Save.VERSION`: its reader currently rejects other versions.
- **Robin’s scenes:** reject balance requests during carrying, bathing, vet, seated/sleeping or furniture-handling actions. Limit recovery to 2 s and once per 30 s; new orders can cancel it. World time and needs continue.
- **Calm play:** ordinary collisions never initiate new slapstick. Antics-off clears temporary effects and excludes stunt wishes. Gate with existing movement/props/scene tests, new feature tests, cold `t_stutter`, `t_exit`, and three consecutive days. Record the existing schedule failure separately; accept no additional skipped activities.

**7. The three moments**

1. Smokey launches from the sofa, barrel-rolls into a box, and immediately starts washing one paw.
2. A statically paper-covered cat leaves the vacuum vertically; the papers remain airborne while Robin silently watches.
3. Robin windmills through a duck’s second bank shot, catches the sofa, and looks down at a completely composed gray cat.

*Plan only. No files changed; no tests run.*