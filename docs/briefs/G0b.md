# Housecat G0b: shared base for round two (TAG g0b)

GOAL
Four agents (G5 teeth, G6 charms, G7 secrets, G8 sound and toys two) start right after you, side by side in one checkout. Each needs the same few hooks in the cat, in Robin, in the things and in the light. You build these hooks, small, tested, and with exactly the names below, so that nobody has to change a file of somebody else. No feature of your own.

Read first: `docs/plans/G_PLAN.md`, `docs/plans/G_check_codex.md` (all of it: the reasons and the lines of code), `docs/briefs/COMMON.md`, STATE of `docs/briefs/G1.md` to `G4.md`. Round one is finished, you are alone in the checkout.

WHAT TO BUILD, one commit each. When round one has already built something with another name, keep that name and write it into STATE and into the table of `G_PLAN.md`.
1. **Scenes from outside** (`src/human/mind.gd`): `HumanMind.add_scene(name: StringName, run: Callable)`. `want(name, ...)` finds it like the built-in ones, `run` gets the `MindScene`. A scene can be broken off at every step (`s.over`), and Robin goes on with the day. The words of a scene live with the package, not in `mind_words.gd`.
2. **The body** (`src/cat`): `cat.weight` (4.2, the real mass for everything: pushing on the ground, the limp body, landing; 40 for the heavy cat). `cat.pace(who: StringName, factor: float)` (0.6 with a chicken in the mouth, 1.0 takes it away, several multiply). `cat.look(who: StringName, values: Dictionary)` for `puff` and `pupil`, which the face otherwise writes anew in every picture, `{}` takes it away. Signal `cat.hit_wall(normal, speed)`: once for each new wall in a flight or while limp, not for each picture and not for the floor.
3. **Floating** (`src/cat/cat_float.gd`, new): `cat.float_on(how: Dictionary)`, `cat.float_off(v := Vector3.ZERO)`. Swept with collision, not a teleport, and the rescue of `cat_leap.gd` (0.2 s and 4 s) keeps its hands off. Three kinds: `hover` (over whatever is below, height and speed given, the body may turn round its long axis), `free` (no weight, the stick and the view swim), `hang` (pulled up by a string, sinks in steps). `flop` and `jump` while floating are offered to the owner first (`how.on_key`). For toast (G6), catnip and balloons (G7).
4. **Things that belong to somebody** (`src/props/prop.gd`): `claim(who: StringName) -> bool`, `unclaim(who)`, `claimed_by`. A claimed thing cannot be taken by mouth, paw help, static fur, catnip or Robin. `unclaim` gives back layers, freeze and room. Use it in mouth and hands.
5. **The end of all spells** (`Bus.spells_end(why)`): sent once when the state is no longer `playing`, when the cat falls asleep, is carried, at bath day, vet, diary, title and at the end of the program. Not when the game saves by itself. Everything temporary listens to it and is over within one picture. And one signal for the real morning (6:30, also after loading when it was missed), when it does not exist yet: midnight is not the morning.
6. **Light** (`src/house/light.gd`): `mood(id: StringName, tint: Color, strength: float, seconds: float)`, lies over the real hour, fades in and out, more than one at a time, `mood(id, Color.WHITE, 0, 0)` ends it, `spells_end` ends all. No new shadows, the hour itself is never touched.
7. **Two voices** (`src/audio/voice.gd`): a second speaker (the talking can) that does not move Robin's lips and may speak at the same time.
8. **A cost for all**: `t_goat` gets the parts `scenes weight pace look float claim end mood voice`, each seen failing once.

DONE WHEN `t_goat` with all parts, `t_boot`, `t_stunt`, `t_slapstick`, `t_props --only=hands,push`, `t_mind --only=words,cost,scenes`, `t_sound` are ok, and STATE below shows one line of code for the use of each hook. Be quick: four agents wait. Two hours at most.

