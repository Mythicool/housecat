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

## Repaired in the night (26 December, 03:00 to 04:00, commits `8fc895c`, `f2a0b26`, `3aacdb5`, `54ee562` and the one of this text)
Faults of the game:
- **Bag of groceries** (`t_mind --only=day`, red in all five runs before, green in 5 of 5). It came at 7:33, when Robin was on the way to breakfast, and took 22 minutes. Robin missed the breakfast. They dropped their own mug, because no table was near when the hands had to be empty for the bowl. They then went to look for the noise and fed the cat late or not at all. The bag comes at 7:15 now, while they stand at the coffee machine beside it, and only when Robin has reached the place of the hour. The mug goes along to the breakfast. Before the bowl a mug is put on the counter (one line in `mind_day.gd`).
- **Angry vacuum** (`toys6`, green in 9 of 9). It knocked a thing against Robin. "HEY!" broke off the flight to a chair, and nobody asked again. Then the bag was next. The vacuum frightens Robin every three seconds now (`robot_vac.gd`), and the bag waits until it is calm. Proof with a thing that hits Robin on purpose during the flight: before, they stood for 14 s in 3 of 3. Now they sit after 6 to 13 s.

Faults of the tests:
- `hway1` (4 of 4): one stall of the busy computer, 265 ms with 1.24 ms on average. A slow search is repeated up to three times.
- `gadg3` (5 of 5): the bag runs in a zigzag of half a metre and went past Robin by chance. A hand bends its way now. The first morning also waits for the end of the snow clearing on the porch.
- `office1` (4 of 4): at eleven the day sent Robin to the desk before they had looked at the floor.
- `office2` (5 of 5, and 2 of 2 of the Robin part alone): the key was pressed before the cat had seen the copier. Robin needs up to 45 s after the storm when they hang a sheet on the refrigerator. They can also step over a single sheet, so three lie there.
- `seeds2` (4 of 4) and `pairs7` (4 of 4, `warp,rage` once): the cat rode on the angry vacuum, which had fetched it meanwhile. For `pairs7` the test named the vacuum (`mode 7 skid on RobotVac`). For `seeds2` it is a conclusion from the same pose, the old red run did not name it.

## Still red, brought up to date (26 December, 04:00)
Repaired on 25 December until 12:50 (tree `0960673`, tests of `e12fae2`), each played two to four times:
- `charms1` wardrobe: **a fault of the game**. The cat looks closely at the five places nearest to the middle of the view, and four of them were shelves inside the shut wardrobe. So there was no mark for its top. Places behind a wall come last now (`cat_finder.gd`). The visitors had nothing to do with it.
- `office2` green key: the test took the stance of the cat before the paws stood still, and missed the 2 cm key by 3 cm. `social3`: Robin looked away for 30 s. `charms2` dot: the hand came down beside the mug, and the test did not go on. `run2` fridge: the flop slid over the top of the fridge. `wild2`: the bot landed on the arm of the new sofa, and its run ended on the long way.
- `social2`, `pairs2`, `run2` "slow again": green three times in a row now.
- `t_chaos` with seed 4: things may lie on the porch.

| Part | How often | Why |
|---|---|---|
| `motion` turns | always | a hind knee turns 64 degrees in 1/60 s, the limit is 52. The open changes of the Codex chat (T02r) are green at 240 pictures per second |
| `t_mind --only=day --from=16.8 --to=19.6` | 2 of 2 | not in the list, played for the first time. The evening bag makes Robin cook 15 minutes late. Every place is reached, and the cat is fed at 18:08 |
| `replay1` to `6` | see below | they need a window and more memory than the HP has. Played on the main computer now |
| `rooms` | RESULT ok | but the script says "Bath mesh in doorway", `bath_parts.gd:76`. Owner of the house |
| `frame1` `frame2` | 3 of 10 acts reach the aim | the same numbers as in the table of `docs/briefs/H2.md`, nothing got worse |
| `housecat` wild keys | 2 of 7 | once the cat was stuck inside of something for a moment and the eye for 15 pictures, once the eye for one picture. 3 of 3 green on `acc2528`, but it was seen there before as well. Cause open |

Seen once and green in two more runs: `stunt2` seed 13, `goat2`, `bite2` box, `gadg4` label thrown.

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
