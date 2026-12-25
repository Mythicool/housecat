# Old tests on 0eb232f (^(a_toys3|a_bite|a_stunt|a_secret|a_charms|a_days|a_slap1|a_mind1|a_first1) ), 2026-12-24 20:17

## Results
```
first_toys3  303 s  RESULT ok, 66 passed, 0 failed  [exit error]
SCRIPT ERROR: Invalid access to property or key 'volume_db' on a base object of type 'Nil'.
ERROR: 5 resources still in use at exit (run with --verbose for details).
first_stunt  322 s  RESULT BAD, 42 passed, 1 failed  [exit 1]
  FAIL  a run goes on after a flop: 5.0 m/s, limp 5.0, then 1.6
first_bite  268 s  RESULT ok, 60 passed, 0 failed  [exit 0]
ERROR: Initializing already initialized RID
ERROR: Parameter "mem" is null.
ERROR: Parameter "m" is null.
ERROR: unimplemented base type encountered in renderer scene cull
ERROR: Parameter "body" is null.
ERROR: Cannot set a buffer on a Multimesh that is a different size from the Multimesh's existing buffer.
ERROR: 5 resources still in use at exit (run with --verbose for details).
first_charms  462 s    [exit 137]
  FAIL  it comes to rest
ERROR: Cannot set a buffer on a Multimesh that is a different size from the Multimesh's existing buffer.
first_secret  461 s    [exit 137]
ERROR: Lambda capture at index 0 was freed. Passed "null" instead.
  FAIL  second leaf: [4, 6]
ERROR: Cannot set a buffer on a Multimesh that is a different size from the Multimesh's existing buffer.
first_slap1  434 s    [exit 137]
  FAIL  on its belly at 1.5 m/s against the shins: []
first_first1  879 s    [exit 124]
ERROR: Cannot set a buffer on a Multimesh that is a different size from the Multimesh's existing buffer.
first_mind1  1103 s  RESULT BAD, 40 passed, 2 failed  [exit 1]
  FAIL  Robin sees the slow push
  FAIL  the thing fell, and Robin has lost: { &"notice": 1, &"photo": 1 }, height 0.47
ERROR: 5 resources still in use at exit (run with --verbose for details).
first_days  198 s  RESULT ok, 36 passed, 0 failed  [exit 0]
ERROR: 5 resources still in use at exit (run with --verbose for details).
```
## Codex on what is red
- **P3 — `game/tests/t_toys2.gd:206` — test fault:** headless audio leaves `player` null; the exception skips remaining assertions despite “RESULT ok.” Repair: skip `_hush`’s audio assertions when `DisplayServer.get_name() == "headless"`; test them with audio enabled.

- **P2 — `game/tests/t_stunt.gd:161` — test setup, guess:** only the gym gets a clear running lane; the house run encounters furniture. Speed preservation exists at `cat_leap.gd:333–334`. Repair: run this check in the gym or select a verified clear house lane; retain the threshold.

- **J1 — `game/tests/t_slapstick.gd:300` — test setup:** the recorded 1.5 m/s cannot start a belly slide, which requires over 3 m/s (`cat_ground.gd:101`). Repair: choose a clear approach and assert `v > CatGround.SLIDE_FROM` before pressing sneak.

- **G6 — `game/src/goat/charms/rubber_bones.gd:79` — game fault, guess:** propulsion expires, but rubber restitution remains 0.85 (`cat_flop.gd:111`), potentially preventing rest within 12 seconds. Candidate repair: `if _fast < 1.6: cat.rubber = 0.0`. The log lacks final velocity to prove this.

- **P3 / H1 — `game/tests/t_secrets.gd:792` — outdated test:** H1 added the sixth secret, `visitor`, at `secrets.gd:7`. Repair: `expect(n[1] == Secrets.ALL.size(), "second leaf: %s" % [n])`.

- **P3 / H4 — `game/tests/t_mind.gd:439` — test interference, guess; both failures:** H4’s catching hook can consume pushes before the legacy stare (`mind_acts.gd:183`). Repair: temporarily set `mind.takes_push = Callable()` around this isolated stare test, then restore it. The log does not prove interception occurred.

- **G7; original T07 — `game/src/props/grains.gd:192` — headless compatibility fault:** `MultiMesh.duplicate()` triggers the buffer-size error. Repair: rebuild through `_multi()` and copy instance transforms, colors and custom data instead of duplicating.

- **G5 — `game/src/cat/cat_grips.gd:61` — game fault:** freeing bitten bodies can leave collision-exception RIDs behind; enumeration produces null-body errors. Repair: remove both exceptions on `tree_exiting`, before the body disappears.

- **G7 — `game/src/goat/secrets/catnip.gd:159` — candidate game fault, guess:** the delayed lambda captures a destructible drawer. Repair: capture its instance ID and resolve it inside the callback. No backtrace proves this caused either capture warning.

- **ALL runner — `tools/gd.sh:10` — incomplete tests:** charms, secret, slap and first hit external time limits (137/124). Increase their wall-clock budgets; subsequent checks remain unknown. Shutdown thread/string errors do not establish separate gameplay faults.

- **Unassigned — `shots/gd_first_bite.log:3`, `shots/gd_first_days.log:47` — unresolved:** boot RID/mesh errors and repeated shutdown leaks lack sufficient attribution. No package owner or justified eight-line repair is proved.