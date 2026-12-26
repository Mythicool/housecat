# Audit: Adding a Second Place (`x 15..58, z -40..40, y 0..29`) Without Editing Existing Files

All paths are under `game/` (e.g. `src/...`, `shaders/...`, `project.godot`). Every statement cites `file:line`.

---

## 1. Hazards When the Cat Stands at `(36, 1, 0)` (Most Dangerous First)

### 1.1 Cat teleports and rescues back into the house
- **`Cat._stay_safe` & stale `_safe` ring (`src/cat/cat.gd:445-462,155-169`)**: Every `0.25 s`, if `|x|>60`, `|z|>60`, `y<-1.0`, `y>30.0`, or `_buried > 3` (`9` in `FLOP`), the cat teleports to `_safe[0]` (oldest of 6 floor transforms). `Cat.teleport()` (`src/cat/cat.gd:155-169`) never clears `_safe`, so for `1.5 s` after entering `(36, 1, 0)`, `_safe[0]` is still inside the house.
  - *Workaround*: Keep all walkable geometry inside `x 15..58, z -40..40, y 0..29`; spawn on clear flat ground (`y >= 0`) and immediately overwrite `World.cat._safe.assign([World.cat.global_transform])` (GDScript `_` is convention only; if avoiding private fields, wait 1.6 s on flat open floor before exposing hazards).
- **`CatLeap._fall` rescues (`src/cat/cat_leap.gd:336-341`)**: If wedged mid-air (`_still > 0.2` and `deep >= 0.15`), teleports to `cat._safe[-1]`. If falling `_t > 4.0 s` (reachable in a `29 m` shaft), teleports `global_position + Vector3.UP * 0.1` and restarts the fall (mid-air stutter).
  - *Workaround*: Seed `_safe` on entry and keep unbroken vertical drops under `~22 m` (or catch with `float_on`/bounce pads).
- **`OpenCan` warp (`src/goat/hours/open_can.gd:74,97-116,232,269`)**: Any `tin_can` knocked over (or opened by Robin) opens a `4 s` warp window; pressing `meow` or `jump` teleports the cat back to `Props.INSIDE` inside the hidden house.
  - *Workaround*: On enter, call `Hours.me.can.stop()` and set `Hours.me.process_mode = Node.PROCESS_MODE_DISABLED` (stops `_input` and `_physics_process`). Restore `PROCESS_MODE_INHERIT` on leave.
- **`CatCamera.above` (`src/cat/cat_camera.gd:94`, `src/goat/porch/porch.gd:192`)**: Safe at `(36, 1, 0)` — `Porch.begin()` returns `-99.0` outside `Porch.AREA` (`x -7.40..-1.70, z 5.25..9.50`).

### 1.2 Garden & Porch meshes and physics bodies intruding into `x 15..58, z -40..40`
- **Visual intrusions under `World.house.garden`**:
  - `Garden._snow_cover` (`src/house/garden.gd:94-116`) spans `x,z ∈ [-90, 90]`; `Garden.height` (`src/house/garden.gd:85-89`) adds `+0.02 * max(d - 14, 0)` above `GROUND = -0.38`, rising to `+0.18 m` at `(36, 0)` and `+0.62 m` at `x = 58` — poking straight through floors at `y = 0`.
  - `Garden.NEIGHBOURS` (`src/house/garden.gd:1311-1317`): house #4 at `(30, 0, -4)` (`9×5×8 m` + wing) sits right beside `(36, 1, 0)`; house #2 at `(27, 0, 26)` (`10×5×8 m` + wing) fills the south-west quadrant; house #1 at `(9, 0, 38)` skirts `x = 15`.
  - `Garden.BARE_SPOTS` (`src/house/garden.gd:24`): bare tree at `(19.0, 0, -4.0)` (scale `1.4`). `Garden._trees` firs (`src/house/garden.gd:364`): `(15.0, 0, 29.0)` (scale `2.4`), `(24.5, 0, 16.1)` (`2.2`), `(22.0, 0, -10.2)` (`2.0`).
