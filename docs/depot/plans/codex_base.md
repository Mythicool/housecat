## A. Free space

**Decision: reserve the existing east box for the Depot, with exclusive activation and serialized construction as specified in C. Do not declare the west side empty.** This is a reuse decision, not a finding that west-side physics makes it impossible.

```gdscript
const FLOOR := 0.5
const LAND := AABB(Vector3(18.0, 0.5, -28.0), Vector3(36.0, 23.5, 56.0))
const BOX := AABB(Vector3(14.5, -0.5, -30.0), Vector3(43.5, 29.5, 60.0))
```

These exactly match `game/src/under/under.gd:13`. LAND ends at `(54,24,28)`; BOX ends at `(58,29,30)`.

- **West contains scenery:** bare trees at `(-16.5,0,18.5)` and `(-20,0,3)`, firs including `(-22,0,25)` and `(-24,0,-12)`, and a neighbouring house centred at `(-30,0,10)`. The snow mesh spans x/z **−90..90**. `game/src/house/garden.gd:23`, `:27`, `:391`, `:1351`, `:118`.
- **Those placements do not establish west-side solid obstacles.** Garden scenery is mesh construction; back-garden collision is separately generated around the fenced lawn. Its trunk builder selects only z **5.30..15.5**, excluding both western bare trees above. `game/src/goat/porch/back_garden.gd:34`, `:148`.
- **Porch/snow field are near the house:** deck x **−6.75..−2.35**, z **5.30..8.85**; snow field x **−7.40..−1.70**, z **5.25..9.50**. The broad `GardenSolid` reaches x **−15..15**, but y **−1.8..−0.8**, below the proposed BOX. `game/src/goat/porch/porch.gd:10`, `:19`, `:160`.
- **Backdrop is farther out:** woodland rings use radii **78 and 100 m**. Garden meshes disappear when `Away._house()` hides the house; porch scripts stop through `_modules()`, but house/module bodies deliberately remain in physics. `game/src/house/garden.gd:2138`; `game/src/under/away.gd:48`, `:129`, `:158`.
- **Correct the safety premise:** rescue uses `abs(x)>60`, `abs(z)>60`, `y<−1`, or `y>30`, not radial distance. It returns to `_safe[0]`, not necessarily home; Under replaces that history on transfer. RIDE/CARRIED/SQUEEZE bypass the check. `game/src/cat/cat.gd:459`; `game/src/under/under.gd:358`.

Source inspection only: no runtime overlap inventory or performance measurements were made.

## B. Reuse

**Decision: extend only the entry script; copy/adapt place-specific infrastructure; preload the few genuinely parameterized helpers.** Changing constants in a subclass is not a sufficient conversion of this implementation.

All files below are under `game/src/under/`; every top-level `.gd` is covered.

