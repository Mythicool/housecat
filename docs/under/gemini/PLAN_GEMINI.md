# Plan: The Under — A Second Place for Housecat

## 1. Three Candidates

### Candidate A — **The Under**
Beyond the hanging dark-linen dust cloth beneath the living-room sofa lies a twenty-four-metre-high amber-lit cavern built from forty years of lost household contraband, where forgotten hardcover books, vinyl records, walnut metronomes and copper pipes have swollen to architecture while fresh coins, buttons, dice and porcelain sit ripe along every cliff edge. Only a cat knows that the 17.2 cm gap under a sofa is not dead floor, because humans only sweep what they can see while cats have been batting tribute down the back crack for generations to stock a kingdom without brooms, closed doors or scolding. Ten seconds after tumbling out of a giant coat-sleeve chute onto a velvet bolster, you slow-push a knee-high porcelain jar off a twelve-metre book ledge onto a brass apothecary scale and launch a sleeping ginger cat straight up into a chandelier of jingling keys. You tell a friend: "I crawled behind the dust skirt under Robin's couch looking for a button and found an underground cathedral of stolen things where I rode a six-metre metronome into a sea of spinning vinyl records and smuggled a solid-gold cat coin back into the living room."

### Candidate B — **The Sunworks**
Behind the warm cast-iron ribs of the bedroom radiator stands a soaring glass-and-brass winter conservatory where neighbourhood cats operate pivoted mirrors, copper steam valves and louver shutters to brew and aim all the afternoon sunbeams on the street. Only a cat believes warm light is a tangible substance manufactured on a schedule and deliberately shifted six centimetres sideways the moment you curl up in it. Your first laugh comes from swatting a brass heliostat crank that sweeps a bright two-metre bar of sun across a waxed parquet gallery while four loafing cats slide sideways across the boards in unison without opening their eyes just to stay warm. You tell a friend: "I squeezed behind the radiator and discovered the cat utility plant that controls the sunbeams—I aimed all five mirrors onto one rug until the warm air lifted me to the glass dome like a hot-air loaf."

### Candidate C — **Carton**
Folding yourself into the dark corner behind the hallway parcels drops you into a towering walled citadel of corrugated cardboard apartments, packing-tape suspension bridges, tissue-paper trapdoors and pneumatic mailing-tube slides rising twenty-five metres into dusty rafters. Only a cat looks at four brown flaps slightly narrower than its hips and sees fortified royal real estate governed by the law that anything enclosing a cat can hold an empire. Within fifteen seconds you pounce onto a promising penthouse balcony that turns out to be single-ply wrapping tissue, punch clean through with a hollow *thoomp*, spiral down three mailing tubes and pop out of a shoebox wearing a packing-foam ruff. You tell a friend: "Inside the hall boxes there's a five-storey cardboard Kowloon where balconies collapse if you land fat and three cats fight king-of-the-hill over one shoebox at the top."

### Scoring (1–10)

| Criterion | The Under | The Sunworks | Carton |
|---|---:|---:|---:|
| Made for a cat | 10 | 9 | 10 |
| Never seen in another game | 10 | 9 | 8 |
| Fun in the hand (body & physics, not text) | 10 | 8 | 9 |
| Looks great with code alone (`Kit` + shaders) | 10 | 9 | 7 |
| Built without touching old files | 10 | 10 | 10 |
| **Total** | **50** | **45** | **44** |

### Choice: **The Under**
**The Under** wins because it solves a real household mystery every cat owner recognises—where batted things actually go—and turns the game's greatest procedural asset library into breathtaking physical architecture. *Carton* restricts most surfaces to brown cardboard and paper; *The Sunworks* uses mainly glass and brass; **The Under** naturally justifies **every single procedural family in `PropShapes*` and `furniture/*`** (struck coins, stitched velvet bolsters, vinyl records with run-out grooves, walnut metronomes, brass keys, porcelain hens, knitted blankets, wooden clothes-pegs, copper pipes) at both monumental 12× scale and swat-ready 1× scale. Better still, it steals the best physical idea from *The Sunworks*—three razor-sharp bars of winter light falling from giant floorboard cracks high overhead, plus warm copper pipes with rising thermal plumes—giving photographic contrast, deep verticality, and slapstick chain reactions from the very first minute.

---

## 2. The Place Itself: **The Under**

### Name
**The Under** (module `game/src/under/`, shaders `game/shaders/under/`, start scene `game/under.tscn`). Plain, two syllables, cat taxonomy: *House*, *Outside*, *The Under*.

### Getting In and Coming Back (Body & Joke, Zero Menus)
- **Going in (Living Room -> The Under):** `LivingSofa` stands at `(-1.20, 0.0, 2.50)` with `0.172 m` crawl clearance (`Cat.FLAT` is `0.155 m`) and a hanging dark-linen dust cloth. New code (`UnderPortal`) tucks a lifted oak floorboard corner at `(-1.20, 0.0, 2.84)` leaking a thin amber crack of warm light, a faint purring draught, and one gleaming brass button poised on the lip. When Smokey crawls under the sofa (`crouch > 0.55`) and walks into the back gap (`z > 2.74, |x + 1.20| < 0.42`, pushing south for `0.22 s`)—or swats the button in and follows—the `CatSqueeze` shader flattens her hindquarters (`press = 1.0`) with a muffled *floomp-plop* (`cloth` + `cork_plop`). Anything in her mouth wider than `0.12 m` pops loose with `"Too fat for the crack."`; small contraband (coins, buttons, keys, spoons, dice, socks) stays clamped in her jaws! She shoots out of a giant tilted coat-sleeve tunnel at `(20.2, 4.2, 0.0)` and belly-slides down a moss-green velvet sofa bolster onto the **Velvet Overlook** at `(23.0, 2.4, 0.0)` facing east (`yaw = -PI * 0.5`).
- **Coming back (The Under -> Living Room or Utility):**
  1. *Deliberate exit anytime:* Beside the arrival bolster at `(19.6, 2.4, 0.0)` stands the **Up-Draught Bellows**, a `0.76 m`-wide pleated canvas-and-brass accordion pipe puffing warm laundry air toward the ceiling cracks. Step onto its brass grille and press `jump`: the bellows *FOOMPs*, rockets Smokey upward `5 m` in `0.45 s` through swirling lint (`cat.float_on`), wakes the house, and **spits her skidding paws-first out from under the front edge of the living-room sofa** at `(-1.20, 0.02, 1.88)` at `2.8 m/s`, bell jingling, scattering six fluff grains—still holding whatever small treasure is in her mouth.
  2. *High-altitude slapstick exit:* At `y = 21.4 m` above the central Spire dangles the **Lost Feather-Duster Tassel**, poked down through a floorboard seam from the house above. Swat or bite it in mid-air and an unseen tug yanks Smokey straight through the ceiling slot and drops her puffed-up (`puff = 0.8`) into the **utility-room laundry basket** at `(-1.15, 0.38, -3.10)`.

### Floor Plan & Numbers in Metres
All geometry fits strictly inside **`x: 18.0 .. 54.0` (`36.0 m`), `z: -28.0 .. 28.0` (`56.0 m`), `y: 0.5 .. 24.0` (`23.5 m` clear height)**, with a `1.0 m` thick floor slab (`y: -0.5 .. 0.5`) and `0.8 m` outer perimeter cellar-brick walls and ceiling rafters—leaving >= `4 m` horizontal and `5 m` vertical margin inside `Cat._stay_safe` (`|x|,|z| <= 60`, `y in -1..30`).

