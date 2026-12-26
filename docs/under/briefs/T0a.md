# T0a: the ways. In and out of the Under, and a house that sleeps meanwhile

GOAL
The cat crawls below the sofa of the living room, sees an amber crack of light where no light should be, squeezes through, and tumbles into another world. A jump on the bellows spits it out again below the front edge of the sofa. The house notices nothing: it is exactly as before. Everything is there for the other builders: the place, the loading of its parts, and a test bench.

READ
`docs/under/COMMON.md`, `docs/under/CONTRACTS.md` (your promise to eleven others, keep every name), `docs/under/gemini/AUDIT_GEMINI.md` (whole: it is the list of everything in the old code that believes the cat is in the house, with the switch for each), in `docs/under/gemini/PLAN_GEMINI.md` "Getting In and Coming Back" and T0. Then the code that you touch from outside: `src/main.gd`, `src/goat/boot.gd`, `src/cat/cat.gd` (`teleport`, `_stay_safe`), `src/cat/cat_squeeze.gd`, `src/props/props.gd`, `tests/bench.gd`.

YOUR FILES
`game/under.tscn`, `game/src/under/{start,boot,under,away,way_in,way_out}.gd`, `game/tests/under_bench.gd`, `game/tests/t_under_ways.gd`. At the same time T0b builds `air.gd`, `shell.gd`, `giant.gd` and all shaders. Until its files exist: `ResourceLoader.exists`, and a plain floor with one lamp in your test.

WHO SWITCHES WHAT
- You (`away.gd`): house, Robin, clock, needs, wishes, props, prints, sounds of the house and reverb, porch, garden cats, warp to cans, cameras, rooms and shadows, records of tricks.
- T0b (`air.gd`, `on()` and `off()`): everything that is light: environment, exposure, all global shader values, sun, moon, dust of the house, and the processing of `World.light`. You call it at the right moment.

STEPS, one commit each, in this order
1. **The frame, within the first 25 minutes, because others wait for it.** `under.gd` as promised in the contracts, with `parts/` found by `ResourceLoader.list_directory` (it works in the exported game too, prove it later with an export only if there is time). `boot.gd`: `steps()` in the usual format, a tiny step after 740 (below 5 ms, builds nothing), and `static func install()` that runs these steps in a game that has already started (tests and the live bench need it). `start.gd extends "res://src/main.gd"`: overrides `_collect()`, takes the steps of the parent, adds those of the Under, sorts. `under.tscn` is `main.tscn` with that script. `under_bench.gd` with `there()`, `there([ids])` and `home()`.
2. **`away.gd`**: enter and leave as in part 2 of the audit. Whatever you change you write down before and give back exactly. It must stand being called twice, and each reference may be null (`--mods=`). `Bus.state_changed` to title and `NOTIFICATION_WM_CLOSE_REQUEST` or `spells_end(&"quit")` bring the cat home at once, before the life is saved. `paused` changes nothing. Sleeping in the Under is allowed: the clock of the house stands still, the needs rest, the cat wakes up again by itself or by a key.
   Runs of tricks go on in the Under, that is half of the fun. But a run there must not become a record of the garden: keep a copy of that record and give it back, and keep the own best of the Under in your saved data (`World.sim.keepers["under"]`, a dictionary with the versions of the parts, `under.gd` offers `kept(id) -> Dictionary` for them. A life without this key must load, and a life saved here must load in the old game).
3. **The way in.** Below the sofa at the back (`place(&"sofa")` in `src/house/rooms/living.gd`, near (-1.2, 0, 2.84)) one board of the floor stands up by two fingers. Amber light comes out and lies on the dust, a brass button lies on the lip, and when the cat lies there it hears the ticking and a purr from far below. Close to it a crawling cat that pushes on for 0.25 s flows into the crack: use the looks of `CatSqueeze` if they can be used from outside, otherwise a quick flat stretch with `cat.look` and the camera close to the light. Then dark for less than half a second (no loading picture, no words), and it comes out of the giant sleeve at (20.2, 4.2, 0), slides on its belly down the velvet and stops at (23, 2.4, 0). A thing in the mouth below 12 cm comes along, a bigger one stays there with "Too fat for the crack." The player holds the keys again within 1.6 s.
   The place is built before the first visit without a stutter: begin when the cat first comes into the living room, a little in each picture (`breath()`), and finish the rest in the dark. Say in your report how long that takes on this computer.
