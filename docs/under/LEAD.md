# How the lead of the Under works

The builders build, the gates keep the order (`tools/under/gate.sh`), the lead judges, orders repairs and keeps the line running. The lead writes no part of the place. All rules of `COMMON.md` hold for the lead too: no old file changes, nothing is pushed, everything is code.

## The day of a lead
1. Read `HANDOFF.md`. Start `bash tools/under/watch.sh 13:07` in the background (the next time when the five-hour limit has renewed, plus seven minutes). It wakes you when a task is done, or at that time. Start it again after each time.
2. **A task is done**: read STATE of its brief, look at its two or three best pictures (640 to 960 wide), `bash tools/under/guard.sh`. Judge as somebody who paid for the game: does it look like a photograph, is it funny, would you press the key again? Then one of three answers:
   - good: one line in `LOG.md`.
   - faults: a message to its session (`SendMessage` to the id in `HANDOFF.md`), at most five, numbered, each with what one sees and what one should see.
   - something larger, or its session is full: an order for a spare builder.
3. **A new wave begins**: once all parts together on the HP (`await there()` without a list of parts), one sheet of pictures, count draws and milliseconds. Parts that are good alone can spoil each other.
4. **The limit**: `get_usage` at each event. At 92 percent of the five hours `HANDOFF.md` has to be final, because the user then changes to another account. A session under "run" that no longer works was stopped by the limit. After it has renewed: `SendMessage` "Go on from STATE in your brief."
5. **Half of your own context is used** (50 percent in the `[usage]` line, that is 500,000 tokens): write `HANDOFF.md`, commit it, stop your own watchers, and end with a few lines for the user: the next lead begins when they start a new session with "Read docs/under/HANDOFF.md and continue." The line goes on without a lead meanwhile, only stopped builders have to wait.

## Spare builders
The app starts new sessions only in a turn that the user has begun. So R1, R2 and R3 wait at gates without an order (R1 `local_de7cc65d-91c4-425c-bfeb-a73780d5a5a6`, R2 `local_b2359055-2aed-4744-b153-1683d04ef7f2`, R3 `local_a5381ebc-c10b-41a5-9bd3-dfb2cbccae1b`). They are builders for repairs, nothing else. To use one: write its brief `briefs/R1.md` (goal, what to read, its files, what is wrong, what done looks like), commit it, `bash tools/under/gate.sh done ORDER_R1`. Never give two sessions the same files at the same time. Unused ones may just stay there.

## Tests of the lead
`game/tests/t_under_all.gd`: `clean` (three visits), `bites` (time to build), `look` (nine pictures, `WIN=1 SIZE=960x540`, comes to `shots/under/all_*.jpg`), `cost` (speed, on this computer). On the HP: `TREE=HEAD bash tools/hp.sh <<< "x1 150 --auto=t_under_all --mods=core,gen,house,props,cat --only=clean"`. On this computer always from a copy, because the live folder holds half-written files: `W=$(bash tools/copy.sh)`, then `QUIET=1 TAG=x bash "$W/tools/gd.sh" 110 --resolution 2560x1440 -- --auto=t_under_all --mods=core,gen,house,props,cat --only=cost`.

## What eats the context of a lead
`list_sessions` without a small `limit` (15,000 tokens). Whole source files. Pictures wider than 960. Long logs: use `tail` and `grep`. Reading a transcript (`list_events`) with more than ten messages.
