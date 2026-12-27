# The Depot: handoff of the lead, 26 December 2026, 21:50

**Goal.** The user, word for word: "Design a new level area for the cat to play in and populate it with a fun, interactive, environment." Then: "do each task in a new session". Chosen for them: a parcel depot at night, the place where all boxes come from. `IDEA.md` the first idea, `PLAN.md` the plan, `CONTRACTS.md` what the parts promise each other, `COMMON.md` the rules, `CHEATS.md` a dictionary of the old code, `briefs/` one brief for each task.

**State, 27 December, 06:10.** D0a: frame, rules, pulse and voice are committed (`await there()` works), it goes on with the sleeping house and the ways. D0b: cartons, steel and light are written, not committed yet, it was woken at 06:04. Their STATE says more. Nothing is playable yet, nothing was pushed, no old file is changed.
Sessions: D0a `local_1c0cf176-a32b-463b-a862-a7f801a55195` · D0b `local_e1fa1e09-4cfa-4790-8de1-8f13651f202a`. **D1 to D10 have no session yet**, the user has to begin the turn in which they are started.
**Two things hold everything up**: the week stood at 87 percent at 06:08 and renews on Monday, 28 December, 06:00 (the sessions of the Under share it), and drive C: had 0.4 GB free. Start no session below 4 GB on C:, and no game on this computer. The large things there belong to the user: `~/.codex` 17.5 GB (sessions 9.6, thread history 6.1, generated images 4.1).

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