| File | Decision | Binding that matters |
|---|---|---|
| `start.gd` | **Extend** | Already extends main; connects `_with_the_under()` before `super()`. Migration targets only `"Housecat The Under"`. `game/src/under/start.gd:1`, `:9`, `:39`. |
| `boot.gd` | **Copy/adapt** | Preloads Under, tests `Under.now`, constructs Under. Use distinct `DepotBoot`, not inherited `Boot`. `game/src/under/boot.gd:4`, `:12`, `:18`. |
| `under.gd` | **Copy/adapt** | `now`, node name, keeper `"under"`, PARTS, ZONES, HERE/EAST, SOFT_AIR, helper preloads, `_extra()` path and return DOOR. `game/src/under/under.gd:13`, `:63`, `:78`, `:233`, `:323`. |
| `away.gd` | **Copy/adapt** | BOX, DOOR, HALL, ROOM, emitted `"under"` reason and `_modules()` exemption for stage/Under. `game/src/under/away.gd:6`, `:20`, `:159`, `:242`. |
| `things.gd` | **Copy/adapt** | BOX-wide collection, Away.DOOR, no owner filtering. Depot needs its own prop registry. `game/src/under/things.gd:5`, `:13`, `:51`. |
| `travel.gd` | **Preload unchanged** | Owner supplied to constructor; operates on World cat/camera. HURRY/FLAT_EYE/FAR are presentation choices, not Under coordinates. `game/src/under/travel.gd:5`, `:25`. |
| `way_in.gd` | **Copy/adapt** | Sofa LIP, sleeve/velvet coordinates, Air lighting, lens framing, automatic build after SOON=2 seconds. Replace with parcel/van entrance. `game/src/under/way_in.gd:9`, `:114`, `:232`, `:302`. |
| `way_out.gd` | **Copy/adapt** | Bellows AT, TOP, UNDER_SOFA, Away.DOOR; obtains travel from `under.way_in.travel`. `game/src/under/way_out.gd:8`, `:32`, `:228`. |
| `air.gd` | **Copy/adapt** | Crack positions, FALL, gold light, exposure, cave-light calculation, global shader writes and environment takeover. `game/src/under/air.gd:10`, `:187`, `:239`, `:303`. |
| `air_motes.gd` | **Copy/adapt if needed** | 16,000 particles, y=24, x≥18.5, fixed AABB and Under shader. Omit from initial Depot shell. `game/src/under/air_motes.gd:4`, `:19`, `:40`. |
| `close.gd` | **Copy/adapt if needed** | Injects Under shader includes and overrides irradiance/radiance with cave lighting; not merely a dirt treatment. Prefer ordinary Mats initially. `game/src/under/close.gd:8`, `:12`, `:32`. |
| `giant.gd` | **Copy/adapt if needed** | Close dependency, shared appearance caches, slow gravity, `"under"` metadata and PropLooks injection. Ordinary Depot parcels should use Props directly. `game/src/under/giant.gd:11`, `:224`, `:246`, `:260`. |
| `fine_kit.gd` | **Preload unchanged, optional** | Parameterized `times`; no place coordinates. Default `times=10` increases tessellation unnecessarily for ordinary parcels. `game/src/under/fine_kit.gd:4`, `:7`. |
| `shell_work.gd` | **Preload unchanged** | Calls supplied owner’s `aside`; worker receives Kit; mesh attachment stays outside worker. `game/src/under/shell_work.gd:4`, `:13`. |
| `shell.gd` | **Copy/adapt** | Fixed floor/walls/ceiling and automatically builds Overlook. `game/src/under/shell.gd:14`, `:23`. |
| `shell_floor.gd` | **Copy/adapt** | FROM, SIZE, WAYS, dust and buried giant objects. `game/src/under/shell_floor.gd:9`, `:21`, `:97`. |
| `shell_sky.gd` | **Copy/adapt** | UNDER=24, BEAMS, Air.NO_SUN and fixed board/crack arrangement. `game/src/under/shell_sky.gd:6`, `:8`, `:15`. |
| `shell_walls.gd` | **Copy/adapt** | Giant/Close materials and fixed wall, pipe and cable layout. `game/src/under/shell_walls.gd:4`, `:14`, `:114`. |
| `overlook.gd` | **Copy/adapt** | DECK, TOP, MOUTH, lamp coordinates and sleeve geometry. Replace with arrival belt. `game/src/under/overlook.gd:9`, `:28`. |

**Keep these exact existing interface shapes in the Depot contract:**

```gdscript
func build(hurry := false) -> void
func breath() -> void
func aside(work: Callable) -> void
func zone(id: StringName) -> Node3D
func part(id: StringName) -> Node
func kept(id: StringName) -> Dictionary
func pack() -> Dictionary
func unpack(d: Dictionary) -> void
# Each part:
func build(depot: Node3D) -> void
func wake() -> void
func sleep() -> void
func at_home(depot: Node3D) -> void
```

Owner signatures: `game/src/under/under.gd:97`, `:107`, `:115`, `:159`, `:207`, `:218`; part discovery/calls: `:124`, `:185`, `:333`, `:346`. Depot-specific scripts use preloads, without new `class_name`s.

## C. Both in one program

**Decision: one World/Sim/Props/Cfg/audio/camera stack, two independent place controllers, and one exclusive transition/build coordinator.**

1. **Boot through `res://depot.tscn`, retaining Main/Stage.** Its script extends `res://src/under/start.gd`. Override `func _with_the_under() -> void`, call `super()`, then synchronously install the lightweight Depot controller. Register its keeper before returning from this boot signal. Installing only after `await super()` in `_ready()` is later than test startup. `game/under.tscn:1`; `game/src/under/start.gd:17`, `:39`; `game/src/main.gd:35`.

2. **Use keeper key `"depot"` and a separate `Depot.now`.** Do not replace `"under"` or run a second Sim. Sim packs only registered keepers, so keep Under installed in the full program. Respect explicit test `--mods` selection separately. `game/src/under/under.gd:80`; `game/src/sim/sim.gd:140`; `game/src/under/start.gd:40`.

