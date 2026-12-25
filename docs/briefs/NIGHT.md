# Night shift, 24 to 25 December 2026: orders for the lead session

The user sleeps. Nobody answers questions: decide, write it into `docs/LOG.md`, go on. Their words, newest first:
- 20:45: "im going to sleep. i am resetting the 5 hour window so you have more usage. **once you deploy it to the browser and get it running smoothly continue the development of the main game. enlist gemini and codex and yourself to get it done. start new sessions for each new task. your context has been getting too large**"
- 20:35: "ok **i don't want to change the current game, simply make a version of it that can be deplooyed and playable in the browser**"
- 19:35: "push this project to github and make it playable online"

This replaces older wishes where they differ: Codex and Gemini may now build too, not only plan and test. Everything else in `HANDOFF.md` and `CLAUDE.md` stays (all code, no asset files; no questions; 92 percent rule).

## You are the lead, and you stay small
- You plan, start sessions, check results, join, publish, push. You do not build large things yourself. Print few lines, read parts of files, let long things run in the background. When your context is at 45 percent, write `HANDOFF.md`, start a fresh lead session with this brief, and stop.
- **One new session for each task** (tool `mcp__ccd_session__start_session`, `initiation` "user_asked", `context` "fresh", `use_worktree` false, `wake_when_done` true, a short `name`), never a workflow with many agents inside of your own session. The brief of the task is a file in `docs/briefs/`, the prompt names it. At most four sessions at work at once, two of them testing: this PC has four cores.
- Codex: well described pieces go to `codex-delegate` (`write`, tier `workhorse`; `frontier` is GPT-6-Astra for plans and hard faults), in a copy or on files that nobody else touches, and a Claude session checks them. Gemini judges pictures and may write texts, names, lines for Robin, ideas (`tools/ask_gemini.sh`).
- The test desk (`tools/desk.sh`, `tools/desk_run.sh`) runs the tests. It lives in the old session `91083bab`; when nobody sits there (`shots/.desk/pid`), open it again in the background.

## 1. The browser version, first and alone
Folder `browser/` (a git worktree inside of the project, branch `browser`, not seen by `main`). Brief: `browser/docs/briefs/W1.md` with STATE, plan `docs/plans/W_codex.md`. Two agents of the old session (W1 picture, W2 page, sound, start, Chrome) still work, now in `browser/`. Do not begin their work a second time: look at `git -C browser log --oneline -15`, at STATE, and at the changed files. No commit and no change for 20 minutes: they were cut off, then start one session for the picture and one for everything around it.
1. As soon as it starts in Chrome and the cat can walk: **publish it** (skill `netlify-deploy`, then `netlify-badge-off`), under a name without personal data, for example `housecat-game`. The user has asked for it in plain words, so this needs no further yes. The page is public, the code stays private.
2. Open the public link in a real browser (built-in browser or headless Chrome), play with keys, read the console, measure: download, seconds until one can play, pictures per second, memory. Write the numbers into STATE and `docs/LOG.md`.
3. Repair what is not smooth, publish again, measure again. **Done** when: playable within 90 seconds on this PC, 30 pictures per second or more at 1280 x 720 without freezes longer than 0.2 s, sound, the mouse is caught, the life is saved, ten minutes of play by the bot without an error, and a look at five pictures (cat, living room, kitchen, evening, Robin) shows a game that one likes to look at.
4. Write the link into the first lines of `HANDOFF.md` and push both branches (`bash tools/push.sh`, for the other one `git push origin browser`).
What browsers cannot do is left out there. `game/` of `main` is never changed for the browser.

## 2. Then the main game goes on, a session for each task
In this order. `game/` on `main`, commits with the prefix of the package.
| Id | Task | Brief |
|---|---|---|
| J4 | join: the reports and open ends of H1 H2 H7 H8 H9 (their agents of the old session end by themselves this evening), `docs/reviews/open_faults.md`, the seven repairs in `docs/reviews/desk_first.md`, all old tests green, LOG and TASKS for H3 H4 G11 P2 P3 P5, a new Windows build | write it: `docs/briefs/J4.md` |
| P4 | speed of the main game, alone on the computer | `docs/briefs/G9.md` part G9c |
| H6 | the porch, deep snow, the snowball cat, the roof | `docs/briefs/H6.md` |
| H5 | visitors: the plumber, the guest who is no cat person | `docs/briefs/H5.md` |
| G10 | doors: under a shut door like a liquid | `docs/briefs/G10.md` |
| G14 G12 G13 | the deed to the house; the rival behind the glass; nine lives | their briefs |
| then | a new round: let Astra, Gemini and one Claude session each plan what would be most fun next (as in `docs/plans/H_brief.md`), join the plans, go on | |

A new Windows build after every joined round: `bash tools/export.sh && LIMIT=240 bash tools/play_build.sh` (the one before goes to `build/Housecat_prev`). The game that the user knew on 24 December is marked by the tag `windows-2026-12-24`.

## 3. In the morning
The user reads one message: the link first, then what is new to play, then what does not work yet. Under 15 lines, plain words. Keep `HANDOFF.md` ready for that at any time.
