# The Depot: what three designers made of the idea (26 December 2026, 21:34)

Raw material. `docs/depot/PLAN.md` says what became of it and wins where they differ. Each part has its own origin: the middle of the floor of the hall.


---

# The toy maker

**A better place?** None. A toy shop or a vet's waiting room at night has toys side by side but no rule that joins them. The Depot has workers that act on a mistake about the cat, and that is what makes a second try worthwhile.

**Weakest points and their repair**
- A label that only happens TO the cat is seen once and done. Repair: the label is ammunition. The cat puts it on machines, and they behave wrongly.
- GIFT and RETURN each work in one cell only. Repair: the paper and bow become the end of FRAGILE. RETURN is only printed on the box that goes home, so nobody leaves by accident.
- Nobody can aim a label that sticks to whoever touches it. Repair: the slot has a direction. Tap shoots the label, hold takes it on the paw.
- The house already has sticky labels with a paw shake (goat/gadgets/label.gd). Repair: switch that one off in the Depot, and never play the shake here.
- Tube, belts and arm take control away from the player. Repair: no ride over 4 s without a key that does something. A jump always breaks free.
- Twelve boxes in a row are a checklist. Repair: the arm in love hands them over one by one, five sizes.

## 1. Labels

**Getting one.** Four printers, one colour each, 0.3 m high, slot on one side.
- **Tap:** the label shoots 2 m and sticks to the first body. If you stand before the slot, that is your face.
- **Hold:** it goes on the paw, unread by machines. The next swat or cheek rub puts it on the target.
- **Passing on:** a bump above 1 m/s moves the label to the other body (1 s lock). A labelled parcel is therefore a bullet.
- **End:** it falls off after its job or after 40 s. At most 8 are live.

**In code** a label is four values: goal, pace, distance, crew. No cell needs a script of its own except the arm's.

| | Cat | Parcel | Mover | Arm |
|---|---|---|---|---|
| **EXPRESS** tube, pace x2, crew 1 | sucked in from 1.5 m, posted 14 m | nearest mover races it to the tube at 3.5 m/s | races there itself, does not fit, plugs the tube | packs three times as fast, throws instead of laying down, 5 m |
| **FRAGILE** packing table, x0.3, 0.6 m | movers tiptoe; arm lifts it like an egg; paper and bow in 4 s; a jump bursts the paper | swat it: a tinkle, all machines flinch for 1 s | creeps; a jam grows behind it | wraps its own hand, then can only pat things, like a cat |
| **DANGEROUS** away, x1.6, 4 m, crew 0 | robots flee: herd them like sheep | push it: a moving hole in the traffic | flees from itself in circles, infects whom it bumps | holds its own hand as far away as it can, clears its table, 6 m |
| **HEAVY** scale, x0.5, crew 6 | six carry it in step at 0.6 m/s; scale says 4.2 kg; they look at each other and drop it | six strain under an empty box; swat it, it flies 3 m, they fall over | six lift the seventh, its wheels spin | hand crashes down; all within 2 m hops 0.2 m |
| **CAT** (found late) nearest box, cat's pace | hall goes quiet, everyone makes way | arm strokes the box, movers parade it; you are ignored | pushes parcels off edges, slowly, looking at you | curls up and purrs |

**Two labels at once:** goal of the newer, largest crew and distance, paces multiplied. DANGEROUS + HEAVY: six robots flee from what they carry, with you on top. EXPRESS + HEAVY: six stuff you in, 20 m. FRAGILE + HEAVY: the slowest procession in the world.

## 2. Machines

