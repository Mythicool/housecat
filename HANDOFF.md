# Handoff: Housecat (written 2026-12-24, 09:05)

## Goal
In the words of the user: "Make me a house-cat life simulator, where I play as a gray kitty and roam around a house causing problems and being a cat. it should be fun, and highly detailed and realistic. Everything should be in code, no assets. I am going to bed, you should continue to iterate, expand, and refine this project until told to stop. chunk work into smaller tasks and work in new sessions for every separate task. whenever you feel it would be most helpful have gemini or codex review the project"
Newest wish (2026-12-24): "OK great, continue to add features that are fun to play. somewhat like Goat Simulator but for cats. only claude agents for work, do you planning with the elite models for gemini and codex."
What that means: a Godot 4.7.2 game for Windows. The house stays real, and the cat stops being reasonable. Rules: `CLAUDE.md`.

## What the user said (keep to it)
- "you are a master orchestrator and pllaner as well". The main session plans, starts agents, checks and joins their work.
- "dont stop burn till 100, but write a handoff for me to switch claude accounts ay 92%". So nobody stops at 80 percent, the work goes on until the limit ends it. And: "handoff for second account should be at 92% of the 5hr limit not the weekly". So at 92 percent of the five-hour limit this file is made final, and the user goes on with the second account.
- "start a new session before starting T08" (2026-12-23) and "resume from where the project was interrupted and its various agents. you should add 2 more claude agents with specific tasks to go off and work on their own improvement projects". So several agents may work side by side, each with a brief of its own.
- "Everything should be in code, no assets", said twice: no image, sound, model or font file in the project.
- No questions were put to the user. These answers were chosen for them, and all can be changed:

| Question | Answer in use |
|---|---|
| Where it runs | Windows game on this PC, started by a double-click |
| View | Low camera behind the cat, a key for the cat's own eyes |
| Look | Described in words in `docs/DESIGN.md`. The user wants no pictures in the project at all, not even as references |
| House | One floor, seven rooms, snowy December with a fir tree |
| Who lives there | One human, Robin, works from home. Speech is babble, subtitles show what a cat understands |
| Goals | Free roaming with daily wishes and big plans. Nobody dies, no fail screen |
| Length of a day | 24 minutes, naps make time fly |
| "No assets" | Said twice by the user: everything is code, no image, sound, model or font file anywhere in the project. Results made by the code may be kept on disk |

## Decisions of the nonsense layer
The plan is `docs/plans/G_PLAN.md`. It joins four plans (Codex GPT-6-Astra, Gemini 4 Neon, Gemini 4 Carbon, Claude) that lie beside it. The important ones:
- One real body for the limp cat, no chain of joints: joints explode, and the fur follows the bones.
- Turning over in the air is only drawn, so exact jumps stay exact.
- A bad landing is a trick of its own. Nothing is ever punished, nobody is hurt.
- Every package owns its files. Packages talk through `Bus` signals and `cat.launch flop ride`.

## Current state
- The game before the nonsense is whole and can be played: seven rooms, the cat, all sound, 359 loose things, ten set pieces, Robin with a mind, wishes, plans, diary, saving, menus, three special events.
- **Round one of the nonsense layer is built and committed** (G0 to G4, 2026-12-24, 05:57 to 08:58): the cat turns over in the air, goes limp, bounces, kicks off walls, slides. Robin slips, is climbed and steered, applauds, chases. Runs of tricks on a strip of paper, slow motion, records, dares. Toaster, cucumber, office chair, box and basket sled, salad bowl. Each package passed its own test. What the agents call weak or open: `docs/reviews/round_one_reports.md`.
- **Not joined yet.** Two agents work since 08:41 and 09:03 in the session `0ec81fba-aee3-4fb4-b537-b0f55a1583d7`, script `docs/plans/workflows/join_one.js`: G0b builds the hooks for round two (`docs/briefs/G0b.md`, eight commits at 08:55), J1 repairs the ten bugs that Codex found (`docs/reviews/round_one_codex.md`) and the weak points, and runs the whole test set.
- Round two is planned to the end: Gemini's better ideas are in the briefs ("Sharper"), and Codex has checked them against the code (`docs/plans/G_check_codex.md`).
- Not good yet, from before: Robin runs about 30 minutes late and skips `dishes` and `tree`, so the day part of `t_mind` fails. Before 9 in the morning little happens. Several days in a row were never played. The first start freezes for about 3 s. Guest and plumber are missing.

Run and test (Git Bash, from the project folder):
```
bash tools/check.sh                                              # all scripts
TAG=x bash tools/gd.sh 90 --resolution 1280x720 -- --auto=t_boot   # the game starts with all modules
TAG=x bash tools/gd.sh 90 --resolution 1280x720 -- --auto=t_goat   # shared base of the nonsense
bash tools/export.sh && bash tools/play_build.sh                 # Windows build from the last commit
```
`build/Housecat/Housecat.exe` is from commit d1cefbd, before the nonsense layer. Tests have no mind and no screen without `--mind` and `--ui`.

