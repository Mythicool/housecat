# The Under: the plan

Made on 26 December 2026 by Gemini 4 Carbon (`gemini/PLAN_GEMINI.md`, whole and in detail) and the lead, who had the same idea before reading it. Gemini 4 Neon checked the old code (`gemini/AUDIT_GEMINI.md`). This file says what became of both. Where they differ, this file wins.

## The idea in four sentences
Under the sofa, behind the last dust, lies the place where everything goes that a cat has ever pushed off a table. The cat keeps its size, but what has lain there for years has grown: books are towers, records are dance floors, keys are bridges. Its sky is the floor of the house, and through three cracks falls golden light. And the house above hears what the cat does below, and answers.

## Eight things to do
| | What | Why one tries it | What it does to the others | Task |
|---|---|---|---|---|
| 1 | **The scale** below the porcelain cliffs | Somebody sleeps in the lower pan. Up there stands a jar, right at the edge | throws cat, sleeper or jar to spire, metronome, records | T3 |
| 2 | **The great metronome** | It ticks. It swings past. One could hold on | throws the cat 16 m, bats whatever flies by, sets the beat of the music | T2 |
| 3 | **The records** | Black, shining, and they turn when one runs | fling things and cat, their arms are bridges | T4 |
| 4 | **The sneeze**, the tool of the place | Dust tickles. Meow with a full nose, and the cat flies backwards | starts every machine from afar: records, metronome, pans, bunnies, dust | T5 |
| 5 | **The copper organ and the loaves** (calm) | It is warm there, and a tone comes when one touches a tap | warm columns of air lift the cat, dust bunnies come and sit on it | T6 T7 |
| 6 | **The house above** | Steps go over the sky, stop, and an eye looks through the crack | noise wakes it, quiet calms it, it brings dust, shade, fingers, at last the vacuum | T8 |
| 7 | **Lost and home** | What you pushed off in the house lies here, ten times as big. And there is the other sock | the heap grows with each life. Five things carried home stay in the house for good | T9 |
| 8 | **The great suck** | Forty lost keys hang at the very top. They want to be rung | the vacuum above: for 25 s everything falls up, then it rains things | T11 |

Dropped: the coin sled and the watch trays (the game has a sled and a salad bowl), the mint (the five lost things are the warmer joke), the midnight audit (the great suck is its louder brother, the chandelier stays as its bell rope), the tin mice, two of the three cats.
Who lives there: one fat orange sleeper who does not mind anything, and a herd of dust bunnies, made of the cat's own lost fur. They are dust, not animals: sneeze at one and it falls apart and gathers elsewhere.

## Rules of the place
- **Soft air**: `cat.light_bones = 0.35`. Falls are long and never hurt. No fall longer than 22 m.
- **The clock of the house stands still**, the needs rest, `energy_burst` fills up in 20 s.
- **Dust**: whoever rolls, digs, slides and dives gets a full nose.
- **The ladder of noise** (T8): the house hears only what is loud. It climbs with noise and mess, it sinks with quiet: steps, a stop, the eye, the fingers. Only the keys at the top wake the vacuum.
- No text explains anything. The first five minutes: `gemini/PLAN_GEMINI.md`, part 4, with the sneeze in the place of the coin sled.

## Tasks
| Wave | Task | Own files (below `game/`) |
|---|---|---|
| 0 | T0a ways in and out · T0b sky, light, giant things | see briefs |
| 1 | T1 the spire and the bridge | `src/under/parts/spire.gd`, `src/under/spire/`, `tests/t_under_spire.gd` |
| 1 | T3 the porcelain cliffs and the scale | `src/under/parts/cliffs.gd`, `src/under/cliffs/`, `tests/t_under_cliffs.gd` |
| 1 | T4 the records | `src/under/parts/vinyl.gd`, `src/under/vinyl/`, `shaders/under/vinyl*`, `shaders/under/coin_sea*`, `tests/t_under_vinyl.gd` |
| 1 | T5 dust and the sneeze | `src/under/parts/sneeze.gd`, `src/under/sneeze/`, `shaders/under/dust_*`, `tests/t_under_sneeze.gd` |
| 2 | T2 the great metronome | `src/under/parts/metronome.gd`, `src/under/metronome/`, `tests/t_under_metronome.gd` |
| 2 | T6 dunes and copper organ | `src/under/parts/dunes.gd`, `src/under/dunes/`, `shaders/under/steam*`, `tests/t_under_dunes.gd` |
| 2 | T7 dust bunnies and the sleeper | `src/under/parts/bunnies.gd`, `src/under/parts/sleeper.gd`, `src/under/bunnies/`, `shaders/under/bunny*`, `tests/t_under_bunnies.gd` |
| 2 | T8 the house above | `src/under/parts/above.gd`, `src/under/above/`, `shaders/under/eye*`, `tests/t_under_above.gd` |
| 3 | T9 lost and home | `src/under/parts/lost.gd`, `src/under/lost/`, `tests/t_under_lost.gd` |
| 3 | T10 sound | `src/under/parts/sound.gd`, `src/under/sound/`, `tests/t_under_sound.gd` |
| 3 | T11 the great suck | `src/under/parts/storm.gd`, `src/under/storm/`, `shaders/under/storm*`, `tests/t_under_storm.gd` |
| 4 | T12 all together: first five minutes, speed, a tour as a test, a playable Windows build | `src/under/parts/first.gd`, `tests/t_under_tour.gd`, `tools/under/` |

One task, one fresh session. The lead checks each result (pictures, tests on the last commit plus the uncommitted files of Codex) before the next wave starts.
