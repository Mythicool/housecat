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
| T08 | Human body and walking. T08a the body: done. T08b the motion: done, Robin is in the game. T08c way, doors, holding things and the cat: next, see `docs/briefs/T08_plan.md` | `src/human` | T02 | running |
| T09 | Needs, mischief, wishes, notes, prompts, menus, save | `src/sim`, `src/ui` | T03 | open |
| T10 | Human mind: day plan, senses, reactions, speech | `src/human` | T08 T07 | open |
| T11 | Bedroom, bath, office, hall, utility: drafts by Codex (`docs/briefs/codex`), checked and finished | `src/house/rooms`, `src/house/furniture` | T05 | done |
| T12 | Set pieces: fir tree, running tap (cat drinks from it), toilet paper, keyboard, television, piano, record player, robot vacuum, curtains, blanket | `src/props/set` | T07 T11 | open |
| T15 | Speed of the house: all furniture of a room that never moves throws its shadow with one mesh, below 2500 draws in every room with all things and the cat | `src/house` | T07 T11 | again: draws are fine (1560 at most), kitchen in the evening runs at 52, wanted 60 |
| T13 | Whole game: bot playthrough, speed, loading, Windows build | all | T09 T10 | open |
| T14 | Outside reviews by Gemini (pictures, sounds) and Codex (code) | docs/reviews | T13 | open |
