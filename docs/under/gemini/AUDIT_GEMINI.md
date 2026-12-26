# Audit: Second Place (`x 15..58, z -40..40, y 0..29`) Without Editing Existing Files

Paths are relative to `game/` (`src/...`, `shaders/...`, `project.godot`) or repo root (`docs/...`).

## 1. Hazards at `(36, 1, 0)` (Most Dangerous First)

1. **Cat rescues & teleports home**
   - `Cat._stay_safe` (`src/cat/cat.gd:445-462`): every `0.25 s`, if `|x|>60`, `|z|>60`, `y<-1`, `y>30`, or `_buried > 3` (`9` in `FLOP`), teleports to `_safe[0]` (oldest of 6 floor transforms). `Cat.teleport()` (`src/cat/cat.gd:155-169`) does not clear `_safe`, so house positions linger in `_safe[0]` for `1.5 s`. *Fix*: Keep geometry in bounds, spawn on open flat ground (`y >= 0`), then call `World.cat._safe.assign([World.cat.global_transform])`.
   - `CatLeap._fall` (`src/cat/cat_leap.gd:336-341`): wedged mid-air (`_still > 0.2`, `deep >= 0.15`) warps to `_safe[-1]`; falling `_t > 4.0 s` (possible in a `29 m` shaft) warps `+0.1 m` up and resets fall. *Fix*: Seed `_safe` on entry; cap unbroken drops below `~22 m`.
   - `OpenCan` (`src/goat/hours/open_can.gd:74,97-116,232,269`): any knocked `tin_can` (or Robin opening one) opens a `4 s` warp; `meow`/`jump` warps the cat into `Props.INSIDE`. *Fix*: Call `Hours.me.can.stop()` and set `Hours.me.process_mode = PROCESS_MODE_DISABLED`; restore on leave.
   - `CatCamera.above` (`src/cat/cat_camera.gd:94`, `src/goat/porch/porch.gd:192`) is safe: returns `-99.0` outside `Porch.AREA`.

2. **Garden & Porch meshes and physics bodies in `x 15..58, z -40..40`**
   - `Garden._snow_cover` (`src/house/garden.gd:85-116`): spans `[-90, 90]`; `Garden.height` rises `+0.02 * max(d - 14, 0)` above `-0.38`, reaching `+0.18 m` at `(36, 0)` and `+0.62 m` at `x = 58` (pokes through `y = 0` floors).
   - `Garden.NEIGHBOURS` (`src/house/garden.gd:1311-1317`): house #4 at `(30, 0, -4)` (`9×5×8 m` + wing) sits beside `(36, 1, 0)`; #2 at `(27, 0, 26)` (`10×5×8 m` + wing); #1 at `(9, 0, 38)` touches `x = 15`.
   - Trees & fences: `BARE_SPOTS` (`src/house/garden.gd:24`) bare tree at `(19, 0, -4)` (`1.4×`); `_trees` firs (`src/house/garden.gd:364`) at `(15, 0, 29)`, `(24.5, 0, 16.1)`, `(22, 0, -10.2)`. Fences stop at `FENCE.end.x = 13.5` (`src/house/garden.gd:10`).
   - `Porch/BackGarden/Woodline` (`src/goat/porch/back_garden.gd:25`, `src/goat/porch/woodline.gd:7-11`): child of `Porch.now` (not `World.house`), placing 3 groves + snow ridges (`~10 m` high) at `(56.3, 8.9)`, `(43.9, 33.1)`, `(38.9, -38.9)`.
   - **Physics bodies**: `Garden` has none. `BackGarden/Crust` ends at `x = 14.31` (`src/goat/porch/back_garden.gd:39`, `src/house/garden.gd:92-93`), `_boundary` walls stop at `x = 13.5` (`back_garden.gd:96`), `_trees` skips `(19, 0, -4)` (`z < Porch.Z0`, `back_garden.gd:143`). **`Porch/GardenSolid`** (`src/goat/porch/porch.gd:153`) spans `x ∈ [-15, 15], y ∈ [-1.8, -0.8], z ∈ [5.3, 23.3]`, touching `x = 15.0` at `y = -0.8`.
   - *Fix*: Hide `World.house` and `Porch.now`, disable `Porch.now.process_mode`, keep floors at `y >= 0.0`. Restore on leave.

3. **`Props._find_lost`, `Props.also`, `Props.room_of`, `ToyBody`, `CatMouth`**
   - `Props._find_lost` (`src/props/props.gd:16-17,141-158`): rescues 1 prop/tick if outside `INSIDE` and `Props.also` and (`home` in `INSIDE` or `y <= -0.4`), clamping into `x ∈ [-6.3, 6.3], z ∈ [-4.7, 4.7]`. `ToyBody._move` (`src/goat/toys/toy_body.gd:269`) checks the same `INSIDE`/`also` box.
   - `Porch.begin()` owns `Props.also = Porch.HERE` (`src/goat/porch/porch.gd:191`); overwriting it rescues porch props.
   - `Props.room_of` (`src/props/props.gd:39,55-56`) clamps `x ∈ [-6.4, 6.4], z ∈ [-4.8, 4.8]`, mapping `x 15..58` props to `&"office"`/`&"bedroom"`, attaching them to `VisibleRooms` + `RoomShadows.follow` (`src/house/visible_rooms.gd:46`). `CatMouth._physics_process` (`src/cat/cat_mouth.gd:74`) re-calls `Props.follow_room(holding)` every tick.
   - *Fix*: Save `Props.also`; set `Props.also = saved_also.merge(PLACE_AABB)`; disable `VisibleRooms`; call `Props.leave_room(p)` (`props.gd:72`) and `RoomShadows.paint(p, 1)` on new-place/carried props. Restore `Props.also` on leave after clearing stray house props.

