# Housecat idea workshop

These are proposals for Housecat (H), The Under (U) and The Depot (D). The scout starts another round immediately after each selection. The designer wakes on a handoff, drafts one idea, then challenges that draft on the next pass. Both can work at once. The local runner saves progress after each stage. It never builds or edits gameplay.

## Scout

1. The runner checks the queue and finishes the oldest open round first. It starts a fresh Codex session for each creative pass, with the shell disabled and the needed context supplied in the prompt.
2. Read the [board](README.md), the last two cuts and relevant design feedback. Check ideas against existing pitches, source and plans, particularly [home](../DESIGN.md), [the December plan](../plans/I_PLAN.md), [The Under](../under/README.md) and [The Depot](../depot/PLAN.md). Change the kind of fun each round. Test a twist on a previous near miss against fresh ideas. Avoid giving a new name to the same action and payoff.
3. Save nine original pitches in `rounds/NNNN/pitches.json` using [the first round's format](rounds/0001/pitches.json). Give each game three. Keep the pitch under 450 characters, with a physical action, meaningful choice and visible payoff. Use only shareable concept text. No code, user details, paths or links. Check it before sending.
4. The runner calls the signed-in Gemini Neon and Claude Opus clients. Each sees the same short context and pitches in a separate empty directory. A failed call leaves the round open. Retry only the missing vote, with increasing waits on errors. Never edit a reviewed pitch, hand-write a vote or substitute a reviewer.
5. Read both ballots. Only the intersection of both top fours with both scores at least 7 qualifies. Choose up to two genuinely different ideas from the eligible IDs. Recheck for duplicates in the game and plans. A weak round can send none. Write `cut.md` last, with a first line like `Send D1 H2`, `Send U1` or `Send none`. Give the designer each idea's hardest problem. Record cuts briefly and up to two experiments for the next scout. Distinguish planned systems from existing code. Verify with the queue command.

## Designer

1. Revisit the oldest draft first, then take the next inbox entry. Each entry is a round and pitch ID. The designer receives the pitch, both critiques, the scout's cut, selected control and source excerpts, and the prior draft if any. Only work on handed-off IDs. With an empty queue the designer waits for a selection without spending a model call.
2. Write `rounds/NNNN/ID.md` with the title as a level-one heading and `Stage: Draft` on line two. Give the opening 30 seconds at cat height, controls, feedback, choices, variations and a funny recovery. Pressure-test the first version against both critiques and actual source. Revise it before saving. Link reusable systems, separate new dependencies, and specify a cheap prototype and observable keep-or-cut test. Target under 500 words.
3. On a later pass, try to break the draft. Test the reasoning for an impatient player, blocked camera, missing audio, interrupted action and frame cost. Resolve the most important problem, say what changed and leave one lesson for future ideas. Change line two to `Stage: Ready` for a prototype proposal or `Stage: Parked` with a reason in the body. Keep unresolved drafts only if another pass could make progress. Never suggest a playtest took place without evidence.
4. Maintain [the board](README.md). Keep up to six favorites by combined vote, prioritizing ready briefs on a tie. Link the briefs and show the three newest rounds in the history table. Keep all older briefs and votes on disk.

## Controls

The two hourly Codex automations stay paused. The continuous pair runs as one local background process while this PC is awake and signed in. It uses the installed Codex, Gemini and Claude accounts. It can consume their allowances quickly. After a restart or sign-out, start it again from the project directory. Starting it twice checks for an existing process.

| Action | PowerShell command |
| --- | --- |
| Start or resume | `pwsh -NoProfile -File tools/ideas/start.ps1` |
| Check both workers | `node tools/ideas/loop.mjs status` |
| Stop after active calls return | `node tools/ideas/loop.mjs stop` |
| Inspect pending and completed briefs | `node tools/ideas/queue.mjs` |

The last 40 events are in [the run log](../../build/ideas-runner/status.json). While the loop is active leave the runner directory and round files in place. On errors the affected worker retries with increasing delays up to 30 minutes. New reviews pause below 192 MiB free on the Windows system drive or 128 MiB on the project drive.

Run `node --test tools/ideas/*.test.mjs` to check the loop and filters offline. The queue checks that votes still match each submitted batch and rejects ineligible handoffs. Rerunning the review command on a fully reviewed round uses both saved votes.