| Zone | `x` (m) | `z` (m) | `y` (m) | Structure & Connections |
|---|---|---|---|---|
| **Z1. Velvet Overlook** | `18.5 .. 25.5` | `-6.0 .. 6.0` | `0.5 .. 6.5` | Tufted green velvet bolster ramp (`y: 4.2 -> 2.4`), Up-Draught Bellows (`19.6, 2.4, 0.0`), 8× brass desk-lamp beacon, giant clothes-peg suspension bridge (`x: 25.5..30.8, y: 2.4..3.2`) east to Z2, stepped shoeboxes down to `y = 0.5` north/south. |
| **Z2. The Hoard Spire (Landmark)** | `30.5 .. 41.5` | `-6.5 .. 6.5` | `0.5 .. 21.5` | Octagonal encyclopaedia plinth (`r = 5.2 m, y = 3.2`), Under-Mint vault inside (`36.0, 0.5, 0.0`), 2.5-turn spiral of giant books, biscuit tins & sisal banners rising to `y = 14.4 m`, air-gapped **Crown Shelf** (`36.0, 18.2, 0.0`), **Key-Ring Chandelier** (`36.0, 20.8, 0.0`), and the **6.4 m Great Metronome** (`33.2, 3.2, 0.0`). |
| **Z3. Sock Dunes & Copper Organ** | `22.0 .. 46.0` | `-27.0 .. -7.0` | `0.5 .. 12.5` | Rolling hills of giant knitted blankets and tufted bolsters (`bounce` + `cat.launch` trampolines), crawl-under warm wool caves (`0.24 m` high, `warm = true`), and 7 ascending copper radiator pipes (`r = 0.28 m`) feeding the Brass Valve Organ at `(35.0, 4.8..11.5, -23.0)`. |
| **Z4. The Vinyl Sea** | `22.0 .. 46.0` | `7.0 .. 27.0` | `0.5 .. 8.5` | Coin-bed floor (`y = 0.5`), three geared rotating LP turntables: **LP1** `(28.5, 1.1, 14.5)` `r = 4.5 m`, **LP2** `(36.5, 2.3, 19.5)` `r = 3.6 m`, **LP3** `(43.0, 3.6, 13.0)` `r = 2.8 m`, linked by pivoted walnut tonearms and yarn-spool islands. |
| **Z5. The Porcelain Cliffs** | `43.0 .. 53.5` | `-18.0 .. 18.0` | `0.5 .. 16.0` | Six walnut/birch shelf tiers (`y = 2.2, 4.6, 7.2, 9.8, 12.6, 15.2 m`) linked by leaning book ramps and `0.22 m` bookend mouse-holes; Giant Brass Key bridge (`x: 40.5..43.5, y = 7.2`) to Z2; 5 m two-pan **Brass Scale** at `(42.5, 1.8, ±3.2)`. |

- **What one sees from the entrance `(23.0, 2.4, 0.0)`:** Overhead at `y = 24.0 m`, colossal honey-oak floorboards (`3.2 m` wide) span the sky with forged nail-tips glinting like icicles; three diagonal `0.45 m` floorboard slits pour blazing golden bars of winter sun 23 metres down through drifting dust. Dead ahead (`13 m` east) rises the crooked 18-metre **Hoard Spire** crowned by forty glinting brass keys, while right before its waist the **6.4 m Great Metronome** swings its polished brass weight north-to-south with a stately *TOCK*. Left (`-z`) glow amber copper pipes over cream wool hills; right (`+z`) revolve three black 9-metre vinyl discs catching rainbow rim-light over a floor of coins; behind the Spire (`+x`) gleam white porcelain rows high up dark walnut cliffs.