| Machine | Verbs, and what it does back | 3rd time | 10th time | Numbers |
|---|---|---|---|---|
| **Printer** | tap, hold; sit on it: a strip of ten | tongue of paper stays out; bite and pull | jams, then spits 6 in a fan | 0.4 s; label 4 m/s |
| **Belt loop, STOP** | ride, run against it, swat the switch. STOP: belt halts, load slides on | first press stops, second reverses, third doubles speed | a lid closes over the button; it makes a good seat, and sitting presses it | 1.2 m/s, doubled 2.4; slide 0.7 m |
| **Mover** (8, not 12) | pounce on its red dot: it brakes, load slides off. Sit on it: **the dot goes where you look, and it follows** | dot dodges sideways | touch other movers with your dot: a train of up to eight | 9 kg; 1.2 m/s, ridden 2.5; brakes in 0.35 s, load flies 1 m |
| **Arm** | swat: sulks 6 s, drops what it holds. Rub: loves you 30 s, hands you a box, each smaller. Sit on its table: a box over you, walk on beneath it | swat: slaps a label on you. Rub: strokes you | swats a parcel off its table, looking at you | reach 2.6 m; grab 1.5 s; lifts 5 kg; throw 5 m |
| **Tube, cannon** | walk in, stuff things in, meow in: it comes out at the far end, huge | shot leaves when you press jump: you time it | aims at where you look | pipe 6 m/s, at most 4 s; muzzle 11.7 m/s at 45°: 14 m, 3.5 m high, 1.7 s; plugged 14 m/s: 20 m |
| **Scale, scanner** | sit: skeleton, 4.2 kg. Jump: needle bangs | prints the first CAT label | shows the last thing you did to the hall as a skeleton film | scan 2 s |
| **Carton wall** | climb, swat, shoulder at 5 m/s | movers rebuild it higher | rebuilt in the shape of a cat | 30 cartons, 0.4 kg, 0.12 s each; rebuilt in 60 s |
| **Peanut pool** | dive, dig, swim; up to 12 cling, and **no label sticks to a cat in peanuts**. Shake: they fly 1.5 m | a lost parcel surfaces | movers wade in after you and get stuck | 3 x 2.5 m, 0.7 m deep; swim 0.6 m/s |
| **Control desk** | each walk presses what lies under the paws: belts, movers, printers, tube | movers dance 8 s | loaf on it: all four at once | 4 fields, no single keys |

The cannon points at the pool. The wall stands beside it. A missed shot is also a hit.

## 3. Eight chains from one swat

1. **The cork.** EXPRESS on a passing mover: plugs the tube, pressure whistles 3 s, pop, 20 m into the wall, dominoes, last carton hits STOP.
2. **The plague.** DANGEROUS on one mover: it flees, bumps, infects. All eight end in one corner, behind each other.
3. **The funeral.** HEAVY on a mover: six carry it across the belt; belt takes the six; the arm packs the seventh.
4. **The express arm.** EXPRESS on the arm: parcels rain into the wall, one strikes a printer, its label hits a mover.
5. **The bullet.** Swat a labelled parcel off the belt: it hits a mover, the label jumps, the mover takes over the job.
6. **The full stop.** Swat STOP at double speed: the load slides into the printers, all four fire.
7. **The wrong cat.** CAT on a parcel: arm leaves its table to stroke it, belt piles up behind, heap tips into the pool.
8. **The clap.** HEAVY on the arm: hand crashes, printers hop and spit, wall starts to lean.

## 4. Calm, chaos, calm

One hidden number, fuss, 0 to 100. Fallen carton +1, label on a machine +4, plug +10, STOP +5. After 10 s without mischief it falls by 1 per second; while the cat loafs, by 3.

| Fuss | What one sees and hears |
|---|---|
| 0-25 | white light, low hum, belts at 0.8; movers give way politely |
| 25-60 | belts at 1.2, hum a third higher; movers cut corners, arm looks around |
| 60-99 | belts at 2.4, yellow lamps turn; printers fire by themselves every 6 s, movers bump. The hall now makes its own chains |
| 100 | **the great sort**, 30 s: all belts run to the tube, the cannon fires everything, cat included, every 0.8 s |

Then two seconds of silence and one last peanut. Movers rebuild for 60 s, tiptoeing round a sleeping cat. Swat one now and it drops its carton: that starts the next round.

Budget: 45 loose bodies awake, oldest sent to sleep first; the sort fires from a pool of 20.

## 5. After thirty minutes

- Six pairs of printed labels, four more with CAT.
- The train of eight, and driving it through the wall.
- A steered shot onto the top of the arm.
- What the arm has learned from you.
- The cat-shaped wall.
- What CAT does on each bearer.
- One parcel for home, chosen by its sound: rattles, purrs, ticks, or is far too light.