## STATE (2026-12-24, done)
All eight hooks are in and tested: `TAG=x bash tools/gd.sh 200 --resolution 320x180 -- --auto=t_goat --mind` (with `--only=weight,float ...` for some of it).
**One name is different: `cat.pace_by(who, factor)` instead of `cat.pace(...)`.** `cat.pace` is a variable that the needs write four times a second, and a function cannot have the same name.
| Hook | One line of code |
|---|---|
| Scene | In a boot step: `HumanMind.add_scene(&"lift_forty", func(s: MindScene) -> void: ...)`, then `World.human.mind.want(&"lift_forty", HumanMind.STERN, World.cat, 6.0)` (6.0 = seconds until the wish is forgotten, not the length). Own words: `await s.wait(s.human.say("What did you EAT?", &"surprised"))`, and `if s.over: return` before everything that is not a step of `s`. `s.most = 20.0` is the longest time |
| Weight | `cat.weight = 40.0`, back with `cat.weight = Cat.MASS`. `cat.heaviness()` is 1 for a real cat |
| Pace | `cat.pace_by(&"chicken", 0.6)`, away with `cat.pace_by(&"chicken", 1.0)`. All together: `cat.full_pace()` |
| Face | `cat.look(&"static", {"puff": 1.0, "pupil": 1.0})`, away with `cat.look(&"static", {})`. The highest value of all wins |
| Walls | `cat.hit_wall.connect(func(normal: Vector3, speed: float) -> void: ...)`. In the air, limp and floating, not on the ground. Not for things and people. `launch` is allowed inside |
| Floating | `cat.float_on({"who": &"toast", "kind": &"hover", "height": 0.3, "roll": 4.0, "on_key": func(key: StringName) -> bool: return false, "on_end": func() -> void: pass})`, `cat.float_off(v)`. Kinds `hover free hang`, all values in the header of `cat_float.gd`, change them with `cat.floating.how.height = 0.5`. A balloon less: `cat.floating.sink(0.4)`. `on_key` gets `&"flop"` or `&"jump"`, true = used up |
| Claim | `if prop.claim(&"static"): ...`, `prop.unclaim(&"static")`, `prop.claimed_by`. A claimed thing has `carried = true`, so mouth, paw, robot and Robin leave it alone. The mouth claims as `&"mouth"`: to take a thing out of it call `Mouth.drop()` first. Who is the reason: `prop.touch(&"cat")` after `unclaim` |
| End | `Bus.spells_end.connect(func(why: StringName) -> void: ...)`, why: `paused title sleep carried bath_day vet quit`. Every pause ends the spells too (menu, notes, diary, another window). It may come twice in a row |
| Morning | `Bus.morning.connect(func(day: int) -> void: ...)`, 6:30, also later when it was missed. `Bus.day_started` is midnight |
| Light | `World.light.mood(&"party", Color(1.0, 0.2, 0.8), 0.6, 4.0)`, away with `World.light.mood(&"party", Color.WHITE, 0.0, 0.0)`. Seconds 0 with a strength = until it is ended. Fades take 0.6 s and come on top. The same id again changes the colour softly. Dark: `Color(0.1, 0.1, 0.2)` |
| Voice | `Voice.say("Playing: METAL.", &"calm", can, 0.0, Voice.CAN)` (`can`: a Node3D), `Voice.mouth(can)` 0..1 for the ring of light, `Voice.speaks(can)`, `Voice.hush(can)`. The words on the screen are not sent: `Bus.human_said` |
- The end of all spells: floating and moods end by themselves. Weight, pace, look, `slick light_bones rubber` and claims are given back by who has set them, because a chicken in the mouth stays there through a pause.
- Floating counts as busy (`cat.is_busy()`), `cat.mode` is `Cat.Mode.FLOAT`.
- Open, in files of round one that J1 had: the run (`TrickRun`) and slow motion do not know `Mode.FLOAT` as "in the air", so the clock of a run goes on while the cat floats. `ToyBody` tidies up at midnight, not at `Bus.morning`. `SwivelChair` uses `Cat.MASS`, not `cat.weight`. Robin's hands do not call `claim`, they only respect it.
