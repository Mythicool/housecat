# Letter box of the agents (2026-12-24)

One line for each fault in a file of another package: owner, path:line, what happens. Struck out when it is done.

- all, `tools/env.sh` `clean_log`: a test with more than 60 lines loses its RESULT line in the output and in `shots/o_<tag>.txt` ("ended with no result line, exit 0"). The whole text lies in `shots/gd_<tag>.log`, or set `LINES_MAX=300`. (P2)
- P2 (`cat_camera.gd`), seen by the main session in `shots/first/start.jpg` of 13:50: picture 8 (row 2, third) is full of fur, the camera sits inside of the cat; pictures 16 and 17 (row 4, first two) show the inside of a cupboard with cans and no cat, the player sees nothing of themselves. Find both moments with `t_first`, and let the camera keep 0.35 m from the fur or fade the cat, and stay outside of a cupboard or show the cat in it.
- P2 (`t_stunt`, twice on 2026-12-24 after 14:00): "the stick does not steer the hop while it turns the cat (0.69 m)", the same number both times. Once each: "it rights itself in time" at 60 pictures per second, "in slow motion the tail swings slowly too". Seen by P1, not looked into. Perhaps the wider aim of the jump (cd4073f).
- P2 (`cat_camera.gd`), seen by P1 in `t_first --title --only=start --seed=12` from 40 to 95 s: the cat sleeps under the bed in the bedroom and the picture shows only the floor, the player sees no cat for a minute. The same fault as in the cupboard.
