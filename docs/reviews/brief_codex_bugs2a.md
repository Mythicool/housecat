You review new code of Housecat, a house-cat simulator in Godot 4.7.2 (GDScript, everything made by code). You read and think, you change nothing.

Four agents have built the second half of a "Goat Simulator for cats" layer side by side since commit e28577c. Another reviewer looks at charms and secrets. **You look at teeth, claws, toys, robot, lamps, soap, carpets and sound**: `git diff e28577c..HEAD -- game/src/cat game/src/goat/toys game/src/props game/src/audio game/src/house game/src/human`, and the whole files where the diff is not enough. What the parts are for: docs/briefs/G5.md and G8.md (with STATE at the end), docs/briefs/G0b.md, docs/plans/G_PLAN.md.

Known already, do not write them again: the limp cat that the robot tows can be pressed under the floor (cat.gd `_stay_safe` rescues it).

Find real bugs, above all at the seams, where nobody has looked:
- the cat bites something, hangs on something, wears the cloth as a cape, rides carpet, lamp or robot, or is on the elastic line, and in that moment something else begins: limp, launched, carried by Robin, bath day, vet, sleep, diary, title, pause, saving, loading, a charm, catnip, council, another ride, or the thing itself is freed, claimed, broken or put away
- the cat gets stuck, ends inside of something, loses its keys, stays in a wrong mode, keeps a wrong weight, pace, slickness or pose, or falls for ever
- a sound or loop goes on, the music stays silent or too fast, nodes or bodies are left behind, a signal is connected twice, a freed object is used after an await or inside a lambda
- points and tricks that count twice, never, or without end
- Robin stops in the middle of their day, never gets up or comes down from a seat, keeps holding a thing, stays blind under the cloth
- the player presses the keys in an order that nobody thought of
- a picture longer than 50 ms, or work done in every picture while nothing happens

For each finding: a number, severity (breaks the game / annoying / small), path:line, what the player does and what happens then, why (one or two sentences with the code), and the smallest repair (up to 6 lines of GDScript). Check every finding against the code a second time before you write it, and drop what you cannot prove by reading; mark the ones that need a test to be sure with (needs a test). Most important first, at most 15. No praise, no style remarks, simple English. At most 1600 words.
