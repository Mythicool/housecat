# Task board

State: `open`, `running`, `done`, `again` (done, but needs another round). One session per task. The main session starts them and checks them.

| Id | Task | Folders | Needs | State |
|---|---|---|---|---|
| T01 | House shell, material library, light, sky, garden | `src/gen` (kit, mats, tex_baker), `src/house`, `shaders/tex` | - | done |
| T02 | Cat body: shape, skeleton, fur, face, eyes | `src/cat/cat_body*`, `src/gen/sdf_mesher*`, `shaders/cat` | - | done |
| T03 | Cat controller, jumps, climbing, camera | `src/cat` (all but cat_body*, cat_motion*) | - | running |
| T04 | Cat motion: gaits, poses, tail, ears, breathing | `src/cat/cat_motion*` | T02 T03 | running |
| T05a | Living room furniture | `src/house/rooms/living.gd`, `src/house/furniture/living_*` | T01 | done |
| T05b | Kitchen furniture | `src/house/rooms/kitchen.gd`, `src/house/furniture/kitchen_*` | T01 | done |
| T06 | Sound: synth, steps, impacts, purr, meows, house, music | `src/audio`, `shaders/audio` | - | running |
| T07 | Loose things, breaking, spills, paw, mouth | `src/props`, `src/cat/cat_paw.gd` | T01 T03 | open |
| T08 | Human body and walking | `src/human` | T02 | open |
| T09 | Needs, mischief, wishes, notes, prompts, menus, save | `src/sim`, `src/ui` | T03 | open |
| T10 | Human mind: day plan, senses, reactions, speech | `src/human` | T08 T07 | open |
| T11 | Bedroom, bath, office, hall, utility: first drafts by Codex (`docs/briefs/codex`), then checked and finished | `src/house/rooms`, `src/house/furniture` | T05 | running (drafts) |
| T12 | Set pieces: fir tree, toilet paper, keyboard, television, piano, record player, robot vacuum, curtains, blanket | `src/props/set` | T07 T11 | open |
| T13 | Whole game: bot playthrough, speed, loading, Windows build | all | T09 T10 | open |
| T14 | Outside reviews by Gemini (pictures, sounds) and Codex (code) | docs/reviews | T13 | open |
