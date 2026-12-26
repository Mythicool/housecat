# Round five: yesterday causes tomorrow (25 December 2026, 22:50)

Three plans lie beside this file: `I_codex.md` (GPT-6-Astra, read the code), `I_gemini.md` (Gemini 4 Neon, looked at the newest films, its text breaks off in feature 7), `I_claude.md`. All three say the same: **there are enough toys. What is missing is a December that leads through them, a house that shows what you did, and jokes that meet each other.** Gemini adds what hurts most: the picture hides the point of the jokes that a player does find.

## The idea in three sentences
A life begins on 17 December and is heading for Christmas, eight days or three hours of play. A calendar with 24 little doors shows by a drawing what could be done next, and each morning the house answers what happened yesterday. On Christmas morning lies under the tree what this Smokey has earned, and the next December begins with another rule.

## Decisions where the plans disagreed
| Question | Decision | Why |
|---|---|---|
| How long is a life? 7, 12 or 24 days | **Eight days, 17 to 24 December, the ninth is Christmas morning.** Then it goes on for ever, or a new December begins | Three hours is an evening or two. Twelve are five hours, half of all players would never see Christmas |
| How does one hear of the next joke? | **The calendar** (drawings, no words, open as many doors as you like) and **one bait each day** that happens by itself in a room (Codex: "invitation"). Ignored baits go away after 90 s | A drawing on paper is a thing of the house, not a list. Codex and Gemini both want exactly one voice at a time |
| What stays for good? | **At most three habits of the house**: where the cat sleeps, how Robin guards the chicken, whether Robin trusts the robot. Plus pictures on the wall. The protections that `HouseMemory` has stay as they are | Codex: no fortress. More than three nobody notices |
| Dares | Stay in the notes, are no longer offered on the screen before they are proven with real keys | Gemini and Codex |
| Points | Stay, but Christmas counts stars, not points | A calm cat must be able to have a good Christmas |
| Second life | Four coloured balls hang low on the tree on day one of the next December, a swat chooses the **house rule** (Gemini). Bells, charms, album stay | It is a thing that one hits, not a menu |
| Real date of the computer for the man in the chimney | **Gone.** He comes in the night of the 24th of the game | All of us |
| Which heist? | **Tomorrow's chicken** (Codex): it exists, Robin learns from the last trick. The suitcase (mine) after it | Two hours instead of nine |
| Which trouble for the garden? | **Duck smugglers** (Codex) after the garden is fast, then **the reindeer** (mine) | The ducks use cats and routes that exist |

## Packages
Every package has one owner, files of its own and a test of its own. Briefs: this file is the brief, the detail is in the plan that is named. Read `docs/briefs/COMMON.md`, `docs/ARCHITECTURE.md`, `docs/GOAT.md` (who to ask for what), then the code.

