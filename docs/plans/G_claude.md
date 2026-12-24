# My own plan (Claude), written before I read the others

**Idea.** The house stays real, the cat stops being reasonable. A cat already is a physics joke: liquid, a spring, always on its feet, stuck to everything by its claws. So the nonsense needs no jetpack. It takes what everybody says about cats literally.

**Five verbs**
1. **Go limp.** Hold a key and the bones are gone: the cat pours off the shelf, slides over the oak floor, is flung, wraps around the piano leg. Let go and it snaps to its feet. Works in the air, on the robot, on Robin's arm.
2. **Fly.** `cat.launch(speed, spin)` for everything that throws a cat: a springy bed, a ceiling fan, a skateboard, a basket sled, Robin shaking the blanket. In the air the stick turns the body: flips, spins, rolls. A landing on the paws banks the run.
3. **Stick.** Claws take hold of anything that moves: Robin's sweater, a swinging door, the fan, the robot. The cat rides along and lets go with speed.
4. **Charms.** Nine charms for the collar, one for each life, each hidden where only a trick leads. Each one takes a cat saying at its word: buttered toast on the back (it never lands), static fur (small things stick to it, then a spark), the red dot belongs to the cat now and Robin has to follow it, thunder purr, moon paws, very big, very small.
5. **Make Robin dance.** Robin slips on what the cat has spilled, sits down with a bump, looks at the ceiling, says "I am FINE". Never hurt.

**Order by fun for the work**
| # | Feature | Size |
|---|---|---|
| 1 | Limp cat, launch, turning in the air | L |
| 2 | Robin slips, trips, throws up what they carry | M |
| 3 | Run of tricks with names, multiplier, bank and wipe-out | M |
| 4 | Launchers: springy bed, fan, skateboard, basket sled | M to L |
| 5 | Claws hold on to moving things | M |
| 6 | Charms, five first, four later | L |
| 7 | Slow motion for the big moments, at most every 40 s | S |
| 8 | Bouncy balls, balloons, party poppers (it is December) | M |
| 9 | Catnip: half a minute without gravity for one room | M |
| 10 | The shrine: bring five offerings, become a god, Robin bows | M |
| 11 | Tantrum: three minutes, as much as possible, a medal | S |

**Packages, round one:** A body physics (`src/cat`), B tricks, meter, slow motion (new `src/goat`), C Robin's slapstick (`src/human`), D launchers and toys (`src/props/toys`).
**Round two:** E charms and their places, F shrine, catnip, tantrum, G balloons, balls, poppers, H the whole thing played, speed, first minutes.
**First, by one person:** signals in `bus.gd`, keys in `controls.gd`, the mode and the public functions in `cat.gd`, an empty `src/goat/boot.gd`.

**What I fear most:** a rag doll that explodes or gets stuck in walls; a camera that spins with the cat; a trick meter that turns the quiet game into noise; powers that are only numbers.
