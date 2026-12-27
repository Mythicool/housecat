# The Depot: handoff of the lead, 26 December 2026, 21:50

**Goal.** The user, word for word: "Design a new level area for the cat to play in and populate it with a fun, interactive, environment." Then: "do each task in a new session". Chosen for them: a parcel depot at night, the place where all boxes come from. `IDEA.md` the first idea, `PLAN.md` the plan, `CONTRACTS.md` what the parts promise each other, `COMMON.md` the rules, `CHEATS.md` a dictionary of the old code, `briefs/` one brief for each task.

**State, 27 December, 07:02. Codex takes over, the user said so. All Claude sessions of the Depot were told to stop, and none of them goes on.** The part "Next 3 steps", the gates and the sessions below are history.
- **Committed**: D0a (frame, label rules, pulse, voice, the box at the front door, the van home) and D0b (hall, light, cartons, steel). How to use them: STATE in `briefs/D0a.md` and `briefs/D0b.md`.
- **Tests, from the last reports of D0a and D0b** (HP):
  - Green: `t_depot_rules` (49 checks), `t_depot_ways` part `in` with the hall, `t_depot_hall` parts `light` and `walk`. `frame out carry house quit` were green only on versions before the hall.
  - Red at the last run, test changed since and not played again: `many` ("seven visits", 10 counted, probably because other parts ran before it in the same game), `cancel` (after `out`), `carton` (12 of 13, rounding of 1.6 kg), `off` (exposure 4.77 before, 6.88 after, probably measured too early: check that the house really gets its exposure back).
  - Never played: `t_boot` with `res://depot.tscn`, a full check of all scripts, `cost` (draws and speed), a film of the arrival in the finished hall.
- **Known faults**: the arrival box hangs in the air at z 16 until a belt is there. The wall of the box hid the cat when the lid opened, `STEEP` 0.60 should cure it and was not looked at. The shadow of the sitting cat is coarse and a little beside it. The sky behind the van is flat orange. The sounds `depot_*` do not exist.
- **Not built by Claude**: D1 to D10. The files in `game/src/depot/{belts,labels,movers,parts}/`, `wear.gd`, `label_paper.gdshader` and `mover_glow.gdshader` appeared on 27 December and are not from these sessions.
- Some `.uid` files of the Depot are not committed yet.

## Next 3 steps
1. `bash tools/depot/gate.sh show` says which tasks may begin. For each one start **one new session** in this folder with the prompt below, at most four at once. D0a and D0b come first and work side by side. Write its id down: `bash tools/depot/gate.sh session D1 local_...`.
2. When a task is done: read STATE of its brief, look at two or three of its pictures in `shots/depot/`, `guard.sh`. Judge like somebody who paid for the game: is it real, is it funny, would you press the key again? Faults go to its session, at most five, numbered.
3. After D10: play `build/Housecat-Depot/Housecat.exe` once, report to the user, ask the open question.

**Prompt for a session**: "You build task D1 of the Depot, a new level for the cat in Housecat. First run `bash tools/depot/gate.sh begin D1` in Git Bash. If it says that it waits, end your turn, somebody writes to you. If it may begin, read `docs/depot/COMMON.md` and do what `docs/depot/briefs/D1.md` says. At the end run `bash tools/depot/gate.sh done D1` and send the message that it names to the next sessions."

## What to know
- **Limits**: the five-hour window was at 79 percent at 21:46 and renews at 01:00. A session that the limit has stopped needs a message after that: "Go on from STATE in your brief." The four sessions of the Under share the window.
- **Memory**: an open session holds 0.4 to 0.7 GB here (its helper programs), and only 4 GB were left at 21:41. Two new sessions at 21:46 made Windows enlarge its page file by 4.6 GB, and drive C: fell from 7.0 to 1.5 GB. So look first (`df -h /c`, `python tools/room.py`), start one session after the other, and none below 4 GB on C:. Tests run on the HP, at most three games at once for everybody.
- **Remote Control**: the app may start new sessions only in a turn that the user has begun. Else: cards (`start_session` with own_initiative), or a message to a session that exists.
- Codex has 98 percent of its week left (21:30): use it to read, review and write tests. It does not build.
- The Under belongs to other sessions. Never touch `game/src/under/`, `docs/under/`, `tools/under/`.

## Decisions
- New files only, own program (`res://depot.tscn`, name "Housecat The Depot"), which also holds the Under. Nothing in the normal game changes until the user wants it.
- The hall lies west of the house around (-39, 0, 0): the running game has no body there between x -59.5 and -20.
- Labels are ammunition (toy maker), the scanner guesses by the pose and the great sort builds a cat of cartons (comedy), all numbers of the hall from the level designer.

## Open question for the user, at the end
May one line in `game/src/main.gd` name the new places, so that the normal game has them too?

## Known errors (exact text)
- `Dangerous rm operation detected in rm -f "$G/$2.run"`: the safety check of the app refuses scripts that remove files by variables. `gate.sh` writes a state word instead.
- `Not started: The user is working over Remote Control, and this turn didn't begin with a message from them`: see above.

## Left out for lack of allowance
- `docs/depot/plans/codex_base.md` (audit by Codex) was not read by the lead. D0a reads it. Where it contradicts `CONTRACTS.md`, D0a decides and corrects the contract.
- A plan by Gemini was stopped before it was finished, all decisions were made without it.
- The skill `elite-plan-parallel-build` should learn the gates without waiting programs (`tools/depot/gate.sh`) and the figures about memory. Then `publish-toolkit`.