| Id | What | Owns | Needs |
|---|---|---|---|
| **I0a** | **The picture shows the new jokes.** `t_frame` gets acts for duel, choir, nine lives, mirror, staff, rubbing, snowball, garden contest. Then repair what it finds. Known: the second Smokey is outside of the picture, a post cuts the view, Robin is staff and the cat is cropped at the lower edge, no cat is to be seen behind the dark window while the choir sings, up to four papers at once. Rule: while a scene of others is on, the notes at the left slide away, one sticker, no hint | `cat_camera.gd`, `hud.gd`, `tests/t_frame.gd` | - |
| **I0b** | **The garden is fast.** 41 to 51 pictures per second when one looks home from the lawn. `visible_rooms.gd::look()` gives up at corners and draws every room (Codex, section 4 number 3). Aim: 60 at 2560 x 1440 everywhere, three starts, `QUIET=1` | `visible_rooms.gd`, garden shadows | the light repair of tonight |
| **I0c** | **Five small faults** (Codex, section 4): Robin's reach after a jump to bed at midnight, the wall hunt gives back everything also when it is off, dares only when proven, the man in the chimney by the date of the game, what the reviewers find | `human_hands.gd`, `wall_hunt.gd`, `dares.gd`, `visitor_night.gd` | - |
| **I1** | **The foundation, one agent alone.** `src/goat/stories/`: `story_book.gd` (what has been done, by whom it was seen, three habits, saved with ids only, `Save.VERSION` stays 1), the date (`Stories.date()`, 17 December is day 1), `invitations.gd` (one bait a day, at most eight words, expires after 90 s, never while the cat rests), and **the calendar** in the kitchen: 24 doors that a paw opens, a drawing behind each (`doodles.gd`, `Pen`), a treat, a gold star when it was done, Robin tapes torn doors shut in the evening. The ring on the wall calendar moves to today | `src/goat/stories`, one line each in `goat/boot.gd`, `save.gd` | I0c |
| **I2** | **Three meetings with an audience** (Codex 1, 3, 5): "That is MY robot", "Alex counts cats", "The robot wins its appeal" | `social/blame.gd`, `replay/film_night.gd`, `visitors/guest_counts.gd` | I1 |
| **I3** | **Maple against stationery** (Codex 2), then **duck smugglers** (Codex 6) | `rival/paper_rival.gd`, `window_duel.gd`, `duel/duck_thief.gd` | I1, ducks: I0b |
| **I4** | **The bed that stays empty** (Codex 4, the calm one), **the photograph of the photograph** (Codex 7), and **the Christmas card**: on the 23rd Robin lays three prints on the table, the one the cat sits on becomes the card, written to a picture file that the player can send to a friend | `stories/favourite_nest.gd`, `social/photo_double.gd`, `stories/card.gd` | I1 |
| **I5** | **Tomorrow's chicken** (Codex 8) | `secrets/chicken.gd`, `secrets/chicken_rules.gd` | I1 |
| **I6** | **Christmas morning and the next December.** One parcel under the tree for every eight stars, the six best films of this life on the television, a frame above the sofa for the kind of cat this was (angel, owner, ghost, menace, from what the book knows), a page in the album. Then go on, or a new December with a house rule from a ball on the tree: Robin trusts nobody, everything is slippery, three in the morning all day, forty kilograms | `src/goat/christmas` | I1, I2 to I5 as far as they are there |
| I7 | **Chain reactions** (Gemini 6): a thing that was moved by a thing that was moved by the cat. Three links in six seconds are a chain, the pet camera keeps it, a drawing with arrows hangs on the refrigerator | `toys/chain_relay.gd` | I1 |
| I8 | **The reindeer** in the garden (`I_claude.md`, 1) | `porch/reindeer.gd` | I0b |
| I9 | **Nobody goes anywhere**, the suitcase (`I_claude.md`, 2) | `src/goat/suitcase` | I1, I5 |
| I10 | **The concert at three** (Gemini 7) | `hours/concert.gd` | I0a |

Order: I0a, I0b and I0c side by side. I1 alone. Then I2 to I5 side by side. Then I6. I7 to I10 when there is room.

## The 24 doors
A door is done when the player has caused the point of it, not when something was touched. The builder of I1 checks every id in the code and changes what does not exist.
1 slow push while Robin looks. 2 surfing on the carpet. 3 the toaster throws the cat. 4 riding the robot. 5 limp from a high place. 6 Robin is steered from the shoulder. 7 the copy of the cat from below. 8 the paper bag. 9 a door is no wall (flowing under it). 10 the chicken is gone. 11 the video call belongs to the cat. 12 a bell is found. 13 the swivel chair. 14 the exercise ball. 15 the snowball cat. 16 Gerald loses his head. 17 the duel at the window. 18 a contest in the garden. 19 the choir. 20 what is rubbed belongs to the cat. 21 something in the walls. 22 two Smokeys. 23 Robin is staff. 24 the boots in the chimney.
The bait of a day comes from a door that has no star yet.

## What we do not do
More charms, more keys, money, a map, markers in the air, a list of tasks. Traps in the house that nobody can get round. Recording everything. A second person who lives here.

## Limits
As in `G_PLAN.md` and `H_PLAN.md`. New on top: every meeting works in both orders and may be broken off twice in its middle. A picture of it must be understood without its words.