3. **Adapt `static func name_the_runs(is_inside: Callable) -> void` to ROOM=`&"depot"`; register once.** It disconnects/reconnects existing listeners to prepend its bill mutation. Two registrations coexist only because exactly one `inside` is true. Finish the old run before changing place identity. `game/src/under/away.gd:19`, `:242`; `game/src/under/under.gd:345`.

4. **Emit `&"depot"` for Depot boundary cleanup; retain ENDS=`title, quit, vet, bath_day`.** Do not treat every spell reason as a place exit: pause, sleep and carried also emit this signal. Do not add Depot’s own reason to its exit-trigger list. `game/src/core/spells.gd:14`; `game/src/cat/cat.gd:186`, `:424`; `game/src/under/under.gd:21`, `:79`.

5. **Never overlap the two Away transactions.** Both snapshot clock, needs, humans, visibility, Props.also and reverb. Fully restore the previous place before the next calls `go()`. Depot’s copied `_modules()` must exempt **Depot itself**, and stop Under’s entrance/home helpers while away; blindly retaining the Under exemption leaves those helpers active. `game/src/under/away.gd:91`, `:117`, `:129`, `:158`; `game/src/under/parts/sneeze.gd:64`.

6. **Serialize background construction.** Under already starts after two seconds—even on title—and its own budget is 3 ms, increasing to 60 ms when hurried **or inside**. Two copies do not share a budget. Cheapest contract: finish Under’s build before Depot creates shared-box props; build Depot only while both places are inactive, yielding at every breath while either transition owns the cat. `game/src/under/way_in.gd:114`; `game/src/under/under.gd:22`, `:159`, `:207`.

7. **Stopping processing does not cancel an awaited build.** The coroutines resume on SceneTree signals. Depot needs a build permission check inside its copied `breath()`/`aside()` flow; merely disabling its root cannot serialize it. `_job` is also a single task slot, so calls on one owner must remain sequential. `game/src/under/under.gd:211`, `:218`.

8. **Prop ownership must be explicit.** `Props.make()` parents beneath World.props, not the place. Under’s `put_away()` scans all props in BOX and skips `carried`, including claimed props. Finish Under construction first; keep dormant Depot props removed from Props.all; release machine claims before sleep. Depot’s adapted collector must handle its registered props plus deliberate imports, not everything in BOX. `game/src/props/props.gd:28`; `game/src/under/things.gd:13`; `game/src/props/prop.gd:187`.

