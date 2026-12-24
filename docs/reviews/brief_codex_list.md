# List of all old tests of Housecat

**Goal:** write the one file `tools/desk_all.txt`. It is the list of all tests that must stay green, played every hour by a script, two or three at a time.
**Form:** each line `<tag> <seconds> <game arguments>`, as `tools/side.sh` reads it. No comments, no empty lines. Tags begin with `a_` and are short, each only once. Example: `a_stunt1 240 --auto=t_stunt --only=flip,flop,pop`.
**Read:** every test in `game/tests/t_*.gd` (its header says how it is started and which modules it needs, its parts are in `PARTS` or in the function `go`), the parts "Proof" in `docs/LOG.md`, STATE and TEST in `docs/briefs/G*.md`, `docs/briefs/T*.md`, and `docs/reviews/round_two_tests.md`.
**Rules:**
- One line should last between 40 and 150 seconds on a busy computer: split long tests into several lines by `--only=`, join very short parts. The time limit in the line is about two and a half times of what you expect, at least 150, at most 420.
- Load only what a part needs with `--mods=` when the header or the briefs show that it works this way. Robin needs `--mind`, the screen needs `--ui`.
- Leave out: all parts called `cost`, `speed`, `film`, `try`, `show` and other films, everything that needs `QUIET=1`, `t_check`, `t_live`, `t_shot`, `t_demo`, benches and tests that only make pictures, and what is known to be red from before (`t_motion`: trot, run, stairs).
- Leave out tests of packages that are being built now: `t_hours`, `t_visitor`, `t_gadgets`, `t_social`.
- Order: first what breaks most often when others change things (`t_boot`, `t_goat`, `t_stunt`, `t_props`, `t_use`, `t_toys`, `t_toys2`, `t_bite`, `t_charms`, `t_secrets`, `t_run`, `t_slapstick`, `t_mind`, `t_first`, `t_chaos --only=pairs` in pieces with `--first=`), then the rest. At most 45 lines.
**Do not** run anything, change other files, commit, or make branches. Others work in this folder.
**Reply:** the number of lines, the time that you expect for all of them with three at a time, and which tests you were unsure about. Under 12 lines.
