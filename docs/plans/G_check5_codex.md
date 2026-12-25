# Codex (GPT-6-Astra) has checked the briefs G12, G13 and G14 against the code of e8048ba, 2026-12-25

This replaces the sections G12, G13 and G14 of `G_check3_codex.md` where they differ.

Checked against **e8048ba**, using only the copied `game/`. Nothing changed or run. Paths below are relative to `game/`. **Proof** names an inspected test pattern, not a passing test of the proposed feature.

## G12 — The other cat

### 1. Second body

- **Uses:** H1 now demonstrates independent construction in `src/goat/visitor/visitor.gd:35`, loading-time warmup in `src/goat/visitor/visitor_night.gd:114`, and disposal at `:1317`. H6 supplies `Porch.now.rail()`, `Porch.floor_at()` and `Porch.snow_at()` in `src/goat/porch/porch.gd:74–95`. Its bounded snow field supports prints through `src/goat/porch/snow_field.gd:127`.
- **Wrong:** H1 is a lifecycle example, not a cat controller. `CatMotion.cat` requires a `Cat` (`src/cat/cat_motion.gd:24`). `Garden.height()` still describes generated snow, not a matching collision floor (`src/house/garden.gd:52`). Porch collision does not cover the whole garden. Eight shader layers do not remove the 32 layers of geometry (`src/cat/cat_body_make.gd:7,116`).
- **Trap:** Build the reusable NPC adapter first. Give it analytic ground queries, independent materials, actual eight-layer geometry and separate cache keys. Disable input, gameplay signals, motion and hearing when inactive. Hiding alone leaves processing and meow callbacks alive (`src/cat/cat_body.gd:124`; `src/cat/cat_motion_face.gd:60`). Do not call player boot: it replaces `World.cat` (`src/cat/boot.gd:16`).
- **Proof:** `tests/t_visitor.gd:584` checks body construction; `tests/t_porch.gd:179` checks snow contact; `tests/t_cat_looks.gd:83` measures the GPU difference with a body visible and hidden.

### 2. Duel

- **Uses:** Eight named windows remain in `src/house/plan.gd:52`. `Shell.frame()` gives their orientation (`src/house/shell.gd:253`); glass collision exists in `src/house/openings.gd:45`. H2 adds temporary camera framing through `look_also()` (`src/cat/cat_camera.gd:160`).
- **Wrong:** The porch is now an operable slider, not another sealed window (`src/house/openings.gd:135`). Bathroom glass is frosted (`:25`). H6’s roof-fall burial targets `World.cat`, not arbitrary cats (`src/goat/porch/roof_fall.gd:101`). Ordinary paw selection still does not provide the requested glass gesture (`src/cat/cat_paw.gd:81`).
- **Trap:** Fix five IDs before writing the race: `living_south`, `living_west`, `kitchen_west`, `office_east`, `bedroom_south`. Their practical approaches need testing. Use explicit inside/outside anchors and analytic rival jumps. Detect the glass gesture locally. Spawn temporary falling snow; do not detach baked sill geometry (`src/house/openings.gd:37`).
- **Proof:** `tests/t_gym.gd:171` checks actual jump arrival and settled height. Repeat against each chosen sill and its indoor obstacles.

### 3. Choir

- **Uses:** Cached yowl sound exists at `src/audio/names.gd:66`. Neighbour windows now live in `src/house/garden.gd:331`; their hourly lighting update is at `:445`.
- **Wrong:** They remain merged geometry sharing a material, not separate lamps. An emission change will be overwritten by the hourly update. The third meow can start the duel before the fourth requests the choir.
- **Trap:** Delay duel commitment until the six-second recognition window closes; four meows take precedence. Add a keyed neighbour-light override that composes with the hour. Use cached, pitch-shifted voices with bounded overlap. Playback must not emit player-meow events and trigger itself.
- **Proof:** `tests/t_sound.gd:173` stresses concurrent sound. `tests/t_goat.gd:480` supplies interrupted-effect cleanup tests.

## G13 — Nobody will believe it

### 1. Nine lives

- **Uses:** H7 now captures bone poses and facial values through `OnceMore.Actor.now()` and applies them through `show()` (`src/goat/replay/once_more.gd:39,52`). G11 supplies a relocation pattern covering vehicles, floating, jump buffers and attached props (`src/goat/hours/open_can.gd:169,207`). Existing limp impacts reach `cat.bumped` (`src/cat/cat_flop.gd:184`).
- **Wrong:** H7 borrows the real bodies; it does not manufacture independent copies. Its replay pauses play (`src/goat/replay/once_more.gd:286`). H8’s copy is a flat drawing of bone segments (`src/goat/office/cat_copy.gd:39`). Impact strength is normal relative speed, and prop contacts bypass the strongest-impact branch (`src/cat/cat_flop.gd:141–147`). Head-first cupboard falls still need explicit classification.
- **Trap:** Keep the real `World.cat`; leave G12’s visual copy behind and relocate the player. Adapt G11’s transfer logic, not its can event. Preserve attachments and reject conflicting transitions. Award `life` when accepting the transfer so the existing run survives; grace is only 2.6 seconds (`src/goat/tricks/run.gd:18`). Glasses do not control sight. Add a separate blindness flag to both sight paths; **do not reuse `covered`**, which H9 owns during showers (`src/goat/roll/shower.gd:163`).
- **Proof:** `tests/t_hours.gd:164,193` covers attachments and movement states; `tests/t_replay.gd:787,844` checks body restoration. Force overlapping copies in tests: forty-second cooldown normally prevents exercising the two-copy cap.