**Cut first**
- GIFT and RETURN as labels, and with them the wrapping station
- The row of twelve boxes (the arm hands out five)
- Four of the twelve movers
- The scanner's skeleton film
- Single keys on the control desk (four fields are enough)
- The aiming of the cannon (timing stays)
- Never cut: bumps pass labels on, the ridden red dot, the plugged tube

**Surprises**
- The red dot is the steering wheel: on a mover, the dot goes where the player looks, and the robot follows it.
- The CAT label: after three scans the hall has a word for you, and you can stick it on anything.
- Labels jump at every hard bump, so one label runs through the whole hall without the cat.
- The arm learns the signature move of the cat: it pushes a parcel over the edge, slowly, looking at you.
- Peanuts in the fur protect against labels: the pool is a costume, not only a bath.
- A meow into the tube comes out of the cannon enormous, and all the movers flee.

---

# The level designer

**A better place?** None. A supermarket at night has more to knock over, but the house already does that joke. Snowy roofs have speed but no things. Only the Depot has machines that answer the cat, and it continues the box.

**Weakest points and their repair**
- 22 m of height and 46 m of length are empty for a cat 0.25 m high. Repair: 36 x 42 m, roof trusses at 11 m.
- Random labels give no plan, so nobody presses twice. Repair: each printer prints one fixed label and stands within 15 m of the machine that obeys it.
- DANGEROUS makes everything flee, so play stops. Repair: robots flee in a wave and shove parcels ahead of them. The label falls off after 12 s.
- Tube and cannon are two machines for one joke. Repair: the open end of the tube is the cannon. It always shoots into the peanuts.
- The ride in is a film the player cannot touch. Repair: 10 s in the box with swattable light stripes. The cat may jump out from z 16.

Built hall: x -18..18, z -21..21, roof trusses at y 11. South (+z) is arrival, north is control. All points are (x, y, z).

## 1. Zones
| Zone | min | max | Floor, contents |
|---|---|---|---|
| Docks west | -18, 0, 17.5 | -2, 4, 21 | 0. Doors at x -14 (open, van, home) and -8 |
| Docks east | 2, 0, 17.5 | 18, 4, 21 | 0. Doors at x 8 and 14, one raised 0.4 m |
| Infeed | -1, 0, 11 | 1, 4, 21 | Belt at 2.0, scanner arch at z 13 |
| Stage | -3.8, 0, 0.8 | 3.8, 4, 10 | 0. STOP button, 0.5 m wide, on a 1.0 m post at (0, 5) |
| Tower | -2.5, 0, -4.5 | 2.5, 8.8, 0.5 | Spiral chute, crown at 8.8 |
| Robot grid | 6, 0, -9 | 16.5, 1.5, 9 | 0. 7 x 12 cells of 1.5 m, 12 robots |
| Box city | -16.2, 0, -3 | -6, 6.5, 12 | 0. Cartons, domino row at z 9 |
| Peanuts | -17.8, 0, -12 | -9.5, 8.2, -6 | Pool centre (-12.5, -9), radius 3, rim 1.4, filled to 1.2. Hopper at (-16.3, -9), y 3..8.2 |
| Packing | 5.5, 0, -16.5 | 16.5, 4, -10.5 | Table 1.0 at (9, -12.5), arm at (11, -14.5), reach 3.2 |
| If I fits | 6, 0, 11 | 16.5, 2, 15.5 | 0. Twelve boxes in one row |
| Rack | -16, 0, -16.5 | -6.5, 3.6, -13.5 | Shelves at 1.2, 2.4, 3.6 |
| Charging den | -4, 0, -21 | 4, 4.2, -16.5 | 0. Open front, sleeping robots |
| Control room | -5, 4.5, -21 | 4, 7.3, -16.5 | 4.5. Glass to the south, balcony at x -5..-4 |

A steel stair fills x -10..-5, z -21..-19.5, from 0 to 4.5.

**Printers:** EXPRESS (1.5, 13), HEAVY (5.6, -4), DANGEROUS (5.6, 7), GIFT (7, -11), FRAGILE (6.5, 11), RETURN (-12, 17).

## 2. Courses
**Main belt**, 1 m wide, a closed loop of about 81 m, 50 s per round:

