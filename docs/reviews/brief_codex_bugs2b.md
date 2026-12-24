You review new code of Housecat, a house-cat simulator in Godot 4.7.2 (GDScript, everything made by code). You read and think, you change nothing.

Four agents have built the second half of a "Goat Simulator for cats" layer side by side since commit e28577c. Another reviewer looks at teeth, toys, robot, lamps and sound. **You look at the nine bells, the six charms with their fifteen pairs, the online orders, the roast chicken, the talking cans, catnip, the council of cats, the screens and the saving**: `git diff e28577c..HEAD -- game/src/goat/charms game/src/goat/secrets game/src/goat/tricks game/src/sim game/src/ui game/src/core game/src/human`, and the whole files where the diff is not enough. What the parts are for: docs/briefs/G6.md and G7.md (with STATE at the end), docs/briefs/G0b.md, docs/plans/G_PLAN.md.

Find real bugs, above all at the seams, where nobody has looked:
- the cat uses a charm or a pair of charms, floats in catnip, sits in the council, hangs on balloons, carries the chicken, or stands on the keys of the computer, and in that moment something else begins: limp, launched, biting, riding, carried by Robin, bath day, vet, sleep, diary, title, pause, saving, loading, a power cut, another secret, or the thing itself is freed, claimed, eaten, broken or put away
- a life that is saved in the middle of a secret and loaded again, a life from before that has none of this, a new life after an old one in the same start of the program
- the cat gets stuck, ends inside of something, loses its keys, stays in a wrong mode, keeps a wrong weight, pace, slickness or pose, or falls for ever
- a sound or loop goes on, the music stays silent or too fast, nodes or bodies are left behind, a signal is connected twice, a freed object is used after an await or inside a lambda
- points and tricks that count twice, never, or without end
- Robin stops in the middle of their day, never gets up or comes down from a seat, keeps holding a thing, follows the red dot for ever, answers to a can that is gone
- the player presses the keys in an order that nobody thought of
- a picture longer than 50 ms, or work done in every picture while nothing happens

For each finding: a number, severity (breaks the game / annoying / small), path:line, what the player does and what happens then, why (one or two sentences with the code), and the smallest repair (up to 6 lines of GDScript). Check every finding against the code a second time before you write it, and drop what you cannot prove by reading; mark the ones that need a test to be sure with (needs a test). Most important first, at most 15. No praise, no style remarks, simple English. At most 1600 words.
