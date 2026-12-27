# The Depot: the plan

Made on 26 December 2026 by the lead from three designs (`plans/panel.md`, read there how each joke is meant). Where they differ, this file wins.

## The idea
A box stands by the front door. Its label says RETURN TO SENDER. A cat cannot see a box without sitting in it. The lid closes, a van drives off, and the cat wakes up in **the place where all boxes come from**: a parcel depot at night, in the week after Christmas, run by machines alone. The machines are polite, tireless, and sure that everything in this hall is a parcel. The cat is the wrong parcel that spoils the system.

It is a real place in its real size: steel, cardboard, rubber, concrete, bright islands of light between dark lanes, snow blowing in through one door. The Under is a dream of giant lost things, warm and slow. The Depot is the opposite: everything moves, everything works, and everything has a plan for you.

## The rule that joins everything: labels are ammunition
**What wears a label is treated as the label says**: the cat, a parcel, a mover, even the arm. The cat gets labels from printers and puts them on machines, and then the machines behave wrongly.
- **Tap** a printer: the label shoots 2 m and sticks to the first thing in its way. **Hold**: it stays on the paw, and the next swat or cheek rub puts it on the target.
- A bump above 1 m/s passes the label on to the other one. So a labelled parcel is a bullet, and one label can run through the whole hall.
- It falls off after its job, or after 40 s. At most 8 are live. A jump always frees the cat, and in peanuts nothing sticks to it.

| | Cat | Parcel | Mover | Arm |
|---|---|---|---|---|
| **EXPRESS** red: tube, pace x2 | sucked in from 1.5 m, posted across the hall | the nearest mover races it to the tube | races there itself, does not fit, plugs the tube: 3 s whistling, then pop, 20 m | packs three times as fast and throws, 5 m |
| **FRAGILE** blue, a glass: pace x0.3 | movers tiptoe round it, the arm lifts it like an egg and sets a bow on it | a tinkle: all machines flinch for 1 s | creeps, a jam grows behind it | can only pat things, like a cat |
| **DANGEROUS** yellow, a flame: everybody away, 12 s | machines flee in a wave and shove parcels ahead of them: herd them like sheep | a moving hole in the traffic | flees from itself in circles, infects whom it bumps | holds its own hand as far away as it can, clears its table |
| **HEAVY** black: crew of 6, pace x0.5 | six movers carry one cat in step | six strain under an empty box | six lift the seventh, its wheels spin | the hand crashes down, everything within 2 m hops |
| **CAT**, found late | everybody makes way and offers a box | the arm strokes the box, movers parade it, you are ignored | pushes parcels off edges, slowly, looking at you | curls up and purrs |

Two labels at once: the goal of the newer one, the larger crew, the paces multiplied. RETURN (green) hangs only at the gate and only fits the cat: the way home.

## What there is to do
| | What | Task |
|---|---|---|
| 1 | **The ride in**: in the box in the dark, stripes of light, then the lid opens on the belt and the hall lies there | D0a, D10 |
| 2 | **The scanner** guesses what you are by your pose, with your skeleton on the screen: BREAD, 4.2 KG (loaf). SCARF, WARM (limp). VASE, HAIRY (sitting). A sign on the wall: DAYS WITHOUT CAT: 2190. It turns to 0 | D2 |
| 3 | **Belts, chute, the red button**. STOP: four seconds of silence, and every machine turns its head to look at the cat | D1 |
| 4 | **The movers**: eight flat orange robots. The red dot of light ahead is their face and their steering wheel: sit on one, and the dot goes where you look, and it follows the dot. The others line up behind you like ducklings | D3 |
| 5 | **The arm**: a large orange packing arm with a camera for a face. It wants every thing in a box that fits. It loses its temper in four steps and falls in love in four steps. **It puts a box over you, and you walk on under it, and everybody takes you for a parcel** | D4 |
| 6 | **The tube and the pool**: a clear pipe under the roof, a cannon at its end, a pool of foam peanuts where it lands. Peanuts cling to the fur. Shake. From the top of the hopper a dive of 7 m | D5 |
| 7 | **Box city and boxes to wear**: towers and a domino row to bring down, and boxes that change how you move (skis, hat, wine, mug), down to one made for a ring | D6 |
| 8 | **Fuss, the desk, the great sort**: the hall gets louder and faster with every mischief. At the top all belts run, and 48 cartons stack themselves into a sitting cat, 3.5 m high. ITEM: CAT. From then on there is a label for you | D7 |
| 9 | **The warm plates**: curl up where the movers charge, and they park against your back. While you sleep the arm builds a new fort around you | D7 |
| 10 | **Home**: the van, the bell, and Robin obeys the label on the box. One small parcel comes along in the mouth, and nobody knows what is inside before it is torn open on the rug | D8 |

