# Housecat: The Goat Layer — Master Implementation Plan

## 1. Pitch

Housecat already nails the velvet-pawed realism of being a small gray cat in a December home; the Goat Layer turns that believable house into a tactile slapstick stunt-box without breaking a single quiet morning. One button lets Smokey collapse into a physics-driven ragdoll fur-missile, chain wall-kicks and mid-air flips between rooms, tug heavy objects or Robin's wool socks with a spring-loaded bite, and weaponize everyday appliances into absurd launchers. Every spilled puddle, loose runner rug, spinning office chair, and popped toaster becomes a repeatable comedy setup that sends both mugs and Robin flying—pure Looney Tunes pratfalls, zero injury. Live torn-receipt stunt combos, micro-slow-mo freeze frames, 15 hidden Golden Toy Mice, five house secrets, and five toggleable collar-charm powers reward players for squeezing every corner of all seven rooms twenty times over. Play calmly and nothing changes; lean into the chaos and the house becomes the funniest 132-square-metre skatepark on Earth.

### The first ten minutes, minute by minute

- **Minute 1:** Wake in the cat bed, trot into the kitchen, swat a mug off the counter—wait, hold `Shift`+`LMB` for a Power-Swat: a 40 ms hitstop freezes ceramic dust mid-air as the mug whistles across the checkered tile, slapping a torn-receipt combo ticker onto the screen.
- **Minute 2:** Sprint down the hall and tap `X` (Flop): Smokey collapses sideways at 5 m/s, bowls through three entry boots like duckpins, and pops back onto four paws (`Space`) before sliding to a halt.
- **Minute 3:** Notice the glowing kitchen toaster lever, hop onto the counter, swat it down—2.2 s of ticking coils, then *KA-CHING!*—Smokey and two slices of toast erupt 2.1 m straight onto the top of the wall cupboards.
- **Minute 4:** Spot a faint brass glint and wind-up tick behind the kitchen pot: snatch **Golden Mouse #1** (`+150`), then dive off the cupboards holding `X` + `A` for a 360° barrel roll onto the hall runner—the runner itself surfs 1.8 m across the floor!
- **Minute 5:** Spill a glass of milk in the kitchen arch, meow (`Q`) to lure Robin in, and watch Robin's wool sock shoot skyward in a 140 ms auto-slow-mo pratfall while their coffee mug arcs overhead and Smokey bats it mid-air.
- **Minute 6:** Sprint into the living room, jump onto the velvet sofa cushion holding `Space`—*BOING!*—trampoline straight onto the fireplace mantel, chain a wall-kick off the brick chimney, and land in a `Ctrl` belly-slide for a **New Living Room Record (740 pts)**.
- **Minute 7:** Triple-swat the humming robot vacuum into **Turbo Mode** (red blinking LED, 2.9 m/s), hold `F` (Sticky Bite) onto its bumper, and waterski face-down across the hall right past a baffled Robin.
- **Minute 8:** Discover the office swivel chair spins faster with every lap—wind it to 18 rad/s, tap `X`, and whip centrifugally through the office doorway into the utility room's open dryer; tumble 2 seconds and burst out puffed up with **Static Fluff**, orbiting three socks and a coin.
- **Minute 9:** Hold `V` (Cat Senses), follow a second brass glint under the bed to snag **Golden Mouse #2**, unlocking your first collar charm (**Banshee Bell**); equip it via `1` and hold `Q` in the kitchen to blast three cupboards open with a sonic meow.
- **Minute 10:** Pry open the fridge door, latch onto the glistening **Roast Chicken** on the middle shelf, and bolt through the arch with Robin sprinting behind you—only to slip on the bathroom soap bar you batted into the hall two minutes ago.

---

## 2. Diagnosis

### What makes Goat Simulator fun for hours vs. Housecat today

| Pillar | Goat Simulator | Housecat today | Gap |
|---|---|---|---|
| **Self-inflicted physics comedy** | Ragdoll button, absurd momentum, bouncy tumbles | Always lands upright (`cat_leap.gd:268`); never tumbles (`cat_leap.gd:235`) | No flop/tumble, no launchers, no bounce |
| **Kinetic combo flow** | Live trick feed, air flips, manuals, slow-mo | Post-hoc stickers after 0.35 s gather (`mischief.gd:10`), multiplier capped at `8×` | No mid-air tricks, no live bank/bail tension |
| **Tether toy (Tongue)** | Lick anything, drag humans, hang from vehicles | `CatMouth` only carries small `c`-flag props (`cat_mouth.gd:101`) | No spring tether to heavy props, vacuum, or Robin |
| **NPC slapstick** | People trip, spin, launch, react to stunts | Robin is an immovable `AnimatableBody3D` (`human.gd:94`); `stumble` just slows walking | Robin never slips, falls, or drops mugs |
| **Toys & secrets per corner** | Hidden trophies, trampolines, cannons, mutators | 10 realistic set pieces; zero hidden collectables or toggleable powers | No reason to revisit corners or experiment |
| **Believable baseline** | Cartoon sandbox | Extraordinary realistic house, fur, sound, Robin's day | **Keep 100% intact**—makes absurdity 10× funnier |

### Where existing code stands in the way (`file:line`)

- **`src/cat/cat.gd:13,105-109,138-140,215-224`:** `Mode` lacks `TUMBLE`; physics body is a single 7.5 cm `SphereShape3D` on a `CharacterBody3D` (no angular momentum or bounce); `is_busy()` blocks `CatPaw`/`CatMouth` off-ground; `_unhandled_input` has no flop, slow-mo, or power keys.
- **`src/cat/cat_ground.gd:12,21-22,256,287-297`:** `GRIP` is a static `const` ignoring wet puddles (`Spills.at_paw`) or soap; line `256` (`vel = got.limit_length(want.length())`) erases external launch/boost velocities on the very next tick; `_push()` caps prop shove at `1.2×` gentle share and returns `0.0` against Robin's `solid`.
- **`src/cat/cat_leap.gd:173-201,235,268-269,282,332,344-365`:** `_fly()` forces deterministic `CatArc` positions with zero air-spin; `_fall()` violently rights roll every tick (`exp(-13.0 * dt)`); **`kick_off` checks `kind == &"hop"` (`:282`) then sets `kind = &"kick"` (`:332`), single-handedly blocking wall-kick chains**; `touch_down()` snaps upright with zero bounce or belly-slide carry.
- **`src/cat/cat_motion.gd:104,117-128` & `src/cat/cat_motion_air.gd:153-168`:** `_start_again` snaps paws/tail above `16 m/s`; `CatMotionRig.write()` overwrites all bones kinematically every frame; `_right_itself` fights intentional flips.
- **`src/cat/cat_camera.gd:173,195`:** `_soft.y` clamps tightly (`±0.4 m`) and `fov` only widens `+8°`; no stunt zoom-out or 1st-person auto-bail during tumbles.
- **`src/cat/cat_paw.gd:74-76,178` & `src/cat/cat_mouth.gd:55,101`:** Paw refuses swats off-ground or above `1.2 m/s` and caps hit speed at `2.3 m/s`; Mouth ignores non-`can_carry` bodies and cannot spring-tether.
- **`src/props/prop.gd:165-183`:** `_integrate_forces` only checks `other as Prop`—a mug flying at Robin's ankles never notifies `World.human`.
- **`src/human/human.gd:94,220-227` & `src/human/human_trip.gd:315`:** `solid` has `collision_mask = 0` and no `shove()`; `stumble()` only dims speed (`×0.35`) with a 25 s cooldown and never drops held items (`hands.let_fall` already exists at `human_hands.gd:159`!).
- **`src/sim/mischief.gd:10,113-121` & `src/sim/save.gd:40`:** Mischief batches over 0.35 s, decays items 3+ to `0.3×`, and caps multiplier at `8×`—no live trick bank; **`Save._read()` wipes any save whose `version != VERSION`**, a fatal trap if anyone bumps `VERSION`.