### 2. Things in the walls

- **Uses:** Keyed appearance and speed modifiers exist in `src/cat/cat.gd:216,227`. Pounce destination handling is in `src/cat/cat_acts.gd:182`. Darkness already has owners (`src/goat/secrets/secrets.gd:56`).
- **Wrong:** The action is `sense`, not Gemini’s `senses` (`src/ui/scents.gd:38`). Its markers are cleared and rebuilt (`:57`). No new package supplies a general “all lamps on” request. `HouseLight.mood()` changes lighting mood, not every lamp switch (`src/house/light.gd:274`).
- **Trap:** Store fifteen moving points, not fifteen physics actors. Pool dust and sound. Judge catches against the actual pounce segment, with wall rejection. Use an owned effects node. Add a temporary lamp request beneath power-cut/darkness priority; release the request instead of restoring old lamp values.
- **Proof:** `tests/t_secrets.gd:829` checks competing darkness effects in both orders. Extend `tests/t_goat.gd:480` with interrupted pupil, speed and lamp requests.

### 3. Mirror

- **Uses:** H8 supplies a small, intermittent 3D view (`src/goat/office/call_view.gd:35,66`). H7 supplies pose capture and interpolation (`src/goat/replay/once_more.gd:39,52`). Basin bounds are explicit in `src/house/furniture/bath_parts.gd:18`.
- **Wrong:** Neither package supplies a mirror or independent skeleton clone. The existing mirror is a metal surface (`src/house/furniture/bath_basin.gd:81`). H7’s pose-field list omits snow powder (`src/goat/replay/once_more.gd:19`). A shared-world mirror also inherits room hiding; H7 currently overwrites the extra-room list (`src/goat/replay/pet_cams.gd:295`).
- **Trap:** Use G12’s copy in a private `World3D`, with minimal bathroom geometry and a correctly reflected camera. Buffer poses for the delay, then take over the copy. Overlay the existing mirror face for six seconds. Persist consumption at entry. Free everything on interruption. “Normal afterwards” means restoring today’s metal mirror, not building a permanent live reflection.
- **Proof:** `tests/t_replay.gd:812` checks camera/body cleanup; `tests/t_exit.gd:5` checks teardown. Add save/load during every mirror phase.

## G14 — The deed

### 1. Rubbing

- **Uses:** Custom actions accept a target and pose (`src/cat/cat_acts.gd:217`); `rub` exists in `src/cat/cat_motion.gd:20`. H4 supplies registration and persistence patterns through `src/goat/social/social.gd:23,30` and `src/goat/social/house_memory.gd:294`.
- **Wrong:** H4 remembers four trouble categories, not ownership (`src/goat/social/house_memory.gd:10`). Groom emits immediately (`src/cat/cat_acts.gd:130`) and ends the run (`src/goat/tricks/run.gd:54`). `Prop.claim()` means physical possession (`src/props/prop.gd:149`).
- **Trap:** Intercept groom only when a valid rub target exists. Hold for 0.8 seconds; short release performs ordinary grooming once. Start a distinct `rub` action. Save stable logical IDs in a dedicated keeper; do not use collider instance IDs or extend H4’s four-key table. Draw ownership marks in a separate overlay.
- **Proof:** `tests/t_motion.gd:326` supplies a custom pose target. `tests/t_social.gd:274` exercises real interaction, JSON round-trip and morning reset. `tests/t_run.gd:161` catches accidental grooming.

### 2. The law

- **Uses:** `MindScene.use()` is the useful common station entry and marks daily progress (`src/human/mind_scene.gd:82`). Station execution is in `src/human/human.gd:181`.
- **Wrong:** A question only in `mind_day.gd` now misses H8 meetings: the day dispatches an external scene (`src/human/mind_day.gd:249`), which calls `s.use()` itself (`src/goat/office/call_scenes.gd:81`). Lowering a chair target does not create floor sitting. Sleep later changes posture again (`src/human/mind_day.gd:477`).
- **Trap:** Put policy and fallback dispatch at the common station entry. Supply explicit reachable floor-work, standing-meal and bed-edge targets. Each fallback must finish arrival and daily bookkeeping. Keep sleep’s later turns consistent. Avoid chair orders for floor work: the swivel chair reacts to them (`src/props/set/swivel_chair.gd:377`).
- **Proof:** Extend `tests/t_mind.gd:87` through a complete day, midnight and morning. Its default morning interval is insufficient. Include H8’s external meeting scene.