4. **The way out.** The bellows at (19.6, 2.4, 0): a pleated thing of canvas, brass and leather, 0.76 m wide, you build it (`Kit`), it breathes slowly and blows lint. A jump on it: it goes flat, and shoots the cat up into a crack of the sky in 0.5 s, then the cat slides out from under the front edge of the sofa at (-1.2, 0.02, 1.88) with 2.8 m/s, bell ringing, six flakes of fluff, a sneeze sound now and then, the thing still in its mouth. Trick `under_home` "Back from nowhere" 15, once a visit.
5. **Proof**, and the words of `CONTRACTS.md` brought up to date where reality is better.

TEST `t_under_ways`, parts that do not need each other: `in out carry house quit sleep many`
- `house`: writes down at least 40 values before (visible, process_mode, exposure, all global shader values you touch, `Props.also`, `Ambience.on`, reverb, clock, needs, findings of Robin, number of nodes) and compares them after a visit of 20 s. All equal.
- `many`: ten times in and out, no error, no growing number of nodes, `cat.rescues == 0`.
- `carry`: a coin goes down and comes back, a cushion stays.
- `quit`: title and quit from below: the saved life is one of the house.
- The old start: `--auto=t_boot` with the normal scene is untouched by your files. `t_boot` with `res://under.tscn` passes too (`BLIND=1 bash tools/gd.sh 200 res://under.tscn -- --auto=t_boot`, once, on this computer).

DONE WHEN the parts are green on the HP, a film of 8 pictures from the crack to the overlook looks right (the look of the place itself comes from T0b), and the others can write `await there()`.

## STATE
DONE, 26 December, 11:20. All steps are committed.
- Files: `under.gd` (the place, building, coming and going), `away.gd` (what sleeps in the house, with a list of undo steps), `things.gd` (loose things change sides), `travel.gd` (takes the cat, the blink, the lens), `way_in.gd`, `way_out.gd`, `boot.gd`, `start.gd`, `shaders/under/way_gap.gdshader`, `tests/under_bench.gd`, `tests/t_under_ways.gd`.
- Proof on the HP: `frame in out carry house quit sleep many` green, `house` compares about 125 values after a visit of 20 s with the whole game. `t_boot` with `res://under.tscn` green on the computer of the user. Pictures: `shots/under/{crack,bellows,film_in,film_out}.jpg`.
- Other than in the brief: the crack is at (-0.83, 0, 2.84), because the middle leg of the sofa stands at x -1.2. The bellows stand at (24.2, 2.4, -2.35), because the velvet roll hid the old place. `start.gd` waits for `World.booted` and needs nothing else of main.gd. With `--mods=` the place comes only when `under` is named. A run down there is written under the name "under" in the records of the runs, not in a list of our own.
- The bodies of the house stay in the physics while it sleeps (only scripts and looks stop), or 370 sleeping things would lose their floor.
- Speed (1920 x 1080, RX 6800 XT): the switch takes 12 ms, back 3 ms, the crack 0.01 ms. Building beside the game takes 4 s in the living room (3 s of work, nearly all of it the shell), its longest stop was 133 ms. T0b knows it, `under.aside()` and `under.bites` help.
- Weak: the first visit is dark for longer (first pictures of the hall), the first 0.4 s in the sleeve are nearly black (light of T0b). An export was not tried (`ResourceLoader.list_directory` finds the parts). Gemini had no allowance to judge the pictures.
