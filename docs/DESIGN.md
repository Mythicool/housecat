# Housecat: what the game is

You are a small gray cat in a house that looks real. You roam, you nap, you cause problems, and the person who lives with you reacts. It is funny because everything is believable.

## Four promises
1. **You feel like a cat.** Soft steps, sudden speed, exact jumps, a body that is never still: ears, tail, whiskers and breath always live.
2. **Everything can be touched.** Things slide, tip, roll, spill, tear, unroll and break. If a real cat could ruin it, you can.
3. **The human is the audience.** They have a day of their own. They see, hear, sigh, clean up and forgive. The best jokes are their reactions.
4. **It looks and sounds like a real house in December.** Low sun, long light beams, warm lamps at night, snow outside.

A failure would be: it looks like programmer art, the cat slides like a box, there is nothing new to do after five minutes, or it crashes.

## Look
There are no reference pictures. The look is described in words, and we judge our own screenshots against real houses and real cats.
- **Day.** A clear winter morning in a lived-in home. The sun is low, comes in from the side and from behind, and draws long bright bars across a honey-coloured oak floor. The varnish shines where it is smooth and is dull in the scratches. Sunlight is warm, shadows are cooler and never black, because floor and walls throw light back. Dust floats in the beams. White plaster, a moss-green velvet sofa with clawed arms, a chunky cream knitted blanket, a thick cream wool rug, a dark fir tree with small warm lights and red and clear glass balls, old wood shelves full of books, plants on the sill, frost in the window corners, and snow outside that is brighter than the room.
- **Night.** Three in the morning. Blue moonlight through a window and one warm light: a lamp in the hall or the open refrigerator. The dark stone counter mirrors both. The cat is a soft dark shape with a bright rim of fur, and its eyes shine. Shadows are deep, but you always see where you can walk.
- **Action.** Sharp and frozen like a sports photograph: flying soil, shards and paper, drops of water that catch the light.
- Screen display: tiny. Torn paper notes with handwriting (drawn by code, stroke by stroke) and small key prompts. Feedback for chaos as hand-drawn paper stickers. No bars that fill the screen.
- The camera is low (0.35 to 0.6 m) and close behind the cat, so people and furniture look huge. A key switches to the cat's own eyes.

## The cat
Smokey (the player can change the name). The fur looks like dense plush: soft pale undercoat, dark tips, a bright fuzzy edge against the light. The head is round with full cheeks and a small muzzle, the ears stand wide apart, the eyes are big and calm, the look is a little guilty. Small blue-gray shorthair, faint darker tabby stripes, dense plush fur, paler muzzle, chest and belly, round copper-green eyes with slit pupils that react to light and mood, dusty pink-gray nose, long white whiskers, thin dark-red collar with a brass bell. Shoulder height 0.25 m, body length 0.46 m without the tail, tail 0.28 m, 4.2 kg.

Moves: walk 0.7 m/s, trot 1.8, run 5, sneak 0.35, zoomies 7. Jumps up to 1.7 m high. Always lands on the feet. Fits through gaps 0.16 m high.

## The house
One floor, 13.2 x 10 m. Numbers in `src/house/plan.gd`. North is -z, the sun comes from the south (+z).
| Room | x | z | What makes it fun |
|---|---|---|---|
| Kitchen | -6.6..-1.6 | -5..-1 | counters, sink and tap, stove, fridge, bar, bowls, trash can, treats in a cupboard |
| Utility | -1.6..0.4 | -5..-2.4 | washer, dryer, warm laundry, litter box, robot vacuum dock |
| Bath | 0.4..2.9 | -5..-2.4 | toilet paper, tub, tap, toilet, towels, mirror |
| Office | 2.9..6.6 | -5..-1 | desk, keyboard, screen with a video call, papers, chair that spins, printer |
| Hall and entry | -1.6..2.9 and 0.4..2.4 | -2.4..-1 and -1..5 | shoes, coats, keys, parcels, front door |
| Living room | -6.6..0.4 | -1..5 | sofa, tree, fireplace, television, record player, piano, shelves, window seat |
| Bedroom | 2.4..6.6 | -1..5 | bed with a blanket you can crawl under, wardrobe, alarm clock, bedside lamp |
| Porch (later) | -6..-1 | 5..7.4 | screened porch with snow, plants and birds |
Two round trips for running: kitchen, hall, living room; and kitchen, utility, hall.

## The human
Robin, mid-thirties, works from home, big sweater, wool socks, messy hair. Say "they". The cat calls them "the human". Speech is synthetic babble. The subtitles show what a cat understands: "blah blah SMOKEY blah blah OFF". The cat learns more words over the days.
Two feelings steer them, shown only by behaviour: **patience** (falls with mischief they notice, recovers with time) and **love** (grows with cute things, never drops to zero). Low patience: they carry you out and close a door. High love: treats, play, lap time.
Reactions: look up, come and check a noise, call your name, say no, shoo, carry you away, put things back, sweep shards, wipe spills, take a photo, pet, feed, play with a wand, give up and laugh.

## A day (24 minutes; a nap makes time fly)
6:30 human wakes (you can wake them earlier) · 7:00 coffee, breakfast, your food · 8:00 shower · 9:00 to 12:00 desk, 10:00 video call · 11:00 robot vacuum · 12:30 lunch · 14:00 parcel, a new box · 15:00 desk · 16:30 dusk, lamps and tree lights on · 18:00 cooks, your dinner · 19:30 television on the sofa · 22:30 bed · 3:00 cat hour, a mouse may show up. Every day also has one special event: guest, plumber, bath day, vet carrier, power cut, a fly, parcels, snow storm, baking, tree decorating.

## What you do
- **Paw.** Tap: swat. Hold: push slowly. Slowly pushing something over the edge while the human looks at you is the signature move and pays the most.
- **Jump and climb.** Look at a place, jump lands there exactly. Curtains, cat tree, shelves and the fir tree can be climbed. The tree can fall.
- **Mouth.** Carry toys, socks, hair ties, treats, the mouse. Hide them in your secret place under the sofa, or bring them as gifts.
- **Needs.** Hunger, thirst, sleep, litter box, coat, claws, play. They nudge, they never kill. A need changes how the cat moves and sounds. Ignored needs give funny trouble: a hairball on the rug.
- **Rest.** Sit, loaf, curl up anywhere. Warm and soft places are better: sunbeam, laptop, fresh laundry, lap, box.
- **Mischief.** Points for value, audience, chain, style and first time. Shown as a paper sticker with a dry comment ("CRASH. favourite mug"). The day ends with a title from Angel to Legend.
- **Wishes.** Every morning a paper note with five small wishes, plus long-term big plans: topple the tree, ride the robot vacuum, get the roast chicken, open the treat cupboard, sleep on every warm thing, close the laptop in a call.
- **Zoomies.** Energy builds up while you rest. A key releases it: 15 seconds of speed, skidding on wood, bunching rugs, wild music, double points.
- **Senses.** Hold a key: colours like a cat sees them, smells as trails, sounds as rings through walls, things to touch glimmer.

## Sound
All synthetic: steps by surface, claws, bell, purr, many meows, glass, ceramics, wood, paper, water, fridge hum, clock, wind, birds, fire. Music is a small jazz trio made by code (plucked bass, brushes, piano) that follows the mischief: silent while you sneak, wild while you run.

## Not now
Multiplayer, streets, animals getting hurt, death, real brands.
