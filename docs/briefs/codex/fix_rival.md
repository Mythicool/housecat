# Goal
Repair the faults that a review has confirmed. They stand in `docs/reviews/I0_review.md`: **every number of the section "Maple and the choir"**, and from the section "Between the parts" only those whose file is one of these: `duel_cue.gd`, `garden_duel.gd`, `open_can.gd`, `porch_door.gd`, `rival_body.gd`, `ear_pillow.gd`.

# Read first
`docs/reviews/I0_review.md` (each fault: how a player meets it, a proposal, the lines that prove it), `docs/GOAT.md`, then the code. Line numbers may have moved a little. When a proposal is called wrong in its own "Why", or when you see a better small one, use that and say so.

# You may change only
`game/src/goat/rival/*.gd`, `game/src/goat/duel/duel_cue.gd`, `game/src/goat/duel/garden_duel.gd`, `game/src/goat/hours/open_can.gd`, `game/src/goat/porch/porch_door.gd`, `game/tests/t_rival.gd`.
Other people work in the same folder at this moment. Do not touch, format or restore any other file, use no git command that changes something.

# How
- The smallest change that removes the fault. No new feature, no refactoring, no renamed public name, no new file except when a fix needs one.
- Typed GDScript, tabs, the style of the file. A comment says why, in one plain sentence. No dead code.
- Shared hooks go back to whoever had them: hands, looks, pace, lamps, papers. Freed objects are checked with is_instance_valid. Nothing may run in _process while nothing of it happens.
- For every fault that can be shown in under 30 lines: one check in the test named above, all of them in one new part called `review` (see how the other parts of that file are written and listed in its head). The test helpers are in `game/tests/bench.gd` and `cat_bench.gd`.
- Two numbers that describe the same fault are repaired once.
- Do not start the game and no tests, others need the machine. Read your changes once more line by line instead: types, missing arguments, names that do not exist (engine names are in `.api/`).

# Reply
One line for each number: repaired how (file:line), or why not. Then what you are unsure about. Under 60 lines.
