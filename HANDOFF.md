# Handoff: Housecat

## Goal, in the words of the user
"Make me a house-cat life simulator, where I play as a gray kitty and roam around a house causing problems and being a cat. it should be fun, and highly detailed and realistic. Everything should be in code, no assets. [...] continue to iterate, expand, and refine this project until told to stop. chunk work into smaller tasks and work in new sessions for every separate task. whenever you feel it would be most helpful have gemini or codex review the project"
On 2026-12-23 the user also said: "start a new session before starting T08".
It is a game in Godot 4.7.2. Rules: `CLAUDE.md`. The game: `docs/DESIGN.md`. The parts: `docs/ARCHITECTURE.md`. The board: `docs/TASKS.md`. The diary: `docs/LOG.md`.

On 2026-12-23 the user changed the Claude account in the middle of the work and said: "resume from where the project was interrupted and its various agents. you should add 2 more claude agents with specific tasks to go off and work on their own improvement projects". So agents may work side by side, each with a brief of its own.

## Where it stands (2026-12-24)
- The game is whole and can be played: house with seven rooms, the cat, all sound, 359 loose things, ten set pieces, Robin with a mind, needs, score, proven wishes, plans, diary, saving, title, menus, settings, senses of a cat (key V), three special events (bath day, vet, baking).
- **New since 2026-12-24: the nonsense layer, "Goat Simulator for cats".** The user: "continue to add features that are fun to play. somewhat like Goat Simulator but for cats. only claude agents for work, do you planning with the elite models for gemini and codex." The plan: `docs/plans/G_PLAN.md`. The packages: `docs/briefs/G1.md` to `G8.md`, each ends with its STATE. The board (`docs/TASKS.md`) says what is done.
- G0 (shared base: signals, keys, `cat.launch flop ride`, `src/goat/<part>/boot.gd`) is done, test `t_goat`.
- Not good yet, from before: Robin runs about 30 minutes late and skips `dishes` and `tree`, so the day part of `t_mind` fails. Before 9 in the morning little happens. Several days in a row were never played. The first start freezes for about 3 s. Guest and plumber are missing.

## Who works now
The main session "Goat Simulator for cats" and its four agents at a time (a workflow, scripts in `docs/plans/workflows/`). When you read this on another Claude account, they have ended: look at `git log`, `git status` and the STATE of each brief for what is half done.

## How to go on on another account
1. `git status --short` and `git log --oneline | head -30`. Files that are changed and not committed belong to an agent that was cut off. Run `bash tools/check.sh`. When it is clean, test them with the test of their package and commit. When it is not, repair them, do not throw them away.
2. Start the packages that are not `done` on the board. Round one: `docs/plans/workflows/round_one.js`, round two: `round_two.js` (Workflow tool with `scriptPath`, take finished packages out of the list `PACKAGES`). An agent that goes on with a package begins with the STATE of its brief.
3. Then G9: everything played together, speed, faults, Windows build.
4. Codex and Gemini only plan and review, Claude agents build. How they are called: `tools/ask_gemini.sh`, and `codex exec -s read-only -m gpt-6-astra` (see `docs/plans/G_brief.md`).

## Windows build (commit d1cefbd, before the nonsense layer)
`build/Housecat/Housecat.exe`, 107 MB, not in git. `bash tools/export.sh` builds it from the last commit, `bash tools/play_build.sh` plays it: 4 ok. Tests have no mind and no screen without `--mind` and `--ui`.

## Next 3 steps
1. Finish the packages G1 to G8, then G9.
2. T19: Robin on time (`t_mind`, day part), three days in a row with the number of nodes (4779 to 5015 in one night), one event before 9 in the morning.
3. T14 (Gemini looks at pictures and listens to sounds), then guest and plumber.
The user said on 2026-12-24: do not stop at 80 percent, go on until 100, and write a handover for the change of the Claude account at 92 percent of the weekly limit.

## Files
`docs/DESIGN.md` what the game is, `docs/ARCHITECTURE.md` how the parts fit, `docs/TASKS.md` the board, `docs/LOG.md` the diary with all lessons, `docs/briefs/` one brief for each task. Skill of this day: `resume-after-account-switch`, not yet on the toolkit page.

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

## Answers chosen for the user (all can be changed)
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

## Open questions for the user
None. Nothing waits for an answer.