4. **`VisibleRooms` & replay cameras (`OnceMore`, `PetCams`)**
   - At `(36, 1, 0)`, `Plan.room_at == &"outside"` (`src/house/plan.gd:122-125`) and `eye.x = 36` misses `eye.x < 6.6` in `VisibleRooms.look` (`src/house/visible_rooms.gd:85-98`), forcing **all 8 house rooms visible** and house lamps `near = true`, while `_lamps` hides any `World.light.lamps` light at `x 15..58` (`visible_rooms.gd:155-164`).
   - `OnceMore.play` (`src/goat/replay/once_more.gd:296-315`) forces `view.process_mode = ALWAYS` and calls `look()`, while `_best_place` rejects `&"outside"`. `PetCams._shoot` (`src/goat/replay/pet_cams.gd:173,268`) calls `view.look()`.
   - *Fix*: `World.house.view.set_process(false)`, never add new-place lights to `World.light.lamps`, disable `OnceMore.me` (`_withdraw()`) and `PetCams.me`. Restore on leave and call `World.house.view.look(World.cam.global_position)`.

5. **`World.light`: exposure, moods, `gi_on`, cat fur vs props/`Mats`, sun & moon**
   - **Exposure (`src/house/light.gd:153-163`, `src/house/bounce.gd:229`)**: Outside `GI_RECT` or `y > 2.7`, `bounce.brightness()` returns `-1.0`, so `_adapt()` chases winter `sky_side.y` (`~0.45` noon, `~7.3` night). `CatPaw._process` (`src/cat/cat_paw.gd:177`) divides hover glow by `World.light.exposure`. *Fix*: Pause `World.light` and `bounce.paused = true`; set both `env.tonemap_exposure` and `World.light.exposure`.
   - **Moods (`src/house/light.gd:123-125,280-303`)**: `Bus.spells_end` wipes `_moods` and disables `env.adjustment_enabled`. *Fix*: Edit `env` directly while paused (or re-apply mood after `&"paused"`).
   - **`gi_on = 1` vs `gi_on = 0`**:
     - `gi_on = 1`: `gi_candidates` (`shaders/house/gi.gdshaderinc:25-33`) = `0` -> `gi_light` uses `sky_up/side/down * 0.8` (`gi.gdshaderinc:38`), **but** `gi_shade` (`gi.gdshaderinc:55-58`) samples `gi_far` with `repeat_disable` (`shaders/house/gi_core.gdshaderinc:3-4,25`), cloning east-wall AO across `y ∈ [-0.2, 3.0], z ∈ [-5.6, 8.0]`.
     - `gi_on = 0`: `Mats` surfaces & props (`shaders/house/surface.gdshaderinc:56`, `planks.gdshader:99`, `velvet.gdshader:75`, `glass.gdshader:21`) fall back to `WorldEnvironment` (`src/house/light.gd:87-90`: flat `AMBIENT_SOURCE_COLOR` `Color(0.5,0.48,0.45)` + **`REFLECTION_SOURCE_DISABLED`**, killing glass/metal reflections). **Cat fur & hair** (`shaders/cat/room.gdshaderinc:8-11,20`, `shaders/cat/fur_light.gdshaderinc:9-12,20`) lose `SOFT_GAIN = 2.35` and `soft_light()` rim/tilt while keeping self-AO (`exp(-cover_*0.11)`) and **`SUN_GAIN = 0.30`** on directional lights vs **`LAMP_GAIN = 1.0`** on omni/spot lights — rendering the cat **~2.35× darker and flatter** than props/`Mats`, especially under directional sunlight.
     - *Fix*: Either set `gi_on = 0.0`, configure `env` (`sky`, `ambient_light_source`, `reflected_light_source = REFLECTION_SOURCE_SKY`), and light the cat with **Omni/Spot lights** (`LAMP_GAIN = 1.0`) + optional `SEE_CAT`-masked fill omni; OR keep `gi_on = 1.0` with custom `sky_*` globals and keep walkable area outside the clamped `gi_far` band (`y > 3.0` or `z ∉ [-5.6, 8.0]`). Restore `gi_on = 1.0` and `env` on leave.
   - **Sun, moon, fog, dust (`src/house/light.gd:60-115,221-244`, `src/house/dust.gd:11`)**: `sun`/`moon` reach all of `World.stage` (`22 m` shadows, `14 m` fog). *Fix*: Save & hide `sun`/`moon`/`Dust`, swap `env`, restore + `World.light._follow_clock(true)` on leave.