### Three pushbacks on `BRIEF.md`

1. **Performance budget is too loose in the brief:** `1.5 ms` average and `50 ms` max spike will break `t_stutter` (33 ms limit) and push total script time over the 5 ms i7-2600K cap (`docs/ARCHITECTURE.md`). Hold the Goat Layer to **≤ 1.0 ms average** and **≤ 8 ms max event spike**.
2. **Do not build multi-bone Jolt `PhysicalBone3D` ragdolls for Smokey or Robin:** `CatBody` uses 32 fur-shell layers driven by `CatMotionRig.write()`; a multi-bone ragdoll will invert fur shells, eat 2+ ms on Sandy Bridge, and break Robin's 34-row `MindDay`. Use a **single `RigidBody3D` capsule tumble proxy + procedural spring-flail** for Smokey (`0.08 ms`), and **authored kinematic slip/pratfall poses + `HumanHands.let_fall()`** for Robin (`0.05 ms`).
3. **Keep "silly powers" visually diegetic:** Glowing purple auras or laser eyes would ruin the December realism. Make every power a **physical collar charm** (built in `Kit`) whose effect is realistic objects obeying absurd physics (acoustic shockwave, 18 kg chonk mass, static cling, superball elasticity, catnip moon-gravity).

---

## 3. Features, Ranked by Fun for the Work

### 1. Ragdoll Flop & Pop-Up (`X`) — **Size M**
- **First 2 s:** Tap `X` at 5 m/s → 35 ms hit-hitch, collar bell jingles furiously, Smokey collapses sideways into a tumbling gray bowling ball across oak (`skid_wood` + soft `bonk_comic`), scattering 3 props; tap `Space` (after 120 ms) → 180 ms spring-snap onto four paws with a 0.28 m hop.
- **The joke:** A dignified photorealistic housecat choosing to turn off its skeleton mid-stride.
- **20th-time hook:** Aiming flop slides into mug clusters, chaining pop-ups into wall-kicks, and bailing out of failed jumps for slapstick saves.
- **Multiplies:** #2 (Combo/Bail), #3 (Air Flips), #5 (Trampoline), #7 (Robin Slip), #10 (Tether Waterski), #15 (Superball/Chonk).
- **Build:** `src/goat/cat_tumble.gd` spawns a reusable `RigidBody3D` proxy (capsule `r=0.085, h=0.34`, `continuous_cd=true`, `bounce=0.38`, `friction=0.22`, `L_CAT` colliding `SOLID|L_PROPS|L_HUMAN`) enabled only in `Cat.Mode.TUMBLE`. Syncs `cat.global_position` to proxy; `CatMotion` adds procedural spring-flail + wide pupils + lolling tongue (`tongue=0.8`). Camera tracks smoothed proxy origin only (zero roll). Auto-triggers for 0.65 s on `hit_speed > 4.8 m/s`.
- **Risk:** Tunneling under low sofas. Mitigate: clamp proxy speed `≤ 11 m/s`, run `Cat._stay_safe` at 15 Hz, verify `finder._room_at()` on pop-up.
- **Test:** `t_goat_motion --only=flop`: sprint → flop → knock 3 props → pop-up cleanly without `rescues > 0`.