9. **Dormancy means hidden + disabled Place + separately disabled loose props + explicit cleanup.** Require inherited process modes and `CollisionObject3D.DISABLE_MODE_REMOVE`; default REMOVE takes disabled collision objects out of physics. Signal callbacks still need `inside`/generation guards; stop audio handles explicitly. House bodies remain intentionally active. `game/src/under/under.gd:343`; `game/src/under/things.gd:22`; `game/src/under/parts/sound.gd:129`; [engine disable semantics](https://docs.godotengine.org/en/stable/classes/class_collisionobject3d.html#enum-collisionobject3d-disablemode).

10. **Keep Cfg as player settings.** `Cfg.put()` saves immediately and `_ready()` resets/reloads its values. Use it only for migration reload before boot, not temporary Depot exposure/FOV. Reverb buses `Effects_far`, `Voice_far`, `Ambience_far` are shared resources; snapshot/restore their properties. Give Depot sound identifiers their own prefix. `game/src/core/cfg.gd:19`, `:32`; `game/src/under/away.gd:8`, `:184`.

11. **Only one environment/camera owner at once.** Air replaces the existing WorldEnvironment, changes global fog dimensions, GI and coat-light globals; off restores the house, not another active place. Camera guide is one Callable; restore the prior guide only if still yours, and restore eyes/near/FOV/process state as applicable. `game/src/under/air.gd:209`, `:239`, `:270`; `game/src/under/travel.gd:159`, `:238`.

## D. Belts

**Decision: use stationary `StaticBody3D` conveyor surfaces for ordinary belts; reserve AnimatableBody3D for genuinely moving platforms. Copy only the necessary vinyl corrections.**

| Mechanism | What carries the cat / Props | Cost and slipping |
|---|---|---|
| Static surface with `constant_linear_velocity` | Engine platform velocity during cat `move_and_slide()`; contact friction accelerates rigid Props. Surface geometry stays fixed. | No per-body GDScript required for baseline carrying; rigid contacts still cost solver work. Props can slip/roll; cat locomotion grip is separately scripted. |
| Moving `AnimatableBody3D` | Engine estimates velocity from changing transform. Vinyl rotates one this way. | Transform/broadphase work per moving platform plus contacts. Appropriate for lifts/robots, unnecessary for an endless straight belt. |
| Vinyl `dancer.gd` | Engine carries first; dancer corrects circular drift, pins an idle local spot, adds slip/throw rules. | One cat controller after cat physics; optional `test_move()` for a nudge. Not the primary carrier. |
| Vinyl `platter.gd` assistance | Finds nearby rigid bodies, then adjusts velocity/spin or applies force. | O(k) per tick plus one bounded shape query every 0.12 s, max 64 candidates; bodies are explicitly awakened. |

Engine semantics: [StaticBody3D](https://docs.godotengine.org/en/stable/classes/class_staticbody3d.html#class-staticbody3d-property-constant-linear-velocity), [AnimatableBody3D](https://docs.godotengine.org/en/stable/classes/class_animatablebody3d.html), [platform following](https://docs.godotengine.org/en/stable/classes/class_characterbody3d.html#class-characterbody3d-property-platform-floor-layers).
Code: `game/src/cat/cat_ground.gd:39`, `:396`; `game/src/under/vinyl/platter.gd:29`, `:65`, `:107`; `game/src/under/vinyl/dancer.gd:27`, `:84`, `:118`.

**Straight belt, 0.4–3 m/s:**
- One box collider on `World.L_FURNITURE`, `collision_mask=0`; set `constant_linear_velocity = world_tangent * speed`. Animate only the mesh/shader surface. Cat already collides with furniture; no platform-floor-layer override exists in Cat’s constructor. `game/src/cat/cat.gd:102`.
- Mark `surf` with an existing surface name, e.g. `&"plastic"`; there is no rubber entry in CatGround.GRIP. Physical friction comes from PhysicsMaterial, independently of this metadata. `game/src/cat/cat_ground.gd:22`; `game/src/props/prop.gd:65`.
- On loading/restarting a belt, wake only overlapping, unclaimed cargo; frozen props cannot ride. Existing hook: `func touch(by: StringName, slowly := false) -> void`. Do not wake every prop every tick. `game/src/props/prop.gd:174`.
- If exact parcel spacing is required, use an optional contact-qualified tangential velocity controller, preserving normal velocity; do not copy the platter’s radial/centripetal terms. Its exact sticking and force branches are at `game/src/under/vinyl/platter.gd:126`.

**Roller lane:** use the same continuous collision deck with visual rollers. This avoids many cylinder contacts and edge probes; only an actual gameplay gap needs collision geometry. Cat probes/hops gaps and steps, so collider seams change behavior. `game/src/cat/cat_ground.gd:446`, `:519`, `:542`.

**Slope:** use a rotated box/convex ramp, tangent velocity along its plane, initially **≤30°** as a Depot contract. Cat permits 60° contacts, but several helper probes demand normal.y≥0.82; Props need enough friction to resist downhill gravity. For a gravity chute, scripted cat sliding is required: CatGround normally brakes idle horizontal velocity and supplies no continuous downhill drive. `game/src/cat/cat.gd:106`; `game/src/cat/cat_ground.gd:294`, `:352`, `:396`.

**Specify departure momentum separately.** Free falls use `move_and_slide()` and read velocity back; targeted leaps write transforms along an arc, and FLOP takes ground-relative velocity. Therefore blanket “engine handles every jump” and unconditional manual velocity addition are both wrong. If adding a departure adapter, follow dancer’s explicit `PLATFORM_ON_LEAVE_DO_NOTHING` ownership and add speed once via `func push(v: Vector3) -> void` for FALL; define FLOP/targeted-leap behavior separately. `game/src/cat/cat_leap.gd:205`, `:306`, `:375`; `game/src/cat/cat_stunt.gd:130`; `game/src/under/vinyl/dancer.gd:57`, `:147`.

No per-body millisecond figure is established by this audit.

## E. The cat in and under a box

**Decision: RIDE for sitting cargo, GROUND for wearing a box, and a controlled RIDE for the tube.**

**Open box riding a belt:** call the existing exact API:

```gdscript
func ride(on: Node3D, at := Transform3D.IDENTITY, how: StringName = &"loaf") -> bool
func get_off(v := Vector3.ZERO, by: StringName = &"") -> void
```

The box moves physically; CatStunt places the cat at `on.global_transform * at`, without a swept cat move. Keep `locked=false`; provide these optional owner hooks:

```gdscript
func steer(cat: Cat, stick: Vector2, dt: float) -> void
func get_off(cat: Cat) -> Vector3
func ride_words() -> String
func look_here() -> Vector3
```

Return box velocity from the owner’s `get_off`; CatStunt adds **2.9 m/s upward**. Add rider/box collision exceptions and remove them after separation. Sled demonstrates mass increase and exceptions, but its rowing/door behavior should not be inherited wholesale. `game/src/cat/cat.gd:203`; `game/src/cat/cat_stunt.gd:371`, `:406`, `:434`; `game/src/goat/toys/sled.gd:202`; `game/src/cat/cat_camera.gd:214`.

**Nest is an interaction, not a transport mode.** `Uses.Nest` offers nap/comfort and changes loaf to sleep after 2.2 s. Sled’s specialized Nest transitions into RIDE; its entry rejects moving sleds above 0.35 m/s. A Depot belt box needs its own entry rule. `game/src/props/uses.gd:365`; `game/src/goat/toys/sled.gd:46`.

**Box over the walking cat:** retain GROUND and normal physics. Claim/freeze the loose box, remove its collision layers while worn, and follow the cat with its visual shell. Use `driver: Callable` only if steering should change; its signature is `func(cat) -> void`. Save/restore the previous driver. Use `pace_by(who, factor)` and `look(who, values)` with a Depot-specific key, then clear both. PaperBag provides the implementation pattern. `game/src/cat/cat.gd:59`, `:219`, `:230`, `:307`; `game/src/goat/gadgets/paper_bag.gd:233`, `:365`.

Do not leave a solid lid intersecting the cat’s core: GROUND burial rescue can fire. Automatic crouching reads roof geometry; a collision-free worn shell must supply its desired pose separately. `game/src/cat/cat.gd:459`; `game/src/cat/cat_ground.gd:553`.

**Clear 40 m tube:** RIDE a Node3D path anchor; advance it on physics ticks. A straight run `(36,12,−20)` → `(36,12,20)` fits LAND. Temporarily lock controls, clear buffered jump with `jump_is_used()`, and suspend any previous driver; locked alone does not stop driver calls. Restore ownership on exit/abort and release with bounded velocity. RIDE bypasses safety rescue, so the controller must enforce endpoints. `game/src/cat/cat.gd:307`, `:328`, `:360`, `:461`; `game/src/cat/cat_stunt.gd:434`.

**Do not use FLOAT for a prescribed tube route.** Its existing kinds implement player-steered hover/free/hang and swept movement, not path following. `game/src/cat/cat_float.gd:18`, `:112`, `:141`.

**Closed-box camera:** `camera_only` is `World.L_CAMERA=1<<8`; it blocks camera queries without blocking the cat. Ordinary Prop layers are excluded from boom collision but included in visibility scoring, so an opaque prop box can cause searching/occlusion rather than a reliable interior view. `game/src/core/world.gd:14`; `game/src/cat/cat_camera.gd:105`, `:303`, `:416`.

Use an owned `guide: Callable` with signature `func(dt: float) -> bool` for the hand-hole/interior shot, restoring the previous guide afterward. `Travel.lead(place: Callable)` expects `[Transform3D, field_of_view]`, but refuses when `video/shake<=0`; essential closed-box visibility therefore needs its own non-moving fallback. `game/src/cat/cat_camera.gd:88`, `:225`; `game/src/under/travel.gd:159`, `:212`.

## F. Lives

**Decision: register an independent Depot keeper and give the third executable its own user-data folder; import once, preferring Under.**

Keeper contract:

```gdscript
func pack() -> Dictionary
func unpack(d: Dictionary) -> void
```

Register with `World.sim.keepers["depot"] = self` before life restoration. `{}` means reset/new life. Pack only JSON-compatible values; validate Depot’s own schema in `unpack`, and replace/reset retained dictionaries rather than letting parts retain stale references. Under already exposes a `restored()` signal for that purpose. `game/src/sim/sim.gd:23`, `:82`, `:179`; `game/src/under/under.gd:107`, `:115`.

**Do not modify Save.VERSION or Save.MORE.** Unknown keeper names use the wildcard dictionary schema; this is not thorough validation of arbitrary Depot fields. In particular, a top-level `"at"` is constrained to a numeric array. `game/src/sim/save.gd:114`, `:159`.

**First-start import contract:**
1. In Depot `_ready()`, before parent boot, call `World.read_args()` and skip automatic migration for tests/editor, matching Under’s behavior. Require the target folder to be `"Housecat The Depot"`. `game/src/under/start.gd:9`.
2. If target contains **any** `life.json`, `life_new.json`, `life_before.json`, or `life_writing.json`, import nothing—even if damaged. `game/src/under/start.gd:23`.
3. Search sibling **Housecat The Under** first: valid primary, then `_new`, then `_before`; only if none is usable search **Housecat** in that order. Validate using `static func _read(path: String) -> Dictionary`. Save’s normal read order supports these three candidates. `game/src/sim/save.gd:11`, `:55`, `:72`.
4. Copy the selected file to target `life_new.json`, validate the copy, then rename to `life.json`. Never rename/delete the source. Copy valid settings only when target settings are absent; reload Cfg before parent boot. `game/src/under/start.gd:26`.
5. Treat life-copy success separately from settings-copy success. Existing `inherit_life(source: String, target: String) -> bool` can return false **after committing life.json** if settings copying fails; do not interpret that as permission to import the fallback life. It also reads only source `life.json`, so recovery-aware migration needs an adapted helper. `game/src/under/start.gd:27`, `:31`, `:35`.

Set executable name/main scene in an isolated export project, as the Under exporter already does; changing the entry scene alone leaves `user://` belonging to Housecat. The existing exporter uses committed HEAD, so uncommitted Depot files would be omitted. `tools/under/export.sh:20`, `:24`.

This transfers life/settings, not referenced album media. The existing helper copies no media files; saved album entries contain file references. `game/src/under/start.gd:23`; `game/src/sim/save.gd:122`.

## G. The ten largest risks

| # | Decision: cheapest way around it | Concrete risk / evidence |
|---|---|---|
| 1 | **Serialize shared-box construction and track Depot props explicitly.** | Under’s area scan can steal/hide Depot cargo. `game/src/under/things.gd:13`; `game/src/under/under.gd:191`. |
| 2 | **Allow one transition/Away owner; fully return through house state between places.** | Nested snapshots restore stale clock, needs, Props.also, audio and environment. `game/src/under/away.gd:30`, `:117`, `:150`; `game/src/under/air.gd:209`. |
| 3 | **Register both keepers before wake-up; use a separate executable data folder.** | Unregistered sections disappear on next save; old executables know fewer keepers. `game/src/sim/sim.gd:140`, `:179`; `tools/under/export.sh:4`. |
| 4 | **Permit only one background builder; keep Depot bites ≤3 ms while playing.** | Independent budgets accumulate; Under permits 60 ms when inside, and awaiting coroutines survive disabled processing. `game/src/under/under.gd:207`, `:218`. |
| 5 | **Release claims, stop loops, guard callbacks, then disable the place.** | Claimed props count as carried and evade `put_away`; signals/audio can outlive processing. `game/src/props/prop.gd:187`; `game/src/under/things.gd:16`; `game/src/under/parts/sound.gd:129`. |
| 6 | **Use one continuous belt collider and bounded cargo membership.** | Physical rollers multiply contacts; Props already enable CCD/contact reporting. Platter documents a 1.3 ms full-list scan on another machine. `game/src/props/prop.gd:71`; `game/src/under/vinyl/platter.gd:118`. |
| 7 | **Define momentum separately for GROUND, FALL, targeted LEAP, FLOP and RIDE.** | These modes use different velocity/transform paths; copied dancer logic can double velocity. `game/src/cat/cat_leap.gd:205`, `:306`; `game/src/cat/cat_stunt.gd:130`, `:434`; `game/src/under/vinyl/dancer.gd:57`. |
| 8 | **Give every ride/worn-box effect one idempotent cleanup path.** | Driver, collision exceptions, face/pace overrides and locks are not collectively restored by teleport or Away. `game/src/cat/cat.gd:159`; `game/src/under/away.gd:94`; `game/src/goat/toys/sled.gd:310`. |
| 9 | **Provide a closed-box camera fallback independent of shake settings.** | Normal boom logic cannot guarantee an interior view; Travel.lead may decline entirely. `game/src/cat/cat_camera.gd:303`, `:416`; `game/src/under/travel.gd:161`. |
| 10 | **Use ordinary materials and a small local light setup initially.** | Close injects cave lighting; Air changes global GI/fog/exposure, including fog volume size 192×128. Blind reuse couples Depot appearance and GPU cost to Under. `game/src/under/close.gd:22`; `game/src/under/air.gd:239`, `:262`. |