6. **Shadows of loose things (`RoomShadows`, `RestingShadows`, `MoverLamps`, `LeafShadows`)**
   - `World.cat` meshes live on `World.SEE_CAT` (`1 << 10`, `src/core/world.gd:16`). Unregistered Godot lights default to mask `0xFFFFFFFF` and light/shadow cat + layer-1 props natively.
   - `RoomShadows` (`src/house/room_shadows.gd:268-358`) rewrites `sun`/`moon` `shadow_caster_mask` and moves props to `BIT[office/bedroom]` or `StirLamps`; 8 `RestingShadows` (`src/house/resting_shadows.gd:63`) loop ~360 `Props.all`/frame; `LeafShadows` (`src/house/leaf_shadows.gd:44`) polls doors; `MoverLamps` (`src/house/mover_lamps.gd:39`) raycasts house lamps.
   - *Fix*: Disable `World.house.shadows`, `World.house` (`PROCESS_MODE_DISABLED`), and `MoverLamps`; call `RoomShadows.paint(p, 1)` + `p.throw_shadow(true)` on new-place props. Restore on leave.

7. **`GardenDuel` waking in `x 15..58, z 5.28..16.0`**
   - `src/goat/duel/garden_duel.gd:88`: `if p.z < 5.28 or p.x < -1.5 or p.z > 16.0:` lacks an upper `p.x` bound, spawning two `SecondCat` rigs and grabbing `cat.attention`. *Fix*: Call `_sleep(&"away")` + `PROCESS_MODE_DISABLED`; restore on leave.

8. **Robin (`Human`, `HumanMind`, `MindSenses`, `MindActs`)**
   - After `QUIET_FOR = 55 s` (`src/human/mind_acts.gd:55`), Robin emits a global subtitle (`src/ui/hud.gd:298` ignores `_at`) and paths toward `(36, 1, 0)`.
   - **Signal trap (`src/human/mind_senses.gd:153-181`, `src/human/human.gd:445`)**: `PROCESS_MODE_DISABLED` does **not** stop `Bus` signal callbacks; loud breaks (`0.75`) near `x = 15..20` exceed `loudness >= 0.05` (`0.064`), adding `findings` or triggering `_stir()` voice/subtitles.
   - *Fix*: Disable & hide `World.human` AND set `World.human.set_meta(&"covered", true)` (`loudness *= 0.08`, `sees() = false`). On leave, restore `&"covered"`, filter `findings` to `pos.x < 10.0`, zero `unseen_for`, re-enable.

9. **Outdoor sounds, wind, birds, reverb (`Ambience`, `Space`, `Music`) & house audio**
   - `Ambience` (`src/audio/ambience.gd:27-82`) plays 2D `hush`, east-window `wind`, birds, cars, radiators, fridge, bells -> save & set `Ambience.on = false`.
   - `Space` (`src/audio/space.gd:14-15,59`): `Plan.room_at == &"outside"` picks `KIND[&"outside"] == &"far"` (`wet 0.34, size 0.46, predelay 14 ms`) on `Effects_far`/`Voice_far`/`Ambience_far` -> save & tune `AudioEffectReverb` on those buses, restoring `ECHO[&"far"]` on leave.
   - Save & set `Music.on = false` (`src/audio/music.gd:10`) if unneeded; disable `RobotVac`, `Television`, `RecordPlayer`, `Porch`, `Visits`, `VisitorNight`, `Secrets`.

10. **Day events (`vet`, `bath_day`), needs, sleep, save/load, `Bus.spells_end`**
    - `World.clock.running = false` pauses `Director` events (`vet`, `bath_day`, `baking`, `bedtime`, `morning`, `src/sim/sim.gd:41`).
    - `Needs._nap` (`src/sim/needs.gd:65,171-190`) runs even when `needs.frozen = true`, dimming `World.ui.eyes` (`0.46`) and emitting `Bus.spells_end(&"sleep")` (`src/cat/cat.gd:422`) -> disable `World.sim.needs` + `frozen = true`.
    - **Save/load (`src/sim/sim.gd:117,173`, `src/ui/ui.gd:122-125`)**: `Sim._pack()` omits cat position, autosaves every `90 s`, `Ui.play()` spawns on `"your bed"`. Hook `Bus.spells_end` (`src/core/spells.gd:14-23`): run full **Leave** immediately on `&"title"` or `&"quit"` (before `Sim.leave()` writes disk).
    - **Pause trap (`src/core/spells.gd:14-18`, `src/cat/cat.gd:134`)**: `Esc`/`Tab` emits `Bus.spells_end(&"paused")`, killing `float_on` and `World.light._moods`. Do not leave on `&"paused"`; re-apply active float/mood on `Bus.state_changed(&"playing")`.

11. **Room-naming notes, wishes, tricks, scents, prints**
    - `Wishes._process` (`src/sim/wishes.gd:136-159`) records `room:outside` -> `World.sim.wishes.set_process(false)`.
    - `Hud._note` (`src/ui/hud.gd:344`) and `Scents` (`V` key, `src/ui/scents.gd:55-68`) point to house rooms/Robin/`LostBells` -> hide `_note`, disable `Scents` (`_clear()`, `show_eyes(0.0)`).
    - `Tricks.room_name(&"outside")` returns `"Garden"` (`src/goat/tricks/tricks.gd:74-92`, `src/ui/hud.gd:262`), overwriting Garden records -> finish run & disable `Tricks.me` (or restore `records.rooms["outside"]`).
    - `Prints.custom_aabb` (`src/props/prints.gd:34`) culls past `x = 13.5` -> expand `multimesh.custom_aabb` on enter, restore on leave.

