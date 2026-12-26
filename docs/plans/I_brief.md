# Planning brief: round five, from sixty toys to one game

You plan, you do not build. Change, create or delete no file, run no command that changes anything. Another AI (Claude) builds from the merged plan with a few agents side by side.

## The wish of the player, word for word
"Make me a house-cat life simulator, where I play as a gray kitty and roam around a house causing problems and being a cat. it should be fun, and highly detailed and realistic. Everything should be in code, no assets."
"continue to add features that are fun to play. somewhat like Goat Simulator but for cats."
"continue to iterate, expand, and refine this project until told to stop."

## What the game is today
Godot 4.7.2, GDScript, Forward+, Jolt. A realistic house with seven rooms in a snowy December, about 360 loose things, a very well animated plush gray cat (Smokey), one human (Robin) with a day, a mind and many reactions, and now a porch, a front street and a back garden. Read `docs/DESIGN.md`, `docs/plans/G_PLAN.md`, `docs/plans/H_PLAN.md`, the parts "STATE" in `docs/briefs/G*.md` and `H*.md`, the first 300 lines of `docs/LOG.md`, `docs/reviews/open_faults.md`, then code in `game/src` where you need it.

**Exists already, do not propose it again:**
- Body: slow push with eye contact, limp cat, flips and corkscrews, bounces, wall kicks, belly slide, runs of tricks with factor, bank and records, thirty dares, slow motion, bite and do not let go, swat rallies, tablecloth trick, bungee, flowing under shut doors, the long arm.
- Robin: slips, is climbed and steered like a horse, applauds, chases, catches what the cat pushes with two hands only, puts up signs, blames the robot, wants one nice photograph, wipes their glasses when they see two cats, sits on the floor because the chair belongs to the cat, is household staff for four minutes.
- Others: a man in the chimney, Pat the plumber, Alex who is no cat person, Mum on the telephone, two smart speakers, the council of cats, Maple the orange rival behind the windows (duel nose to nose, race round the house, choir), Gerald the snowman, a field mouse to hunt, a robin at the bird table, contests with neighbour cats in the garden.
- Things: toaster, cucumber, swivel chair, box sled, salad bowl, soap, surfing carpets, robot in a rage with rodeo, swinging lamps, exercise ball, toilet that shoots, printer that copies the cat, video call that the cat takes over, paper bag, sticky label, bubble wrap, baguette, balloons, 39 ducks, trampoline, foam, roast chicken heist, catnip without gravity.
- Charms: nine lost bells, six charms, fifteen pairs, three in the morning at any hour, the warp to any opening can.
- Outside: deep snow with the shape of the cat, the snowball cat, the salad bowl as a sled, icicles in tune, roof avalanche, snowman, back garden with trails.
- Strange: nine lives (one Smokey stays lying, the next walks out from behind the sofa), things in the walls, the cat in the mirror, the deed (what is rubbed belongs to the cat).
- Memory: the pet camera shows the best moments again on a page, on the television and in the diary. Wishes every morning, a title every evening, records, a page of keys, an album.

## What the lead thinks is wrong (disagree if you can prove it)
1. **Sixty toys, no spine.** Most of it is found by luck. A new player sees perhaps six of sixty jokes in the first hour and does not know that the others exist.
2. **No reason to do a thing a second time in another way.** Points are given, but nothing in the house changes because of who you were yesterday.
3. **The jokes do not meet often enough.** They were built one by one. Pairs of them (robot + deed, rival + printer, guest + nine lives) are where Goat Simulator is best.
4. **The garden is beautiful and empty of trouble.**

## Hard limits
- No image, sound, model or font files, no downloads. The picture stays realistic. Slapstick yes, injury no. Nobody dies, no animal suffers, no real brands.
- PC: i7-2600K (4 old cores), RX 6800 XT, 60 to 93 pictures per second at 2560 x 1440. A new feature costs nothing while it does not happen.
- No new keys. Who wants a quiet life of a cat still has it. No text walls, no quest log like in an office.
- Two agents never own the same file. One package is two to three hours of work for one agent.

## What I want from you, at most 3000 words
1. **The first hour, the third hour, the tenth hour.** What does the player do, want and tell a friend at each of them today, and what should it be? Be honest and concrete.
2. **The spine.** One simple structure that leads through what exists, without menus and without taking the freedom away. How does a player hear of the next joke? What does the house, Robin or the story change for good because of what the player did? What is the end of a life, and why does one begin a second one? Say exactly which existing systems carry it (wishes, dares, bells, album, days until Christmas, the deed, the pet camera) and what must go.
3. **Eight features, ranked by laughter for each hour of work.** At least three must be meetings of two or three things that exist already, one must bring trouble into the garden, one must be a heist or a plan with several ways to succeed, one must be for the calm player, one must be something that a player shows to a friend. For each: what the player does, sees and hears, second by second; why it is still fun the twentieth time; how to build it here (files, functions, signals that exist); the risk; size S, M or L; how a test proves it.
4. **Five things to repair, to cut or to merge** before anything new is built. Name the file and the smallest change.
5. **Work packages** for four agents side by side: files, order, what one agent must build alone first.

Be concrete. A sharp idea with a number beats a paragraph.
