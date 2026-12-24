# Task board

State: `open`, `running`, `done`, `again` (done, but needs another round). One session per task. The main session starts them and checks them.

| Id | Task | Folders | Needs | State |
|---|---|---|---|---|
| T01 | House shell, material library, light, sky, garden | `src/gen` (kit, mats, tex_baker), `src/house`, `shaders/tex` | - | done |
| T02 | Cat body: shape, skeleton, fur, face, eyes | `src/cat/cat_body*`, `src/gen/sdf_mesher*`, `shaders/cat` | - | done |
| T03 | Cat controller, jumps, climbing, camera | `src/cat` (all but cat_body*, cat_motion*) | - | done |
| T04 | Cat motion: gaits, poses, tail, ears, breathing | `src/cat/cat_motion*` | T02 T03 | done |
| T05a | Living room furniture | `src/house/rooms/living.gd`, `src/house/furniture/living_*` | T01 | done |
| T05b | Kitchen furniture | `src/house/rooms/kitchen.gd`, `src/house/furniture/kitchen_*` | T01 | done |
| T06 | Sound: synth, steps, impacts, purr, meows, house, music | `src/audio`, `shaders/audio` | - | done |
| T07 | Loose things, breaking, spills, paw, mouth, things to use | `src/props`, `src/cat/cat_paw.gd`, `cat_mouth.gd`, `cat_use.gd` | T01 T03 | done |
| T08 | Human body and walking. T08a the body and T08b the motion: done, Robin is in the game. T08c way, doors, holding things and the cat: done, orders in `docs/briefs/T08_plan.md` | `src/human` | T02 | done |
| T09 | Needs, mischief, wishes, notes, prompts, menus, save | `src/sim`, `src/ui` | T03 | done. Open: actors for guest, plumber, bath day, vet, baking, a mouse at night, a sound for the fly |
| T10 | Human mind: day plan, senses, reactions, speech. See STATE in `docs/briefs/T10.md` | `src/human` | T08 T07 | done. Open: guest, bath day, vet, cooking with real things |
| T11 | Bedroom, bath, office, hall, utility: drafts by Codex (`docs/briefs/codex`), checked and finished | `src/house/rooms`, `src/house/furniture` | T05 | done |
| T12 | Set pieces: fir tree, robot vacuum, curtains, toilet paper, running tap, then keyboard, piano, television, record player, blanket. See `docs/briefs/T12.md` | `src/props/set` | T07 T11 | pieces 1 to 9 done and tested. Blanket, laptop and script time: done in T18 |
| T15 | Speed of the house: 60 pictures per second or more in every room by day and in the evening (lowest: kitchen, 67 at 13 and 69 at 19 o'clock), and a test that lists every stutter (`t_stutter`). Left for the owner of the props: the first spill costs 75 to 110 ms | `src/house/*.gd` (shadows, lamps, view) | T07 T11 | done |
| T13 | The whole game, played: a bot for whole days, rhythm, all wishes, first minutes, special events, speed. See STATE in `docs/briefs/T13.md` | all, not the files of T18 | T09 T10 | done after three sessions, see STATE. Open: several days in a row, Robin is 30 minutes late |
| T14 | Outside reviews by Gemini (pictures, sounds) and Codex (code) | docs/reviews | T13 | open |
| T16 | Smokey looks like a plush gray cat from the camera of the game: colour, fur, outline, paws, rest poses. See `docs/briefs/T16.md` | `src/cat/cat_body*`, `shaders/cat` | T02 | done |
| T17 | Check and repair the 28 faults that Codex found in cat, things, sound and shared code. See `docs/briefs/T17.md` | `src/cat` (not cat_body*), `src/props` (not set), `src/audio`, `src/gen` | T07 | done: 24 real faults, 23 repaired, first start still freezes 3 s (sound 3) |
| T18 | Loose ends of the second round: stutter at the first break, loaf pose, cat in full sun, blanket, speed of set pieces. See `docs/briefs/T18.md` | see brief | T12 T16 T17 | done. Open: one line in `prop.gd` against things that fly through walls (T13 knows), freeze at the first start |
| T19 | Robin on time (day part of `t_mind`), three days in a row, an event before 9 in the morning, the first five minutes once more in one piece | `src/human/mind*`, `src/sim` | T13 | open |

## Who works now (2026-12-23, 22:55)
Nobody. The sessions of this project on the other account must not go on: their work was finished here. A session that wakes up and is not named here stops and tells the user.
