# The nonsense: the plan (2026-12-24)

The user: "continue to add features that are fun to play. somewhat like Goat Simulator but for cats. only claude agents for work, do you planning with the elite models for gemini and codex." and "you are a master orchestrator and pllaner as well" and "dont stop burn till 100, but write a handoff for me to switch claude accounts ay 92%" (of the five-hour limit, said later the same day).

Four plans lie beside this file: `G_codex.md` (GPT-6-Astra), `G_gemini_carbon.md`, `G_gemini_neon.md`, `G_claude.md`. This is what became of them.

## The idea in three sentences
The house stays real, and the cat stops being reasonable. We need no jetpack: everything that people say about cats is simply true here (they are liquid, they always land on their feet, they are full of static, buttered toast never lands). Who presses none of the new keys still lives the quiet life of a cat.

## Decisions where the plans disagreed
| Question | Decision | Why |
|---|---|---|
| Rag doll out of many bodies? | No. **One** real body (RigidBody3D) for the trunk, legs, head and tail hang on it as simulated points | Codex and both Geminis warn: joints explode, and 32 layers of fur follow the bones. One body is stable and still hits things with its real weight |
| Turning over in the air | Only drawn, around the middle of the body (bone `root`). The way through the air stays as it is | Exact jumps stay exact, no risk in physics |
| Does a bad landing cost points? | No. It is a trick of its own ("Splat"), and who gets up in time goes on | Goat Simulator never punishes. Our game has no fail screen |
| Slow motion | Yes, rarely: great moments only, at most every 25 s, soft, can be switched off | Codex says never, both Geminis say yes. Without the word "rarely" Codex would be right |
| The camera | Never rolls. It follows the middle of the cat, not its spin. Shake can be switched off | All agree |
| Dryer and washing machine as a cannon | No | That happens to real cats, and it is not funny |
| Powers as glowing magic | No. Charms on the collar, real things that obey a wrong law of nature | Neon and Carbon |
| Robin gets hurt? | Never. "I am FINE." | the user's design |
| Saves | `Save.VERSION` stays 1. New parts register in `World.sim.keepers` | An old life must open |

## The loop
See something odd → try it → a trick, then a run of tricks → points into the day, a record for this room → a lost bell somewhere up there → a charm → every room plays differently → the next odd thing. The diary tells it in the evening.

## What is there (G0, done by the main session)
- `Bus`: `trick(id, words, points, pos)` `run_banked` `cat_launched` `human_slipped` `secret_found` `charm_changed` `moment(weight, pos)`.
- `Controls`: `flop` (X, D-pad right), `charm` (G). In the air `stalk` (right mouse) is free: held, the stick turns the cat over.
- `Cat`: modes `FLOP` and `RIDE`, `launch(v, by, spin)` `flop()` `ride(on, at, how)` `get_off(v, by)`, values `slick` `light_bones` `rubber`, helper `CatStunt`.
- `src/goat/<part>/boot.gd` is found by itself for tricks, toys, charms, secrets. `World.sim.keepers[name]` keeps things in the saved life. Test: `t_goat`.

- G0b, the shared hooks (one line of code for each in STATE of `docs/briefs/G0b.md`): `HumanMind.add_scene`, `cat.weight`, `cat.pace_by` (planned as `cat.pace`), `cat.look`, `cat.hit_wall`, `cat.float_on float_off`, `prop.claim unclaim`, `Bus.spells_end`, `Bus.morning`, `World.light.mood`, `Voice.say` with a speaker.

## Packages
Round one, four agents side by side. Round two, four more. Then one that plays everything. A brief for each in `docs/briefs/`.

| Id | What | Owns |
|---|---|---|
| G0b | **Shared base for round two**, one agent, before G5 to G8: scenes from outside, weight, pace, floating, claimed things, end of all spells, moods of the light, a second voice | see brief |
| G1 | **Body.** Limp, thrown, turning over, chains of wall kicks, bouncing on beds, belly slide, camera | `src/cat` without paw, mouth, use |
| G2 | **Robin.** Slips, windmills, throws the coffee up, is climbed and steered, chases, applauds | `src/human` |
| G3 | **The judge.** Strip of paper with the run, points, records, dares, slow motion, "nothing happened", wishes, diary, hints | `src/goat/tricks`, `src/sim`, `src/ui` |
| G4 | **Toys one.** Toaster, office chair, box and basket sled, the cucumber, the salad bowl | `src/goat/toys` (its own files), the furniture they hang on |
| G5 | **Teeth and claws.** Bite and do not let go (the tongue of the goat), swat in the air and at full speed, tablecloth trick | `cat_paw.gd` `cat_mouth.gd`, `src/goat/toys/bungee.gd` |
| G6 | **Charms.** Nine lost bells, six charms: thunder meow, static fur, buttered toast, the red dot, the heavy cat, rubber bones | `src/goat/charms`, the clothes page |
| G7 | **Secrets.** Roast chicken, the council of cats, catnip, the talking can, the laptop orders things | `src/goat/secrets` |
| G8 | **Toys two and sound.** Surfing carpets, the robot in a rage, swinging lamps, soap; all new sounds | `src/goat/toys` (its own files), `robot_vac.gd`, `src/audio` |
| G9 | **All of it, played.** First ten minutes, speed, every wish and dare proven, faults, build | everything, after the others |

## Words that all use
Ids of `cat_launched` and `trick`: `sofa bed cushion toaster chair sled bowl cucumber rug robot lamp soap robin charm`, tricks also `flip roll corkscrew wall_kick bounce splat slide ride bowling midair_bat slip shoulder steal`.
Names of new sounds (G8 makes them, until then `Sfx.play` of a missing name is silent, so play an old one beside it only when it is needed): `boing_soft boing_big toaster_tick toaster_pop ding whoosh_flip slip_whistle bonk chair_whirr sled_scrape cucumber_boing zap crackle sonic_meow toast_hover heavy_step dot_blip bell_found run_tick run_bank record gong can_chime can_voice robot_rage lamp_creak rug_slide soap_zing crowd_purr`.

## Limits
Script of the whole layer below 1.0 ms per picture on average, 0 when nothing of it happens. No picture above 50 ms, new shaders are drawn once behind the loading screen. No new lamp with a shadow. Cat at most 11 m/s, things 12. Everything ends in a state that can be saved, and `Engine.time_scale` is 1 whenever the state is not `playing`.

## After a review by Gemini (2026-12-24, `G_round3_gemini.md`)
Taken into G5 to G8, marked "Sharper" there. Two parts were changed for better ones: the thread became the bungee, the moon paws became the heavy cat. Part 3 (the first ten minutes) and part 4 (thirty dares) belong to G9. Part 2 is round three:

| Id | What | Owns |
|---|---|---|
| G10 | **Doors.** Under a shut door like a liquid, and the door that must be open and is never used | `src/house/door.gd`, `src/goat/doors`, `src/cat/cat_squeeze.gd` |
| G11 | **Its own time and space.** Three in the morning at any hour, and the cat that is there when a can opens | `src/goat/hours` |
| G12 | **The other cat.** The rival behind the glass, and the choir of the neighbourhood | `src/goat/rival`, `src/house/garden.gd` |
| G13 | **Nobody will believe it.** Nine lives, things in the walls, the cat in the mirror | `src/goat/ghosts` |
| G14 | **The deed to the house.** What the cat has rubbed belongs to it | `src/goat/deed` |