12. **`t_boot` & `user://boot_times.json` (`src/main.gd:41,49,54`, `src/ui/loading.gd:49`, `docs/ARCHITECTURE.md:107`)**
    - `main.gd` writes `TIMES` on normal runs and `--auto=t_boot`; unknown steps default to `0.3 s`. Heavy eager boot breaks `t_boot` budgets (`<= 25 s` first / `<= 12 s` cached). *Fix*: Keep boot step `< 5 ms` and build lazily on first enter.

---

## 2. The Clean Switch

Hook `Bus.spells_end` once so `&"title"`/`&"quit"` call `leave_place()`. `PLACE_AABB := AABB(Vector3(14.5, -0.5, -40.5), Vector3(44.0, 30.0, 81.0))`.

### Enter (22 steps)
```gdscript
Bus.spells_end.emit(&"place_enter")                                            # 1
if Tricks.me: Tricks.me.run.finish(); Tricks.me.process_mode = Node.PROCESS_MODE_DISABLED # 2
for n in [Hours.me, OnceMore.me, PetCams.me, Porch.now, RobotVac.now, Television.now, RecordPlayer.now, Visits.now, VisitorNight.now]:
	if is_instance_valid(n): n.process_mode = Node.PROCESS_MODE_DISABLED       # 3
if Hours.me: Hours.me.can.stop()                                               # 4
if OnceMore.me: OnceMore.me._withdraw()                                        # 5
var duel := World.stage.get_node_or_null(^"GardenDuel")
if duel: duel.call(&"_sleep", &"away"); duel.process_mode = Node.PROCESS_MODE_DISABLED # 6
saved.clock = World.clock.running; World.clock.running = false                 # 7
saved.frozen = World.sim.needs.frozen; World.sim.needs.frozen = true; World.sim.needs.process_mode = Node.PROCESS_MODE_DISABLED # 8
World.sim.wishes.set_process(false)                                            # 9
saved.cov = World.human.has_meta(&"covered"); World.human.set_meta(&"covered", true) # 10
World.human.visible = false; World.human.process_mode = Node.PROCESS_MODE_DISABLED # 11
World.house.view.set_process(false); World.house.shadows.set_process(false)    # 12
World.house.visible = false; World.house.process_mode = Node.PROCESS_MODE_DISABLED # 13
if Porch.now: Porch.now.visible = false                                        # 14
World.light.set_process(false); World.light.bounce.paused = true               # 15
World.light.get_node(^"MoverLamps").process_mode = Node.PROCESS_MODE_DISABLED  # 16
World.light.get_node(^"Dust").visible = false                                  # 17
saved.sun = World.light.sun.visible; saved.moon = World.light.moon.visible; World.light.sun.visible = false; World.light.moon.visible = false
saved.exp = World.light.exposure; saved.env = _snap_env(World.light.env); RenderingServer.global_shader_parameter_set(&"gi_on", 0.0) # 18
_apply_place_env(World.light.env); World.light.exposure = World.light.env.tonemap_exposure # 19
saved.also = Props.also; Props.also = saved.also.merge(PLACE_AABB)             # 20
saved.amb = Ambience.on; Ambience.on = false; saved.mus = Music.on; Music.on = false; saved.rev = _swap_far_reverb(0.30, 0.62, 0.085, 9.0) # 21
_expand_prints_aabb(PLACE_AABB); _hide_house_hud(true); place_root.visible = true; place_root.process_mode = Node.PROCESS_MODE_INHERIT
saved.cat_xf = World.cat.global_transform; World.cat.teleport(Vector3(36, 1, 0), 0.0); World.cat._safe.assign([World.cat.global_transform]) # 22
if World.cat.holding is Prop: Props.leave_room(World.cat.holding); RoomShadows.paint(World.cat.holding, 1)
```

### Leave (20 steps)
```gdscript
World.cat.teleport(saved.cat_xf.origin, saved.cat_xf.basis.get_euler().y)      # 1
World.cat._safe.assign([World.cat.global_transform])                           # 2
if World.cat.holding is Prop: Props.follow_room(World.cat.holding)             # 3
place_root.visible = false; place_root.process_mode = Node.PROCESS_MODE_DISABLED # 4
Props.also = saved.also; _restore_prints_aabb(); _hide_house_hud(false)        # 5
_restore_far_reverb(saved.rev); Ambience.on = saved.amb; Music.on = saved.mus  # 6
RenderingServer.global_shader_parameter_set(&"gi_on", 1.0)                     # 7
_restore_env(World.light.env, saved.env)                                       # 8
World.light.exposure = saved.exp; World.light.env.tonemap_exposure = saved.exp # 9
World.light.sun.visible = saved.sun; World.light.moon.visible = saved.moon     # 10
World.light.get_node(^"Dust").visible = true                                   # 11
World.light.get_node(^"MoverLamps").process_mode = Node.PROCESS_MODE_INHERIT   # 12
World.light.bounce.paused = false; World.light.bounce.hurry()                  # 13
World.light.set_process(true); World.light._follow_clock(true)                 # 14
World.house.process_mode = Node.PROCESS_MODE_INHERIT; World.house.visible = true # 15
World.house.view.set_process(true); World.house.view.look(World.cam.global_position) # 16
World.house.shadows.set_process(true)                                          # 17
if not saved.cov: World.human.remove_meta(&"covered")                          # 18
if World.human.mind: World.human.mind.senses.findings = World.human.mind.senses.findings.filter(func(f): return f.pos.x < 10.0); World.human.mind.senses.unseen_for = 0.0
World.human.visible = true; World.human.process_mode = Node.PROCESS_MODE_INHERIT # 19
if Porch.now: Porch.now.visible = true                                         # 20
for n in [Tricks.me, Hours.me, OnceMore.me, PetCams.me, Porch.now, RobotVac.now, Television.now, RecordPlayer.now, Visits.now, VisitorNight.now, World.stage.get_node_or_null(^"GardenDuel")]:
	if is_instance_valid(n): n.process_mode = Node.PROCESS_MODE_INHERIT
World.sim.wishes.set_process(true); World.sim.needs.frozen = saved.frozen; World.sim.needs.process_mode = Node.PROCESS_MODE_INHERIT; World.clock.running = saved.clock
```