### 2. Live Trick-Combo Ticker & Micro-Slow-Mo (`B` / Auto-Clutch) — **Size S**
- **First 2 s:** Chain any two stunts → torn receipt scrap slides onto bottom-center (`WALL KICK +25`, `BACKFLIP +40`, `×2`), vibraphone tick climbs +1 semitone per link; hit a big slam → 140 ms auto-slow-mo at `0.28×` `Engine.time_scale` freezes flying shards like a sports photo, then stamps `BANKED 315!` on landing.
- **The joke:** Turning domestic vandalism into a Tony Hawk receipt printed in dry cat sarcasm.
- **20th-time hook:** Risk/reward greed—pushing a 6-trick line to `×8` before your paws touch down, or hitting `B` (4 s rechargeable slow-mo) to frame a mid-air mug bat.
- **Multiplies:** Every feature (#1–#16).
- **Build:** `src/goat/combo.gd` listens to `Bus.trick` + `Bus.mischief`; tracks pending chain (grace window 2.6 s on ground/slide, infinite in air); banks on calm landing into `Mischief.today` (bypassing `0.3×` decay & raising cap to `12×`) or bails on unrecovered crash (`WORTH IT` consolation 25%). `src/goat/slowmo.gd` drives `World.slow_mo()` (45 ms ease-in, 90 ms ease-out, audio pitch clamp ≥ `0.55`). `src/ui/combo_hud.gd` draws torn `Paper.NOTE` scrap via `Ink`.
- **Risk:** `Engine.time_scale` breaking audio or timers. Mitigate: clamp `time_scale ∈ [0.28, 1.0]`, force `1.0` on pause/title, drive slow-mo timer with `ignore_time_scale = true`.
- **Test:** `t_goat_sim --only=combo,slowmo`: emit 4 tricks → verify receipt total, multiplier, bank into `Mischief.today`, and clean `time_scale == 1.0` restore.

### 3. Mid-Air Flips, Infinite Wall-Kick Chains & Belly-Slide — **Size M**
- **First 2 s:** Sprint down the hall, tap `Space`, hit the left wall (`kick_wall` + camera kick), hold `D`+`Space` to rebound off the right wall (rising pitch + `+15%` lift), hold `S` in air to tuck a crisp 360° backflip (`whoosh_flip`), land holding `Ctrl` to belly-slide 2.5 m across the kitchen tile keeping the combo alive!
- **The joke:** Gravity-defying parkour performed by a slightly guilty 4.2 kg housecat in a hallway.
- **20th-time hook:** Finding unbroken floor-is-lava routes from bedroom wardrobe to kitchen cabinet tops.
- **Multiplies:** #1 (Flop), #2 (Combo), #5 (Trampoline), #8 (Toaster), #12 (Golden Mice), #14 (Room Records).
- **Build:** `src/cat/cat_leap.gd`: allow `kick_off()` from `kind in [&"hop", &"kick", &"fall"]` (up to 4 chained kicks, +15% `vy` per bounce, 0.18 s cooldown per normal); disable auto-righting (`:268`) while player holds spin direction + `Shift`/`X`, accumulating `cat.spin` (every `5.4 rad` emits `Bus.trick(&"flip", "Backflip", 40, pos)` or `"Barrel Roll"`). `src/cat/cat_ground.gd`: landing with `sneaking` held and `flat_speed > 3.0 m/s` starts a 1.8 s belly-slide (`GRIP × 0.22`) that preserves `GoatCombo`. `CatMotionAir` tucks legs during spins.
- **Risk:** Clipping through ceiling/doorframes on 4th wall-kick. Mitigate: keep `cat.ray` headroom check (`cat_leap.gd:324`) and cap upward `vy ≤ 7.2 m/s`.
- **Test:** `t_goat_motion --only=chain,flip`: hall double wall-kick + 360° flip + belly-slide emits 3 tricks, zero rescues.

### 4. Power-Swat & Mid-Air Batting — **Size S**
- **First 2 s:** Hold `Shift`+`LMB` (or tap `LMB` mid-air/running) → 0.25 s high-cocked paw windup (ears flat) → *THWACK!* 40 ms hitstop + camera punch (`0.22`) rockets a mug at 7.5 m/s across the room—or bats a popping slice of toast mid-flight like baseball (`MID-AIR BAT +90`).
- **The joke:** A tiny fuzzy paw packing a Major League slap.
- **20th-time hook:** Batting dropped mugs, flying baubles, and toaster bread through doorways at Robin's ankles.
- **Multiplies:** #2 (Slow-Mo), #7 (Robin Slip), #8 (Toaster), #11 (Printer Cannon).
- **Build:** `src/cat/cat_paw.gd`: relax `:74` to allow swat while running (`speed < 7.5`) and in `LEAP`/`FALL`; add `power_swat()` (`3.6×` impulse capped at `11 m/s` for toys, `7.5 m/s` for mugs/books); if `target` has `absf(linear_velocity.y) > 0.6` and `not stands`, emit `Bus.trick(&"midair_bat", "Mid-Air Bat", 90, at)` + `slowmo.pulse(0.35, 0.10)`.
- **Risk:** Breaking slow-push precision. Mitigate: slow push stays untouched when standing still (`speed < 0.35`) and holding plain `LMB` without `Shift`.
- **Test:** `t_goat_props --only=power_swat`: launch prop > 5 m/s, bat airborne prop, verify `midair_bat` signal and no wall tunneling.

### 5. Sofa Cushion Trampoline & Bed Spring-Bounce — **Size S**
- **First 2 s:** Jump off the bookcase onto the moss-green sofa holding `Space` → deep coil *BOING-THWUMP*, dust burst, nearby cushions hop 12 cm, and Smokey springs 2.1 m high straight onto the fireplace mantel (`SOFA CATAPULT +50`).
- **The joke:** Normal furniture secretly hiding Olympic springboards.
- **20th-time hook:** Three-bounce bed escalation (`1.0×` → `1.25×` → `1.5×`) to bonk the bedroom paper ceiling lamp and chain into wardrobe flips.
- **Multiplies:** #1 (Flop), #3 (Flips), #12 (Golden Mice), #14 (Dares).
- **Build:** `src/goat/launchers.gd` listens to `cat.landed(fall_speed, height)`: if `floor_body` belongs to `Sofa`/`Armchair`/`MattressSheetPillows`/`Duvet` and `(height > 0.65 or Input.is_action_pressed(&"jump") or cat.mode == Mode.TUMBLE)`, call `cat.launch(flat * 1.15 + Vector3.UP * clampf(4.6 + bounce_streak * 0.85, 4.6, 6.8))`, play `boing`, hop nearby props (`Props.near(pos, 0.9)`). Calm walk/nap never triggers it.
- **Risk:** Accidental bounce when trying to curl up. Mitigate: requires `height > 0.65 m` OR holding `Space` on touchdown.
- **Test:** `t_goat_world --only=trampoline`: drop 0.9 m onto sofa → rebounds > 1.7 m, triggers `Bus.trick`.

### 6. Turbo Robot Vacuum Rodeo & Bumper Slingshot — **Size S**
- **First 2 s:** Swat the vacuum button 3× in 2 s → 3 ascending beeps, LED flashes angry red, brush blurs, motor whines (`pitch 1.8`), and the disc tears across the kitchen at `2.9 m/s` launching loose shoes; press `Space` during a wall-bump while riding → **slingshots Smokey at 7.5 m/s**!
- **The joke:** Turning a polite chore appliance into a homicidal bumper-car.
- **20th-time hook:** Riding Turbo Vacuum into Robin's shins or waterskiing behind it with Sticky Bite (#10).
- **Multiplies:** #1 (Flop), #7 (Robin Slip), #10 (Tether), #14 (Room Records).
- **Build:** `src/props/set/robot_vac.gd`: add `turbo_left := 0.0` (18 s), `set_turbo(on)`. In turbo: `SPEED` scales to `2.9`, `SPIN` to `5.5`, bumper hits apply `3.5×` impulse to `Prop`s, colliding `World.human` calls `human.slip()`, and jumping off within 0.35 s of `_bump()` calls `cat.launch(out * 7.5 + Vector3.UP * 3.8)` (`VACUUM SLINGSHOT +100`).
- **Risk:** Vacuum clipping through doors at 2.9 m/s. Mitigate: run 2 sub-steps in `_hits` during turbo and stop if `_hits` detects `L_WORLD`.
- **Test:** `t_goat_props --only=turbo_vac`: 3 swats → speed > 2.5 m/s, bump launches prop, slingshot launches cat.

### 7. Slapstick Robin: Slip, Pratfall & Drop-Explosion — **Size M**
- **First 2 s:** Robin's wool sock hits spilled milk (or a 6 m/s flying cat bowls their shins) → 120 ms auto-slow-mo, *slip_whistle* + gasp, feet kick forward, both hands toss their coffee mug 1.2 m upward (`hands.let_fall`), Robin sit-splats onto the oak with crooked glasses, stares silently at Smokey for 1.6 s ("...SMOKEY."), then stands up cleanly.
- **The joke:** The patient human audience finally losing their dignity to physics—and still forgiving you.
- **20th-time hook:** Setting Rube Goldberg traps (soap + puddle + meow lure) and mid-air batting whatever Robin drops.
- **Multiplies:** #1 (Flop), #2 (Slow-Mo), #4 (Mid-Air Bat), #6 (Turbo Vac), #9 (Slippery Floors), #10 (Sock Tug), #15 (Banshee Meow).
- **Build:** `src/human/human.gd`: add `slip(impulse: Vector3, cause: StringName) -> bool` and `shove()` proxy on `solid`; 12 s `_slip_cd`; blocked while `posture != &"stand"`. `src/human/human_motion_poses.gd` + `human_motion.gd`: add `posture = &"fallen"` (3-keyframe pratfall: feet-up 0.25 s → sit-splat 0.35 s → dazed sit 1.6 s → `rise()`). `src/human/human_trip.gd`: scan `Spills.at_paw()` + nearby `&"soap"`/`&"bauble"`/`&"ball"` under feet (no 25 s random gate when hazard is real!). `src/human/mind_acts.gd` + `mind_words.gd`: add `pratfall` (`REACT`, `s.most=6.0`) and `stunt_wow` (Robin claps/laughs when seeing a 250+ combo!).
- **Risk:** Breaking Robin's daily schedule or leaving them stuck inside a cabinet. Mitigate: clamp pratfall slide to `HumanMap.can_stand()`, hard timeout 6 s, always set `_again = true`.
- **Test:** `t_goat_human --only=slip,recover`: walk Robin across puddle while holding mug → drops mug, emits `Bus.human_fell`, stands cleanly and completes next `MindDay` station.

### 8. Spring-Loaded Toaster & Kettle Steam Updraft — **Size S**
- **First 2 s:** Swat the kitchen toaster lever → *click*, orange heating glow, 2.2 s suspense tick → *KA-CHING!* ejects two toasted `bread` props AND launches Smokey (or perched mugs) at `6.8 m/s` straight onto the upper cabinets (`TOASTER LAUNCH +75`). Swat the stove kettle → 3 s rising whistle → 2.5 s vertical steam column (`+18 m/s²` updraft) that floats a jumping/flopped cat across the kitchen!
- **The joke:** Kitchen hardware calibrated to orbital-escape velocity.
- **20th-time hook:** Loading mugs/eggs onto the toaster before popping, or chaining Toaster → Kettle Updraft → Fridge Top → Living Room Sofa.
- **Multiplies:** #3 (Air Flips), #4 (Mid-Air Bat), #5 (Sofa), #12 (Golden Mice).
- **Build:** `src/goat/launchers.gd`: attach `Interact` + `shove()` hitboxes at `KitchenPlaces` toaster (`-2.27, 0.90, -4.78`) and kettle (`STOVE + 0.145, 0.96, 0.170`). Emissive coil quad + procedural steam particle `MultiMesh` (zero new `Light3D`s). Launches `World.cat` (`cat.launch`) and `Props.near(top, 0.18)`.
- **Risk:** Launching Smokey into the kitchen ceiling collider. Mitigate: tune `vy = 6.2 m/s` (apex `2.15 m`, safely under `Plan.CEIL = 2.6 m`).
- **Test:** `t_goat_world --only=toaster,kettle`: trigger toaster with cat on top → reaches `y > 1.8 m`; kettle updraft lifts falling cat.

### 9. Slippery Puddles, Soap Rockets & Surfable Runner Rugs — **Size M**
- **First 2 s:** Sprint onto the kitchen/hall runner rug and tap `Ctrl` or `X` → the woven runner itself slides 1.8 m across the floor (`rug_slide`), bulldozing bowls and shoes ahead of you (`RUG SURFER +65`); step on the bathroom soap bar → *ZING!* the soap fires 9 m/s out from under your paw and leaves your soles ice-slick (`GRIP = 1.8`) for 4 s!
- **The joke:** Turning house rugs into snowboards and soap into a high-velocity projectile.
- **20th-time hook:** Surfing from the hall straight into Robin's shins, or skating across a milk spill in a 360° drift.
- **Multiplies:** #1 (Flop), #3 (Belly-Slide), #7 (Robin Slip), #14 (Dares).
- **Build:** `src/cat/cat_ground.gd`: query `Spills.at_paw(p)` (throttled 10 Hz) to drop `GRIP` to `1.8` and apply `1.22×` slide momentum; `cat.slip_factor` decays over 4 s after touching `&"soap"`. `src/goat/rug_surf.gd`: wraps the kitchen runner (`KitchenCloth.runner`) and hall runner (`HallDetails.rugs`) in a sliding `AnimatableBody3D` carrier (`max_travel = 2.0 m`, collides `L_WORLD|L_FURNITURE|L_PROPS|L_HUMAN`, shoves props, trips Robin, gently resets only when Robin tidies or next morning).
- **Risk:** Runner blocking a door swing. Mitigate: clamp runner bounding box outside `Plan.OPENINGS` door arcs.
- **Test:** `t_goat_world --only=rug_surf,soap`: sprint-slide on runner moves > 1.0 m and pushes bowl; soap contact launches soap > 5 m/s.

### 10. Sticky Bite & Tug-of-War (Hold `F`) — **Size M**
- **First 2 s:** Hold `F` near a heavy cereal box, sofa cushion, robot vacuum, or Robin's sock → crisp cloth-latch bite, Smokey's jaws lock onto the local anchor via a damped spring (`k=65 N/m`, max 28 N), neck strains taut, paws scramble on wood as you drag a 1 kg milk carton—or tap `X` while latched to a spinning chair/vacuum to **waterski**!
- **The joke:** Goat Simulator's iconic tongue, translated into stubborn, jaw-locked feline determination.
- **20th-time hook:** Hammer-throwing heavy props by spinning + releasing `F`, tugging Robin's sock to trigger a pratfall, and skiing behind Turbo Vacuum.
- **Multiplies:** #1 (Flop), #6 (Turbo Vac), #7 (Robin Slip), #11 (Swivel Chair), #15 (Elastic Charm).
- **Build:** `src/cat/cat_mouth.gd`: tap `F` (< 0.22 s) keeps existing carry; **hold `F` ≥ 0.22 s** enters `LATCH` mode on any `Prop`, `RobotVac`, `Curtain`, `ChairUpper`, or `Human` ankle within 0.35 m. Applies symmetric spring impulse (`clampf(dist - rest) * k`) to `RigidBody3D` (and pulls `CatGround.vel` / `CatTumble` proxy if target is heavier). Holding Robin's ankle > 1.4 s while Robin walks triggers `human.slip()`. Release `F` snaps free with tangential release boost (`HAMMER THROW +60`).
- **Risk:** Spring instability exploding props into orbit. Mitigate: hard force clamp `≤ 28 N` (84 N with Elastic Charm), `linear_damp` guard, auto-detach if distance > 0.9 m or door shuts between anchor and mouth.
- **Test:** `t_goat_props --only=tether`: hold `F` on heavy non-`can_carry` `milk_carton` → drags > 0.6 m; latch on moving `RobotVac` → tows flopped cat > 1.0 m.

### 11. Office Chair Spin-Catapult & Printer Paper Cannon — **Size M**
- **First 2 s:** Leap onto the green office chair (`ChairUpper`, already group `&"swivel"` at `office_chair.gd:24`) and run/swat in a circle → gas lift creaks, room spins faster (`20 rad/s`), tap `X` → centrifugal fling whips Smokey horizontally out the office door at `8 m/s` (`CHAIR CATAPULT +85`)! Step on the printer button → jams and machine-guns 18 sailing `paper_sheet`s across the room!
- **The joke:** Weaponizing work-from-home ergonomics.
- **20th-time hook:** Spinning the chair right before Robin sits down at 9:00 a.m. (dizzy 360° slide-off!), or batting printer sheets mid-air.
- **Multiplies:** #1 (Flop), #2 (Combo), #4 (Mid-Air Bat), #7 (Robin Slip), #10 (Tether).
- **Build:** `src/goat/chair_spin.gd` drives `ChairUpper.rotation.y` (`ω` up to `24 rad/s`, viscous decay `0.9/s`), imparts tangential velocity on `cat.launch` when exiting above `10 rad/s`, and plays `ChairDizzy` if Robin sits while `|ω| > 6`. `src/goat/printer_cannon.gd` attaches `PawUse` to `Printer`: fires 18 `Props.make(&"paper_sheet")` at `5.5 m/s` over 1.8 s (caps live spawned sheets at 24, auto-cleans oldest after 90 s).
- **Risk:** Spawning 18 rigid bodies spiking Jolt or `Props.all`. Mitigate: stagger 1 sheet every 6 ticks (0.1 s), reuse pool of 18 sheets, `cast_shadow = OFF`.
- **Test:** `t_goat_world --only=chair,printer`: spin chair > 12 rad/s → flop launches cat > 5 m/s; trigger printer → emits ≥ 12 sailing sheets within budget.

### 12. The 15 Golden Toy Mice (Collectables + Progression) — **Size S**
- **First 2 s:** Hold `V` (Cat Senses) → catch a warm brass ping through the wall (`gold mouse 4 m`) + faint wind-up tick; toaster-launch onto the high kitchen cupboards, pounce the gleaming clockwork mouse → bright brass chord, `+150`, torn banner `2 / 15 GOLDEN MICE — BANSHEE BELL UNLOCKED!`.
- **The joke:** Tiny wind-up trophies tucked in every impossible nook of the house.
- **20th-time hook:** Finding all 15 forces mastery of every launcher, climb, openable drawer, and wall-kick line across all 7 rooms.
- **Multiplies:** #3 (Wall-Kicks), #5 (Trampoline), #8 (Toaster), #13 (Washer), #15 (Unlocks Mutator Charms!).
- **Build:** `src/goat/golden_mice.gd` builds one shared `Kit` brass mouse mesh (lathed body, ears, curly wire tail, rotating wind-up key, gold glint shader, `cast_shadow = OFF`) placed at 15 authored coordinates (2 per room + 1 atop the fir tree / fridge). Touching within 0.25 m collects it, plays `gold_mouse`, persists in `Save`, and unlocks Charms at **2 / 5 / 8 / 11 / 15**. `src/ui/scents.gd` marks nearest uncollected mouse within 6 m when `V` is held.
- **Risk:** Mouse unreachable if behind a closed door/drawer. Mitigate: verify every coordinate with `t_goat_world --only=mice` ray/reach audit.
- **Test:** `t_goat_world --only=mice`: all 15 spawn inside `Props.INSIDE`, unburied in solids; collecting #2 unlocks Charm 1.

### 13. Washer Spin-Launch & Dryer Static Fluff — **Size M**
- **First 2 s:** Crawl into the open hollow dryer drum (`utility_machines.gd:104`), press `E` ("Spin cycle!") → door clicks shut, camera stays outside as Smokey tumbles past the glass in a swirl of socks for 2.2 s (`washer_spin`), then door pops open and fires Smokey into the hall at `7.5 m/s` puffed up to `puff = 1.0` with **Static Fluff**—orbiting nearby coins, socks, and papers until you touch Robin for a harmless *ZAP!* (`+100 STATIC SHOCK`).
- **The joke:** Turning the laundry room into a feline particle accelerator.
- **20th-time hook:** Loading socks/baubles into the drum before spinning so they erupt like a confetti cannon alongside you.
- **Multiplies:** #1 (Flop), #7 (Robin Slip/Zap), #12 (Golden Mouse inside washer), #15 (Static Nova Charm).
- **Build:** `src/goat/washer_portal.gd` attaches `Interact` inside both `Washer`/`Dryer` drums (enabled only when `Leaf.amount > 0.45`). Briefly closes leaf, orbits cat inside drum, opens leaf and calls `cat.launch(out * 7.5 + Vector3.UP * 2.2, 0.7)`. Dryer sets `cat.static_charge = 25.0`: `CatBody.puff = 1.0`, pulls up to 6 tiny props (`mass < 0.08`) into spring orbit (throttled 10 Hz), and discharges `zap_static` + Robin gasp on < 0.7 m proximity.
- **Risk:** Camera trapped inside metal drum. Mitigate: lock `CatCamera` outside porthole during the 2.2 s spin looking at the glass.
- **Test:** `t_goat_world --only=washer`: enter dryer → spin completes → exits at > 5 m/s with `static_charge > 20.0`, pulls nearby coin.

### 14. Room Stunt Records & 12 Physical Dare Challenges — **Size S**
- **First 2 s:** Stick a 4-trick kitchen combo → gold-star torn sticker slams in (`NEW KITCHEN RECORD: 820! WAS 410`) and ticks off a hidden Dare (`TOAST & COAST: Launch from toaster to fridge`), instantly making you eye the kettle for 1,500.
- **The joke:** Competitive bragging rights for each room in Robin's house, logged proudly in your diary.
- **20th-time hook:** Directly solves *"no reason to try the same corner twice"*—every room has a visible personal-best score + 1–2 concrete stunts on the `Tab` notes page.
- **Multiplies:** #2 (Combo Ticker), #1–#13 (all stunts), Diary & Wishes.
- **Build:** `src/goat/records.gd` & `src/goat/dares.gd` listen to `Bus.combo_banked`, `Bus.trick`, `Bus.human_fell`. Stores `{room: {best_combo, best_chain, best_launch}}` and 12 data-driven Dares (e.g., *Bowl 4 props in one flop*, *Slip Robin twice in 30 s*, *Sofa to Mantel no-floor*, *Bat toast into Living Room*, *4× Hall Wall-Kick*).
- **Risk:** Cluttering the calm HUD. Mitigate: only fires a gold sticker when you actually beat a record or finish a Dare; details live quietly on the `Tab` Notes page.
- **Test:** `t_goat_sim --only=records,dares`: beat kitchen record twice → persists through `Save.write`/`read`, Dare triggers once.

### 15. Five Diegetic Mutator Charms (Toggleable Silly Powers) — **Size L**
- **First 2 s:** Equip **Banshee Bell** (`1`) on the kitchen counter and hold `Q` (0.4 s) → jaw opens wide, breath-in, then *MROOOOOW!!* acoustic shockwave blows three cupboard doors open, rattles the fir tree, tips four mugs, and makes Robin jump and drop their spoon!
- **The joke:** Innocent-looking brass collar charms that turn Smokey into an absurd physics demigod—and stack up to **2 at once** (e.g., *Chonk + Superball* = 18 kg wrecking pinball!).
- **20th-time hook:** 10 two-charm combinations change how every room plays without touching a single line of the calm game when unequipped.
- **Multiplies:** Every contraption, prop, and Robin reaction (#1–#16).
- **Build:** `src/goat/powers.gd` + `src/goat/charm_meshes.gd` (tiny `Kit` charms hung beside the collar bell on `CatBody`, zero extra draw-call bloat; toggle in `Dress up` or keys `1`–`5`, activate with `G` or hold `Q`):
  1. **Banshee Bell (2 Mice):** Hold `Q`/`G` → 3.5 m, 65° cone impulse (capped `≤ 18` props), pries unlatched `Leaf`s, `shove`s `Door`s, startles Robin (`+80 BANSHEE`).
  2. **Chonk Charm (5 Mice):** `power_mass = 4.3` (18 kg), `CatBody` trunk puff scale `1.12×`, landings > 0.6 m trigger 1.6 m floor tremor hopping props, 1-climb fir topple.
  3. **Feather Charm (8 Mice):** `power_gravity = 0.47` (`G = 7.5`), jumps reach `2.45 m`, double flip air-time, props touched float at `0.35×` gravity for 4 s.
  4. **Superball Charm (11 Mice):** `power_bounce = 0.86` in `TUMBLE` (pinball cat!), Sticky Bite pulls `3×` harder.
  5. **Static Nova Charm (15 Mice):** Tap `G` sucks up to 8 light props into a fur-halo; tap `G` again blasts them radially at 9 m/s (`HAIRBALL NOVA +120`).
- **Risk:** Stacked powers causing physics explosions. Mitigate: hard speed clamp (`11 m/s` cat, `12 m/s` prop), 2.5 s cooldown on Banshee/Nova, cap active charms to 2.
- **Test:** `t_goat_powers`: test all 5 charms individually + `chonk+superball` stack; verify zero rescues and script cost `< 0.4 ms`.

### 16. The Five House Secrets (Absurd Escalating Easter Eggs) — **Size M**
- **First 2 s (Roast Chicken Heist):** Pry open `FridgeDoor`, hop to the middle shelf, latch (`F`) onto a glistening roast chicken nearly as big as your head → Robin spins around ("SMOKEY! NO!"), drops everything, and sprints after you across the house (`SECRET: CHICKEN HEIST +400`).
- **The joke:** Goat Simulator's purest joy—discovering inexplicable comedy rituals hidden inside a normal home.
- **20th-time hook:** Five distinct secrets players tell friends about:
  1. **Roast Chicken Heist:** Real carryable `roast_chicken` prop inside fridge triggers a 25 s Benny-Hill `hurry` chase by Robin (who slips on any trap you lay!).
  2. **The Cat Council:** Drop any 3 shiny/gold props (`tree_star`, `bell`, `coin`, `keys`, `bauble`) onto the center of the living room rug → lamps dim 3 s, dramatic synth organ chord, nearby toys levitate 20 cm in a slow ring (`+500`).
  3. **3 a.m. Clockwork Mouse Derby:** Knock the bedroom `alarm_clock` down 3 times (or during `cat_hour`) → 6 wind-up mice burst from under the fridge and race through all rooms (`+100` each on pounce, refills zoomies!).
  4. **Chimney Soot-Cat:** Swat the fireplace grate when fire strength < 0.35 → harmless black soot puff coats Smokey (`cat.soot = 1.0` for 45 s), stamps black paw prints everywhere, and triggers Robin's `"Who ARE you?!"` reaction.
  5. **Vinyl Cat Rave:** Turn on Record Player + TV + any living-room lamp within 15 s → living lamps gently cycle holiday hues at `1.0 Hz` to `Music.wild = 0.85` for 30 s, Robin laughs, living-room combos pay `2×`!
- **Multiplies:** #7 (Robin Chase+Slip), #9 (Traps), #10 (Carry/Tether), #14 (Diary).
- **Build:** `src/goat/secrets.gd` + `src/goat/chicken_heist.gd` listen to `Bus` events and existing set-piece states (`RecordPlayer.now`, `Television.now`, `LivingFire`, `FridgeDoor`). Zero new shadow lamps (Cat Rave tints existing `World.light` omni colors).
- **Risk:** Chicken chase soft-locking Robin. Mitigate: hard 25 s `MindScene` cap (`s.most = 28.0`), ends immediately if Smokey hides 4 s or drops the chicken.
- **Test:** `t_goat_secrets`: trigger each of the 5 secrets deterministically → emits `Bus.secret_found`, restores lights/Robin cleanly.

---

## 4. The Glue: One Unified Loop

```
Explore corner ─► Discover contraption / Golden Mouse / Secret
       │                     │
       ▼                     ▼ (2, 5, 8, 11, 15 Mice)
Chain stunts + props    Unlock Collar Charms (stack up to 2)
 + Robin pratfalls           │
       │                     ▼
       ▼               New physics routes & combo lines
Live Torn-Receipt ──► Bank on landing ──► Mischief.today + Room Records + Dares
(×1..×12, slow-mo)         │                     │
                           ▼                     ▼
                 Daily Wishes & Big Plans   Evening Diary & Gifts
```

### Exact Scoring & Progression Numbers

- **Base Trick Points (`Bus.trick`):** Wall-Kick `25` (+`15` per chained kick), Backflip/Frontflip/Barrel Roll `40`, 360° Corkscrew `55`, Belly-Slide `20`/m, Sofa/Bed Trampoline `50`, Rug Surf `65`, Toaster Launch `75`, Chair Catapult `85`, Mid-Air Bat `90`, Vacuum Slingshot `100`, Static Shock `100`, Robin Slip/Pratfall `120`, Hairball Nova `120`, Golden Mouse `150`, House Secret `400–500`.
- **Combo Multiplier (`GoatCombo`):** `mult = clampf(1.0 + 0.5 * (unique_tricks - 1) + 0.25 * repeat_tricks, 1.0, 12.0)`. Bonus tags multiply on top: `zoomies ×1.5`, `witnessed by Robin ×1.5`, `Cat Rave ×2.0`. Sticking the landing (paws upright for 0.4 s or clean belly-slide finish) banks `roundi(sum * mult)` directly into `Mischief.today` and emits `Bus.combo_banked`; crashing unrecovered in `TUMBLE` pays 25% (`WORTH IT!`).
- **Golden Mice → Charms:** `2` = Banshee Bell, `5` = Chonk Charm, `8` = Feather Charm, `11` = Superball Charm, `15` = Static Nova (+ Gold Bowtie cosmetic).
- **Wishes, Plans & Titles:** Add 18 new `WishList.SMALL` rows (e.g., *Launch from the toaster*, *Make Robin sit down unexpectedly*, *Chain two wall kicks*, *Surf a rug*) and 4 new `WishList.BIG` plans (*Collect all 15 Golden Mice*, *Bank a 1,500-point combo*, *Discover 3 House Secrets*, *Complete 6 Dares* → unlocking a **Mini Skateboard Prop**, **Spring Mat**, **Disco Collar**, and **Legend Trophy**). Keep Angel→Legend day thresholds intact (`3200` Legend) and add a post-Legend crown tier **`Chaos Deity` (6,000)**.
- **Diary Integration:** `Diary.write()` adds 1–2 lines summarizing the day's **Biggest Combo**, any **New Room Record**, **Robin Pratfall count** (*"The human sat down very quickly three times. Gravity is hard for tall people."*), and **Secrets/Mice found**.

---

## 5. Work Packages

### Phase 0: Shared-File Prep Pass (1 agent, runs first — ~80 lines total)

Owns ONLY these shared contracts before Round 1 branches begin:
1. **`src/main.gd`:** append `"goat"` to `MODULES` (`:5`).
2. **`src/core/bus.gd`:** add `trick(id, label, points, pos)`, `combo_banked(total, count, mult, room, labels)`, `combo_bailed(lost, pos)`, `human_fell(cause, pos)`, `secret_found(id, title, pos)`, `power_changed(active)`.
3. **`src/core/controls.gd`:** add `"flop"` (`X` / `DPAD_RIGHT`), `"slowmo"` (`B`, `Alt`), `"power"` (`G`), `"charm_1"`..`"charm_5"` (`1`..`5`).
4. **`src/core/world.gd`:** add `var goat: Node` and `func slow_mo(scale: float, seconds: float)` stub (delegates to `World.goat.slowmo` if present).
5. **`src/core/cfg.gd`:** add defaults `game/slowmo_auto: true`, `game/camera_stunts: true`.
6. **`src/cat/cat.gd`:** add `Mode.TUMBLE`, fields `tumble`, `spin`, `power_mass`, `power_gravity`, `power_bounce`, `slip_factor`, `soot`, `static_charge`, signals `tricked`, `bonked`, and `launch(vel, tumble_sec := 0.0, spin_vel := Vector3.ZERO)`.
7. **`src/goat/boot.gd`:** minimal stub (boot step `540`) that instantiates `World.goat` and dynamically loads whichever `res://src/goat/*.gd` scripts exist via `ResourceLoader.exists()`.

Verify Phase 0 with `t_boot`, `t_gym`, `t_cat_house`, `t_exit`.

---

### Round 1: Four Parallel Packages (Zero File Overlap)

| Pkg | Scope (Features) | Exclusive Files Owned | Public Functions & Signals Exposed |
|---|---|---|---|
| **WP1** | **Cat Tumble, Flips, Wall-Kick Chains, Belly-Slide, Stunt Camera** (#1, #3) | `src/goat/cat_tumble.gd`, `src/cat/cat_leap.gd`, `src/cat/cat_ground.gd`, `src/cat/cat_motion.gd`, `src/cat/cat_motion_air.gd`, `src/cat/cat_camera.gd` | `CatTumble.enter(vel, spin, min_sec)`, `pop_up()`, `active()`; `Cat.launch(...)` wired; `CatCamera.stunt_fov(add)`; emits `Bus.trick` & `cat.bonked`. |
| **WP2** | **Slapstick Robin: Slip, Pratfall, Drop-Explosion, Stunt Reactions** (#7) | `src/human/human.gd`, `src/human/human_motion.gd`, `src/human/human_motion_poses.gd`, `src/human/human_trip.gd`, `src/human/mind_acts.gd`, `src/human/mind_words.gd` | `Human.slip(impulse, cause) -> bool`, `Human.is_fallen() -> bool`, `solid.shove(at, imp)`; emits `Bus.human_fell` & `Bus.human_reacted(&"stunt_wow", cat)`. |
| **WP3** | **Power-Swat, Mid-Air Bat, Sticky Bite Tether, Turbo Vacuum, Prop→Human Hits** (#4, #6, #10) | `src/cat/cat_paw.gd`, `src/cat/cat_mouth.gd`, `src/props/prop.gd`, `src/props/props.gd`, `src/props/set/robot_vac.gd` | `CatPaw.power_swat()`, `CatMouth.latch(body, local_pt)`, `unlatch()`, `RobotVac.set_turbo(on)`, `Prop.set_float(sec, grav)`; emits `Bus.trick`; calls `Human.slip()` on fast prop hits. |
| **WP4** | **Combo Engine, Slow-Mo, Torn-Receipt HUD, Stunt Synth Audio** (#2) | `src/goat/combo.gd`, `src/goat/slowmo.gd`, `src/sim/mischief.gd`, `src/ui/combo_hud.gd`, `src/ui/hud.gd`, `src/audio/make_goat.gd`, `src/audio/names.gd` | `GoatCombo.add(id, label, pts, pos)`, `bank()`, `bail()`, `GoatSlowMo.pulse(scale, dur)`; `Mischief.bank_combo(total, words, tags)`; 14 new synth sound names. |

### Round 2: Four Parallel Packages (After Round 1 Merges, Zero File Overlap)

| Pkg | Scope (Features) | Exclusive Files Owned | Public Functions & Signals Exposed |
|---|---|---|---|
| **WP5** | **Launchers, Trampoline, Rug Surf, Swivel Chair, Printer Cannon, Washer/Dryer** (#5, #8, #9, #11, #13) | `src/goat/launchers.gd`, `src/goat/chair_spin.gd`, `src/goat/printer_cannon.gd`, `src/goat/rug_surf.gd`, `src/goat/washer_portal.gd`, `src/props/set/boot.gd` | Hooks existing room nodes by group/name at boot `545`; calls `Cat.launch()`, `Human.slip()`, `Props.make()`; sets `cat.static_charge`; emits `Bus.trick`. |
| **WP6** | **5 Diegetic Collar-Charm Mutators & Coat Soot/Static Visuals** (#15) | `src/goat/powers.gd`, `src/goat/charm_meshes.gd`, `src/sim/gifts.gd`, `src/ui/pages.gd`, `src/cat/cat_body.gd` | `GoatPowers.unlock(id)`, `toggle(id)`, `has_power(id)`, `pack()`/`unpack()`; `CatBody.soot` & `static_fx` uniforms; `Dress up` charm toggles; emits `Bus.power_changed`. |
| **WP7** | **15 Golden Toy Mice, 5 House Secrets, Roast Chicken Chase, Cat-Sense Radar** (#12, #16) | `src/goat/golden_mice.gd`, `src/goat/secrets.gd`, `src/goat/chicken_heist.gd`, `src/ui/scents.gd`, `src/sim/whereabouts.gd` | `GoldenMice.count()`, `pack()`/`unpack()`, `GoatSecrets.pack()`/`unpack()`; calls `GoatPowers.unlock()`; emits `Bus.secret_found` & `Bus.trick`. |
| **WP8** | **The Glue: Room Records, 12 Dares, Wishes, Diary, Comments, Save v1-Compat** (#14) | `src/goat/boot.gd`, `src/goat/records.gd`, `src/goat/dares.gd`, `src/sim/sim.gd`, `src/sim/wishes.gd`, `src/sim/wish_list.gd`, `src/sim/diary.gd`, `src/sim/comments.gd`, `src/sim/save.gd` | Finalizes `World.goat` wiring, persists `"goat"` sub-dict under `Save.VERSION := 1`, adds 18 small wishes, 4 big plans, stunt comments, and diary lines. |

**Test execution rule:** Never exceed 3 concurrent Godot test processes (`tools/side.sh` with unique per-package `TAG`s); run speed comparison (`t_stutter`, `t_cost`) alone with `QUIET=1` after Round 1 and Round 2 merge.

---

## 6. Traps & How to Avoid Them

1. **Physics explosions, tunneling & fur-shell inversion:**
   - *Trap:* Multi-bone ragdoll destroys `CatBody`'s 32 fur shells; uncapped spring tethers or launcher impulses punch props through 12 cm inner walls (`Plan.INNER`).
   - *Avoid:* Use the single-capsule `CatTumble` proxy with `continuous_cd = true`; hard-clamp cat speed `≤ 11 m/s`, prop speed `≤ 12 m/s`, tether force `≤ 28 N` (`84 N` with Elastic Charm), and Banshee/Nova blast targets `≤ 18` props. Run `Cat._stay_safe` every 4 ticks during `TUMBLE` and verify `finder._room_at()` before `pop_up()`.
2. **Camera claustrophobia in tiny rooms (Utility `2.0 × 2.6 m`, Bath `2.5 × 2.6 m`, Hall `1.4 m` wide):**
   - *Trap:* Inheriting tumble rotation spins the camera into plaster walls; wide stunt FOV clips through the near plane (`NEAR := 0.03`).
   - *Avoid:* Camera **never rolls** and ignores `CatTumble` basis—only follows smoothed world center (`_soft`, `k = 12` while tumbling). Keep `CatCamera`'s sphere-cast boom (`BALL = 0.06`), cap stunt FOV boost at `+11°` (`≤ 85°` total), and automatically pop 1st-person (`eyes = true`) out to 3rd-person during `TUMBLE` / Washer spin, restoring it on touchdown.
3. **Motion sickness:**
   - *Trap:* Stacked camera kicks, 1-frame slow-mo snaps, and strobing rave lights induce nausea quickly.
   - *Avoid:* Zero camera roll ever; rate-limit `CatCamera.kick()` during tumbles (`max 0.35`, `0.25 s` cooldown); ease `Engine.time_scale` over 45 ms in / 90 ms out; keep Cat Rave color cycling slow (`≤ 1.0 Hz`, warm/cool holiday hues, no strobe); expose `Cfg` toggles (`game/slowmo_auto`, `game/camera_stunts`).
4. **CPU/GPU budget on i7-2600K + RX 6800 XT (1440p, 64–87 fps):**
   - *Trap:* Adding even one shadow-casting light adds ~500 draw calls; runtime shader compiles cause 70 ms stutters (`docs/LOG.md`); 30 props waking simultaneously overload `RoomShadows._look_after`.
   - *Avoid:* **Zero new shadow-casting lights** (emissive materials + existing `World.light` tints only). Pre-warm all new shaders (`gold_glint`, `static_spark`, `soot_cat`, `receipt`) during `Ui.warm_up()` / `Props._practise()`. Sleep every contraption (`set_physics_process(false)`) when Smokey is > 3 m away. Throttle `Spills.at_paw()` and static orbit to 10 Hz (`_slow % 6 == 0`). Measure `< 1.0 ms` total Goat script average and `0` frames > 33 ms in `t_stutter`.
5. **Wiping existing saved games (`src/sim/save.gd:40`):**
   - *Trap:* `Save._read()` discards any JSON where `version != VERSION`.
   - *Avoid:* Keep `Save.VERSION := 1`. Store all Goat progress inside an optional `"goat"` sub-dictionary in `Sim._pack()` and default every missing key via `.get()` in `Sim._unpack()`. Never save transient mid-tumble, slow-mo, or slid-rug states; always wake on four paws at `Engine.time_scale = 1.0`.
6. **Breaking Robin's daily scenes (`MindDay`, `MindEvents`, `t_mind`):**
   - *Trap:* Slipping Robin while seated/asleep or locking them in a chicken chase breaks `MindScene` `await` chains and worsens Robin's morning lateness.
   - *Avoid:* `Human.slip()` refuses non-`&"stand"` postures, enforces a 12 s immunity cooldown, clamps slide positions onto `HumanMap.can_stand()`, runs under `s.most = 6.0`, and sets `_again = true` so `MindDay` resumes cleanly. `ChickenHeist` caps at 25 s. Keep `HumanMind` off in tests unless `--mind` is passed.

---

## 7. The Three Moments That Make Somebody Call a Friend to the Screen

1. **The Kitchen Breakfast Cascade:** You pop the toaster while sitting on it, launch 2 m straight up with two slices of toast, **mid-air bat** a slice straight through the arch, land on the kitchen runner rug in a belly-slide, surf the runner into Robin's wool socks—140 ms slow-mo kicks in as Robin sit-splats, their morning mug sails skyward, and you pop-up to swat the falling mug into the sink while the torn receipt stamps **`BREAKFAST OF CHAMPIONS ×7 — 1,420!`**
2. **The Turbo Vacuum Waterski Heist:** You pry open the fridge, clamp Sticky Bite (`F`) onto the giant **Roast Chicken**, drop it on the kitchen floor to lure Robin into a panicked sprint, triple-swat the Robot Vacuum into **Turbo Mode**, latch onto its bumper, tap `X` to go full ragdoll, and waterski face-down at 3 m/s through the hall—towing a trail of spilled milk behind you—while Robin sprints around the corner, hits your milk streak, and sits down hard next to the chicken.
3. **The Dryer-Static Chair-Catapult Banshee Finisher:** You tumble out of the utility dryer puffed up like a furious gray dandelion orbiting four socks and a coin, leap onto the office swivel chair, spin it into a blur, whip centrifugally out the doorway in a double barrel roll straight onto the living-room velvet sofa trampoline, bounce onto the fireplace mantel, and unleash a **Banshee Bell** sonic meow that blows the hallway door open, shakes twelve red baubles off the fir tree, and makes Robin drop their phone and start clapping.