Dropped: a wrapping station (the arm sets the bow), GIFT, the row of twelve boxes, single keys on the desk, the skeleton film.

## The hall in numbers
**Hall numbers** have their origin in the middle of the floor, +y up, +z south (arrival), -z north (control). `Depot.at(x, y, z)` turns them into places of the world (the middle lies at (-39, 0, 0)). The hall is x -18..18, z -21..21, the trusses at y 11, the roof above at 12.5.

| Zone | min | max | What stands there |
|---|---|---|---|
| gate (docks) | -18, 0, 17.5 | 18, 4, 21 | Door at x -14 open with the van (home), a yard with one lamp and falling snow behind it. Doors at x -8, 8 shut, the one at x 14 is 0.4 m open, snow blows in |
| infeed | -1, 0, 11 | 1, 4, 21 | belt at y 2.0, scanner arch at z 13 |
| stage | -3.8, 0, 0.8 | 3.8, 4, 10 | free floor, the red button 0.5 m wide on a post 1.0 m high at (0, 5) |
| tower | -2.5, 0, -4.5 | 2.5, 8.8, 0.5 | the spiral chute, the landmark: white steel, an orange lamp on its crown at 8.8 |
| grid | 6, 0, -9 | 16.5, 1.5, 9 | 7 x 12 squares of 1.5 m for the movers |
| city | -16.2, 0, -3 | -6, 6.5, 12 | cartons, the domino row at z 9 |
| pool | -17.8, 0, -12 | -9.5, 8.2, -6 | pool round (-12.5, -9), radius 3, rim 1.4, filled to 1.2. Hopper at (-16.3, -9), y 3 to 8.2 |
| packing | 5.5, 0, -16.5 | 16.5, 4, -10.5 | table 1.0 m high at (9, -12.5), arm at (11, -14.5), reach 3.2 |
| fits | 6, 0, 11 | 16.5, 2, 15.5 | returns nobody wanted: the boxes to wear |
| rack | -16, 0, -16.5 | -6.5, 3.6, -13.5 | shelves at 1.2, 2.4, 3.6 |
| den | -4, 0, -21 | 4, 4.2, -16.5 | the warm plates, open to the south, below the control room |
| control | -5, 4.5, -21 | 4, 7.3, -16.5 | floor at 4.5, glass to the south, a balcony at x -5 to -4, a steel stair at x -10 to -5, z -21 to -19.5 |

**Printers**: EXPRESS (1.5, 13), HEAVY (5.6, -4), DANGEROUS (5.6, 7), FRAGILE (6.5, 11), RETURN (-12, 17). CAT comes from the scanner.

**The main belt**, 1 m wide, a closed loop: hatch (0, 2, 21) to merge (0, 2, 11) at 0.8 m/s · to (4.5, 2, 10) · climbs 17 degrees to (4.5, 7.5, -8) · along the top to (0, 7.5, -8) and (0, 7.5, -4) · down the chute round (0, -2), two turns, middle radius 2.0 · leaves at (0, 1, -4) · to (-4.5, 1, -4) · fast lane 2.5 m/s to (-4.5, 1, 10) · back up to the merge. A pusher at (-4.5, 1, 7) shoves west into the city.
**The tube**, 0.7 m wide: funnel (2.4, 1.6, 12), up to 9.5, east to x 16, north to z -11, west to the mouth (0, 9, -11), which is the cannon. The whole trip at most 4 s. It shoots level at 10.3 m/s into the pool.

**Ways up**: belt side crate 1.0, belt 2.0, from there on foot to 7.5 · city 1.3, 2.6, 3.9, 5.2, 6.5, then a carton bridge at z -2 to the chute · control: rack 1.2, 2.4, 3.6, balcony 4.5, or the stair · pool rim 1.4, 2.8, 4.2, 5.6, 7.0, hopper edge 8.2 · top belt 7.5, crown 8.8, hanging lamp 10.1, truss 11.
**Round trips at 5 m/s**, kept free of loose things: outer ring (x 17.1, z -18 through the den, x -17.1, z 16.5) · the belt loop · round the grid.