### What may simply keep running
`World` (`game_time`/`cat_pos`, `src/core/world.gd:76-80`); `World.cat` & children (`CatBody`, `CatMotion`, `CatCamera`, `CatPaw`, `CatMouth`, `CatUse`, `CatStunt`, `CatFloat`, `CatSqueeze`); `World.props` (`src/props/props.gd:114`), `Spills`, `Grains`, `PropShards`, `Prints`; `Sfx`, `CatSounds`, `RunSounds`; `Ui`/`Hud` (minus `_note`/`Scents`); `Sim` (autosave/keepers/mischief), `Spells`, `Charms`.

---

## 3. Starting Without Changing `main.gd`

**`extends "res://src/main.gd"` overriding `_collect()` will NOT work.** `src/main.gd` has **no `_collect()` method** and **no reader thread** (`src/main.gd:30-56`). `_boot()` loops `const MODULES` inline (`src/main.gd:5,31-38`), sorts by `at`, updates `loading`, awaits each step, and writes `TIMES`. A subclass `_collect()` is dead code.

To inject steps without editing `main.gd`, override **`_boot()`** itself (`_ready()` dispatches `await _boot()` polymorphically at `src/main.gd:24`), or hook `World.booted` (`src/core/world.gd:4`, which runs *after* `loading.finish()`, missing the progress bar and `at` slots).

**Traps:**
1. **No `_collect()` hook (`src/main.gd:30-39`)**: Overriding `_boot()` must mirror its loading, timing, and `TIMES` logic.
2. **Entry point & `$Stage` (`project.godot:6`, `src/main.gd:13`)**: `project.godot` hardcodes `res://main.tscn`. Launching your subclass requires passing a custom `.tscn` to Godot (e.g. `godot res://my_main.tscn`) with a `Stage: Node3D` child for `World.stage = $Stage`.
3. **Background threads ("reader thread")**: Three concurrent loaders run alongside `_boot()`: `Sfx._ready()` (`src/audio/sfx.gd:54-67`, autoload before `main._ready`, parses `--mods=` independently and runs `_thread` for `bank_*.bin` — wait on `Sfx.ready_`/`filled` or use `Sfx.work()` at `at > 800`); `TexBaker.warm()` (`src/gen/tex_baker.gd:26`, `WorkerThreadPool` — run `Mats`/`TexBaker` steps at `at > 100`); `Bounce._init()` (`src/house/bounce.gd:51`, RD shaders). Steps touching `World.house`/`cat`/`sim`/`ui` need `at > 900` + null checks.
4. **`--mods=` (`src/main.gd:31,34`)**: Unconditionally appending your module breaks minimal runs (`--mods=core,gen,cat`) on null `World.house`/`World.sim`. Gate with `if wanted == "" or wanted.split(",").has("my_place"):` and null-check `World.*`.
5. **Loading screen & `boot_times.json` (`src/main.gd:41-55,65`, `src/ui/loading.gd:49-79`)**: `_make_loading()` loads `ui/loading.gd` regardless of `--mods=`; unknown steps default to `0.3 s`; `main.gd:54` writes `TIMES` on normal runs and `--auto=t_boot`, so heavy steps stall the bar and hurt `t_boot`.
6. **`--auto=` tests (`src/main.gd:27,71-78`)**: Runs `res://tests/%s.gd` after `World.booted`. Eager nodes, `Props.all` entries, or `keepers` on your custom scene can break house tests (`t_boot`, `t_shadows`, `t_stutter`). Build lazily on first enter.

---

## 4. What the New Place Can Use As It Is

Format: **Symbol** (`file:line`) — role. *Trap.*

