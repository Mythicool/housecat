You take stock of unfinished work in Housecat, a house-cat simulator in Godot 4.7.2 (GDScript, everything made by code). You read and think, you change nothing.

Four Claude agents build the packages G5, G6, G7 and G8 at this moment in the same folder. A limit will cut them off soon, and other agents go on from the place where they stopped. They need to know what is done. The briefs are docs/briefs/G5.md to G8.md (numbered parts, each with a paragraph "Sharper"), the shared rules docs/plans/G_PLAN.md, the shared hooks STATE in docs/briefs/G0b.md.

Look at: `git log --stat e28577c..HEAD`, `git status --short`, `git diff` (work without a commit), the new files game/src/cat/cat_bite.gd, game/src/goat/toys, game/src/goat/charms, game/src/goat/secrets, game/src/audio, and the new tests game/tests/t_bite.gd, t_charms.gd, t_secrets.gd, t_toys2.gd as far as they exist. The newest results of tests lie in shots/gd_*.log and shots/o_*.txt.

Write for each package, in this form and in simple English:
## G5
- done: part number, what works, the file (only what you have seen in the code, and "tested" only when the log of a test says so)
- half done: part number, what exists, what is missing, file:line where to go on
- missing: part number and the points of "Sharper" that are not there
- open changes without a commit: file, whose work, does it look complete
- faults that you noticed while reading: path:line, one sentence, the smallest repair
- next three steps, in the order of the brief

At most 260 words for each package. No praise, no general remarks.