| From | To | m/s |
|---|---|---|
| Hatch (0, 2, 21) | Merge (0, 2, 11) | 0.5 |
| Merge | (4.5, 2, 10) | 1.0 |
| (4.5, 2, 10) | (4.5, 7.5, -8), 17 degrees | 0.9 |
| (4.5, 7.5, -8) | (0, 7.5, -8), then (0, 7.5, -4) | 1.2 |
| Chute, 2 turns | (0, 1, -4) | about 5, sliding |
| (0, 1, -4) | (-4.5, 1, -4) | 2.5 |
| (-4.5, 1, -4) | (-4.5, 1, 10) | 2.5 |
| (-4.5, 1, 10) | Merge | 1.2 |

- **Chute:** centre (0, -2), middle radius 2.0, 6.5 m drop, 14.5 degrees, 3.25 m headroom.
- **Pusher A** at (-4.5, 1, 7) shoves west into Box city.
- **Pusher B** at (2.2, 7.5, -8) shoves onto a 40-degree slide to the packing table.
- **Tube**, 0.7 m wide, 11 m/s, 5.5 s: funnel (2.4, 1.6, 12), then (2.4, 9.5, 12), (16, 9.5, 12), (16, 9.5, -11), mouth (0, 9, -11). It shoots level at 10.3 m/s. The cat lands in the pool 1.2 s later. The funnel pulls EXPRESS from 2 m away.
- **Robots:** 0.9 x 0.7 x 0.28 m, 1.2 m/s, only along cell lines. Red dot 1.5 m ahead. Handover to the arm at (9, -9.5).

**Ways up**

| Goal | Steps (y) |
|---|---|
| Infeed belt | crate 1.0, belt 2.0. From there one can walk to 7.5 |
| Box city top | 1.3, 2.6, 3.9, 5.2, 6.5, then a flat carton bridge at z -2 to the chute |
| Control room | rack 1.2, 2.4, 3.6, balcony 4.5. Or the stair |
| Its roof | cooling unit 5.9, roof 7.3, catwalk at x 0 to the top belt |
| High dive | rim 1.4, 2.8, 4.2, 5.6, 7.0, hopper edge 8.2, then a 7 m fall into peanuts |
| Roof | top belt 7.5, crown 8.8, hanging lamp 10.1, truss 11 |

## 3. First look
The lid opens at (0, 2, 16), eyes at 2.3 m. The landmark is the **tower**, 18 m ahead: white spiral, orange beacon, parcels sliding down. The red button stands in front of it, dead centre.
- Right: the climbing belt draws a line to the top, with red dots below it.
- Left: the carton skyline, with the hopper behind it.
- Above: the clear tube, with a parcel shooting through every 9 s.
- Far end: the control window, straight behind the tower. It shows fully only from the stage and the crown.

From the peanuts one sees red dots. From the grid one sees the arm. From the arm one sees the control stair.

## 4. Light
| Lamp | Colour | Shadow |
|---|---|---|
| Spot (0, 10.5, 3) on stage and tower | neutral, 4000 K | yes |
| Spot (11, 8.5, 0) on the grid | cool, 5000 K | yes |
| Spot (9, 5, -11) on table and arm | warm, 3000 K | yes |
| Yard lamp through the van door (-14, 5, 26) | sodium, 2000 K | yes |
| Pool, twelve boxes, control screens, den | 3500 K, 2700 K, cyan, red points | no |

- Islands are 8 to 12 m wide. The lanes between them are 2 to 3 m wide at one eighth of the brightness, never black.
- Rack, den and west lane are the dark places. There, robot dots and cat eyes carry the picture.
- **Snow:** the van door shows a yard 20 m deep with one lamp and falling flakes. Snow blows through the raised door, 1.5 m in, and keeps paw prints. A skylight (x -1.5..1.5, z -14..6) gives faint blue.

## 5. Round trips at 5 m/s
1. **Outer ring**, 137 m, 27 s: x 17.1, z -18 (through the den), x -17.1 (under the hopper), z 16.5 (under the infeed).
2. **Belt loop**, about 81 m, 15 s: up the climb, along the top, down the chute, along the fast belt at 7.5 m/s, up the ramp. This one brings players back.
3. **Robot ring**, 63 m, 13 s: x 5.5, z 10, x 17.2, z -9.8. Cutting across the grid saves 5 s and costs a collision.

