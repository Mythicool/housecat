# Handoff: Housecat (main session)

A house-cat life simulator in Godot 4.7.2, everything made by code. The user went to bed on 2026-12-22 and said: keep going until told to stop, one new session per task, use Gemini or Codex for reviews when helpful. Rules are in `CLAUDE.md`, the game in `docs/DESIGN.md`, the parts in `docs/ARCHITECTURE.md`, the board in `docs/TASKS.md`, the diary in `docs/LOG.md`.

## Next 3 steps
1. When T01 (house shell), T02 (cat body) and T03 (cat control) are done: look at their pictures, run `tools/check.sh` and `t_boot`, commit the board.
2. Start T04 (cat motion), T05 (kitchen and living room), T06 (sound), then T07 to T13 in the order of the board. At most three agents at once, each with its own folders, same checkout, no worktrees (merging needs the user).
3. Export a Windows build as soon as the cat can walk through a furnished house, then ask Gemini (pictures) and Codex (code) for reviews and turn the answers into new tasks.

## Known errors
- `Workspace requires trust approval before starting a session.` New sessions in this folder fail with it since `git init` made the folder its own repository. Only the user can approve the folder (never edit the trust settings). Until then every task runs as a fresh background agent inside the main session. The task texts are in `docs/briefs/`.
- The sessions named "Housecat T01", "T02" and "T03" never started. Do not start them again, agents do that work.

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