### Rules of Nature That Differ Here
1. **Velvet Air (`cat.light_bones = 0.35`):** Free-fall pull drops from `9.81` to `7.92 m/s²` (an 18 m fall takes `2.13 s`—luxurious air-time for mid-air swats and flips, safely below `CatLeap`'s `4.0 s` stuck-fall reset, zero injury ever), while targeted `CatFinder` jumps stay millimetre-exact.
2. **Cat-Desire Scale:** Decades-lost household objects form solid `6×–18×` terrain (`Mats.of(name, tint, 1.0 / scale)` keeps wood grain and cloth weave crisp at true world scale), while recently lost trinkets (`1×–2.5×`) are live Jolt `Prop`s waiting at shelf rims.
3. **Frozen Upstairs Clock & Static Zoomies:** While inside, `World.clock.running` pauses and `World.sim.needs.frozen = true`, so Robin's day waits for the exact second you return; dry wool static recharges `cat.energy_burst` in `20 s` (`3×` house rate).
4. **Rising Warmth:** Tuned copper pipes vent shimmering thermal columns (`cat.float_on({"kind": &"free"})`) that carry a leaping cat upward like warm chimney air.

### Light, Colours, Materials, Air & Sound by Zone
While inside, `gi_on = 0.0`, `World.house` and `World.light` sleep (`PROCESS_MODE_DISABLED`), and `World.cam.environment` uses `UnderEnv`: AgX tonemap (`contrast = 1.56, exposure = 1.05`), custom procedural `Sky` radiance (`REFLECTION_SOURCE_SKY`, warm amber nadir `Color(0.30, 0.21, 0.13)` + cool cellar-slate zenith `Color(0.11, 0.13, 0.18)` so metallic brass, porcelain and vinyl mirror warm/cool gradients without `gi_view`), SSAO (`radius 0.45, intensity 2.1`), softlight glow (`0.38`), and volumetric fog (`density = 0.0065`, `albedo = Color(1.0, 0.88, 0.70)`, `anisotropy = 0.68`). Shadow budget is strictly **1 `DirectionalLight3D`** (`SHADOW_PARALLEL_2_SPLITS`, `Color(1.0, 0.82, 0.56)`, `energy = 2.6`, shining through the 3 ceiling floorboard gaps) plus **at most 4 shadow-casting `SpotLight3D`s** and **8 shadowless fill `OmniLight3D`s**.

- **Z1 Velvet Overlook:** Moss velvet `Mats.of("velvet", Color(0.32, 0.45, 0.28))`, turned `walnut` sleeve-chute, `birch` clothes-pegs with twisted `brushed_metal` springs. Lit by a giant brass banker's lamp (`SpotLight3D`, `Color(1.0, 0.84, 0.58)`, `energy 1.8, range 12 m`, emerald glass shade). Air: slow golden lint motes. Sound: warm laundry-draught purr and faint living-room floorboard creaks above.
- **Z2 Hoard Spire:** Vertex-tinted `leather` and `linen` book bindings (oxblood `Color(0.46, 0.16, 0.15)`, indigo `Color(0.14, 0.20, 0.32)`, mustard `Color(0.68, 0.50, 0.22)` in one merged `Kit` surface), `brass` trays, `sisal` climbing banners. Top sun-slit blazes across the Crown Shelf (`y = 18.2 m`). Sound: deep resonant `0.8–2.4 Hz` wooden metronome *tock* and high metallic key-chimes.
- **Z3 Sock Dunes & Copper Organ:** Chunky `knit` (cream `Color(0.93, 0.89, 0.81)`, heather `Color(0.38, 0.46, 0.56)`, rust `Color(0.64, 0.32, 0.22)`) and `corduroy`, polished `copper` pipes, `black_metal` flanges. Warm furnace under-glow (`OmniLight3D`s, `Color(1.0, 0.52, 0.20)`, `energy 0.8`, no shadow) and translucent steam ribbons (`steam.gdshader`). Sound: soft fifth-chord organ-flute drone and muffled fabric paw-thuds.
- **Z4 Vinyl Sea:** Obsidian vinyl (`vinyl.gdshader`, `Color(0.04, 0.04, 0.045)`, anisotropic micro-groove specular rainbow + vermilion/ochre paper labels) revolving above a single-draw parallax relief floor of 10,000 `brass`/`copper` coins (`coin_sea.gdshader`). Cool slate shadow fill (`Color(0.42, 0.54, 0.72)`) cut by warm amber strobe SpotLight (`Color(1.0, 0.72, 0.36)`). Sound: dusty vinyl crackle + RPM-linked vibraphone/bass riff.
- **Z5 Porcelain Cliffs:** Dark `walnut` shelves against `brick` (`Color(0.44, 0.30, 0.25)`), lined with white/cobalt `porcelain` and `glass` figures lit by two crisp `2900 K` gallery SpotLights (`Color(1.0, 0.91, 0.78)`). Sound: ticking pocket-watches, creaking brass scale chains, sharp ceramic clinks.

### What Lives There
Three `SecondCat` residents (all placed on visual layer `World.SEE_CAT` so light masks never thrash) plus three wind-up **Clockwork Tin-Mice** (`Kit` brass bodies skittering along baseboard tracks):
1. **Ink** (`&"tuxedo"`, `big = 1.04`): Brisk archivist patrolling Spire watch-trays (`Z2`), neat and territorial about shiny piles.
2. **Marmalade** (`&"tabby"`, `big = 1.12`): Heavy sleepy ginger clerk who naps inside the lower Brass Scale pan (`Z5`) or sunbeams (`Z3`), tolerates being catapulted across the room, lands square, washes one ear, and curls back up.
3. **Vesper** (`&"solid"`, `big = 0.94`, pale silver-cream coat): Agile acrobat who leaps between spinning Vinyl platters (`Z4`) and high ledges, wordlessly demonstrating jump lines.

---

## 3. Seven Events Unique to **The Under**

### Event 1 — **The Appraiser's Scale** *(Porcelain Cliffs, Z5 — Chain-Reaction Launcher)*
- **Keys:** `forward`/`jump` up the shelves, camera pitch to aim high/low on a prop, `paw` hold (slow push, `0.052 m/s`) or `paw` tap (swat), then `jump` onto the lower brass scale pan.
- **Second by second:** `0.0–1.5 s`: On Tier 4 (`y = 9.8 m`), hold `paw` to inch a `2.2×` porcelain ginger-jar or heavy atlas to the walnut lip; below, Marmalade (`SecondCat`) sleeps curled in the south brass pan `(42.5, 1.4, 3.2)` while Ink looks up (`look_to`). `1.6 s`: The jar tips off into `7.92 m/s²` Velvet Air. `1.7–2.7 s`: You dive off the shelf onto the south pan beside Marmalade. `2.9 s`: *CLANG-CRASH!* The jar smashes onto the north pan `(42.5, 2.2, -3.2)` (`PropShards.burst`), the iron beam whipsaws, and `cat.launch(v, &"scale", spin)` fires both you and Marmalade at up to `10.6 m/s` (`Bus.moment.emit(0.75, pos)`) toward the Hoard Spire.
- **Skill:** Choosing shelf bay and prop mass (`0.3 kg` cup vs `9.0 kg` encyclopaedia) to control launch angle and speed, and beating the falling weight to the opposite pan.
- **Funny failure:** Land on the *receiving* north pan half a second late—the pan bottoms out and the heavy dictionary drops flat onto your head, folding Smokey into boneless `cat.flop()` ragdoll amid ceramic shards while Marmalade rises serenely five metres up on the south pan and yawns.
- **Twentieth time:** Six shelf heights (`2.2..15.2 m`) × varied prop masses × `stalk` mid-air body-spins turn the Scale into a precision artillery launcher aimed at any high Spire tier, the Metronome blade, or Vinyl Platter 3.
- **Pays:** `Bus.trick`: `&"under_drop"` `"Peer review"` (`25` pts); `&"scale_fly"` `"Fair weight"` (`55` pts, upgrades within `1.5 s` to `"Double launch"` `85` pts when Marmalade flies with you).

### Event 2 — **Pendulum Rodeo** *(Great Metronome, Z2 — Master Clock & Crossroads)*
- **Keys:** `jump` (uses `CatStunt.catchers` to intercept the swinging brass weight) or `mouth` hold (`CatBite` on its brass loop), `forward`/`back` while riding to slide the tempo weight down/up the steel rod, `jump` or release `mouth` at peak swing.
- **Second by second:** `0.0 s`: From the Spire plinth (`y = 3.2 m`), press `jump` as the `6.4 m` walnut metronome's brass bob sweeps past at `4.2 m/s`. `0.35 s`: Claws latch onto the grooved brass collar (`cat.ride`). `0.5–3.2 s`: Push `forward` to shove the collar *down* the rod—just like a real mechanical metronome, lowering the bob accelerates the beat from stately *Largo* (`0.75 Hz`) to frantic *Presto* (`2.3 Hz`), pinning Smokey's ears flat (`ear_l/r.x = -0.95`) and speeding up the cavern's jazz bassline. `3.5 s`: Tap `jump` at the `42°` north or south apex to sling `16 m` across the abyss onto the Copper Organ pipes or Vinyl tonearms.
- **Skill:** Shifting the collar to tune swing speed and releasing at the `35°–42°` upward tangent instead of the downward return stroke.
- **Funny failure:** Push the collar to *Presto* (`2.3 Hz`) and hang on for four full beats—centrifugal reversal rips your grip loose at bottom dead centre (`cat.get_off` -> `cat.flop()`), skipping your limp gray fur three times across the Sock Dunes like a skimmed pebble.
- **Twentieth time:** You control the physical heartbeat of the room; every notch changes transfer range and lets you bat incoming airborne props mid-swing (`CatPaw._air`).
- **Pays:** `Bus.trick`: `&"metronome_ride"` `"In time"` (`35` pts) -> `"Presto"` (`60` pts); `&"metronome_sling"` `"Time travel"` (`75` pts for `>14 m` transfer); `&"off_beat"` `"Off beat"` (`20` pts on centrifugal wipeout).

### Event 3 — **DJ Claws on the Groove Sea** *(Vinyl Sea, Z4 — Coupled Turntable Gearbox)*
- **Keys:** `run` or `zoomies` tangentially near a platter rim, `paw` swat/push on a pivoted walnut **Tonearm** to drop the stylus, `sneak` (belly-slide) or `flop` across the spinning wax.
- **Second by second:** `0.0–2.4 s`: Pop `zoomies` on 9-metre **LP1** and sprint against its rim strobe marks; angular momentum conservation spins LP1 from `5` to `45` RPM while geared contact counter-spins **LP2** (`r = 3.6 m`) and **LP3** (`r = 2.8 m`) even faster, pitching up a dusty vibraphone groove. `2.5 s`: Hop onto the walnut tonearm and swat its brass headshell down onto the wax—*SKRRTCH-THUMP!* Static fur puffs (`puff = 0.65`), loose dice and coins skate outward into clattering rim-drifts, and the tonearm tracks inward across the groove, swinging its tail bridge into alignment with LP2. `3.4 s`: Tap `sneak` while sprinting to belly-slide across the mirror-black vinyl and hop the gap onto LP3!
- **Skill:** Running at the outer radius for maximum torque, timing needle drops to align tonearm bridges, and jumping the sweeping arm like a skipping rope.
- **Funny failure:** Drop the stylus while standing directly *in front* of the needle at `45` RPM—the sapphire tip scoops Smokey up like a snowplough, tumbles her over five grooves with rapid *skrrt-skrrt-skrrt* scratches, and flings her off the rim into a shallow heap of clinking buttons.
- **Twentieth time:** Three geared platters create a live kinetic skatepark for `Tricks.me.run` lines (wall-kick off tilted album jackets -> wax belly-slide -> mid-air `paw` rally with centrifugally flung dice).
- **Pays:** `Bus.trick`: `&"vinyl_spin"` `"33 RPM"` (`30` pts) -> `"45 RPM"` (`55` pts) -> `"78 RPM"` (`85` pts); `&"needle_drop"` `"Scratch DJ"` (`45` pts).

### Event 4 — **The Magpie Heist & Coin-Scree Sled** *(Spire Chutes, Z2 -> Z3/Z4/Z5)*
- **Keys:** `sneak` to approach a guarded watch-tray, `meow` to decoy Ink's gaze, `mouth` hold (`CatBite`) to yank the `4×` wooden clothes-peg dam pin, `jump` to board the dropped biscuit-tin lid (`cat.ride`), `left`/`right` to carve.
- **Second by second:** `0.0–2.0 s`: Creep in `sneak` (`0.35 m/s`) behind Ink (`SecondCat`) at Spire Tier 2 (`y = 8.4 m`); tap `meow` near an alcove so Ink trots off to check the echo. `2.2 s`: Clamp jaws (`mouth` hold) onto the giant birch clothes-peg holding back a velvet watch-tray and pull backwards (`cat.bite.braces()`). `2.7 s`: *SNAP!* The peg springs free, the embossed brass biscuit-tin lid flips flat as a toboggan, and a roaring golden ribbon of coins, buttons and real physics dice pours down the banked spiral book-chute. `2.9–6.6 s`: Jump onto the tin lid (`cat.ride`) and carve `7.6 m/s` down two spiral turns, scattering dice and smashing through a pyramid of twelve tin cans at the bottom!
- **Skill:** Staying below `0.08` noise loudness past squeaky floor toys during the approach, then leaning into banked book-spines without flying off the unrailed outer drop.
- **Funny failure:** Step on a stray rubber duck while sneaking—*SQUEAK!* Ink arches (`act(&"arch")`, `hiss(0.9)`), charges over, and swats the tin lid *with you already sitting in it* backwards off the wrong ledge into a vertical pinball bounce down three wool bolsters.
- **Twentieth time:** Three dammed chutes around the Spire exit into Z3 (wool half-pipe), Z4 (onto spinning LP2!), and Z5 (straight onto the north Brass Scale pan!).
- **Pays:** `Bus.trick`: `&"peg_pull"` `"Unpinned"` (`30` pts); `&"hoard_sled"` `"Liquid assets"` (`50` pts, upgrades to `"Bank run"` `85` pts for bowling `>= 8` tins).

> **How Events 1–4 Meet by Accident (Emergent Chain Reactions):**
> 1. *Scale -> Metronome -> Vinyl:* A heavy jar or airborne Marmalade launched by **Event 1 (Scale)** crosses `x = 33.2` right through the arc of **Event 2 (Great Metronome)**; the swinging brass bob bats the jar south onto **Event 3 (LP3 spinning at 45 RPM)**, which slings it horizontally like a clay pigeon into a tin pyramid!
> 2. *Coin-Sled -> Scale -> Double Catapult:* Riding **Event 4's east chute** dumps Smokey, her tin-lid sled, and eight physics dice straight onto the north pan of **Event 1's Brass Scale**, firing whatever sits on the south pan skyward without touching a shelf!

### Event 5 *(For the Calm Player)* — **Purr-Tuning the Copper Organ & Sun-Slit Quorum** *(Z3)*
- **Keys:** `sense` hold to reveal thermal pitch-rings, `paw` tap on four brass butterfly-valves, `rest` tap/hold (`loaf` / `sleep`) in a floorboard sun-slit, `meow` to harmonise, `groom` to tidy fur.
- **Second by second:** `0.0–4.5 s`: Hold `sense` along the warm copper pipe manifold (`warm = true`, `CatSounds.content = 0.9`); detuned valves glow cool blue against warm amber copper. Swat two valves a quarter-turn: each click retunes a gentle flute-pipe loop into a warm major-ninth chord and releases a lazy rising column of golden steam and lint (`cat.float_on` thermal shortcut if jumped into). `5.0–10.0 s`: Pad onto the sun-warmed knit bolster at `(35.0, 4.8, -19.5)`, tap `rest` to tuck into `loaf`, and `groom`. Within `3.5 s`, Marmalade and Vesper pad quietly over, fold into `loaf` `0.4 m` to your left and right inside the same golden sun-bar, half-close their lids (`lids = 0.75`), and purr in three-part harmony.
- **Skill:** Listening (or watching `sense` rings) to bring all four valves into beatless consonance—zero timers, zero pressure.
- **Funny failure:** Crank all four valves wide open and `meow` straight into the low bass horn—a harmless warm **Lint Geyser** *POOFs* back out of the bell, puffing Smokey and both neighbour cats into round dandelion fluffballs (`cat.look(&"organ", {"puff": 1.0})`) until you `groom` it smooth.
- **Twentieth time:** Six harmonic voicings reshape the cavern's musical drone and switch which thermal chimney floats high enough to shortcut the Spire.
- **Pays:** `Bus.trick`: `&"pipe_chord"` `"Well-tempered"` (`35` pts); `&"three_loaves"` `"Sunbeam quorum"` (`50` pts + `Bus.cute.emit(&"purr", pos, 0.9)`).

### Event 6 *(Permanent Change in the House)* — **The Under-Mint & The Sovereign Cat-Coin** *(Z2 Vault -> House)*
- **Keys:** `mouth` tap to carry/drop tribute into the brass die-cup, `stalk` + `jump` pounce onto the iron stamp-lever, `mouth` tap to carry the minted gold medallion into the **Up-Draught Bellows** back to the living room.
- **Second by second:** `0.0–2.0 s`: Inside the Spire's ground vault `(36.0, 0.5, 0.0)`, drop either one small prop smuggled down from Robin's house (`button`, `coin`, `keys`, `spoon`) or three distinct Under shinies (`coin` + `button` + `dice`) into the antique cast-iron **Trouser-Press Mint**. `2.5 s`: Pounce from the dictionary step onto the brass toggle-arm (`cat.weight` drives the cam down). `2.9 s`: *KA-CHING!* Gold sparks puff and the jaw opens on a mirror-gold **Sovereign Cat-Coin** embossed with a loafing cat (`Kit.lathe` + relief emblem). `3.5–14.0 s`: Snatch it in `mouth`, outrun curious Ink across the clothes-peg bridge, leap into the Up-Draught Bellows, and skid out from under Robin's living-room sofa with solid gold gleaming in your teeth!
- **Permanent house change (new code only):** Crossing `x < 14.0` writes the hallmarked coin into `World.sim.keepers["under"]` (`Sim._pack` saves all registered `keepers` automatically without touching `sim.gd`). Forever after—across mornings and reloads—`HouseRelic` spawns your minted gold **Sovereign Cat-Coin** on a tiny torn green-velvet scrap beside the sofa leg `(-2.32, 0.01, 2.08)` (updating its `home` whenever it rests on the coffee table). Swatting it rings a pure vibraphone bell harmonic (`Sfx.note(&"vibes", 79, pos)`), and a registered `HumanMind.add_scene(&"under_relic", ...)` makes Robin occasionally spot it, kneel, turn it over in baffled awe (`"blah blah GOLD?! SMOKEY..."`), and place it on the coffee table—where you can bat it off every morning for good.
- **Skill:** Carrying the coin clean across the bridge and up the bellows without getting tackled or dropping it into the Vinyl Sea.
- **Funny failure:** Pounce the stamp-lever with an *empty* die-cup—the dry leaf-spring snaps back and pops Smokey vertically onto the press crown in an indignant `arch` hop (`"Counterfeit"` `15` pts).
- **Twentieth time:** Five distinct hallmarked dies (`Coin`, `Button`, `Key-Tag`, `Loaded Die`, `Crown Medallion`, tracked via `count() -> [have, 5]`) let you build a clinking five-piece pirate stash in Robin's living room.
- **Pays:** `Bus.trick`: `&"under_mint"` `"Legal tender"` (`60` pts); `&"smuggled_home"` `"Laundered"` (`80` pts on emerging into the house).

### Event 7 *(The Great Event All Others Lead To)* — **The Midnight Audit** *(Crown of the Spire, `y = 18.2..21.5 m`)*
- **Why everything leads here:** A `3.8 m` vertical air-gap separates the Spire's broken stair (`y = 14.4 m`) from the **Crown Shelf** (`y = 18.2 m`), too high for a `1.7 m` jump. You reach the Crown only by mastering the cavern's machines: ride a **Copper Organ** thermal plume (Event 5) from a *Presto* **Metronome** sling (Event 2), catapult from Tier 6 on the **Appraiser's Scale** (Event 1), or ramp a **Coin-Sled** (Event 4) off a `78` RPM **Vinyl Tonearm** (Event 3).
- **Keys:** `stalk` + `jump` onto the Crown Cushion `(36.0, 18.3, 0.0)`, `jump` (`CatStunt.catchers`) + `mouth` hold (`CatBite`) onto the crimson velvet clapper-tassel of the **3.4 m Chandelier of Forty Lost Keys** at `(36.0, 20.8, 0.0)`, `left`/`right`/`forward` to pump the swing, release `mouth` to launch!
- **Second by second:** `0.0–1.1 s`: Wiggle hips on the Crown rim (`wiggle = 1.0`, all three Under-cats freeze below and stare up `18 m`), leap out over the whole cavern, and clamp jaws onto the chandelier tassel (`cat.bite.hangs = true`, boneless dangle). `1.2–3.4 s`: Pumping `stick` swings the `3.4 m` ring of forty giant brass keys and pocket-watches into clashing cathedral carillon chords (`Bus.moment.emit(0.95, pos)` triggers `Music.breathe()` `0.35 s` hush!). `3.5 s`: **THE GREAT AUDIT FIRES!** The ceiling floorboard cracks groan wide for `20 s`, tripling golden sunbeams across swirling dust; every Spire peg-dam trips at once in twin coin cascades; all three Vinyl LPs lock into harmonic `45` RPM swing with `Music.visit(45.0)`; Ink, Marmalade and Vesper race up the ramps cheering with meows; and releasing `mouth` at peak `21 m` swing hurls Smokey into an unforgettable full-cavern multi-zone trick run!
- **Skill:** Committing to the 20-metre mid-air bite, pumping two resonant swings, and picking your `360°` release line to chain Scale, Vinyl, Dunes, and an innocent `groom` wash at the bottom for a `2,500+` point banked run.
- **Funny failure:** Miss the tassel bite by `15 cm` at `y = 20.8 m`—Smokey sails past in hushed slow-motion with saucer pupils (`pupil = 1.0`), plummets `20 m` through Velvet Air windmilling her tail, and *POOF-BOINGs* unharmed deep into the giant wool laundry dune at the Spire base (`"Audit postponed"` `20` pts).
- **Twentieth time:** `360°` launch azimuth while every kinetic toy in the cavern runs simultaneously for `20 s` makes it the ultimate high-score sandbox arena.
- **Pays:** `Bus.trick`: `&"crown_claim"` `"King of the lost"` (`65` pts); `&"midnight_audit"` `"THE GREAT AUDIT"` (`100` pts + `Secrets.find(&"under_audit", pos)`).

---

## 4. The First Five Minutes, Beat by Beat *(No Explaining Text)*

- **0:00 — Under the Sofa:** In the living room, a warm amber crack gleams behind the sofa's dark dust-cloth, framing one lost brass button. You crawl flat under the sofa, swat the button—it *clinks* down out of sight—and push your nose after it.
- **0:18 — The Velvet Slide:** *Floomp-plop!* Your fur squeezes through oak boards and shoots out of a giant walnut coat-sleeve onto a tilted green velvet bolster, sliding you onto a sunlit overlook `2.4 m` up. Dust motes float in three twenty-metre bars of golden light; ahead ticks a six-metre metronome beside a crooked tower of giant books, while forty brass keys chime faintly near the ceiling.
- **0:40 — The Bridge & The Clerk:** You pad onto a swaying bridge of giant wooden clothes-pegs; the planks dip under your `4.2 kg` paws with a crisp wire-spring squeak. Across on the book plinth, Vesper (`SecondCat`) sprints past you, leaps onto a revolving black vinyl island below, and rides its rim effortlessly toward an east walnut cliff.
- **1:15 — The First Push:** Following her up a leaning dictionary ramp onto Tier 2 of the Porcelain Cliffs (`y = 4.6 m`), you spot a fat blue china teacup wobbling half a centimetre from the edge—directly above a giant brass scale pan where fat ginger Marmalade lies fast asleep. Instinct takes over: you hold `paw` and push the cup over.
- **1:32 — First Laugh:** *CRASH-CLANG!* The cup shatters on the empty north pan; the south pan snaps up and launches sleepy Marmalade four metres straight into the air. He lands on Tier 1, blinks once at you, washes his left cheek, and curls right back up on the reset pan. You immediately push an encyclopaedia onto the north pan and jump onto the south pan yourself—*WHOOSH!*
- **2:10 — Catching Time:** Catapulted across to the Spire waist, you press `jump` at the swinging brass bob of the Great Metronome and hook on! Pushing `forward` slides the brass weight down—*tock, tock, tick-tick-TICK!*—until a mistimed *Presto* swing flings you boneless (`flop`) across two giant knitted sweaters that bounce (`boing!`) you harmlessly down onto a 9-metre vinyl LP.
- **3:05 — Spinning Wax & Accidental Chaos:** You trigger `zoomies`, spinning the LP up to a warm vibraphone groove, and swat the walnut tonearm onto the record. *SKRRTCH!* Six giant dice resting on the label skate outward, shoot off the rim, knock over four tin cans at the Spire base, and startle black-and-white Ink on the tier above into dropping a golden pocket-watch!
- **4:00 — Warm Breath & The High Goal:** Out of breath, you trot up a warm humming copper pipe (`purr` rises by itself), swat a brass valve that releases a column of rising golden lint, and jump into the warm plume. It floats you halfway up the Spire—just close enough to see the broken stair gap at `14.4 m`, the velvet throne above it at `18.2 m`, and the glinting **Chandelier of Forty Lost Keys** waiting at the top. You know how to get up there now.

---

## 5. The Build in Small Tasks

Not one existing file is edited. `T0`'s `boot.gd` pre-loads any existing `res://src/under/part_<id>.gd` via `ResourceLoader.exists`, so parallel agents in Waves 1–3 never touch `boot.gd` or each other's files.

### **T0 — Foundation, Start Scene, Portal & Cavern Light** *(1 agent alone)*
- **Goal:** Build the new start scene, physical travel under the living-room sofa into The Under and back via the Up-Draught Bellows, complete house sleep/wake isolation, the `36 × 56 × 23.5 m` shell with Velvet Overlook, volumetric floorboard sun-slits, and shared scaled-`Kit` helpers. Expose fixed contracts so ten feature tasks plug in independently without touching `T0` files.
- **Files:** `game/under.tscn`, `game/src/under/main_under.gd`, `game/src/under/boot.gd`, `game/src/under/under.gd`, `game/src/under/portal.gd`, `game/src/under/under_light.gd`, `game/src/under/under_kit.gd`, `game/shaders/under/sky_under.gdshader`, `game/shaders/under/dust_beam.gdshader`, `game/tests/t_under_t0.gd`.
- **Exact T0 Contracts:**
  - `Under.now: Under`, `Under.BOUNDS` (`AABB(Vector3(18,-0.5,-28), Vector3(36,25,56))`), `Under.is_in(pos: Vector3) -> bool`.
  - `Under.now.enter(how := &"sofa") -> void`, `Under.now.leave(how := &"bellows", to_pos := Vector3(-1.20, 0.02, 1.88), to_yaw := 0.0) -> void`, signals `entered()`, `left(how: StringName)`, `audit_started(seconds: float)`.
  - `Under.now.zone_root(zone: StringName) -> Node3D` (`&"overlook"`, `&"spire"`, `&"dunes"`, `&"vinyl"`, `&"cliffs"`), `Under.now.register_reset(fn: Callable) -> void`.
  - `UnderLight.add_spot(id: StringName, parent: Node3D, color: Color, energy: float, range_m: float, angle_deg: float, shadows: bool) -> SpotLight3D`, `UnderLight.add_fill(id: StringName, at: Vector3, color: Color, energy: float, range_m: float) -> OmniLight3D`, `UnderLight.widen_slits(boost: float, seconds: float) -> void`.
  - `UnderKit.scaled_prop(k: Kit, kind: StringName, scale_f: float, at: Transform3D, opts := {}) -> AABB`, `UnderKit.make_prop(kind: StringName, at: Transform3D, opts := {}, quiet := true) -> Prop`, `UnderKit.climb_box(parent: Node, size: Vector3, at: Transform3D, surf: StringName) -> StaticBody3D`.
- **Old code used:** `src/main.gd` (`_boot`), `src/gen/kit.gd` (`Kit.box/lathe/sheet/solid/build`), `src/gen/mats.gd` (`Mats.of`), `src/cat/cat.gd` (`teleport`, `float_on`, `light_bones`, `_safe`), `src/cat/cat_squeeze.gd` (`press`, `show`), `src/props/props.gd` (`Props.make`, `Props.leave_room`, `Props.also`), `src/sim/needs.gd` (`frozen`), `src/core/clock.gd` (`running`).
- **Acceptance checks:** Booting `res://under.tscn` leaves `0` house regressions; crawling to `(-1.20, 0, 2.84)` enters `(23.0, 2.4, 0.0)` with `gi_on == 0`, `World.house.visible == false`, `cat.light_bones == 0.35`, `cat.rescues == 0`; jumping into `(19.6, 2.4, 0.0)` returns to `(-1.20, 0.02, 1.88)` with small held `Prop` intact, `gi_on == 1`, and house lamps restored.
- **Picture:** From `(23.0, 2.4, 0.0)`, green velvet bolster foreground, three golden `24 m` volumetric sun-bars piercing dusty air from oak floorboards above, warm banker's lamp glow, `< 350` draw calls.
- **Greatest risk:** `VisibleRooms` re-enabling house props/lamps while camera is at `x > 18`; solved by disabling `World.house` and `World.light` `process_mode` on entry.

---

### **Wave 1 — Core Playground & Kinetic Triad** *(4 agents in parallel; already fun to play)*

#### **T1 — The Hoard Spire & Clothes-Peg Bridge**
- **Goal:** Build the `18.3 m` central octagonal Spire of stacked giant books, biscuit tins and sisal banners up to `y = 14.4 m` plus the air-gapped Crown Shelf at `y = 18.2 m`. Connect the Velvet Overlook to the Spire plinth (`y = 3.2 m`) with a springy giant clothes-peg bridge and stock `24` swat-ready loose props along the spiral.
- **Files:** `game/src/under/part_spire.gd`, `game/src/under/spire_build.gd`, `game/tests/t_under_spire.gd`.
- **Uses:** T0 `Under.now.zone_root(&"spire")`, `UnderKit.scaled_prop`, `UnderKit.make_prop`, `UnderKit.climb_box`; old `src/props/shapes_living.gd` (`PropShapesLiving.build` `&"book"`), `src/props/shapes_wear.gd` (`&"clothes_peg"`), `src/gen/kit.gd` (`Kit.build`, `Kit.solid`).
- **Acceptance checks:** Cat walks across clothes-peg bridge (`x: 25.5 -> 30.8`) and climbs/jumps spiral up to `y = 14.4 m` with `cat.rescues == 0`; Crown Shelf at `y = 18.2 m` cannot be reached by plain jump from `14.4 m`; merged Spire static mesh uses `<= 12` draw calls.
- **Picture:** Crooked colourful 18-metre book-and-brass tower bathed by the central golden sun-slit, clothes-peg bridge in foreground.
- **Greatest risk:** `CatFinder` missing angled book steps; keep step rises `<= 1.45 m` with flat `>= 0.35 m` landing pads.

#### **T2 — The Great Metronome (*Event 2: Pendulum Rodeo*)**
- **Goal:** Build the `6.4 m` walnut-and-brass ticking Metronome at `(33.2, 3.2, 0.0)` with a physics-synced `5.2 m` swinging rod and movable brass tempo bob (`0.75..2.3 Hz`). Let Smokey leap aboard via `CatStunt.catchers` or bite its loop, shift tempo with `forward`/`back`, wipe out on sustained *Presto*, and sling `16 m` across zones.
- **Files:** `game/src/under/part_metronome.gd`, `game/src/under/metronome_rig.gd`, `game/tests/t_under_metronome.gd`.
- **Uses:** T0 `Under.now.zone_root(&"spire")`, `Under.now.register_reset`; old `src/props/shapes_living.gd` (`_metronome`), `src/cat/cat.gd` (`ride`, `get_off`, `flop`), `src/cat/cat_stunt.gd` (`CatStunt.catchers`), `src/cat/cat_camera.gd` (`taste` meta), `src/core/bus.gd` (`Bus.trick`).
- **Acceptance checks:** `CatStunt.catchers` boards moving bob; simulated `forward` input lowers bob and raises frequency `> 2.0 Hz`; `jump` at apex launches cat `> 14 m` and emits `Bus.trick` `&"metronome_sling"`; `4` *Presto* cycles eject into `Cat.Mode.FLOP`.
- **Picture:** Smokey clinging ears-back to the gleaming brass bob mid-swing at `38°`, walnut pyramid behind her.
- **Greatest risk:** Camera nausea on fast swings; attach `look_here()` on the bob pivot so `CatCamera` tracks the calm hinge while framing the arc.

#### **T3 — The Porcelain Cliffs & Appraiser's Scale (*Event 1*)**
- **Goal:** Build the six-tier east walnut bookcase cliff (`y = 2.2..15.2 m`), the Giant Brass Key bridge to Z2 (`y = 7.2 m`), and `28` perched porcelain/glass/book props. Below at `(42.5, 1.8, ±3.2)`, build the two-pan Brass Apothecary Scale that shatters dropped ceramics and catapults whoever stands on the opposite pan.
- **Files:** `game/src/under/part_cliffs.gd`, `game/src/under/brass_scale.gd`, `game/tests/t_under_cliffs.gd`.
- **Uses:** T0 `Under.now.zone_root(&"cliffs")`, `UnderKit.make_prop`, `UnderLight.add_spot`; old `src/props/shapes_figures.gd` (`PropShapesFigures.build`), `src/props/shapes_kitchen.gd` (`PropShapesKitchen.build`), `src/props/props.gd` (`World.props.smash`), `src/cat/cat.gd` (`launch`), `src/core/bus.gd` (`Bus.trick`, `Bus.moment`).
- **Acceptance checks:** Slow-pushing a jar from `y = 9.8 m` onto north pan smashes jar (`is_broken == true`), tilts beam, launches cat on south pan to `y > 9.0 m` (`<= CatStunt.FASTEST`), and emits `&"scale_fly"`.
- **Picture:** Dark walnut cliff tiers studded with lit white porcelain, brass balance pans mid-whipsaw amid flying shards, Smokey airborne.
- **Greatest risk:** Dropped props missing the pan; give pans `1.9 m` flared brass rims centred directly beneath shelf drop-notches.

#### **T4 — The Vinyl Sea (*Event 3: DJ Claws*)**
- **Goal:** Build the single-draw parallax coin-bed floor (`y = 0.5 m`) and three geared `AnimatableBody3D` giant vinyl LPs (`r = 4.5, 3.6, 2.8 m`) with anisotropic micro-groove shaders. Let running/zoomies torque platter RPM, and let swatting pivoted walnut tonearms onto the wax puff static fur, fling loose props outward, and swing bridge tails into place.
- **Files:** `game/src/under/part_vinyl.gd`, `game/src/under/vinyl_platter.gd`, `game/shaders/under/vinyl.gdshader`, `game/shaders/under/coin_sea.gdshader`, `game/tests/t_under_vinyl.gd`.
- **Uses:** T0 `Under.now.zone_root(&"vinyl")`, `UnderLight.add_spot`, `UnderKit.make_prop`; old `src/props/shapes_living.gd` (`_record`, `_dice`), `src/cat/cat.gd` (`look`, `zooming`), `src/props/prop.gd` (`shove`), `src/core/bus.gd` (`Bus.trick`).
- **Acceptance checks:** Running tangentially raises LP1 angular speed `> 3.5 rad/s` and counter-rotates LP2; swatting tonearm drops stylus, flings resting dice off rim (`speed > 4.0 m/s`), aligns LP2 bridge, and emits `&"vinyl_spin"` + `&"needle_drop"`.
- **Picture:** Three giant glossy black records reflecting amber rainbow arcs over a glittering brass coin sea, Smokey belly-sliding past a red centre label.
- **Greatest risk:** Jolt friction jitter on rotating `AnimatableBody3D`; enable `sync_to_physics = true` and update angle strictly in `_physics_process`.

---

### **Wave 2 — Warmth, Sled Heists & Resident Cats** *(3 agents in parallel)*

#### **T5 — Sock Dunes & The Copper Organ (*Event 5: Calm Play*)**
- **Goal:** Build the north hills of giant knitted blankets, crawl-under warm caves (`warm = true`), and high-rebound velvet bolsters (`cat.launch` trampolines). Along the north wall, build the 7-pipe Copper Organ with four paw-tunable brass butterfly valves, `sense` pitch-rings, rising thermal float plumes, and the four-valve Lint Geyser puff joke.
- **Files:** `game/src/under/part_dunes.gd`, `game/src/under/copper_organ.gd`, `game/shaders/under/steam.gdshader`, `game/tests/t_under_dunes.gd`.
- **Uses:** T0 `Under.now.zone_root(&"dunes")`, `UnderLight.add_fill`, `Under.now.pipe_tuned`; old `src/house/furniture/living_sofa.gd` (`_blanket` pattern via `Kit.sheet`/`Kit.pillow`), `src/cat/cat.gd` (`float_on`, `is_warm`, `look`), `src/cat/cat_paw.gd` (`swatted`), `src/core/bus.gd` (`Bus.trick`, `Bus.cute`, `Bus.cat_meowed`).
- **Acceptance checks:** Standing on pipe sets `cat.is_warm() == true`; swatting valves reaches tuned state, emits `&"pipe_chord"`, and opens a thermal column lifting cat to `y > 15.5 m`; opening all `4` valves + `cat.meow()` sets `cat.wanted_look("puff") == 1.0`.
- **Picture:** Glowing copper pipes venting translucent golden steam above chunky cream-and-rust knitted hills, Smokey floating up a lint column.
- **Greatest risk:** Overdraw from steam; cap steam to `6` merged ribbon meshes with soft depth-fade, zero particle cascades.

#### **T6 — Watch-Trays, Peg Dams & Coin-Avalanche Sleds (*Event 4*)**
- **Goal:** Mount three velvet watch-trays on Spire ledges held by bite-pullable `4×` clothes-peg pins (`CatBite.finders`), feeding banked spiral chutes into Z3, Z4, and Z5's Scale pan. Pulling a pin drops a steerable biscuit-tin lid sled (`cat.ride`), unleashes a shader coin-cascade plus `8` physics dice, and bowls tin-can pyramids below.
- **Files:** `game/src/under/part_heist.gd`, `game/src/under/tin_sled.gd`, `game/shaders/under/coin_rush.gdshader`, `game/tests/t_under_heist.gd`.
- **Uses:** T0 `Under.now.zone_root(&"spire")`, `UnderKit.make_prop`, `Under.now.audit_started`; old `src/cat/cat_bite.gd` (`CatBite.finders`), `src/cat/cat.gd` (`ride`, `get_off`), `src/props/prop.gd` (`shove`), `src/core/bus.gd` (`Bus.trick`).
- **Acceptance checks:** `cat.bite.find()` seizes peg pin; pulling releases sled and emits `&"peg_pull"`; riding sled carves chute to bottom at `> 6.0 m/s`, knocks `>= 8` tins, emits `&"hoard_sled"` `"Bank run"`, and east chute triggers T3's Scale when present.
- **Picture:** Smokey loafing low in a tilted brass biscuit-tin lid surfing a glittering ribbon of coins around giant book spines, tin cans flying.
- **Greatest risk:** Sled derailing off tight spiral turns; guide sled along a smooth Catmull-Rom curve with lateral `±0.65 m` bank offset steered by `stick.x`.

#### **T7 — Resident Clerks & Clockwork Tin-Mice**
- **Goal:** Populate The Under with Ink (`tuxedo` tray guard who hisses and swats sleds if squeaky ducks sound), Marmalade (`tabby` Scale-pan napper who flies unbothered when launched), and Vesper (`solid` vinyl-hopping pathfinder), plus three pounceable clockwork tin-mice. Join Marmalade and Vesper into a three-cat purring quorum (`&"three_loaves"`) whenever Smokey loafs in a Z3 sun-slit.
- **Files:** `game/src/under/part_clerks.gd`, `game/src/under/clerk_brain.gd`, `game/src/under/tin_mouse.gd`, `game/tests/t_under_clerks.gd`.
- **Uses:** T0 `Under.now`, `Under.is_in`; old `src/goat/rival/second_cat.gd` (`SecondCat.make/go/jump_to/act/hiss/look_to`), `src/core/world.gd` (`World.SEE_CAT`), `src/core/bus.gd` (`Bus.noise`, `Bus.cat_did`, `Bus.trick`).
- **Acceptance checks:** Three `SecondCat`s spawn on layer `World.SEE_CAT` when entering and `set_active(false)` on leaving; loud noise near watch-tray makes Ink arch/hiss; Smokey loafing in sun-slit for `4 s` brings two clerks into `loaf` within `0.6 m` and emits `&"three_loaves"`.
- **Picture:** Smokey, ginger Marmalade and pale Vesper tucked side-by-side in three neat loaves inside one golden sun-bar, eyes half-shut.
- **Greatest risk:** `SecondCat` raycasts running while in the house; call `set_active(false)` on `Under.now.left`.

---

### **Wave 3 — Permanent Relic, Bespoke Synth & The Great Finale** *(3 agents in parallel)*

#### **T8 — The Under-Mint & Permanent House Relic (*Event 6*)**
- **Goal:** Build the cast-iron Trouser-Press Mint inside the Spire vault (`36.0, 0.5, 0.0`) that stamps smuggled house props or three Under shinies into five collectible mirror-gold **Sovereign Tokens** when pounced. Persist `[have, 5]` and house placement via `World.sim.keepers["under"]`, chime on swat, and register Robin's `"under_relic"` discovery scene.
- **Files:** `game/src/under/part_mint.gd`, `game/src/under/under_keeper.gd`, `game/src/under/house_relic.gd`, `game/tests/t_under_mint.gd`.
- **Uses:** T0 `Under.now.left`, `UnderKit.make_prop`; old `src/sim/sim.gd` (`World.sim.keepers`), `src/cat/cat_mouth.gd` (`holding`), `src/audio/sfx.gd` (`Sfx.note`), `src/human/mind.gd` (`World.scenes` / `HumanMind.add_scene`), `src/core/bus.gd` (`Bus.trick`, `Bus.morning`).
- **Acceptance checks:** Dropping tribute + landing on lever spawns gold token and emits `&"under_mint"`; exiting via bellows with token in `cat.holding` emits `&"smuggled_home"`, packs/unpacks cleanly in `World.sim.keepers["under"]`, respawns token in living room after reload, and `keeper.count()` returns `[1, 5]`.
- **Picture:** In the sunlit living room beside the green sofa leg, Smokey swatting a gleaming embossed gold cat-medallion while Robin kneels staring in disbelief.
- **Greatest risk:** `VisibleRooms` or `Props._find_lost` hiding/moving the relic during travel; re-attach to `Plan.room_at` and set `home` inside `Props.INSIDE` on arrival in `Under.now.left`.

#### **T9 — Procedural Soundscape of The Under**
- **Goal:** Synthesize custom zero-asset `AudioStreamWAV` sounds on the `Sfx.work` GPU synth thread (deep metronome wood-tock, 4 tunable copper organ pipes, vinyl scratch & dusty crackle loop, brass key carillon, coin-cascade shimmer, bellows *foomp*). Spatialize zone ambiences smoothly as Smokey moves and drive `Music.tension` / `Music.visit` from platter RPM and metronome tempo.
- **Files:** `game/src/under/part_audio.gd`, `game/src/under/under_synth.gd`, `game/tests/t_under_audio.gd`.
- **Uses:** T0 `Under.now.entered`, `Under.now.left`, `Under.now.audit_started`; old `src/audio/sfx.gd` (`Sfx.work`, `Sfx.play_stream`, `Sfx.note`), `src/audio/bank.gd` (`Bank.wav`), `src/audio/score.gd` (`Score`), `src/audio/music.gd` (`Music.tension`, `Music.visit`).
- **Acceptance checks:** `UnderSynth` builds all `6` WAV streams with `0` file loads and `< 180 ms` thread time; entering starts zone loops, leaving stops all handles cleanly; `Sfx` frame script cost stays `< 0.4 ms`.
- **Picture:** Headless/windowed audio telemetry test pass (`t_under_audio`) plus visual sound-ring glow under `cat_sense == 1.0` around tuned copper pipes.
- **Greatest risk:** `Synth` touched off the audio thread; build `Score` recipes strictly inside `Sfx.work(func(y: Synth): ...)` and pass finished `AudioStreamWAV`s via `call_deferred`.

#### **T10 — The Key-Ring Chandelier, Midnight Audit (*Event 7*) & 60-FPS Benchmark**
- **Goal:** Hang the `3.4 m` forty-key Brass Chandelier at `(36.0, 20.8, 0.0)` with `CatStunt.catchers` + `CatBite` hanging pendulum physics and the Feather-Duster laundry-basket ceiling exit (`y = 21.4 m`). Trigger the 20-second **Midnight Audit** (widened sun-slits, all chutes/platters/clerks firing, `Bus.moment(0.95)`) and prove 60-FPS performance across the fully assembled cavern.
- **Files:** `game/src/under/part_audit.gd`, `game/src/under/key_chandelier.gd`, `game/tests/t_under_audit.gd`.
- **Uses:** T0 `Under.now.audit_started`, `UnderLight.widen_slits`, `Under.now.leave`; old `src/props/shapes_kitchen.gd` / `shapes_desk.gd` (`keys`, `bell`), `src/cat/cat_bite.gd` (`CatBite.finders`, `seize`), `src/goat/secrets/secrets.gd` (`Secrets.find`), `src/core/bus.gd` (`Bus.trick`, `Bus.moment`).
- **Acceptance checks:** Biting tassel at `y = 20.2 m` swings chandelier, fires `Under.now.audit_started(20.0)` and `&"midnight_audit"` (`100` pts); swatting Feather-Duster exits to `(-1.15, 0.38, -3.10)` in utility basket; full cavern with all `10` parts active holds `< 1,350` draw calls, `< 2.6 ms` total script time, and `cat.rescues == 0` over a 600-frame chaos tour.
- **Picture:** Wide hero shot from Crown height: Smokey dangling by her teeth from the blazing 40-key brass chandelier inside tripled golden sunbeams while coin ribbons and vinyl platters whirl below.
- **Greatest risk:** All `3` chutes + platters firing during Audit spiking physics; stagger chute dice spawns across `12` frames (`<= 24` awake `Prop`s total, coin visual bulk in `coin_rush.gdshader`).

---

## 6. What Will Go Wrong — Five Greatest Risks

1. **Speed — Hidden House Leak & Shadow Draw-Call Explosion:** When the camera sits at `x = 18..54`, `VisibleRooms.look()` hits its `else` branch, marking *every* house room visible and switching all 11 house lamps on, while `World.props` sits outside `World.house`. *Remedy:* On `Under.enter()`, set `World.house`, `World.human`, and `World.light` to `PROCESS_MODE_DISABLED`, hide non-carried house `Props.all`, merge static zone `Kit` geometry into one `ArrayMesh` per zone, use parallax shaders instead of rigid bodies for the 10,000-coin floor, keep active Under `Prop`s `<= 85` (sleeping until touched), and enforce `1` 2-split `DirectionalLight3D` + at most `4` shadow-casting `SpotLight3D`s (`< 1,350` draws, `< 12 ms` GPU at `2560 × 1440`).
2. **Look — Flat Lighting with `gi_on = 0` & Blurry Giant Textures:** Switching off the house's probe GI and room-mirror cubemaps (`gi_view`) can make `Mats.of()` metals and ceramics look dull gray, while scaling props `12×` stretches 1-metre textures into mud. *Remedy:* Give `UnderEnv` a custom procedural `Sky` (`sky_under.gdshader`, warm amber bounce below, cool cellar slate above) with `REFLECTION_SOURCE_SKY` and `AMBIENT_SOURCE_SKY` so brass, porcelain and vinyl catch rich gradients, and divide material tile scale (`Mats.of(name, tint, 1.0 / scale_f)`) inside `UnderKit.scaled_prop` so wood grain and fabric weave stay sharp at true world size.
3. **Physics — `Cat._stay_safe`, `CatLeap`'s 4-Second Fall Timeout & `Props._find_lost`:** Three existing safeguards will silently break a second place if unaddressed: `CatLeap._fall` (`cat_leap.gd:326`) teleports-in-place if any free-fall exceeds `4.0 s`; `Cat._stay_safe` rescues to `_safe[0]` (still inside the house for `1.5 s` after entry!) or when `y > 30` / `|x| > 60`; `Props._find_lost` teleports props outside `Props.INSIDE` unless `Props.also` covers them. *Remedy:* Cap ceiling at `y = 24.0` and `cat.light_bones = 0.35` (`7.92 m/s²`, max `23 m` drop lasts `2.41 s < 4.0 s`), fill all `6` slots of `cat._safe` on both transitions, and swap/restore `Props.also` cleanly around `Porch.HERE`.
4. **Fun — Camera Cramping on 20-Metre Vertical Ledges & Pendulums:** `CatCamera`'s `1.1 m` boom makes living rooms feel grand, but on narrow spiral book spines or the swinging Metronome the player can lose sight of landing pans `12 m` below. *Remedy:* Never steal mouse control; set `cat.set_meta(&"taste", Vector2(0.55, 0.38))` (natively read by `CatCamera._taste`) on cliff rims, Scale pans, Metronome and Chandelier so the eye eases back and pitches down cleanly, and keep decorative cords off `World.SOLID | World.L_CAMERA`.
5. **Fun — Warehouse Dead-Walk Syndrome for a 0.25 m Cat:** A `36 × 56 m` hall feels empty if a cat must trot `20 s` across flat floor between jokes. *Remedy:* Organise all five zones radially within `12 m` of the central Spire and link every pair with instant kinetic cat transit—clothes-peg spring bridge, `7.6 m/s` coin-sled chutes, `16 m` Metronome slings, `45` RPM vinyl flingers, Copper Organ thermal plumes, and `20 s` zoomies recharge—so moving across The Under is itself the best toy in the room.