Keep these lanes free of loose things at the start.

## 6. Cost
| One mesh each | One MultiMesh each |
|---|---|
| Shell, belt frames, belt surface (scrolling shader), chute, tube, rack with stairs | Cartons (3 sizes, 900 in all), rollers, robots, robot loads, lamps, tube rings, peanuts (5000 on a height field) |

Belt parcels follow the path as numbers. They become bodies only within 4 m of the cat or when they fall off.

| Place | Awake at most |
|---|---|
| Belt and chute | 16 |
| Box city, including 8 domino slabs | 24 |
| Packing | 8 |
| Grid | 8 |
| Pool | 4 |

That makes 60. A ninth body in the grid puts the oldest to sleep as a MultiMesh carton.
**Domino row:** 8 slabs, 3 m high, from x -15.2 to -7.2. The last one falls on the fast belt, which carries the mess to the merge.

## 7. First two minutes
| Time | Where | What |
|---|---|---|
| 0:00 | (0, 2, 21) | In the box, light stripes to swat |
| 0:10 | z 16 | Lid opens, first look |
| 0:16 | z 13 | Skeleton on the screen. EXPRESS is slapped on |
| 0:18 | z 12 | The funnel swallows the cat. The tube tours the hall |
| 0:25 | (-12.5, 1.2, -9) | Shot into the peanuts |
| 0:45 | (-9.5, 1.4, -9) | On the rim. A red dot crosses the floor |
| 0:55 | (6, 0, -7) | Chases it 16 m, lands on its robot |
| 1:15 | (9, 0, -9.5) | The robot delivers the cat to the arm |
| 1:20 | (9, 1, -12.5) | A box comes down. The cat walks off under it |
| 1:45 | (0, 0, 5) | The red button |
| 1:50 | | STOP: dark, silent, twelve robots turn to look. After 4 s everything restarts at double speed |

Whoever jumps off at 0:10 lands beside the EXPRESS printer and finds the tube alone.

**Cut first**
- The separate cannon
- The rack's contents: keep only three shelves as steps
- The great sort as its own finale: STOP and double speed do the job
- The charging den's sleeping robots: keep the passage
- Pusher B and its slide
- Dock doors 2 and 4: paint them shut

**Surprises**
- Label the machines: EXPRESS on a robot sends it through the tube into the peanuts, and it wades out with foam on its lamp.
- The high dive: 8.2 m up the hopper, 7 m down into foam. It needs no new machine.
- STOP leaves four seconds of silence with every machine staring at the cat.
- A cat sitting in a closed box counts as a parcel: robots carry it anywhere, even through the packing station.
- Peanuts shaken off on the grid make robots skid, so the pool becomes ammunition.
- The domino row ends on the belt, so one swat in Box city floods the tower a minute later.

---

# Comedy and characters

**A better place?** None. A night supermarket or a laundrette has more things to knock over, but nothing in it wants anything from the cat. Here every machine has a plan for you, and the box by the door explains the trip without a word. One condition: the cat must be a wrong parcel that spoils the system, not a passenger moved from show to show.

**Weakest points and their repair**
- Six labels are six short films, each seen once. Repair: the cheek rub passes your label on. EXPRESS on a mover posts the mover, HEAVY on a matchbox brings six robots. The cat can always jump out.
- Being packed, wrapped and carried takes the keys away. Repair: no grip lasts over 2 s without an answer to a key. Jump always frees you.
- The great sort is the great suck of The Under again: chaos, then a rain of things. Repair: it must build something (see surprises).
- A box over the cat is the paper bag of the house again. Repair: the bag blinds the cat, but the box hides it. Under it you are a normal parcel: you see through the hand hole, trot at 1.8 m/s, and movers pick you up.
- Twelve flat robots have no face. Repair: the red dot is the face. It shows where a mover looks and how it feels.
- Twelve boxes are a checklist. Repair: five of them change how the cat moves. The rest are quick jokes.

