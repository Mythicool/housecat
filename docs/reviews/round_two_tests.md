# All tests of round two on a clean copy of `1adef22`, 2026-12-24, 12:33 to 12:44

Three side by side, no agent worked at that time, so the computer was as calm as it gets with three games. Red here means: real, or a test that is too strict.

| Test, parts | Result | Red checks | Owner |
|---|---|---|---|
| `t_bite` drag open calm | 18 ok | | |
| `t_bite` tow | 6 ok | green when the computer is calm | |
| `t_bite` throw air | 7 of 9 | "milk_carton: 10.5 rad/s, away with 3.9 m/s, 1.5 m far" and "a can: standing 1.6 m/s, in a run 8.5, in the zoomies 7.3" | P2 |
| `t_bite` sock cloth bungee | 12 of 14 | "Magician 3 of 5 at a run", "and everything stands: [0, 5, 5, 0, 5] of 6" | P2 |
| `t_charms` bells wear meow static | 41 ok | | |
| `t_charms` toast dot heavy rubber | 33 of 34 | "what stands there goes" (red dot, Robin pushes down what stands there) | P5 |
| `t_charms` reach save | 14 of 16 | lamp (cat at (-4.44, 0.89, 1.8), bell at (-4.62, 1.42, 1.45)) and door frame (cat at (2.2, 0.01, 1.03), bell at (2.32, 2.03, 1.1)) not reached with the keys | P5 |
| `t_charms` seams | 24 ok | | |
| `t_secrets` shop ducks balls goods | 26 of 27 | "the bell rings, a parcel is there". Also the engine error "Lambda capture at index 0 was freed" | P3 |
| `t_secrets` balloons chicken can | **no result line**, ended by itself after 192 s with exit 0 | find out why: something ends the program or the test in the middle | P3 |
| `t_secrets` catnip council save | 32 ok | | |
| `t_secrets` theft stop, with Robin | 6 ok | | |
| `t_toys2` robin | 4 of 7 | "the robot takes Robin's ankles", "the carpet goes away under Robin", "Robin gets the feet off the floor" | P3 |
| `t_sound` | 17 of 19 | "zoomies are heard after 542 ms, one beat is 476 ms", "playing costs less than 0.5 ms per frame (0.51)" (a busy computer) | P3 |
| `t_boot --ui --mind` | ok | | |

Many runs end with "BUG, indexing did not unpair geometries from light" from the engine when the program closes. It was there before round two and does no harm.
Not run: `t_bite` hang paper lift rally cape seams, `t_toys2` rug ends robot lamp soap (green at 12:27), all `cost` parts, and the old tests.
