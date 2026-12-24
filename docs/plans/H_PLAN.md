# Round four: the plan (2026-12-24, 15:10)

Three plans lie beside this file: `H_codex.md` (GPT-6-Astra, read the code), `H_gemini.md` (Gemini 4 Neon, looked at the film sheets), `H_claude.md`. All three wish for the same four things: **other people, the snow outside, a way to see your own best moments again, and the boots in the chimney.** This is what became of them.

## The idea in three sentences
The cat has enough verbs. What is missing is a house that remembers, somebody who watches, and a second laugh about what has just happened. So round four gives the cat an audience, a place outside, small things that make big trouble, and above all a picture that shows the joke.

## Decisions where the plans disagreed
| Question | Decision | Why |
|---|---|---|
| First new things or first repairs? | **The picture first** (H2). Camera, papers and effects hide about half of the jokes that exist | Gemini went through 19 sheets and found it in nearly all of them, Codex says the same about the camera |
| How is the past shown again? | Record places and bones (Codex, Gemini), play them with copies that do nothing. No video, no replayed physics | Cheap, exact, and the live house is not touched |
| Who sees it? | The player at once on a key page, Robin in the evening on the television, the diary as snapshots | One recording, three laughs |
| How big is the outside? | One fenced porch with deep snow, no garden to walk through | Codex warns of a neighbourhood, Gemini has the borders |
| Snowball | A limp cat that rolls becomes one, with paws and tail outside | Mine, and nobody spoke against it |
| Guests | One visitor at a time, no crowd | Time in every picture, and each one needs a joke of their own |
| More charms, more keys | No | All three |

## Packages
Each has a brief in `docs/briefs/`. "Needs" must be finished first. Order = fun for each hour of work.

| Id | What | Owns | Needs |
|---|---|---|---|
| H1 | **The man in the chimney** (tonight) | `src/goat/visitor` | - |
| H2 | **The picture shows the joke**: camera, papers, effects | `cat_camera.gd`, `hud.gd`, `run_strip.gd`, `charm_paper.gd`, `tests/t_frame.gd` | P2 |
| H3 | **Small things, big trouble**: paper bag, sticky label, bubble wrap | `src/goat/gadgets` | - |
| H4 | **Robin has only two hands**, blames the robot, puts up signs, wants one nice photograph | `src/goat/social` | P3 |
| H7 | **The pet camera**: best moments again, on the page, on the television, in the diary | `src/goat/replay`, `television.gd` | - |
| H6 | **The porch**: a door that opens, deep snow, the snowball cat, the roof | `src/goat/porch`, `garden.gd`, `openings.gd` | P2 |
| G10 | Doors: flowing under them, one paw, the door service (round three) | `door.gd`, `src/goat/doors` | - |
| G14 | The deed to the house (round three) | `src/goat/deed` | H4 |
| H5 | **Visitors**: the plumber under the sink, the guest who is no cat person | `src/goat/visitors` | H1 |
| H8 | **The office**: the printer copies the cat, the cat takes over the video call | `src/goat/office`, `typing_cat.gd`, `set_screen.gdshader`, `office_things.gd` | - |
| H9 | **Round things and water**: the exercise ball, the toilet that shoots | `src/goat/roll` | - |
| G12 G13 | The rival and the choir, nine lives and the walls (round three) | see briefs | H6 |

## What we do not do
More charms. A neighbourhood. Cloth or snow that is really simulated. Replayed physics. A camera that takes the control away. A party with five people. A joke that needs a text to be understood.

## Limits
The same as in `G_PLAN.md`: script of the whole layer below 1.0 ms on average, 0 when nothing of it happens, no picture above 50 ms, everything ends in a state that can be saved, `Save.VERSION` stays 1.