## 1. The ride in and the first minute
| Second | What happens | What the player may do |
|---|---|---|
| 0-2 | Cat sits in the box by the door. After 2 s the flaps close | Jump out: cancelled |
| 2-12 | Dark, stripes of light through the hand hole, bumps. Runs on until the hall is built | Lean left or right: the box slides and thuds. Swat: a paw pokes out of the hole. Meow: muffled |
| 12-15 | Thud, a motor, stillness | Jump: the cat bursts the lid itself. No key for 3 s: it opens alone |
| 15-21 | The box rides the main belt at 0.8 m/s, 2.5 m up. The whole hall lies below | Look, get out, run against the belt |
| 21-28 | Scanner: beep, skeleton, ITEM NOT KNOWN | Change pose: the screen guesses again |
| 28-32 | A printer slaps EXPRESS on the flank | Shake it off, or keep it |
| 32-42 | The tube swallows the cat, the cannon posts it across the hall. This flight is the map | Steer a little, go limp |
| 42-50 | Splash into the peanuts | Swim, dig, shake |
| 50-60 | A red dot crosses the floor. A printer stands 2 m away | Chase, or swat |

Whoever leaves the belt early misses nothing: scanner, printer and cannon stay in use. Later rides last 4 s if the hall is ready.

## 2. Characters
Each has one wish, one organ of expression and two ladders of four steps. Patience recovers one step per 30 s. Love stays for the visit.

**The arm** wants every thing in a box that fits. Its face is the camera: tilt = curious, quick small nods = pleased, slow turn away = hurt.

| Step | Patience: swat it, or knock a box from its grip | Love: rub, or sit in a box it offers |
|---|---|---|
| 1 | Stops for 0.5 s, looks at you | Freezes, drops its parcel |
| 2 | Sets you down 2 m away, very gently | The camera follows you, work goes wrong |
| 3 | Puts a box over you, pats it twice | Brings a box, tips it towards you, waits |
| 4 | Turns its back and puts a box over its own camera for 20 s | For 60 s you ride on its gripper, and it goes where you look |

Both ladders end in trouble: an arm that sulks or loves does not pack. At 12 waiting parcels the pile comes down.

**The movers** want to reach their square. The dot is steady = working, trembles = nervous, circles you = curious, rests on your nose = "please move".

| Step | Patience: block them | Love: ride one for 10 s, rub, or catch its dot three times |
|---|---|---|
| 1 | Stops at 0.4 m, waits 2 s | Its motor purrs under you |
| 2 | Three small beeps, dot on your nose | Its dot plays: flees, waits, comes back |
| 3 | A queue of five, all dots on you | It leaves its route and follows you |
| 4 | All five push together at 0.2 m/s | Up to twelve follow in single file, like ducklings |

Run, and the file runs. Turn sharply, and it crashes into itself. This is the best reason to press again.

**The voice** wants order. Three notes, then babble. Subtitles in the manner of the house: "blah blah PARCEL blah". Its mood is its length: calm = 3 s; annoyed = one word; offended = only the three notes, slightly flat. It has no ladder of its own and follows the hall. Meow at the desk microphone: your meow comes from every horn, and all movers come. From then on one of its three notes is your meow. Its last word of the visit is "CAT", if the hall has learned it.

## 3. All the words (twenty)
1. RETURN TO SENDER
2. EXPRESS
3. FRAGILE
4. DANGEROUS
5. GIFT
6. HEAVY
7. RETURN
8. ITEM NOT KNOWN
9. BREAD, 4.2 KG (loaf)
10. CUSHION. BREATHES. (curled up)
11. VASE, HAIRY (sitting)
12. SCARF, WARM (limp)
13. PARCEL WITHOUT BOX (walking)
14. BOX WITHOUT PARCEL (empty box)
15. FILLING: 100% (a box that fits)
16. DELIVERED (cannon hits a wall)
17. THIS WAY UP (on the carton you wear)
18. STOP
19. DAYS WITHOUT CAT: 2190 (wall sign; turns to 0 at the first scan)
20. ITEM: CAT

## 4. The calm side
The charging bays: twelve warm plates under a low steel gallery, amber lamps, snow behind the gate.
- Curl up on a plate. After 8 s its owner comes home, finds it taken, waits, and parks against your back.
- Up to six gather. Their lamps dim and brighten with your breath, once in 4 s.
- Belts drop to half speed. The voice whispers.
- With love at 2 or more, the arm lays packing paper over you. It rustles when you turn.
- While you sleep, the arm rebuilds box city around you. You wake in a new fort, a different one each time. The nap is also the tidy-up.

