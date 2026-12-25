# Task board

State: `open`, `running`, `done`, `again` (done, but needs another round). One session per task. The main session starts them and checks them.

| Id | Task | Folders | Needs | State |
|---|---|---|---|---|
| T01 | House shell, material library, light, sky, garden | `src/gen` (kit, mats, tex_baker), `src/house`, `shaders/tex` | - | done |
| T02 | Cat body: shape, skeleton, fur, face, eyes | `src/cat/cat_body*`, `src/gen/sdf_mesher*`, `shaders/cat` | - | done |
| T02r | Smokey realism passes requested on 25 December. Keep the G10 flow edits separate from the face and coat edits in the shared shaders. | `src/cat/cat_body*`, `src/cat/cat_motion_face.gd` (eye focus), `src/cat/cat_motion_poses.gd` (resting poses only), `shaders/cat`, `tests/t_cat_portrait.gd` | T02 T04 | running |
| T03 | Cat controller, jumps, climbing, camera | `src/cat` (all but cat_body*, cat_motion*) | - | done |
| T04 | Cat motion: gaits, poses, tail, ears, breathing | `src/cat/cat_motion*` | T02 T03 | done |
| T05a | Living room furniture | `src/house/rooms/living.gd`, `src/house/furniture/living_*` | T01 | done |
| T05b | Kitchen furniture | `src/house/rooms/kitchen.gd`, `src/house/furniture/kitchen_*` | T01 | done |
| T05c | Interior detail at cat height. Review geometry, materials, artwork and the winter garden by daylight and lamplight. | `src/house/{shell,openings,fixtures,garden}.gd`, room furniture, `shaders/{house,tex}`, `tests/t_interiors.gd` | T01, T05a, T05b | done, 37 paired views |
| T05d | Window seat and study fittings, winter trees and neighbouring houses through glass. | `src/house/garden.gd`, `furniture/{living_walls,office_storage}.gd`, `shaders/house/far_window.gdshader`, `tests/{t_interiors,office_audit}.gd` | T05c | done, 49 paired views |
| T05e | Walnut piano and stool, folded blinds, snowy doorsteps and garden gates. | `src/house/garden.gd`, `furniture/{living_piano,kitchen_cloth}.gd`, `shaders/house/outdoor.gdshader`, `tests/t_interiors.gd` | T05d | done, 62 paired views |
| T05f | Bare winter trees, snow at the roots, the fern at the piano and dishwasher controls. | `src/house/garden.gd`, `furniture/{living_plants,living_walls,kitchen_machines}.gd`, `shaders/house/outdoor.gdshader`, `tests/t_interiors.gd` | T05e | done, 71 paired views |
| T05g | Snow-covered pickets, media cabinet and stereo, stove and hinged oven. | `src/house/garden.gd`, `furniture/{living_media,kitchen_machines}.gd`, `shaders/house/outdoor.gdshader`, `tests/t_interiors.gd` | T05f | done, 86 paired views |
| T05h | Snow on the firs, glazed and brass lamps with linen shades, enamel kettle. | `src/house/garden.gd`, `furniture/{living_tables,kitchen_small}.gd`, `shaders/house/{outdoor,glow}.gdshader`, `tests/t_interiors.gd` | T05g | done, 99 paired views |
| T05i | Snowy evergreen shrubs, rope toy basket and espresso machine. | `src/house/{garden,shell}.gd`, `furniture/{living_cat,kitchen_small,kitchen_things}.gd`, `shaders/house/outdoor.gdshader`, `tests/t_interiors.gd` | T05h | done, 111 paired views |
| T05j | Mantel, fire irons, winter coats and peg rail, hall runner, knife block and cutting boards. | `furniture/{living_fire,hall_coats,hall_details,kitchen_small}.gd`, `shaders/house/living_{flame,soot,ember,bark}.gdshader`, `tests/t_interiors.gd` | T05i | art done, 125 paired views. Drawer jump reported to gameplay lead |
| T05k | Cat tree and bed, dish rack and kitchen roll, bathroom fittings and clearance. | `furniture/{living_cat,kitchen_small,bath_fixtures}.gd`, `tests/t_interiors.gd` | T05j | in review |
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
| T19 | Robin on time (day part of `t_mind`), three days in a row, an event before 9 in the morning, the first five minutes once more in one piece | `src/human/mind*`, `src/sim` | T13 | done (P3), except the first five minutes (P1) |
| G0 | Goat Simulator for cats: plans of Codex, Gemini and Claude merged (`docs/plans/G_PLAN.md`), shared base (signals, keys, `launch flop ride`, `src/goat`) | core, `src/goat/boot.gd` | T13 | done |
| G1 | The body without dignity: limp, turning over, trampolines, wall kicks, belly slide, camera | `src/cat` without paw, mouth, use | G0 | done, see STATE in `docs/briefs/G1.md` |
| G2 | Robin slips, is climbed and steered, applauds, chases | `src/human` | G0 | done, see STATE in `docs/briefs/G2.md` |
| G3 | The judge: runs, strip of paper, slow motion, records, dares, wishes, diary, hints | `src/goat/tricks`, `src/sim`, `src/ui` | G0 | done |
| G4 | Toaster, cucumber, office chair, box sled, salad bowl | `src/goat/toys`, their furniture | G0 | done, see STATE in `docs/briefs/G4.md` |
| G0b | Shared base for round two: scenes from outside, weight, pace, floating, claimed things, end of all spells, moods of the light, a second voice | core, one hook in each module | G1 to G4 | done |
| J1 | Join round one: ten and nine bugs of Codex (repaired), weak points of the four packages, the whole test set, film, speed | `src/goat`, `src/sim`, `src/ui`, tests | G1 to G4 | done, see the log. A part of the old test set was not run |
| G5 | Bite and do not let go, swat in the air and at full speed, tablecloth | `cat_paw.gd`, `cat_mouth.gd` | G1 | done 2026-12-24 (finished by P2) |
| G6 | Nine lost bells and six charms | `src/goat/charms` | G1 G3 | done (P5), STATE in `docs/briefs/G6.md` |
| G7 | Roast chicken, council of cats, catnip, the talking can, the laptop orders things | `src/goat/secrets` | G2 G3 | done (P3), STATE in `docs/briefs/G7.md` and P3 in `G9.md` |
| G8 | Surfing carpets, angry robot, swinging lamps, soap, all new sounds | `src/goat/toys`, `src/audio` | G4 | done 2026-12-24 (finished by P2, Robin on the carpet by P3) |
| G9 | Everything played together (`docs/briefs/G9.md`): P1 first ten minutes (done 2026-12-24), P2 teeth and toys (finishes G5, G8), P3 Robin, secrets, days (finishes G7, T19), P5 charms and chaos (finishes G6), then P4 speed and build | all | G1 to G8 | P1 P2 P3 P5 running since 12:48, P4 open |
| G10 | Doors: under them like a liquid, one paw, door service | `door.gd`, `src/goat/doors` | G9 | done, 25 Dec |
| G11 | Three in the morning at any hour, and there when a can opens | `src/goat/hours` | G9 | built, see the log and `docs/reviews/end_reports.md` |
| G12 | The rival behind the glass, the choir of the neighbourhood | `src/goat/rival`, `garden.gd` | G9 | running, 25 Dec, session `g12` |
| G13 | Nine lives, things in the walls, the cat in the mirror | `src/goat/ghosts` | G9 G12 | running, 25 Dec, session `g13` |
| G14 | The deed to the house: Robin becomes staff | `src/goat/deed`, `mind_day.gd` | G9 | running, 25 Dec, session `g14` |
| H1 | The man in the chimney: a visitor in the night of 24 December (`docs/briefs/H1.md`) | `src/goat/visitor` | G9 | done, open ends in `docs/reviews/end_reports.md` |
| H2 | The picture shows the joke: camera, papers, effects | `cat_camera.gd`, `hud.gd`, `run_strip.gd` | P2 | built, 11 to 13 of 17 acts reach the aim (`t_frame`), table in `docs/briefs/H2.md` |
| H3 | Small things, big trouble: paper bag, sticky label, bubble wrap | `src/goat/gadgets` | - | built, `t_gadgets` has three red checks (J4) |
| H4 | Robin has only two hands, the house remembers | `src/goat/social` | P3 | built, `t_social` |
| H5 | Visitors: the plumber, the guest who is no cat person | `src/goat/visitors` | H1 | done, 25 Dec: both visits play from the bell to the goodbye in the normal game, `t_visitors` green with all parts. What is weak: STATE in `docs/briefs/H5.md` |
| H6 | The porch: deep snow, the snowball cat, Gerald the snowman, ice in tune, Robin with the shovel, the ski jump | `src/goat/porch`, `garden.gd`, `openings.gd` | P2 | done 25 Dec, `t_porch` 195 checks. Open: the magpie |
| H7 | The pet camera: the best moments again | `src/goat/replay`, `television.gd` | - | built, all four parts, `t_replay` (see STATE of the brief) |
| H8 | The office: printer and video call | `src/goat/office` | - | built, both parts, `t_office` (see STATE of the brief) |
| J4b | The old tests on the second computer, three rounds. [What is still red](reviews/hp_r3.md) | all old tests, `tools/desk_all.txt` | - | done 25 Dec, 10 entries still red |
| W3 | The browser version gets the porch, and sound. Ready, one command publishes it ([STATE](briefs/W3.md)) | `browser/` (branch `browser`) | H6 | done 25 Dec, the lead publishes |
| H9 | Round things and water: exercise ball, the toilet that shoots | `src/goat/roll` | - | done 25 Dec |
| O1–O3 | Reuse room light samples, narrow toy searches and skip rooms already reached by the sun or moon. [Measurements](reviews/runtime_optimizations.md) | `src/house`, `src/props/props.gd`, `src/goat/toys` | - | done 25 Dec, 62 checks passed |

## Who works now
`docs/briefs/DAY.md` (files of each session) and `HANDOFF.md` (names of the sessions). Since 25 December, 05:40: h6b (porch, second half), j4b (old tests and test desk), w3 (browser version), g10 (doors), h5 (visitors). All sessions of 24 December have ended.