### Building (`Kit`, `Mats`, `TexBaker`, `SdfMesher`)
- **`Kit`** (`src/gen/kit.gd:37-625`): `box`/`lathe`/`tube`/`extrude`/`trim`/`sheet`/`slab`/`pillow`/`add`/`build`/`spread`/`solid`/`mark` build bevelled meshes (one surface/material). *Trap*: `Kit.solid` defaults to `World.L_FURNITURE` (`kit.gd:594`); pass `World.L_WORLD` for floors/walls.
- **`Mats.of`/`plain`/`color`/`surf`** (`src/gen/mats.gd:74-114`): Cached `ShaderMaterial`s with `TexBaker` maps. *Trap*: Shared by key (`mats.gd:76`) — `.duplicate()` before editing; requires custom `env` at `gi_on = 0` (Section 1.5).
- **`TexBaker.warm`/`get_set`/`finish`** (`src/gen/tex_baker.gd:26-54`): GPU-bakes tileable albedo+relief `Texture2DRD` from `shaders/tex/*.gdshaderinc`. *Trap*: Gray placeholder until `await TexBaker.finish()`; fixed to `res://shaders/tex/` (`tex_baker.gd:10`).
- **`SdfMesher.new`/`mesh`/`dots`/`settle`/`free_all`** (`src/gen/sdf_mesher.gd:27-120`): Compiles GLSL `map`/`paint` on a local `RenderingDevice` into simplified meshes or surface dots. *Trap*: Must call `free_all()` (`sdf_mesher.gd:37`); never call `map()` inside `paint()`.

### Giant versions of prop looks
- **`PropLooks._build(k, f, kind, o)` & `PropLooks.of(kind, o)`** (`src/props/prop_looks.gd:26-32,85-100`): `_build` writes body `Kit` `k` and contents `Kit` `f`; `of()` caches and returns `Look` (`mesh`, `fill`, `shade`, `box`, `shapes`).
- **Scaling traps**: `PropLooks._make` clamps `o["size"]` fit to `[0.2, 5.0]` (`prop_looks.gd:54`). Pre-scaling `k.frame` breaks `PropShapesFigures` (resets/overwrites `k.frame`, `src/props/shapes_figures.gd:46,86,206,336`), `_toy_fit` (`src/props/shapes_kitchen.gd:1039`), and `_cloth_fit` (`src/props/shapes_living.gd:1132`) which rescale `k._bufs` to cm bounds. **Safest**: build unscaled via `PropLooks.of(kind, o)` and scale your own `MeshInstance3D` (avoids `Look.sight` `3.5..16 m` culling, `prop_looks.gd:58`; `Mats` metre-UVs stretch by `S`).
- **Looks needing textures, custom shaders, or live nodes**:
  - *Baked prints (`KitchenParts.make_prints()`)*: `milk_carton`, `cereal_box`, labelled `jar` (`src/props/shapes_kitchen.gd:1273,1322`).
  - *Custom `ShaderMaterial`s* (some sample `TexBaker` `smudge`): `glass`/`wine_glass`/`cup` (`drink`), `picture_frame` (`keepsake`), `snow_globe` (`snow_scene`), `egg` (`egg_shell`), `paper` test page (`print_test`), `cushion` (`cushion`), `paper_sheet`/`record` (`album`), `yarn_ball`/`feather` (`fibres`), `remote`/`controller`/`headphones` (`handset`), `binder`/`storage_box`/`parcel` (`archive_label`), `tape` (`tape`), `sticky_notes`/`calculator` (`stationery`), `comb`/`glasses` shades (`tortoise`, `src/props/frames.gd:16`), `perfume`/`shampoo`/`cotton_jar` (`perfume`/`shampoo`/`cotton_wool`), `plant_pot`/`plant` (`herb`/`houseplant`), `phone`/`letter` (`post`, `src/props/correspondence.gd:13`), `vase` (`vase_glaze`, `shapes_kitchen.gd:844`), `periodical` (`periodical`, `shapes_kitchen.gd:1061`), `bottle`/`milk_carton`/`cereal_box` (`packaging`, `shapes_kitchen.gd:1207`), `camera`/`alarm_clock`/`metronome` (`precision`, `shapes_living.gd:843`), `sock`/`slipper` (`homespun`, `shapes_living.gd:1126`), carton/household tin (`sundries`, `src/props/shapes_desk.gd:1244`), `coin` (`mint`, `shapes_desk.gd:1435`), `detergent_bottle`/`spray_bottle` (`laundry_label`, `shapes_desk.gd:1532`), `snow_head` (`snow_ball`, `src/goat/porch/snow_shapes.gd:31`).
  - *Live nodes*: `alarm_clock` (`ThreeOClock`, `src/goat/hours/three.gd:46`), `talking_can` (`TalkingCan`, `src/goat/secrets/talking_can.gd:74`), `pet_cam` (`PetCamShape.lamp`, `src/goat/replay/cam_shape.gd:34`).

### Furniture builders outside a room
- **Relocatable `(root, at: Transform3D)`**: `LivingSofa.sofa`/`armchair` (`src/house/furniture/living_sofa.gd:60`), `LivingTables.coffee`/`side`/`stand` (`src/house/furniture/living_tables.gd:25,75,97`), `LivingBooks.bookcase` (`src/house/furniture/living_books.gd:53`), `LivingPlants.monstera`/`fern`/`pothos` (`src/house/furniture/living_plants.gd:86`), `LivingCat.tree`/`bed`/`basket` (`src/house/furniture/living_cat.gd:12`), `LivingWalls.shelf`/`picture` (`src/house/furniture/living_walls.gd:10,83`), `LivingPiano.make`/`stool` (`src/house/furniture/living_piano.gd:20`), `LivingRug.make` (`src/house/furniture/living_rug.gd:18`), `LivingClock.make` (`src/house/furniture/living_clock.gd:14`), `Sled.box` (`src/goat/toys/sled.gd:94`), and low-level `KitchenParts` (`src/house/furniture/kitchen_parts.gd:61-108`). Kitchen/Bedroom/Office/Bath/Hall room pieces hardcode room coords (`src/house/rooms/*.gd`).
- **Critical `LivingKit` cache trap (`src/house/furniture/living_kit.gd:26,33-38,120,173`)**: `LivingKit.start(name)` loads the Living room's cached `.mesh` with `Living.AT` baked into its vertices, placing meshes in the Living room while colliders spawn at your `at`! *Fix*: Bracket calls with `LivingKit._fresh = true` ... `false` (`living_kit.gd:26,173`) to build fresh without overwriting cache. Skip `LivingTables.floor_lamp`/`table_lamp` and `LivingFire.make` (they call `World.light.add_lamp`, `living_tables.gd:153,221`).

