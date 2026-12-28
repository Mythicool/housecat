# Housecat · The Under

The ticking under the living-room sofa comes from a hall of lost things. Look for a narrow line of warm light beneath the front edge, near the middle leg.

## Getting in and out

1. Start **Housecat.exe** in **Housecat-Under** and enter the house. The first start can take several minutes while Godot prepares the shaders and sounds.
2. Approach the front of the green sofa from the rug. Face the glow, hold **Ctrl** to crouch and keep moving forward with **W**. If the hall is still loading, the light will pulse and you’ll hear the clock.
3. You land on a velvet cushion. The brass and leather bellows are on your left. Jump onto the lid with **Space** to come back through the sofa. A small item held in your mouth travels with you.

## Places to try

| Where | What to do |
| --- | --- |
| The book tower | Cross the peg bridge, climb the spines and catch the moving metronome. Time your jump as the weight passes the middle. The fat pincushion on the last step throws you up to the crown. |
| The shelves | Nudge the marble down its tilted ruler. Race to the opposite pan of the brass scale before the marble lands. Watch for the sleeping cat. |
| The records | Spin the linked records and swat the needles. A jump from a fast rim can send you across the hall. |
| The dunes | Play the pipes, nap in a patch of sun or collect dust. Press **Q** when your nose is full. A sneeze scatters dust bunnies and moves nearby toys. |
| The roof | Jump from the crown and hold **F** to bite the red tassel. Swing until the keys ring. Steer in the vacuum column, swat flying objects, or crouch against the floor for shelter. |

Hold **V** to spot the glint of five small keepsakes. Look among the dunes, record labels, shelves, coins and books near the sleeper. **F** picks up or drops an item. Carry one back through the bellows and leave it on a rug or by Robin. Bring back all five to earn a new place to sleep. Things you knocked off the furniture upstairs can also turn up under the sofa, much bigger than you remember.

## Saved lives

The Windows build stores progress in `%APPDATA%\Godot\app_userdata\Housecat The Under`. On its first normal start, if there is no local life or recovery copy, it can copy a valid `life.json` and missing `settings.cfg` from the neighboring `Housecat` folder. The original stays there. Subsequent progress belongs to the copy. Editor runs and automated tests skip this import.

## Running from source

The standalone entry point is `game/under.tscn`. It uses the save folder of The Under, a folder of its own when it is started from source too, so its first start takes several minutes. The normal game uses `main.tscn`. The module hook for a future combined version is the `MODULES` list in `game/src/main.gd` (line 5), where adding `"under"` would load its boot step. The two versions are kept separate so the original game never has to rewrite a save with unfamiliar progress.

For a committed version, run `bash tools/under/guard.sh`, `bash tools/check.sh` and `bash tools/under/export.sh` in Git Bash. The export script reads **HEAD**. For working-copy builds, stage the complete `game/` tree including untracked source and UID files, omit `.godot/` and `override.cfg`, then change the project name and main scene only in that copy. Import, check all scripts and use the Windows export preset.

The integrated test is `--auto=t_under_tour --ui --mind`. Use `--only=cost` in a separate 2560 × 1440 run for timings. The return and interaction checks are `t_under_return` and `t_under_regression`. All three need the 3D renderer. Use disposable profile directories and the Dummy audio driver for automated runs.