**First look**: the lid opens at (0, 2, 16). Straight ahead the tower with its lamp and parcels that slide down, before it the red button. Right: the climbing belt and red dots below it. Left: the carton skyline and the hopper. Above: the clear tube, a parcel shoots through every 9 s. Far behind: the lit window of the control room.

**Light**: islands 8 to 12 m wide, lanes between them 2 to 3 m wide and one eighth as bright, never black. Four lamps with shadows: stage and tower (4000 K), grid (5000 K), packing (3000 K), the yard lamp through the van door (sodium, 2000 K). Cheap ones: pool 3500 K, fits 2700 K, screens cyan, den amber. A skylight at x -1.5 to 1.5, z -14 to 6 gives faint blue.

## From calm to chaos and back
One hidden number, `fuss`, 0 to 100. Fallen carton +1, label on a machine +4, STOP +5, plugged tube +10. After 10 s without mischief it falls by 1 each second, by 3 while the cat loafs.
0 to 25 calm: white light, low hum, belts at 0.8, movers give way politely. 25 to 60 busy: belts 1.2, movers cut corners. 60 to 99 wild: belts 2.4, yellow lamps turn, printers fire by themselves, movers bump. 100: the great sort. Then two seconds of silence and one last peanut, and the hall tidies itself up for 60 s, on tiptoe round a sleeping cat.

## Rules of the place
- No text explains anything. Screens show at most the twenty words of `plans/panel.md` ("All the words"). No people. The voice of the hall is three notes and babble with a subtitle in the manner of the house: "blah blah PARCEL blah".
- No ride, grip or parcel holds the cat for more than 2 s without an answer to a key, and the jump key always frees it.
- Nobody is hurt, nothing is punished, nothing is ever broken for good.
- The clock of the house stands still, the needs rest. Falls never hurt.

## Tasks
| Wave | Task | Own files (below `game/`) |
|---|---|---|
| 0 | **D0a** the frame: the place, the ways in and out, rule of labels, state of the hall | see its brief |
| 0 | **D0b** the hall: building, light, cartons, common materials | see its brief |
| 1 | **D1** belts, chute, red button | `src/depot/parts/belts.gd`, `src/depot/belts/`, `shaders/depot/belt*`, `tests/t_depot_belts.gd` |
| 1 | **D2** labels, printers, scanner | `src/depot/parts/labels.gd`, `src/depot/parts/scanner.gd`, `src/depot/labels/`, `shaders/depot/label*`, `shaders/depot/scan*`, `tests/t_depot_labels.gd` |
| 1 | **D3** the movers | `src/depot/parts/movers.gd`, `src/depot/movers/`, `shaders/depot/mover*`, `tests/t_depot_movers.gd` |
| 1 | **D4** the arm, and the box one walks under | `src/depot/parts/arm.gd`, `src/depot/arm/`, `src/depot/wear.gd`, `shaders/depot/arm*`, `tests/t_depot_arm.gd` |
| 2 | **D5** tube, cannon, peanut pool | `src/depot/parts/tube.gd`, `src/depot/parts/pool.gd`, `src/depot/tube/`, `src/depot/pool/`, `shaders/depot/tube*`, `shaders/depot/peanut*`, `tests/t_depot_pool.gd` |
| 2 | **D6** box city, dominoes, boxes to wear | `src/depot/parts/city.gd`, `src/depot/parts/fits.gd`, `src/depot/city/`, `src/depot/fits/`, `tests/t_depot_city.gd` |
| 2 | **D7** control desk, great sort, warm plates | `src/depot/parts/desk.gd`, `src/depot/parts/sort.gd`, `src/depot/parts/den.gd`, `src/depot/sort/`, `src/depot/desk/`, `tests/t_depot_sort.gd` |
| 3 | **D8** home: van, Robin and the label, small parcels | `src/depot/parts/home.gd`, `src/depot/home/`, `tests/t_depot_home.gd` |
| 3 | **D9** sound and the voice of the hall | `src/depot/parts/sound.gd`, `src/depot/sound/`, `tests/t_depot_sound.gd` |
| 4 | **D10** all together: the first minute, a tour as a test, speed, a playable Windows build | `src/depot/parts/first.gd`, `tests/t_depot_tour.gd`, `tools/depot/` |

One task, one new session. The lead looks at each result before the next wave starts.