## Next steps
1. **Is the session above still open and working?** Then leave its two agents alone. Closing that session, or changing the account, stops them.
2. When they were stopped: `git log --oneline | head -30` and `git status --short` show how far they came. Run `bash tools/check.sh`. Repair files that were cut off in the middle, do not throw them away. Commit.
3. Finish the join: Workflow tool, `scriptPath` `docs/plans/workflows/join_one.js`, `args` `{"only": "join"}` for J1, `{"only": "base"}` for G0b. Both begin with what is there. J1 is done when `check.sh`, `t_boot` (also with `--ui --mind`), `t_goat`, `t_stunt`, `t_slapstick`, `t_run`, `t_toys` and the old tests are ok, and somebody has looked at pictures of a long run.
4. Start round two with one call: `scriptPath` `docs/plans/workflows/round_two.js`, `args` `{"skipBase": true}` when G0b is done. G5 to G8 build side by side.
5. G9 (`docs/briefs/G9.md`): the first ten minutes, nothing breaks, speed and a new Windows build. Three packages.
6. Round three: `docs/briefs/G10.md` to `G14.md` (under the doors, three in the morning, the rival cat, nine lives, the deed to the house). Ideas in full: `docs/plans/G_round3_gemini.md`. Let Codex check these briefs against the code first, as it did for round two.
7. Then T14 (Gemini looks at pictures and sounds), guest and plumber.
The board `docs/TASKS.md` says what is done. Each brief ends with STATE.

## Files
`docs/DESIGN.md` what the game is. `docs/ARCHITECTURE.md` how the parts fit. `docs/TASKS.md` the board. `docs/LOG.md` the diary with all lessons. `docs/briefs/` one brief for each task, `COMMON.md` the rules for every agent. `docs/plans/` the plans and the scripts that start the agents. `game/src/goat/` the nonsense layer. `game/tests/` one test for each part, `bench.gd` is their base.

## Assets
None, and none are wanted. Everything is made by code, so there is no `CREDITS.md`.

## Skills
Used: `session-handoff`, `codex-delegate` (rules for Codex), `workflow-authoring`. Made: `resume-after-account-switch` (2026-12-23), `elite-plan-parallel-build` (2026-12-24: plans from the top models, one shared base, then agents side by side). Both are not yet on the toolkit page (`publish-toolkit`).

## How to work here
- One test: `tools/gd.sh`. Many parts at once: `tools/side.sh`. Looking again and again: `tools/live.sh`. Speed is measured with nothing else running.
- After a change to Robin: `t_human_motion` in parts side by side, `FPS=240 bash tools/side.sh` with lines like `w1 70 --auto=t_human_motion --mods=core,gen --only=walk,sit`. Parts: walk styles square turn orders bed sit lie reach plays rest cost, and cat with `--mods=core,gen,cat`. Pictures: `--fixed-fps 60 --film=walk,sit,reach,plays,lie`, all real seats with `--film=seats --mods=core,gen,house,props,human`. They land in `shots/robin`.
- After a change to furniture, cat or things: `t_cat_house`, `t_props` (parts calm, fall, push, play, land), `t_use`, and `t_gym` in parts (`--only=`). `t_exit` tests a clean end of the program.
- Several sessions at once: tests take turns by themselves, speed tests run alone with `QUIET=1`, see `docs/briefs/COMMON.md`.
- D: has about 13 GB left, C: about 4 GB (the big file there is the history of Codex, leave it alone). Keep `shots/` small.

## Speed
At 2560 x 1440 with everything on, alone on the computer (T13): morning 78 pictures per second, evening kitchen 87, falling tree 69, two gifts at once 64 with one picture of 64 ms. Compare only with `QUIET=1`, old and new directly one after the other.

## Known errors
- A release build keeps its messages in a buffer. When it is killed, the log is empty. `tools/play_build.sh` switches that off with an `override.cfg` beside the program.
- Live bench: after a change of `shaders/human/shape.gdshaderinc` the old shape stays until `src/human/human_make.gd` is refreshed too.
- `Workspace requires trust approval before starting a session.` It stopped new sessions on 2026-12-22. On 2026-12-23 a new session started without it. If it comes back, only the user can approve the folder. Never edit the trust settings.
- Gemini answered `Individual quota reached` on 2026-12-23, twice. On 2026-12-24 it works again (65 percent of its week left in the morning).
- Codex: `gpt-6.2-astra` is refused with a ChatGPT account, `gpt-6-astra` works.
- `board: sync failed (non-generated conflict or network). Rebase aborted; nothing lost.` The agent board keeps new posts on this PC only.
- The dots at the edge of the sunlight on the floor come from the soft shadow of the sun. Better quality costs 2.8 ms in a window of 1280 x 720, so it stays.

## Open questions for the user
None. Nothing waits for an answer.
