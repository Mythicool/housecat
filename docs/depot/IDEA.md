# The Depot: the idea, before anybody has judged it

Written by the lead on 26 December 2026, 21:35. The user, word for word: "Design a new level area for the cat to play in and populate it with a fun, interactive, environment." and "do each task in a new session".

## In four sentences
A box stands by the front door with a label: RETURN TO SENDER. A cat cannot see a box without sitting in it, so the lid closes, the van drives off, and the cat wakes up in **the place where all boxes come from**: a parcel depot at night, in the week after Christmas, run by machines alone. The machines are polite, tireless and sure of one thing: everything in this hall is a parcel. So they weigh the cat, scan it, label it, wrap it and post it, and the cat takes the whole place apart from inside.

## Why this place
- Cats and boxes are the one joke that everybody knows. This is the end of that joke.
- It is believable, like the house. The Under (the second place) is a dream of giant lost things: dusty, warm, dark, slow. The Depot is the opposite: real size, bright islands of light, steel, cardboard, everything moves.
- Cardboard, steel, rubber and concrete can be made by code so that they pass for a photograph.
- The house already has what comes from here: parcels at the door, bubble wrap, foam, sticky labels, the robot vacuum.

## The one rule that makes everything play together
**The label you wear decides what the machines do with you.** It holds for the cat, for every parcel, and for the machines themselves. Labels come from printers that spit one out when they are swatted. A label sticks to whoever touches it.
| Label | What every machine does with the bearer |
|---|---|
| EXPRESS (red) | the tube swallows it and the cannon posts it across the hall |
| FRAGILE (blue, a glass) | robots creep round it on tiptoe, the arm lifts it like an egg and wraps it |
| DANGEROUS (yellow, a flame) | everybody flees, lamps turn, robots hide behind each other |
| GIFT (gold) | the wrapping station: paper, ribbon, bow. The bow stays on the cat |
| HEAVY (black) | six robots come to carry one cat, in step |
| RETURN (green) | the way home |

## What there is to do
1. **The ride in**: inside the box, stripes of light through the hand hole, then the lid opens on the main belt and the hall lies there. The scanner beeps, the screen shows the skeleton of the cat, 4.2 kg, ITEM NOT KNOWN.
2. **Belts and chutes**: a loop of belts at different speeds, a spiral chute, switches to swat, one large red STOP button.
3. **The movers**: a dozen flat orange robots that carry parcels over a grid. Ride them, block them, sit on one like a pharaoh. Each throws a red dot of light ahead, and a cat cannot ignore a red dot.
4. **The arm**: a large orange packing arm with a camera for a face. It wants to pack the cat. It puts a box over it, and the cat walks on, under the box. Swat it, and it sulks. Rub on it, and it is in love.
5. **If I fits, I sits**: twelve boxes to sit in, each smaller than the last. The last one is made for a ring.
6. **The peanut silo**: a pool of foam peanuts to dive, swim and dig in. They cling to the fur. Shake.
7. **Box city**: walls and towers of cartons to climb, to hide in, and to bring down like dominoes.
8. **The tube**: a clear pipe under the roof that carries the cat over the whole hall.
9. **The control room**: a desk full of keys, and a cat that walks over it. Everything runs backwards, faster, dances. It ends in the great sort, after which the hall cleans itself up.
10. **Home again**: the van, the doorbell, Robin opens a parcel with a cat in it. One small parcel may come along, and nobody knows what is inside before it is torn open on the rug.

## Limits that nobody may change
- Everything is code: no image, sound, model or font file.
- Only new files, in `game/src/depot/`, `game/shaders/depot/`, `game/tests/`, `docs/depot/`, `tools/depot/`. Not one old file changes: the user develops the game with Codex in the same folder.
- No people in the depot (a second human costs too much). Voices are the synthetic babble of the house.
- 60 pictures per second at 2560 x 1440 on an RX 6800 XT with a processor of 2011 (i7-2600K, 4 cores): below 1500 draws, below 3 ms of scripts, at most about 60 loose bodies awake at once.
- The place is built while somebody plays, in bites of less than 5 ms, and costs nothing while the cat is at home.
- No text explains anything. Nobody is hurt, nothing is punished.
- Six to nine building tasks, each one session of 60 to 90 minutes with files of its own.
