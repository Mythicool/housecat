# All old tests on the HP, third round (25 December 2026, 08:50 to 12:10)

Trees `c861b3d` to `5c7317d`, always from Git, played by `tools/hp.sh` with the lines of `tools/desk_all.txt`. The others committed in between, so a part may have been played on a newer tree than its neighbour.
Not played in this round: `frame1` to `frame3`, `shadows` (they need a window, and the card of the HP is too small), `visit1` to `visit8`, `visit10` (green in the first round).

## Faults of the game, repaired
- The paper bag of the morning never came: a cucumber always lies near its place on the counter. When it came, Robin threw it back into the kitchen. It was lost when the life was saved with the bag on the head. Robin now fills the bowl of the cat before the bag.
- The telephone that takes a photo stood on its head, mirrored. Every photo was "one of the floor". Looked at: the cat and Robin are on it now.
- The cat circled round the place of a thing to do and gave up after three seconds (catnip, first try).
- `cat_grips.gd` and `human_hands.gd` cast a thing that was already gone. The teeth then held nothing in that tick.
- Label and bag: rest and groom did nothing while the legs ran by themselves. A spell stopped the label for one tick only.
- Toaster: `OUT` 0.5 instead of 0.95. No throw of 144 missed (four runs). With 0.6 one run of seven had 34 of 36.
- The cache kept the shapes of two other versions only. Four sessions took each other's cat away, and blind tests then started again with a window. It keeps six now, and a window on the HP waits for 4.5 GB of memory.

## Why the old checks were wrong
- `hway*`: the list gave `--mind`, and Robin's own wishes took over the way. `hmotion*`, `motion`: they measure at 240 pictures per second (`--rate=240`), and waited for a picture that no blind test draws. `gym3` the same.
- `gadg4`: the place lay below the coffee table, which is new there. `charms1` television: a new piece stands on the board. `social1` bedside: a new lamp. `wild2`: the cat landed on the edge of the new sofa (better, not good yet).
- `secret5`: the cans do not listen in the first two minutes of a life. `secret3`: the parcel was gone before its number was read. `office2` behind: so near, the tail fills the picture.
- `mind3`, `toys6`, `bite1`, `charms2` balls, `social3`: Robin did something else meanwhile. `gadg3`: nobody waited without `--film`. `run2` words: one word is wider than the paper in a square window.
- `pairs*`, `charms3`: the face "can" is the smell of an opened can, it lasts some seconds and is nothing left over. The bag of one pair lay in the way of the next. The flush went on after a pause.
- `social2`, `social3`: the list named the parts `no`, `save`, `broken`, which do not exist. `spare` had never been played.
- `props1`: a round pen rolls by 3 mm. `days`: without a window no film has a picture.

## Still red
| Part | How often | Why |
|---|---|---|
| `charms1` wardrobe | always | new since `1835153` (H5, visitors), green in `2d095ea`. The jump from the chest to the top of the wardrobe finds no mark. The cause is not found. Television is green |
| `office2` green key | 12 of 17 | The paw already stands on the key when the test begins to walk, and only a new step counts. Red in `2d095ea` as well. "photocopy" and "storm scene" are red now and then. The check "behind" of rounds 1 and 2 is green |
| `run2` "slow again" | more than half | `Slow` counts the real clock, and the HP plays faster or slower than that. Not proven. "from the fridge without bones" is red in about a third of the runs, cause open |
| `social2` spare, robot | 8 of 10 | either the second mug is not caught, or the robot is not blamed. Each is green alone. Cause open |
| `social3` | 2 of 5 | Robin does not see the cat for 30 s and takes no photo. Hanging the photos up is not tested: that needs a window, and there 420 s were over |
| `charms2` dot | 6 of about 16 | the dot is caught beside the mug, and the mug stays |
| `motion` turns | always | a hind knee turns 64 degrees in 1/60 s, the limit is 52. `cat_motion*.gd` is being changed by others |
| `wild2` "a good run" | 3 of 5 | The bot has to bring toaster, sofa and bounces into one run of 400 points. It got 390, 273 and 219 when one link broke. No fault of the game is proven, cause open |
| `pairs2` | 1 of 2 in the last tree | once "bite + label: Robin stands on one leg", once green |
| `replay1` `2` `3` `6` | always | They need a window. The HP then runs out of memory (`LLVM ERROR: out of memory`, `bad_alloc`). `replay4` (25 passed) and `replay5` (68 passed) were green once each, and crashed on the next try. So nothing is known about the game here |
| `rooms` | RESULT ok | but the script says "Bath mesh in doorway", `bath_parts.gd:76`. Owner of the house |

Seen once and green in two more runs: `stunt2` seed 13, `housecat` wild keys, `goat2`, `bite2` box, `gadg4` label thrown.

## Results of parts that were red in round 1 or 2, last run
```
bite1    RESULT ok, 32 passed, 0 failed      toys2    RESULT ok, 12 passed, 0 failed      toys4   RESULT ok, 47 passed, 0 failed
secret2  RESULT ok, 32 passed, 0 failed      secret3  RESULT ok, 12 passed, 0 failed      secret5 RESULT ok, 33 passed, 0 failed
slap1    RESULT ok, 21 passed, 0 failed      mind3    RESULT ok, 16 passed, 0 failed
gadg2    RESULT ok, 19 passed, 0 failed      gadg3    RESULT ok, 25 passed, 0 failed      gadg4   RESULT ok, 18 passed, 0 failed
social1  RESULT ok, 16 passed, 0 failed      days     RESULT ok, 55 passed, 0 failed      gym3    RESULT ok, 17 passed, 0 failed
hmotion1 RESULT ok, 18 passed, 0 failed      hmotion2 RESULT ok, 66 passed, 0 failed      props1  RESULT ok, 14 passed, 0 failed
hway1    RESULT ok, 11 passed, 0 failed      hway2    RESULT ok, 28 passed, 0 failed      toys6   RESULT ok, 7 passed, 0 failed
pairs6   RESULT ok, 8 passed, 0 failed       pairs7   RESULT ok, 8 passed, 0 failed       pairs8  RESULT ok, 8 passed, 0 failed
pairs10  RESULT ok, 10 passed, 0 failed      charms3  RESULT ok, 45 passed, 0 failed      bite2   RESULT ok, 48 passed, 0 failed
```
