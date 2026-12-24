You review new code of Housecat, a house-cat simulator in Godot 4.7.2 (GDScript, everything made by code). You read and think, you change nothing.

Four agents have built a "Goat Simulator for cats" layer side by side since commit 6539531. Look at `git diff 6539531..HEAD -- game/src` and at the whole files where the diff is not enough. A few files may still be changed without a commit: judge the version on disk. What the parts are for: docs/plans/G_PLAN.md and docs/briefs/G1.md to G4.md.

Find real bugs, above all at the seams between the four packages, where nobody has looked:
- the cat is limp, launched, riding (chair, sled, bowl, Robin's head), floating in slow motion, bouncing, and in that moment something else begins: carried by Robin, bath day, vet, sleep, diary, title, pause, saving, loading, another ride, the ridden thing is freed or put away
- the cat gets stuck, ends inside of something, loses its keys, stays in a wrong mode, stays invisible to Robin, or falls for ever
- Engine.time_scale is not 1 again, sounds or loops go on, nodes or bodies are left behind, a signal is connected twice, a freed object is used after an await
- points, runs, records, wishes that count twice, never, or with a wrong room; a saved life from before that does not open
- Robin stops in the middle of their day, never gets up, keeps holding a thing, walks into furniture after a fall
- the player presses the keys in an order that nobody thought of
- a frame longer than 50 ms, or work done in every frame while nothing happens

For each finding: a number, severity (breaks the game / annoying / small), path:line, what the player does and what happens then, why (one or two sentences with the code), and the smallest repair (up to 6 lines of GDScript). Check every finding against the code a second time before you write it, and drop what you cannot prove by reading; mark the ones that need a test to be sure with (needs a test). Most important first, at most 18. No praise, no style remarks, simple English. At most 1800 words.