### 3. Staff

- **Uses:** Named scenes register through `src/human/mind.gd:144`. Treat handling exists in `src/human/mind_acts.gd:333`. H8’s boss mug shows a no-touch convention (`src/goat/office/boss.gd:108`).
- **Wrong:** The boss mug is not a general staff policy. The existing treat lands on the floor, not a saucer (`src/human/mind_acts.gd:354`). A normal scene expires after 75 seconds (`src/human/mind_scene.gd:20`), short of four minutes.
- **Trap:** Keep the 240-second status outside scenes. Add a keyed walking override; use short, cancellable bow/treat/thanks scenes. G10 must supply door holding. Do not write door internals. Use five named possessions, and award staff once per activation.
- **Proof:** `tests/t_goat.gd:125` interrupts external scenes at waits. Extend the full-day test to check that staff expiry restores ordinary work and releases every request.

## Collisions

These are **proposed contracts**, not existing APIs.

- **Boot:** Keep G10 as sole owner of `src/goat/boot.gd`. It must add `rival`, `ghosts`, `deed`. The old check’s “four packages” is obsolete: `PARTS` now lists twelve (`:15`). Folders are not automatically discovered.
- **Bodies:** G12 owns `cat_body*`, NPC changes in `cat_motion*`, mover-light registration and new render bits. Publish `make`, `snapshot`, `apply_pose`, `set_active`, `release` first. G13 calls these and never forks body generation.
- **G13 meanwhile:** Build greeble movement, catches, effect cleanup, blindness timing, persistence and mirror camera mathematics. Build impact detection and tests. Integrate nine lives only after G12’s body contract lands.
- **Player:** G10 retains `cat.gd`, ground and camera ownership. G13 owns narrow impact/head-landing additions in `cat_flop.gd`/`cat_stunt.gd`. G14 intercepts contextual input locally; ordinary action code need not change.
- **Robin:** G14 owns shared station/walking policy files. G13 owns the narrow blindness change in `human.gd`; G14 uses station wrappers without editing that file. All three register uniquely named reactions.
- **Environment:** G12 alone edits `garden.gd`. G13 owns the lamp-request extension in `house/light.gd`; preserve G11 moods. Keep porch, bathroom geometry and `visible_rooms.also` untouched.
- **State:** Each package registers its own keeper (`src/sim/sim.gd:20`). Saving must not cancel effects: the old request for a global save-cleanup notification should be dropped. Save primitives; clear transient state on load. Daily ownership and rewards reset on `Bus.morning`, not midnight (`src/core/bus.gd:31–33`). Follow H6 STATE’s cleanup rules, not H1’s event-specific exceptions.

## Speed

No timing was measured. Sixty FPS remains unproved.

- **Fur:** Player geometry has 32 layers. Make actual eight-layer variants. Player + rival + two spare cats totals 56 shell layers across four bodies, before a mirror copy. Share immutable meshes; keep skeletons and mutable materials separate. Warm and pool copies.
- **Shadows:** Fur has a separate one-layer shadow mesh (`src/cat/cat_body_make.gd:122`). `MoverLamps.KEEP` allows 1/1/2/3 selected lamps per mover by quality (`src/house/mover_lamps.gd:9`); these are not total shadow-pass counts.
- **Bits:** Cat uses `1<<10`, Robin `1<<11`, robot `1<<12` (`src/core/world.gd:16`; `src/props/set/robot_vac.gd:18`). Reserve 13–15 for rival/spares. H1 reuses Robin’s bit (`src/goat/visitor/visitor_night.gd:455`); do not copy that. Duplicate bits overwrite light masks (`src/house/mover_lamps.gd:92`).
- **Views:** H7 adds 384×216 at 4 Hz (`src/goat/replay/film.gd:5`); H8 adds 320×180 at 10 Hz when visible (`src/goat/office/call_view.gd:8`). Both can coincide with the main view. A naive mirror adds a fourth. H8’s printed copy is 2D; replay playback replaces the current camera.
- **Cheapest route (guess):** Limit visible extras, omit their shadows initially, trim hairs, stop inactive work, and stagger secondary views. Use an unshadowed private mirror world. Measure rival GPU delta at three metres using `tests/t_cat_looks.gd:83`, then total frame time with all active views. CPU-only office tests do not prove this budget.

## Order

Fun per hour **(guess)**:

1. G14.1 rubbing: immediate, repeatable feedback.
2. G12.1 body: unlocks two packages.
3. G12.2 duel: start with one window.
4. G13.1 lives: strong payoff after body reuse.
5. G14.2 law: makes ownership matter.
6. G12.3 choir: reuse cached voices.
7. G14.3 staff: begin with bows and treats.
8. G13.2 greebles: substantial effect and targeting work.
9. G13.3 mirror: expensive, seen once.

Leave out the mirror first, then optional tracks and ear detail, elaborate staff door/saucer work, and the five-window race expansion. Keep rubbing, one convincing rival encounter, and reliable nine-lives cleanup.