### Cat control (`World.cat`) & metadata/groups
- **`cat.launch(v, by, spin)`** (`src/cat/cat.gd:192`, `src/cat/cat_stunt.gd:91`): Launches cat from any mode (incl. `FLOP`), emits `Bus.cat_launched`. *Trap*: Clamps to `11.0 m/s`, cancels `acts`/`climb`/`ride`.
- **`cat.flop()`** (`src/cat/cat.gd:196`, `src/cat/cat_stunt.gd:122`): Ragdoll `CatFlop`. *Trap*: Sets `cat.collision_layer = 0` (`cat_stunt.gd:151`); `flop`/`jump` exits.
- **`cat.ride(on, at, how)`** (`src/cat/cat.gd:203`, `src/cat/cat_stunt.gd:10`): Mounts any `Node3D` with optional `steer`/`get_off`/`ride_words`/`look_here`. *Trap*: `jump` dismounts unless `get_off()` launches and returns `Vector3.ZERO`.
- **`cat.float_on(how)` / `float_off(v)`** (`src/cat/cat.gd:211`, `src/cat/cat_float.gd:1-90`): `hover`/`free`/`hang` zero-G modes. *Trap*: `Bus.spells_end` (incl. `Esc`/`Tab`) calls `float_off()` (`cat.gd:134`).
- **`cat.pace_by(who, factor)`** (`src/cat/cat.gd:219`): Composable speed multiplier (`1.0` clears). *Trap*: Do not set `cat.pace` directly (`Needs._feel` overwrites it, `src/sim/needs.gd:97`).
- **`cat.weight`** (`src/cat/cat.gd:84,242`): Sets cat & ragdoll mass (`Cat.MASS = 4.2`). *Trap*: Restore `Cat.MASS` on leave.
- **`cat.look(who, values)`** (`src/cat/cat.gd:230`): Per-key `{"puff", "pupil"}` override (`{}` clears). *Trap*: Highest across callers wins (`cat.gd:236`).
- **`cat.driver`** (`src/cat/cat.gd:79,289`): `Callable(cat)` modifying `wish`/`running`/`sneaking` each tick. *Trap*: Single slot — chain & restore prior `driver`.
- **Metadata & groups**: `bounce` float `0..1` (`src/cat/cat_bounce.gd:17`; *trap*: shakes nearby props & emits `Bus.trick`); `surf` `StringName` (`src/core/world.gd:65`, `kit.gd:612`; *trap*: defaults to `&"wood"`); **`climbable` is a GROUP** (`add_to_group(&"climbable")`, not metadata, `src/cat/cat_climb.gd:48`; *trap*: scans `4 m` every 30 ticks); `scratch = true` (`src/house/furniture/living_sofa.gd:147`; *trap*: max 4 ancestor hops, `interact.gd:80`); `gi`/`gi_size`+`"gi"` (`src/gen/kit.gd:613`; *trap*: ignored outside `GI_FROM..GI_FROM+GI_SPAN`, `gi_core.gdshaderinc:3-4`).