- **Visual intrusions NOT under `World.house`**: `Porch/BackGarden/Woodline` (`src/goat/porch/back_garden.gd:25`, `src/goat/porch/woodline.gd:7-11`) hangs under `Porch.now` (a direct child of `World.stage`, not `World.house`). Three groves + snow ridges up to `~10 m` high stand inside the box: `[9°, 57 m, ±14 m]` (`(56.3, 8.9)`), `[37°, 55 m, ±12 m]` (`(43.9, 33.1)`), `[315°, 55 m, ±14 m]` (`(38.9, -38.9)`).
- **Physics bodies check**: `Garden` creates zero physics bodies. `BackGarden._snow` (`src/goat/porch/back_garden.gd:39`, `src/house/garden.gd:10,92-93`) builds `Crust` only up to `snow_axis` index past `FENCE.end.x = 13.5` (`14.31 m`), and `BackGarden._boundary` walls stop at `x = 13.5` (`src/goat/porch/back_garden.gd:96`). `BackGarden._trees` skips `(19, 0, -4)` because `z < Porch.Z0` (`src/goat/porch/back_garden.gd:143`). **One body touches `x = 15.0`**: `Porch/GardenSolid` (`src/goat/porch/porch.gd:153`) is a `30×1×18 m` `StaticBody3D` spanning `x ∈ [-15.0, 15.0], y ∈ [-1.8, -0.8], z ∈ [5.3, 23.3]`.
  - *Workaround*: Hide **both** `World.house.visible = false` and `Porch.now.visible = false` (and set `Porch.now.process_mode = PROCESS_MODE_DISABLED` to stop `BackGarden._process`, `FeederGuest`, `SnowCat`, `Icicles`, `Snowman`). Keep new-place floors at `y >= 0.0` (safely above `GardenSolid`'s `y = -0.8`, or stay `x >= 15.1`). Restore both `visible` and `process_mode` on leave.

### 1.3 `Props._find_lost`, `Props.also`, `Props.room_of`, `ToyBody`, and `CatMouth`
- **Lost-prop rescue (`src/props/props.gd:16-17,141-158`)**: Every physics tick `_find_lost()` checks one prop in `Props.all`; if it is outside `Props.INSIDE` (`x -6.85..6.85, y -0.06..8.60, z -5.25..5.25`) AND outside `Props.also`, AND (`INSIDE.has_point(home.origin)` OR `y <= -0.4`), it teleports the prop back inside `x ∈ [-6.3, 6.3], z ∈ [-4.7, 4.7]`. Any carried house prop dropped at `(36, 1, 0)` vanishes home within `~6 s`; any new-place prop falling below `y = -0.4` also teleports into the house. `ToyBody._move` (`src/goat/toys/toy_body.gd:269`) enforces the same `Props.INSIDE`/`Props.also` box.
- **`Props.also` ownership trap (`src/goat/porch/porch.gd:191`)**: `Porch.begin()` already sets `Props.also = Porch.HERE`. Overwriting `Props.also` breaks porch props!
  - *Workaround*: Save `var saved_also := Props.also`, then set `Props.also = saved_also.merge(PLACE_AABB)` (covering `x 14.5..58.5, y -0.5..29.5, z -40.5..40.5`). Restore `Props.also = saved_also` on leave (first freeing or returning any house prop left in the new place).
- **`Props.room_of` clamping (`src/props/props.gd:39,55-56`) & `CatMouth` (`src/cat/cat_mouth.gd:74`)**: `Props.room_of(at)` clamps `x ∈ [-6.4, 6.4], z ∈ [-4.8, 4.8]`, mapping every prop in `x 15..58` to `&"office"` (`z < -1.0`) or `&"bedroom"` (`z >= -1.0`). `Props.make` immediately registers it with `World.house.view.attach(p.room, p)` and `World.house.shadows.follow(p, p.room)` (`src/house/visible_rooms.gd:46`). `CatMouth._physics_process` (`src/cat/cat_mouth.gd:74`) re-calls `Props.follow_room(holding)` every tick. If `VisibleRooms` hides `office`/`bedroom`, new-place props turn invisible!
  - *Workaround*: Disable `World.house.view` (hide `World.house` directly instead of per-room visibility), call `Props.leave_room(p)` (`src/props/props.gd:72`) and `RoomShadows.paint(p, 1)` on every new-place prop (and on `World.cat.holding` if carried across).

### 1.4 `VisibleRooms` and replay cameras (`OnceMore`, `PetCams`) re-showing the house
- **`VisibleRooms` (`src/house/visible_rooms.gd:79-101,155-164`)**: At `(36, 1, 0)`, `Plan.room_at(eye) == &"outside"` (`src/house/plan.gd:122-125`). Because `eye.x = 36` fails `eye.x < b.end.x` (`6.6`), `VisibleRooms.look()` falls into `else:` (`src/house/visible_rooms.gd:96`), marking **all 8 house rooms visible** and all house lamps `near = true`. Simultaneously, `_lamps(true)` sets `l.light.visible = false` for **any light registered in `World.light.lamps` at `x 15..58`** because `Plan.ROOMS` does not contain `&"outside"` (`src/house/visible_rooms.gd:155-164`).
- **`OnceMore` (`src/goat/replay/once_more.gd:261-265,296-315`)**: Any trick run `>= 300` offers `"Again?"` (`Tab`). Playing it sets `World.house.view.process_mode = PROCESS_MODE_ALWAYS` and calls `World.house.view.look(...)` (re-enabling house visibility), while `_best_place()` discards `&"outside"` camera spots.
- **`PetCams` (`src/goat/replay/pet_cams.gd:173,268`)**: `Bus.trick`/`moment`/`cat_launched`/`prop_fell` wake recording; `_shoot()` calls `_rooms()` -> `World.house.view.look(v._last)`, re-showing the house and burning a second `SubViewport` (`PetEye`).
  - *Workaround*: Set `World.house.view.set_process(false)` (or `PROCESS_MODE_DISABLED`); never add new-place lights to `World.light.lamps`; disable `OnceMore.me` (`_withdraw()` / `process_mode = PROCESS_MODE_DISABLED`) and `PetCams.me` (`process_mode = PROCESS_MODE_DISABLED`, stop active recording if rolling). On leave, re-enable them and call `World.house.view.look(World.cam.global_position)`.

### 1.5 `World.light`: exposure, moods, `gi_on`, cat fur vs props/`Mats`, sun & moon
- **Exposure runaway (`src/house/light.gd:153-163`, `src/house/bounce.gd:229`)**: Outside `GI_RECT[0..7]` or `y > 2.7`, `bounce.brightness()` returns `-1.0`, so `_adapt()` uses `sky_side.y` (winter sky). Exposure drifts wildly (`~0.45` at noon, `~7.3` at night) regardless of your place's lighting. Also `CatPaw._process` (`src/cat/cat_paw.gd:177`) divides prop hover-glow intensity by `World.light.exposure`.
  - *Workaround*: Set `World.light.set_process(false)` and `World.light.bounce.paused = true`; set both `World.light.env.tonemap_exposure` and `World.light.exposure` to your fixed value; restore on leave.
- **Moods & `Bus.spells_end` (`src/house/light.gd:123-125,280-303`)**: `World.light.mood(...)` drives `env.adjustment_color_correction`, and `Bus.spells_end` (fired on pause `Esc`, `Tab`, `sleep`, `title`, `quit`) immediately clears `_moods` and disables `env.adjustment_enabled`.
  - *Workaround*: Save `env.adjustment_*` (or avoid `World.light.mood` while `World.light` is paused, setting `env` properties directly and restoring on leave; if using `mood()`, re-apply after `&"paused"`).
- **`gi_on = 1` vs `gi_on = 0` — what cat fur, props & `Mats` surfaces actually look like**:
  - **With `gi_on = 1` at `x 15..58`**: `gi_candidates` (`shaders/house/gi.gdshaderinc:25-33`) returns `0`, so `gi_light` falls back to `mix(sky_side, sky_up/sky_down, |n.y|) * 0.8` (`gi.gdshaderinc:38`) and `gi_mirror` falls back to `gi_sky(dir)` (`gi.gdshaderinc:66,87`). **Trap**: `gi_shade()` (`gi.gdshaderinc:55-58`) calls `gi_dist()` (`gi_core.gdshaderinc:25`) on `gi_far` with `repeat_disable` (clamped at `u.x = 1.0`, the east wall `x = +7.2`). Across `y ∈ [-0.2, 3.0], z ∈ [-5.6, 8.0]`, surfaces and the cat receive phantom dark AO stripes cloned from the house's east wall!
  - **With `gi_on = 0`**:
    - *`Mats` surfaces & props* (`shaders/house/surface.gdshaderinc:56`, `planks.gdshader:99`, `velvet.gdshader:75`, `glass.gdshader:21`, `puddle.gdshader:57`, `print.gdshader:79`) skip writing `IRRADIANCE`/`RADIANCE`, falling back to `WorldEnvironment`: `AMBIENT_SOURCE_COLOR` `Color(0.5, 0.48, 0.45)` and **`REFLECTION_SOURCE_DISABLED`** (`src/house/light.gd:87-90`). Result: flat neutral ambient and **black/dead mirror reflections** on chrome, glass, brass, glazed ceramic, and puddles unless you set `env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY` (with your own sky) and tune `env.ambient_light_*`.
    - *Cat fur & hair (`shaders/cat/room.gdshaderinc:8-11,20`, `shaders/cat/fur_light.gdshaderinc:9-12,20`)*: `room_light()` returns `vec4(0.0)`, so `fur.gdshader` / `hair.gdshader` skip `IRRADIANCE` and fall back to Godot's environment ambient **without `SOFT_GAIN = 2.35`** and **without `soft_light()`'s plush rim and lock-tilt boost**, while keeping strong self-AO (`AO = exp(-cover_ * 0.11)`). Simultaneously, direct directional lights on fur are multiplied by **`SUN_GAIN = 0.30`** vs **`LAMP_GAIN = 1.0`** for omni/spot lights (`fur_light.gdshaderinc:20`). Result: **when `gi_on = 0`, the cat looks ~2.35× darker and flatter than props and `Mats` surfaces, especially under directional sunlight**. (Skin, eyes, nose, whiskers fall back normally.)
  - *Workaround*: Either (A) set `gi_on = 0.0`, swap `env.sky` / `env.ambient_light_source = BG`/`SKY` + `env.reflected_light_source = SKY`, and light the cat predominantly with **Omni/Spot lights** (`LAMP_GAIN = 1.0`, 3.3× stronger on fur than a `DirectionalLight3D`) + a subtle omni fill following `World.cat` on `light_cull_mask = World.SEE_CAT`; or (B) keep `gi_on = 1.0`, set custom `sky_up`/`sky_side`/`sky_down` uniforms, and place the walkable area outside the clamped `gi_far` band (`y > 3.0` or `z ∉ [-5.6, 8.0]`), restoring all globals on leave.
- **Sun, Moon, Sky, Fog & Dust (`src/house/light.gd:60-115,221-244`, `src/house/dust.gd:11`)**: `World.light.sun` and `moon` illuminate all of `World.stage`, have `directional_shadow_max_distance = 22.0` (too short for `43×80×29 m`), and `env.volumetric_fog_length = 14.0` cuts fog off mid-room.
  - *Workaround*: Save and hide `sun`/`moon` (or repurpose their transforms/energy/shadow distance) and save/override `env` (`sky`, `background_mode`, `ambient_*`, `reflected_light_source`, `volumetric_fog_*`, `tonemap_exposure`), hide `World.light.get_node("Dust")`, and restore everything + call `World.light._follow_clock(true)` on leave.

### 1.6 Shadows of loose things (`RoomShadows`, `RestingShadows`, `MoverLamps`, `LeafShadows`)
- **`World.cat` visual layer (`src/core/world.gd:16`, `src/house/mover_lamps.gd:33`)**: `World.cat` meshes live on `World.SEE_CAT` (`1 << 10`), NOT layer `1`. Standard Godot lights created by new code default to `light_cull_mask = 0xFFFFFFFF` and `shadow_caster_mask = 0xFFFFFFFF`, so they light and shadow both the cat and layer-1 props automatically — **as long as you do NOT register them in `World.light.lamps`** (doing so causes `VisibleRooms`, `RoomShadows`, and `MoverLamps` to strip `SEE_CAT` and toggle them off!).
- **`RoomShadows` (`src/house/room_shadows.gd:268-358`)**: Overwrites `sun`/`moon` `shadow_caster_mask` every frame (`room_shadows.gd:357`), moves resting props to `BIT[room]` (`office`/`bedroom`, layers `1<<5`/`1<<8`), and puts moving props on `StirLamps.LAYER`.
- **`RestingShadows` (`src/house/resting_shadows.gd:63`) & `LeafShadows` (`src/house/leaf_shadows.gd:44`)**: 8 `RestingShadows` nodes (under `World.house`) check all ~360 house props every frame and hide resting props' own shadow meshes (`throw_shadow(false)`).
  - *Workaround*: Pause `World.house.shadows.set_process(false)` and `World.light.get_node("MoverLamps").process_mode = PROCESS_MODE_DISABLED`; disable `RestingShadows`/`LeafShadows` children of `World.house` (or `World.house.process_mode = PROCESS_MODE_DISABLED` — check no house physics/interactables needed while away!). For any prop created in or brought into the new place, call `RoomShadows.paint(p, 1)` and `p.throw_shadow(true)`. Restore on leave.

### 1.7 `GardenDuel` waking inside `x 15..58, z 5.28..16.0`
- **Missing upper `x` bound (`src/goat/duel/garden_duel.gd:88-93`)**: `if p.z < 5.28 or p.x < -1.5 or p.z > 16.0:` has **no `p.x > ...` check**! Walking anywhere in `x 15..58, z 5.28..16.0` calls `_wake()`, spawning two full `SecondCat` skeletons (`rival`, `watcher`) and overriding `cat.attention`.
  - *Workaround*: Disable the `GardenDuel` node (`process_mode = PROCESS_MODE_DISABLED`) and emit `Bus.spells_end` (or call `_sleep(&"away")`) on enter; restore on leave.

### 1.8 Robin looking, calling, coming, and hearing (`Human`, `HumanMind`, `MindSenses`, `MindActs`)
- **`QUIET_FOR = 55 s` (`src/human/mind_acts.gd:55`) & global subtitles (`src/ui/hud.gd:298`)**: After 55 s unseen, Robin emits `"quiet"` — `Bus.human_said` prints subtitles on screen regardless of distance (`hud.gd:298` ignores `_at`) — and attempts to walk to `(36, 1, 0)`.
- **Signal-callback trap (`src/human/mind_senses.gd:153-181`, `src/human/human.gd:445`)**: Setting `World.human.process_mode = PROCESS_MODE_DISABLED` stops `_process`/`_physics_process` but **does NOT disconnect `Bus` signals** (`noise`, `mischief`, `cute`, `cat_meowed`, `cat_did`, `zoomies_changed`, `event_started`). Near `x = 15..20`, a loud break (`loud = 0.75`) or meow passes `loudness >= 0.05` (`0.75 / (1 + 100/40) * 0.30 = 0.064`), queueing `_best`, adding `findings` at `x > 15`, or firing `_stir()` (`Voice.say` + subtitle) if asleep.
  - *Workaround*: Disable `World.human.process_mode = PROCESS_MODE_DISABLED`, hide `World.human.visible = false`, AND save/set `World.human.set_meta(&"covered", true)` (`mind_senses.gd:180` scales `loudness` by `0.08` -> `< 0.05` even at `x = 15`; `human.gd:445` makes `sees()` return `false`). On leave, restore `&"covered"`, prune `World.human.mind.senses.findings` entries with `pos.x > 10.0`, reset `unseen_for = 0.0`, and restore `visible` and `process_mode`.

### 1.9 Outdoor sounds, wind, birds, reverb (`Ambience`, `Space`, `Music`) & house audio leaks
- **`Ambience` (`src/audio/ambience.gd:27-82`)**: Plays 2D `hush`, loops `wind` on the two nearest house windows (`office_east`, `bedroom_east`), plus birds, cars, dogs, snow slides, radiators, beams, fridge, and church bells.
  - *Workaround*: Save and set `Ambience.on = false` (`_quiet()` fades all loops out in `0.5 s`); restore on leave.
- **`Space` outdoor reverb (`src/audio/space.gd:14-15,59`)**: At `(36, 1, 0)`, `Plan.room_at == &"outside"`, mapping to `Space.KIND[&"outside"] == &"far"` (`size 0.46, damp 0.60, wet 0.34, predelay 14 ms`). Every footstep, impact, and meow in the new place gets wet distant-outdoor reverb on `Effects_far`/`Voice_far`/`Ambience_far`.
  - *Workaround*: Save and adjust the `AudioEffectReverb` on buses `Effects_far`, `Voice_far`, `Ambience_far` (`AudioServer.get_bus_effect(idx, 0)`) to match your new place's acoustics (or `wet = 0.085`, `size = 0.30` like `soft`), restoring exact `ECHO[&"far"]` values on leave.
- **`Music` (`src/audio/music.gd:10,88`)**: Save and set `Music.on = false` if you want silence or custom audio; restore on leave.
- **House sound leaks**: `RobotVac.now`, `Television.now`, `RecordPlayer.now`, `Porch.now`, `Visits.now`, `VisitorNight.now`, `Secrets` (`MumCalls`, `OrderShop`, `TalkingCan`) can emit 3D/2D audio or global subtitles unless paused/stopped on enter.

### 1.10 Day events (`vet`, `bath_day`), needs, sleep, save/load while away, and `Bus.spells_end`
- **Clock & day events (`src/sim/sim.gd:41`, `src/sim/director.gd`)**: Stopping `World.clock.running = false` halts `Director` events (`vet`, `bath_day`, `baking`, `snow_storm`, `fly`, `power_cut`, `bedtime` diary, `morning`).
- **`Needs._nap` ignores `frozen` (`src/sim/needs.gd:65,171-190`)**: `_nap(dt)` runs *before* `if frozen: return`! If the cat naps in the new place, `Cat._choose_pose` emits `Bus.spells_end(&"sleep")` (`src/cat/cat.gd:422`), `Needs._nap` sets `World.clock.speed = 24.0` (if clock running), and closes `World.ui.eyes.amount` to `0.46`.
  - *Workaround*: Set `World.sim.needs.process_mode = PROCESS_MODE_DISABLED` (plus save/set `needs.frozen = true` and `needs._lids = 0.0` / `World.ui.eyes.amount = 0.0`).
- **Save/load while away (`src/sim/sim.gd:117,173`, `src/ui/ui.gd:122-125`)**: `Sim._pack()` does not save cat position; `Sim._process` autosaves every `90 s`; `Ui.play()` spawns the cat on `"your bed"`. If the player quits or returns to title while in the new place, house/light/audio state would be left switched off unless you hook exit.
  - *Workaround*: Connect `Bus.spells_end` and `Bus.state_changed`: on `&"title"` or `&"quit"`, immediately run your **Leave** routine (restoring house, `World.light`, `Props.also`, `Ambience`, `Human`, `Clock`) *before* `Sim.leave()` writes the save (note `Spells` sits before `Ui` in the tree specifically for `NOTIFICATION_WM_CLOSE_REQUEST`, `src/core/spells.gd:21-23`).
- **`Bus.spells_end` during pause (`src/core/spells.gd:14-18`, `src/cat/cat.gd:134`, `src/house/light.gd:123`)**: Pressing `Esc` or `Tab` emits `Bus.spells_end(&"paused")`, which calls `World.cat.float_off()` and clears `World.light._moods`.
  - *Workaround*: Do **not** leave the place on `&"paused"`; instead ignore `&"paused"` for teardown, and on `Bus.state_changed(&"playing")` re-apply any active custom `float_on` or `light.mood`.

### 1.11 Room-naming notes, wishes, tricks, scents, and paw prints
- **`Wishes` (`src/sim/wishes.gd:136-159`)**: Ticks every `1 s`, sets `last_room = &"outside"`, emits `hear("room:outside")`, and counts `sec:top`/`sec:high` against house wishes. *Workaround*: `World.sim.wishes.set_process(false)` while away.
- **`Hud` wish note & `Scents` (`src/ui/hud.gd:344`, `src/ui/scents.gd:55-68`)**: The pinned note names house rooms, and holding `V` (`sense`) projects markers toward house wishes, Robin, and `LostBells`. *Workaround*: Hide `World.ui.hud._note` (if valid) and pause/hide `World.ui.hud.get_node_or_null("Scents")` (or `scents.process_mode = DISABLED` + `_clear()` + `show_eyes(0.0)`), restoring on leave.
- **`Tricks` calls `&"outside"` `"Garden"` (`src/goat/tricks/tricks.gd:74-92`, `src/ui/hud.gd:262`)**: Any trick run in `x 15..58` records `room = &"outside"`, overwriting Garden records and showing `"Garden record."` / diary `"Garden"`. *Workaround*: Either disable `Tricks.me.process_mode = PROCESS_MODE_DISABLED` (after `Tricks.me.run.finish()`) while away, or snapshot/restore `Tricks.me.records.rooms["outside"]` if you want live trick scoring without polluting Garden records.
- **`Prints.custom_aabb` (`src/props/prints.gd:34`)**: Hardcoded to `AABB((-13, -0.8, -5.3), (26.5, 3.2, 20.8))` — paw prints at `x 15..58` are frustum-culled! *Workaround*: Save and expand `World.stage.get_node("Prints").multimesh.custom_aabb` to merge `PLACE_AABB`; restore on leave.

### 1.12 `t_boot` and `user://boot_times.json`
- **`src/main.gd:41,49,54` & `src/ui/loading.gd:49`**: `main.gd` writes `user://boot_times.json` on normal launches and `--auto=t_boot` (other tests skip writing). New step names default to `0.3 s` estimate until recorded. Heavy eager generation at boot blows `t_boot`'s budget (`docs/ARCHITECTURE.md:107`: `<= 25 s` first start, `<= 12 s` cached) and alters `boot_times.json` for house runs.
  - *Workaround*: Keep the boot step tiny (`< 5 ms`, registering signals/triggers only) and build the new place's geometry/props lazily on first enter.

---

## 2. The Clean Switch

Assume `place_root: Node3D` holds your new place at `PLACE_AABB := AABB(Vector3(14.5, -0.5, -40.5), Vector3(44.0, 30.0, 81.0))` and `saved := {}` stores all snapshots. Connect `Bus.spells_end` once so `&"title"`/`&"quit"` invoke `leave_place(true)` immediately.

### Enter the place
```gdscript
# 1. End transient house spells & stop trick/replay/warp hooks before moving
Bus.spells_end.emit(&"place_enter")                                            # src/core/spells.gd:14
if Tricks.me: Tricks.me.run.finish()                                           # src/goat/tricks/tricks.gd:74
if Hours.me: Hours.me.can.stop(); Hours.me.process_mode = Node.PROCESS_MODE_DISABLED
if OnceMore.me: OnceMore.me._withdraw(); OnceMore.me.process_mode = Node.PROCESS_MODE_DISABLED
if PetCams.me: PetCams.me.process_mode = Node.PROCESS_MODE_DISABLED

# 2. Freeze clock, needs, wishes, Robin, and outdoor/house AI & gadgets
saved.clock_run = World.clock.running; World.clock.running = false             # src/core/clock.gd
saved.needs_frozen = World.sim.needs.frozen; World.sim.needs.frozen = true
World.sim.needs.process_mode = Node.PROCESS_MODE_DISABLED                      # src/sim/needs.gd:65
World.sim.wishes.set_process(false)                                            # src/sim/wishes.gd:136
saved.human_cov = World.human.has_meta(&"covered")
World.human.set_meta(&"covered", true)                                         # src/human/mind_senses.gd:180
World.human.visible = false; World.human.process_mode = Node.PROCESS_MODE_DISABLED
for n in [Porch.now, RobotVac.now, Television.now, RecordPlayer.now, Visits.now, VisitorNight.now]:
	if is_instance_valid(n): n.process_mode = Node.PROCESS_MODE_DISABLED
if Porch.now: Porch.now.visible = false                                        # hides BackGarden/Woodline
var duel := World.stage.get_node_or_null(^"GardenDuel")
if duel: duel.call(&"_sleep", &"away"); duel.process_mode = Node.PROCESS_MODE_DISABLED

# 3. Pause house visibility, shadows, bounce GI, and lighting; hide house + dust
World.house.view.set_process(false)                                            # src/house/visible_rooms.gd:67
World.house.shadows.set_process(false)                                         # src/house/room_shadows.gd:315
World.house.visible = false; World.house.process_mode = Node.PROCESS_MODE_DISABLED
World.light.set_process(false); World.light.bounce.paused = true               # src/house/light.gd:141, bounce.gd:173
World.light.get_node(^"MoverLamps").process_mode = Node.PROCESS_MODE_DISABLED
World.light.get_node(^"Dust").visible = false
saved.sun = World.light.sun.visible; World.light.sun.visible = false
saved.moon = World.light.moon.visible; World.light.moon.visible = false
saved.exposure = World.light.exposure; saved.env = _snapshot_env(World.light.env)
RenderingServer.global_shader_parameter_set(&"gi_on", 0.0)                     # or keep 1.0 if y>3 / custom sky_*
_apply_place_env(World.light.env); World.light.exposure = World.light.env.tonemap_exposure

# 4. Expand Props.also & Prints AABB; quiet Ambience/Music & tune *_far reverb
saved.also = Props.also; Props.also = saved.also.merge(PLACE_AABB)             # src/props/props.gd:17
var prints := World.stage.get_node_or_null(^"Prints") as MultiMeshInstance3D
if prints: saved.prints_aabb = prints.multimesh.custom_aabb; prints.multimesh.custom_aabb = saved.prints_aabb.merge(PLACE_AABB)
saved.amb = Ambience.on; Ambience.on = false                                   # src/audio/ambience.gd:7
saved.mus = Music.on; Music.on = false                                         # src/audio/music.gd:10
saved.far_reverb = _swap_far_reverb(0.30, 0.62, 0.085, 9.0)                    # src/audio/space.gd:14

# 5. Show place, move cat safely, reset _safe ring, and detach carried prop from house rooms
place_root.visible = true; place_root.process_mode = Node.PROCESS_MODE_INHERIT
saved.cat_xf = World.cat.global_transform
World.cat.teleport(Vector3(36.0, 1.0, 0.0), 0.0)                               # src/cat/cat.gd:155
World.cat._safe.assign([World.cat.global_transform])                           # src/cat/cat.gd:460
if World.cat.holding is Prop:
	Props.leave_room(World.cat.holding); RoomShadows.paint(World.cat.holding, 1)
```

### Leave the place
```gdscript
# 1. Return cat to house before restoring house collisions/visibility
var back: Transform3D = saved.cat_xf
World.cat.teleport(back.origin, back.basis.get_euler().y)
World.cat._safe.assign([World.cat.global_transform])
if World.cat.holding is Prop: Props.follow_room(World.cat.holding)

# 2. Hide & freeze the new place; return or free any loose props left there
place_root.visible = false; place_root.process_mode = Node.PROCESS_MODE_DISABLED
Props.also = saved.also
var prints := World.stage.get_node_or_null(^"Prints") as MultiMeshInstance3D
if prints: prints.multimesh.custom_aabb = saved.prints_aabb

# 3. Restore audio reverb, Ambience, Music
_restore_far_reverb(saved.far_reverb)
Ambience.on = saved.amb; Music.on = saved.mus

# 4. Restore GI, World.light env/sun/moon/dust, MoverLamps, house visibility & shadows
RenderingServer.global_shader_parameter_set(&"gi_on", 1.0)
_restore_env(World.light.env, saved.env)
World.light.exposure = saved.exposure; World.light.env.tonemap_exposure = saved.exposure
World.light.sun.visible = saved.sun; World.light.moon.visible = saved.moon
World.light.get_node(^"Dust").visible = true
World.light.get_node(^"MoverLamps").process_mode = Node.PROCESS_MODE_INHERIT
World.light.bounce.paused = false; World.light.bounce.hurry()
World.light.set_process(true); World.light._follow_clock(true)
World.house.process_mode = Node.PROCESS_MODE_INHERIT; World.house.visible = true
World.house.view.set_process(true); World.house.view.look(World.cam.global_position)
World.house.shadows.set_process(true)

# 5. Restore Robin (pruning any out-of-house findings), Porch, clock, sim, and goat modules
if not saved.human_cov: World.human.remove_meta(&"covered")
if World.human.mind:
	World.human.mind.senses.findings = World.human.mind.senses.findings.filter(func(f): return f.pos.x < 10.0)
	World.human.mind.senses.unseen_for = 0.0
World.human.visible = true; World.human.process_mode = Node.PROCESS_MODE_INHERIT
if Porch.now: Porch.now.visible = true
for n in [Porch.now, RobotVac.now, Television.now, RecordPlayer.now, Visits.now, VisitorNight.now, Hours.me, OnceMore.me, PetCams.me]:
	if is_instance_valid(n): n.process_mode = Node.PROCESS_MODE_INHERIT
var duel := World.stage.get_node_or_null(^"GardenDuel")
if duel: duel.process_mode = Node.PROCESS_MODE_INHERIT
World.sim.wishes.set_process(true)
World.sim.needs.frozen = saved.needs_frozen
World.sim.needs.process_mode = Node.PROCESS_MODE_INHERIT
World.clock.running = saved.clock_run
```

### What may simply keep running
- **`World` autoload (`src/core/world.gd:76-80`)**: Drives `game_time` and `cat_pos` shader globals needed by cat/prop shaders.
- **`World.cat` & all cat children (`CatBody`, `CatMotion`, `CatCamera`, `CatPaw`, `CatMouth`, `CatUse`, `CatStunt`, `CatFloat`, `CatSqueeze`)**: Fully world-space; no room checks.
- **`World.props` (`src/props/props.gd:114-137`), `Spills`, `Grains`, `PropShards`, `Prints`**: Work natively once `Props.also` and `Prints.custom_aabb` are expanded.
- **`Sfx` autoload (`src/audio/sfx.gd`), `CatSounds`, `RunSounds`**: Spatialized 3D audio and footsteps work anywhere once `*_far` reverb is tuned.
- **`Ui`, `Hud` (minus `Scents`/wish note), `Sim` (autosave/keepers/mischief), `Spells`, `Charms`**: Safe to leave running (`Bus.spells_end` on `&"title"`/`&"quit"` triggers your leave routine).
