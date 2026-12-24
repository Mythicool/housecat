# Handoff: Housecat (third account, 2026-12-24, 14:35, at 97 percent of its weekly limit)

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
- **Rounds one and two of the nonsense layer (G0 to G8) are built, repaired and tested.** All 15 findings of Codex in round two were real and are repaired, each with a check. Robin is on time (T19 done).
- **The whole was played (G9)** by four agents since 12:37 (session `228c7ddb-3a15-49b5-a1a2-0908a09d5287`, run `wf_fb8ec098-298`, script `docs/plans/workflows/play_all.js`). Their STATE stands at the end of `docs/briefs/G9.md`:
  - P1, first ten minutes: done, log and board written. Hints that fit the moment, Robin's first mug, open box in the hall, 30 dares, keys page, first bell as a wish.
  - P2, teeth and toys: done apart from the last tests. Every toy forgives a key that comes a little early or late.
  - P3, Robin, secrets, saving, days: done apart from the last run of `t_days`. New: Mum on the phone.
  - P5, bells, charms, chaos: all 27 states begun in the middle of each other are green. Log for the chaos part was still to come.
- **Round three has begun**: G11 "its own time and space" is being built since 14:10 (run `wf_6dadb9f5-bd3`, script `docs/plans/workflows/round_three.js`). First version committed: `08f4d08`. The briefs G10 to G14 are checked against the code by Codex: `docs/plans/G_check3_codex.md`.
- Not done: **P4, speed and build** (nothing was measured with `QUIET=1` since round one), film of every secret looked at by a second pair of eyes, several real minutes of play by a person.
- This account's **weekly** limit renews on Monday, 28 December, 06:00. The five-hour limit was only at 56 percent.
- Builds: `build/Housecat/Housecat.exe` (see `version.txt` beside it for its commit), `build/Housecat_prev` (`fa92c88`, tested, all green), `build/Housecat_round_one` (`e28577c`, without round two).
- While a person plays the finished game, all tests wait (`wait_person` in `tools/env.sh`, for up to 25 minutes).

Run and test (Git Bash, from the project folder):
```
bash tools/check.sh                                              # all scripts
TAG=x bash tools/gd.sh 90 --resolution 1280x720 -- --auto=t_boot   # the game starts with all modules
TAG=x bash tools/gd.sh 90 --resolution 1280x720 -- --auto=t_goat   # shared base of the nonsense
bash tools/export.sh && bash tools/play_build.sh                 # Windows build from the last commit
```
Tests have no mind and no screen without `--mind` and `--ui`.

## Next steps
1. **Look who is working.** `git log --oneline | head -20` and `git status --short`. When new commits come in or files change, agents are still at work: wait. Tests of agents that were cut off go on by themselves for up to 15 minutes, they end alone.
2. When nobody works any more: `bash tools/check.sh`. Files without a commit are half finished work. Repair them, do not throw them away.
3. **Finish what was cut off.** Look which packages have their entry in `docs/LOG.md` and their row in `docs/TASKS.md`. The others go on with the Workflow tool: P2, P3, P5 with `docs/plans/workflows/play_all.js`, `args` `{"only": ["P5"], "goon": true}`, G11 with `docs/plans/workflows/round_three.js`, `args` `{"only": ["G11"], "goon": true}`.
4. **Then P4 alone** (speed and build): `play_all.js`, `args` `{"only": ["P4"]}`.
5. The rest of round three, two at a time: `round_three.js`, `args` `{"only": ["G10", "G14"]}`, then G12 and G13. Codex says what to drop first when time is short (end of `G_check3_codex.md`).
6. Then T14 (Gemini looks at pictures and sounds), guest and plumber.
The board `docs/TASKS.md` says what is done. Each brief ends with STATE.

Test only in a clean copy while agents work, or their half written files make tests fail: `git archive <commit> game tools | tar -x -C <folder>`, import it once (`Godot --headless --path <folder>/game --import`), then a junction `<folder>/shots` to `shots` of the project, so that all tests share the three places.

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
- C: had only 0.6 GB free at 11:05 while five agents tested, and 7 GB at 11:40. Look at it (`df -h /c`) before many tests run at once.
- The HP mini cannot help with tests: 0.4 GB free on its disk (2026-12-24). Tests without a window (`--headless`) run, but not faster than real time.
- Tests wait up to 20 minutes for one of the three places when five agents and a whole test set run at once. Do not start the whole set while agents build.
- Four agents reading themselves in cost 20 percent of a five-hour limit at once, after that about 0.8 percent a minute.
- `t_motion`: trot, run and stairs were not ok before the nonsense layer either (knee 50 and 62 degrees, paw 17 mm).
- `board: sync failed (non-generated conflict or network). Rebase aborted; nothing lost.` The agent board keeps new posts on this PC only.
- The dots at the edge of the sunlight on the floor come from the soft shadow of the sun. Better quality costs 2.8 ms in a window of 1280 x 720, so it stays.

## Open questions for the user
None. Nothing waits for an answer.
