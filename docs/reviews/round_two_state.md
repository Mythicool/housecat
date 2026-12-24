# Stock of round two at 11:05 on 2026-12-24, taken by Codex

The agents worked on after it, so look at `git log --oneline` first. The four packages exist as first versions in all their parts. What is missing is proof, repair and polish.

## G5

- done: **1**, bite, dragging, throwing, door/drawer adapters, curtain rings, tree pulling and paper trails exist in `game/src/cat/cat_bite.gd`, `cat_grips.gd` and `game/src/goat/toys/paper_trail.gd`. Logs test dragging, opening, paper and Room service successfully. **2**, air batting, rally speed/pitch, aiming and Robin ducking exist in `cat_paw.gd`. **3**, fast cloth removal, slow destruction and resetting are tested in `shots/gd_g5a.log`; ordinary mouth/paw checks pass in `shots/o_g5p.txt`.
- half done: **1**, sock and curtain release still fail recorded checks; continue at `game/src/cat/cat_grips.gd:340` and `cat_bite.gd:128`. **2**, an earlier jump test hits only 8/20 targets; wider targeting is uncommitted. **3**, cape transfer failed in `gd_g5c.log`. **4**, bungee exists, but fixed-anchor and box checks failed; continue at `game/src/goat/toys/bungee.gd:114`.
- missing: **3 Sharper**, the 2.5-second cape limit: `_hold_age` increases but never ends the hold.
- open changes without a commit: G5’s `game/src/cat/cat_paw.gd` widens targeting; `game/tests/t_bite.gd` changes timing, lowers a hanging-height check and adds diagnostics. These need reruns. `t_bite.gd.uid` remains untracked.
- faults that you noticed while reading: `game/src/cat/cat_bite.gd:128` leaves an automatically hanging cat limp when already touching the floor; let `hangs` restore its bones there too.
- next three steps: **1**, repair sock/release and rerun towing; **2**, prove air hits and rally; **3**, repair cape timing/transfer, then revisit part 4’s bungee failures.

## G6

- done: **1**, nine named bells, proximity rings, delayed meow answers and collection exist in `game/src/goat/charms/lost_bells.gd`. **2**, unlock thresholds, visible pendants, tap/hold controls, clothes page and saving exist in `charms.gd`, `charm_pendants.gd` and `game/src/ui/pages.gd`. **3–8**, all six powers have implementations in `thunder.gd`, `static_fur.gd`, `toast.gd`, `red_dot.gd`, `heavy.gd` and `rubber_bones.gd`. All fifteen pair entries and their extra behaviour now exist in `charm_pairs.gd`.
- half done: **1**, the latest reach output passes television and bath, but fails lamp and hall door (`shots/o_g6r.txt`); continue at `game/tests/t_charms.gd:150` and `:199`. **3–8**, effects, cleanup and pair tests exist, but no completed passing full `t_charms` run was found.
- missing: **2 Sharper**, actual 0.15-second sound previews: `tell()` starts whole sounds. **1**, the lamp bell is attached to `FloorLamp`, rather than G8’s swinging ceiling shade.
- open changes without a commit: none from G6 at the final status read; the pairs, UI, warmup and expanded tests were committed as `1a7c06d`.
- faults that you noticed while reading: `game/src/goat/charms/toast.gd:134` awards increasing points each second; replace `11 + _told` with 12.
- next three steps: **1**, prove all nine bells reachable, correcting lamp placement; **2**, finish short previews and verify wearing/saving; **3**, run thunder, then the remaining powers, all pairs and interruption/cost checks in brief order.

## G7

- done: **1**, shop zones, unseen-first choices, delivery queue, password reaction and all seven goods exist in `game/src/goat/secrets/shop.gd`, `goods.gd` and `balloon_bunch.gd`. Shop/ducks/balls pass assertions in `shots/gd_g7f.log`; confetti, foam and trampoline pass in `shots/o_s2.txt`. **2–5**, chicken, twelve can commands, catnip and council have code in their corresponding files. Council feedback, crown, bows and the single points multiplier exist.
- half done: **1**, burst timing remains above budget: logs report 80–179 ms frames despite passing assertions. **2**, `shots/o_s3.txt` reports 13 failures covering access, carrying, fat, winning and save restoration; continue at `game/src/goat/secrets/chicken.gd:84`. **3–5**, tests exist, but no passing completed runs were found.
- missing: **4 Sharper**, no explicit hit-triggered stopping behaviour for floating “mines”; catnip applies general damping. **4**, no change to the existing music during the trip. **5**, Robin’s visit scene does not explicitly return them to bed.
- open changes without a commit: G7’s `game/src/goat/secrets/council.gd` centres the floating cat; `game/src/props/shapes_secrets.gd` adjusts chicken colour; `game/tests/t_secrets.gd` adds investigation code. These remain unfinished verification work.
- faults that you noticed while reading: `game/src/goat/secrets/talking_can.gd:332` adds 1.2 seconds to both required answer intervals; use `FIRST` and `NEXT` directly.
- next three steps: **1**, enforce burst frame limits; **2**, repair the chicken path and rerun it twice; **3**, verify cans, then catnip/council, saving and interruptions.

## G8

- done: **1**, sound recipes, name registration, run pitch/tempo, banking fill, airborne drums and moment silence exist in `game/src/audio/make_nonsense.gd`, `names.gd`, `run_sounds.gd` and `music.gd`. **2**, surfing, steering, moving collision, wet distance and ramp launching exist in `game/src/goat/toys/rug_surf.gd`. **3**, rage, warning flashes, sock spitting, meow pursuit and rodeo launch exist in `game/src/props/set/robot_vac.gd`. **4–5**, swinging shades with fixed lights, crooked lamps, soap rebounds and suds exist in `lamp_swing.gd`, `soap.gd` and spill mappings.
- half done: **1**, `shots/o_j1sound.txt` fails bank time, one missing name and music return timing. **2–5**, `game/tests/t_toys2.gd` covers them, but no completed passing run was found; continue at its `:60`, `:188`, `:296` and `:349`.
- missing: **4**, Robin repairs the lamp by reaching directly; the required chair-assisted repair is absent.
- open changes without a commit: G8’s `rug_surf.gd` rewrites fold updates; `soap.gd` changes detection/filling; `hall_details.gd` adjusts the runner; `robot_vac.gd` adds Robin’s escape scene; `t_toys2.gd` adds Robin checks. They need verification before committing.
- faults that you noticed while reading: `game/src/goat/toys/bungee.gd:83` requests unregistered `toy_mouse`; replace it with an existing sound. `game/src/props/set/robot_vac.gd:282` measures successive gaps, allowing three strokes over nearly four seconds; time from the first stroke.
- next three steps: **1**, clear sound failures and verify recorded playback; **2**, prove rug/ramp/collision behaviour and cost; **3**, prove robot interactions, then lamp and soap checks.