# The Under: what would need a change in old code
- `game/src/cat/cat_motion_poses.gd`, pose `curl`: `"fl": [85, 60, -40], "fr": [-95, 18, -45]` instead of `[60, 55, -58]` and `[-51, 15, -49]`. It closes the gap in the skin at the belly of the sleeping cat and hides the elbow below it. Tried on the sleeper (T7), seen from twelve sides in `shots/under/sleeper_snooze.jpg`, not on the cat of the player.
- The same file, pose `loaf`: the chest lies about 1.8 cm deep in the floor and cuts the fur of the bib in a straight line. `hips` 84 to about 100 may be enough, not tried.