### Gameplay, NPCs, audio, saving, and world signs
- **`Interact`** (`src/props/interact.gd:12-83`): Subclass, set `verb`/`prompt`/`spot`, call `put_on(parent, at, radius)`. *Trap*: `can(cat)` polls `10 Hz` within `0.36 m` (`src/cat/cat_use.gd:33,57`).
- **`SecondCat.make(under, how, seen, casts)`** (`src/goat/rival/second_cat.gd:55-115`): Pooled full cat clone (`&"smokey"`/`&"maple"`/`&"socks"`). *Traps*: `seen` defaults to layer `1`; setting `big` requires `c.cat.size = c.big` (`second_cat.gd:39`); `release()` does not reset `big` (`second_cat.gd:96-107`).
- **`Bus.trick` & `Tricks`** (`src/goat/tricks/tricks.gd:40,74,92`): Drives combo runs & HUD strip. *Trap*: `&"outside"` maps to `"Garden"` (`tricks.gd:92`).
- **`Sfx` & `Synth` — custom sound without changing `names.gd`?** **Yes**: queue `Sfx.work(func(y: Synth) -> void: ...)` (`src/audio/sfx.gd:93`), build a `Score`, call `var r := y.render(score)` (`src/audio/synth.gd:42`), wrap `var w := Bank.wav(r[0].pcm, r[0].loop)` (`src/audio/bank.gd:85`), then either play via `Sfx.play_stream(w, own, loud, pos)` on main thread (`src/audio/sfx.gd:145`) OR insert into `Sfx.bank.takes[&"id"] = [[w, loud]]` and `Sfx.bank.rows[&"id"] = ["","","",1,db,opts]` (`src/audio/bank.gd:11-12`) inside `Sfx.work()` (runs after `bank.save()` at `sfx.gd:79`, leaving `bank_*.bin` intact) to use `Sfx.play`/`loop`. *Trap*: `Sfx._thread` is null in headless or `--mods=` without `"audio"` (`sfx.gd:59-60`); never touch nodes inside `Sfx.work()`.
- **`Music`** (`src/audio/music.gd:8-11,51,123`): Control `on`, `tension`, `wild`, `visit()`, `breathe()`. *Trap*: `tension`/`wild < 0` restores automatic tracking (`music.gd:89`).
- **`World.sim.keepers`** (`src/sim/sim.gd:22,126,161`): Register `keepers["my_place"]` (`pack()`, `unpack(d)` with `{}` = new life) before `wake_up()` (`at > 650`). *Trap*: Skipped in tests unless `--life` (`sim.gd:109`).
- **`Paper` & `Ink` for 3D signs** (`src/ui/paper.gd:12,25,98`, `src/ui/ink.gd:28,114`): 2D `Control`s (`paper`/`ink` shaders) — render in a `SubViewport` (`transparent_bg = true`, `UPDATE_ONCE`) onto a 3D quad via `ViewportTexture`. *Trap*: `Paper._draw()` extends `ROOM = 26 px` outside `size` (`paper.gd:12,99`), so pad viewport `>= 52 px` and place `Paper` at `(26, 26)`.

---

## 5. Costs While Away and Which Switch Saves the Most

Without the Section 2 switch, these systems keep burning per-frame time at `(36, 1, 0)` (largest first):

1. **`World.light.bounce` — Biggest GPU cost (`src/house/bounce.gd:190-245`, `src/house/light.gd:141-150`)**: Dispatches 3D probe raymarch, `VIEW = 256` room cubemaps + 5 blur mips every 2nd frame, 3×3D texture copies, and async GPU readback every 4th frame. **Switch**: `World.light.bounce.paused = true` + `World.light.set_process(false)`.
2. **`World.house` + `VisibleRooms` + `Garden` + `Porch` — Biggest draw/shadow cost (`src/house/visible_rooms.gd:96`, `src/house/garden.gd:2350`, `src/goat/porch/woodline.gd:14`)**: `VisibleRooms` hits `else:` at `x = 36`, drawing all 8 rooms, house lamps, `Garden` (**4 `GPUParticles3D` = 5,900 snow flakes**), and `Porch`/`BackGarden`/`Woodline` plus their shadow passes. **Switch**: `World.house.view.set_process(false)`, `World.house.visible = false`, `Porch.now.visible = false`, hide `sun`/`moon`.
3. **8× `RestingShadows` + `LeafShadows` + `RoomShadows` + `MoverLamps` — Biggest house CPU cost (`src/house/resting_shadows.gd:63`, `src/house/leaf_shadows.gd:44`, `src/house/room_shadows.gd:250-358`, `src/house/mover_lamps.gd:39-103`)**: Loops `~360` `Props.all`/frame, polls leaves, casts window ray-fans + up to 5 lamp rays every other frame (`~0.6+ ms` CPU). **Switch**: `World.house.process_mode = PROCESS_MODE_DISABLED`, `World.house.shadows.set_process(false)`, `MoverLamps.process_mode = PROCESS_MODE_DISABLED`.
4. **`World.human` — Biggest character CPU cost (`src/human/human.gd`, `src/human/mind_acts.gd:44`)**: Full IK skeleton, cloth/hair, pathing, senses. **Switch**: `World.human.process_mode = PROCESS_MODE_DISABLED` + `visible = false`.
5. **`GardenDuel` + `OnceMore` + `PetCams` (`src/goat/duel/garden_duel.gd:88`, `src/goat/replay/once_more.gd:155`, `src/goat/replay/pet_cams.gd:173,268`)**: Two `SecondCat` rigs in `z 5.28..16`, `20 Hz` snapshots, 2nd `SubViewport` (`PetEye`). **Switch**: `PROCESS_MODE_DISABLED` on all three.
6. **House gadgets & `goat/*` ticks**: `BackGarden`, `FeederGuest`, `RobotVac`, `Television`, `RecordPlayer`, `LampSwing`, `Needs`, `Wishes`, `Ambience`, `Music` (`ToyBody`/`TableCloth` already self-sleep when still, `src/goat/toys/toy_body.gd:66`, `src/goat/toys/cloth_trick.gd:131`). **Switch**: Disable as in Section 2.

**Top switches**: GPU = `World.light.bounce.paused = true` + `World.house.visible = false` + `Porch.now.visible = false`; CPU = `PROCESS_MODE_DISABLED` on `World.house`, `World.human`, and `MoverLamps`.

**Unavoidable active cost**: `World._process` (`src/core/world.gd:76`), `World.cat` (body/motion/camera/paw/mouth/use), `Props._physics_process` (`1` prop/tick, `src/props/props.gd:143`), `Sfx._process`, `Hud._process`.