## 5. Twelve boxes (inside, cm)
| | Box | Size | Joke |
|---|---|---|---|
| 1 | Wardrobe | 200x60x60 | Your meow comes back a second later |
| 2 | Television | 120x18x75 | Only sideways, two ears on top |
| 3 | **Skis** | 180x22x22 | Head out of one end, tail out of the other. It walks |
| 4 | **Moving box** | 60x40x40 | Perfect. So the lid closes and movers take it away |
| 5 | Hat | round 35x20 | **Swat the rim: it spins** |
| 6 | **Wine** | 33x25x30 | One paw in each compartment. It walks, clinking |
| 7 | Boots | 36x30x13 | Loaf, filled to the corners. FILLING: 100% |
| 8 | Pizza | 33x33x4 | Cat lies flat, the lid is a roof |
| 9 | Child's shoes | 18x11x8 | The front half sits, the back half stands outside |
| 10 | **Mug** | 12x12x12 | One paw, stuck. Clacks, and swats twice as hard |
| 11 | Spectacles | 17x6x5 | The chin fits |
| 12 | Ring | 5x5x4 | The cat sits on it, and it is gone. After 3 s the hall stops, all dots gather, FILLING: 100% |

Bold ones change movement. Sit in one, and the arm brings the next smaller one. No list on the screen.

## 6. The way home
- One green printer stands at the gate, always lit. Wear RETURN, and the nearest mover takes you to the van box at 3 m/s. Jump off or shake: cancelled. Walking there works too.
- **The box carries the label you wore before the green one, and Robin obeys it.** Doorbell, then:

| Label | Robin |
|---|---|
| none | Reads it, sighs, opens it, two ears rise |
| FRAGILE | Tiny steps to the sofa |
| HEAVY | Bends the knees, pulls hard, almost throws it |
| DANGEROUS | Opens it at arm's length, face turned away |
| GIFT | Bow on the cat, photo |
| EXPRESS | Runs in, opens it still running |

One plain small parcel fits in the mouth. Shake it: the sound is the only hint. Tear it on the rug.

| Sound | Inside | What it does at home |
|---|---|---|
| click | A small STOP button | Robin, vacuum and television freeze for 3 s. Rests 60 s |
| ding | The depot's chime | Swat it: Robin goes to the front door. Every time, slower each time |
| hum | The smallest mover, 18 cm | Takes small things away, returns them in boxes. Its dot can be hunted |
| rustle | Peanuts | 2 m² of rug covered. They cling to Robin's sweater |
| nothing | A box in a box, five deep | The last fits a ring. Sit on it |

One of each may live in the house. A second one replaces the first.

## 7. Three pictures
1. The cat sits upright on a mover, eleven behind in single file, the arm bowing.
2. The screen: the skeleton of a loafing cat, with its bell, and BREAD, 4.2 KG.
3. The real cat on the head of a 3.5 m cat made of cartons, one paw on the top box.

**Cut first**
- The wrapping station as a machine: the arm sets a finished bow on the cat
- The clear pipe as a ride of its own: tube and cannon are one trip of 4 s
- Boxes 1, 2, 8 and 11: eight still tell the joke
- The peanuts and box-in-a-box parcels; keep button, chime and small mover
- Dancing and backwards modes of the control room: keep microphone, STOP and speed
- Never cut: the red dots, the file of movers, the box over the cat, the pose guesses

**Surprises**
- The scanner guesses by pose: loaf is BREAD, limp is SCARF. The machines then treat you as that until the next scan: bread goes in a paper bag, a vase is carried upright.
- The great sort builds a cat. After five different guesses the hall understands: all belts run, 48 cartons stack into a sitting cat 3.5 m high, and the screen says ITEM: CAT. It stands until somebody pushes the lowest box.
- A seventh label, CAT, printed only then. Every machine stops for its bearer and offers a box. Stick it on a mover, and the arm tries to stroke the mover.
- Robin obeys the label on the box, so the rule of the hall follows the cat home.
- The sulking arm puts a box over its own camera. Swat that box off, and it looks at you and takes a new one.
- Sleep rebuilds box city around the cat, so the calm corner makes the next thing to knock down.
