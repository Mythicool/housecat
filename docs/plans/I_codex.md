The next round should make **yesterday cause tomorrow**. Eight more isolated attractions would deepen the problem.

Two corrections to the diagnosis: [HouseMemory](<F:/CLAUDE PROJECTS/housecat/game/src/goat/social/house_memory.gd>) already changes tomorrow’s furniture, and [Gifts](<F:/CLAUDE PROJECTS/housecat/game/src/sim/gifts.gd>) adds permanent rewards. The garden already has hunting and contests. What is missing is continuity between these systems. Also, the latest [LOG](<F:/CLAUDE PROJECTS/housecat/docs/LOG.md>) reports 41–51 fps looking home from the garden; 60–93 is not yet a reliable whole-game baseline.

This assessment comes from reading, not a new playtest. No files changed.

**1. What the hours should feel like**

| Time | Today: likely experience | Target experience |
|---|---|---|
| First hour | Push the introductory mug, discover bouncing, roam, encounter several extraordinary things accidentally. Want another surprise. Tell a friend: “The toaster launches you.” | Follow three understandable chains across four rooms; discover 10–12 interactions; deliberately repeat one with a different result. “Robin glued down yesterday’s mug. I stole the whole argument.” |
| Third hour | Repeat favourite stunts, collect bells, chase records. Wishes provide direction, but many later systems remain obscure. “There’s loads here; I keep finding things.” | Reach Christmas with three visible household habits caused by your choices. Plan a theft using something learned earlier. “Robin guarded my escape route, so I made them catch two mugs first.” |
| Tenth hour | Mostly self-directed experimentation and completion. No evidence yet supports ten hours of sustained discovery. | Play a second December differently, combining known tools against different preparations. “My first Smokey ruled the house. This one barely moves, and everyone rearranges themselves around him.” |

These are targets, not promises that sixty jokes automatically supply ten good hours.

**2. The spine: “Seven sleeps until Christmas”**

One repeating structure:

**Notice something → try it → leave a consequence → discover what that consequence invites next.**

Start on December 18. Christmas morning is day eight, roughly three hours without accelerated naps. The calendar provides anticipation; it never demands completion. Sleeping through everything still produces a quiet Christmas.

Keep the first mug and box. Afterward, show **one invitation at a time**, through something physical:

- Robin tests the putty holding yesterday’s mug.
- Maple taps beside the photocopy you left.
- The printer briefly feeds a sheet while Robin works.
- A duck squeaks beyond the garden gate.

A nearby existing key hint explains the verb. Maximum eight words. No waypoint, quest list, automatic camera turn or repeated announcement. Ignored invitations expire after 90 seconds and return another day. Resting cats receive no interruption.

Selection uses availability, unseen outcomes and yesterday’s actions. A discovery counts when the player causes its outcome, not merely enters its room. After two successful uses, offer a variation involving another discovered system.

Use the existing systems this way:

| System | Job |
|---|---|
| Wishes | Keep the underlying counters and rewards. Surface one relevant wish; retain the others on the optional notes page. |
| Dares | Optional mastery after discovery. Stop presenting unproven or unavailable dares as directions. |
| Bells and charms | Optional exploration and alternative solutions. Never required for Christmas or a heist. |
| Deed | Keep daily ownership and four-minute staff comedy. Separately remember repeated preferences; do not make every rubbed object permanently forbidden. |
| HouseMemory | Continue its existing protections. Add at most **three lasting household habits**, visibly tied to actual behaviour. |
| Album and diary | Record discoveries and consequences together: “Yesterday: chicken. Today: Robin guards the sofa.” One sentence, one existing picture where available. |
| Pet camera | Preserve evidence and replay. Link specific incidents to later reactions; add no continuous recording requirement. |
| Christmas | Existing chimney visitor on the seventh evening; Christmas breakfast and the household’s chosen photograph on day eight. |

The three lasting habits are concrete: a favourite sleeping arrangement, Robin’s current chicken precaution, and whether Robin trusts the robot. They survive mornings and reloads. Their physical manifestations remain bounded and never block essential routes.

**End of a life:** Christmas closes the album’s chapter with the house visibly adapted to this Smokey. It is an ending, not death or a forced reset. Continue indefinitely, or use the existing New Life action to begin another December. Archive the previous chapter before resetting; preserve discovered controls and charm access so the second life offers different choices rather than repeated unlocking.

Remove the real-world-date dependency from the chimney visit. Merge competing discovery announcements into the single invitation selector. Keep points and records, but remove points as the measure of whether a life was worthwhile.

**3. Eight features, ranked**

Scores below are editorial estimates: **laugh potential, 1–5 ÷ implementation hours**. S = one two-hour package; M = one three-hour package; L = multiple packages. Estimates include focused verification, assuming the shared foundation exists.

All paths below are under `game/src/`. New filenames are explicitly marked.

1. **“That is MY robot.” — 5/2 = 2.5; S**

   **Beat:** 0–2 s: Robin points at the framed robot; it gives its sad beep. 2–4 s: Smokey rubs the robot. 4–6 s: Robin notices the ownership mark and slowly lowers their finger. 6–10 s: “YOUR ROBOT. MY MISTAKE.” Robin retrieves the incriminating sock themselves.

   **Twentieth time:** The player chooses when to intervene and what evidence to plant. Without rubbing, the existing reprimand proceeds. If Robin witnessed the original crime, ownership does not erase that knowledge.

   **Build:** Branch `social/blame.gd::_scene()` using `Deed.me.owns(&"robot")` and `Deed.taken`; retain its existing cleanup and robot movement. Record the intervention in the new story keeper.

   **Risk:** Interrupting a scene while it holds the robot. **Proof:** Real-key rub before, during and after the reprimand; witnessed crimes remain witnessed; interruption leaves no claims or stuck robot.

2. **“Maple versus office stationery.” — 4/2.5 = 1.6; M**

   **Beat:** 0–3 s: carry a printed Smokey to a window and drop it against the sill. 3–5 s: Maple notices. 5–8 s: Maple taps; the paper flutters but never blinks. 8–12 s: Maple looks behind it. The real Smokey can arrive beside the “other cat” and meow.

   **Twentieth time:** Different printed poses provoke different inspection; players choose placement, reveal timing or leaving Maple occupied while taking the next window. A blank sheet fails visibly.

   **Build:** New `rival/paper_rival.gd`; inspect existing `cat_copy` metadata and `CatCopy.full()`. Add a bounded inspection phase to `window_duel.gd`, using `WindowCat.knock()`, `c.look_to()` and existing sounds.

   **Risk:** Two systems commanding Maple. **Proof:** One Maple only; moving, eating or removing the sheet ends inspection; ordinary races and lawn handover still work.

3. **“Alex counts cats.” — 4/3 = 1.33; M**

   **Beat:** Following an existing spare-cat event: 0–2 s, Alex sees the first Smokey get up and wash. 2–4 s, the player walks past elsewhere. 4–6 s, Alex silently counts on two fingers. 6–10 s: “You said A CAT.” Robin looks away.

   **Twentieth time:** The player controls where the two cats are seen. Alex needs actual sight of both; merely spawning a spare does nothing. Later visits begin with an occasional cautious head count.

   **Build:** New `visitors/guest_counts.gd`, called from `Guest.tick()`. Listen to `NineLives.changed`, inspect `spares`, use existing caller gaze, hand and voice APIs.

   **Risk:** Fighting Alex’s tea/lap animation. **Proof:** Trigger beside and behind Alex, during tea, then leave mid-reaction; no duplicate rewards or stranded hands. Both cats visibly recover normally.

4. **“The expensive bed remains empty.” — 2/2 = 1.0; S; calm play**

   **Beat:** After sleeping at the same safe nest on two mornings: 0–4 s, Robin brings one cushion there. 4–7 s, pats it proudly. 7–10 s, Smokey chooses the empty delivery box beside it. Robin looks between them. Next morning, the cushion is inside that box.

   **Twentieth time:** The pleasure is arranging the household, not replaying the speech. Change favourite nests, reclaim a human seat or keep the box. Only one accommodation exists.

   **Build:** New `stories/favourite_nest.gd`; `Bus.cat_did`, `Plan.nests`, existing cushion props and `HumanMind.add_scene()`. Count sustained rest only while resting.

   **Risk:** Moving a cushion the player is using. **Proof:** Two mornings plus reload preserve the chosen arrangement; occupied or claimed cushions wait; a quiet full day produces no stunt invitations.

5. **“The robot wins its appeal.” — 3/3 = 1.0; M**

   **Beat:** 0–4 s: television shows the particular sock being planted. 4–6 s: Robin looks at Smokey. 6–8 s: looks at the robot. 8–12 s: “SORRY.” The robot gives one triumphant beep; Robin places the sock beside Smokey.

   **Twentieth time:** Now framing the robot includes managing witnesses and camera coverage. Blocking the television can still prevent the revelation through existing behaviour.

   **Build:** Extend `Blame` to retain a bounded incident identifier; carry it through `replay/film.gd` and `pet_cams.gd`; branch `FilmNight._evidence()` only for that matching incident. Existing generic evidence already works—this adds restitution and lasting trust.

   **Risk:** Confusing two identical socks. **Proof:** Two planted objects, one filmed: only the filmed accusation is reversed. Watched evidence cannot pay twice; reload preserves resolution.

6. **“Duck smugglers.” — 5/6 = 0.83; L; garden**

   **Beat:** 0–3 s: drop a duck outside; Maple approaches and sniffs. 3–5 s: picks it up with a squeak. 5–15 s: carries it along one of three existing safe snow routes, pausing to look back. Smokey can intercept, offer another duck, or arrive in the bowl. Dropping a second duck produces an agonising choice.

   **Twentieth time:** Route, interception and decoy placement change. Success means recovering it, trading it or deliberately gifting it. No compulsory chase.

   **Build:** New `duel/duck_thief.gd`; reuse `GardenRivals.make()`, `SecondCat.go()`, `GardenRivals.floor_at()` and prop claims. Suspend the local contest while its existing actor carries the duck.

   **Risk:** Ownership leaks and garden performance. **Proof:** Each route works through normal movement; pause/leave/reload returns exactly one duck; no stealing held props; no extra rival rig. Release only after the garden performance gate passes.

7. **“Send your photograph to the photograph.” — 4/6 = 0.67; L; show a friend**

   **Beat:** 0–3 s: bring a photocopy to Robin’s photo setup. 3–6 s: Robin props it where Smokey should sit: “FINE. THIS ONE STAYS.” 6–9 s: countdown beeps. At 10 s, the real Smokey jumps into the frame beside the paper substitute. Robin studies the result: “NOW there are TWO.”

   **Twentieth time:** The photograph is a composition toy: different copied poses, props and entrance timing. Sitting quietly beside the substitute also counts.

   **Build:** New `social/photo_double.gd`; extend `photograph.gd` around `set_up()` and `taken`. Use existing carried sheets, countdown, capture and six-frame wall display.

   **Risk:** An outcome readable only in subtitles. **Proof:** A wordless capture must show paper cat, real cat and Robin together; ordinary good/floor/absent photos remain valid. No forced player pose.

8. **“Tomorrow’s chicken.” — 5/9 = 0.56; L; heist**

   **Beat:** Example after yesterday’s sofa escape: 0–5 s, Robin places the dinner, then pointedly checks beneath the sofa. 5–10 s, the player positions a box or prepares two falling objects. 10–18 s, Robin catches them with both hands while Smokey takes dinner. 18–30 s, escape into the box—or abandon the plan and improvise.

   **Three supported approaches:** wait for Robin’s shower; occupy both hands; escape to a movable box instead of yesterday’s hiding place. Existing charms remain optional additional solutions.

   **Twentieth time:** Robin remembers the last successful *method*, visibly counters one part, and leaves at least two alternatives. No accumulating fortress and no guaranteed punishment.

   **Build:** Extend `secrets/chicken.gd` around `cook()`, `_run_off()` and `_win()`; new `secrets/chicken_rules.gd`. Observe actual shower, hand and hiding states. Save the successful method through the story keeper.

   **Risk:** Coincidental events being misclassified as planning. **Proof:** Complete each route through keys; repeat across three mornings; verify the observed preparation matches the saved method and cannot make the chicken unreachable.

**4. Five changes before new features**

1. **Fix Robin’s midnight reach.** `human/human.gd::teleport()` and `human_hands.gd`: rebase hand goals through the teleport transform; cancel obsolete unheld reaches. Preserve held objects. Reproduce coffee-to-bed, then prove `settled()` and lying complete.

2. **Make wall-hunt cleanup unconditional.** `ghosts/wall_hunt.gd::stop()`: release `greeble` face, pace, attention and lighting ownership even when `on` is already false. The reported leak’s full cause remains unproven; reproduce chaos seed 4 before accepting this repair.

3. **Remove the garden-corner visibility cliff.** `house/visible_rooms.gd::look()`: extend the existing exterior-opening traversal to side/corner views instead of falling back to every room. Preserve window lighting and secondary-camera visibility. Compare matched views at 1440p over three starts; require 60 fps before adding the duck chase.

4. **Stop advertising unproven dares.** `goat/tricks/dares.gd::fill()`: add a player-input proof allowlist, using newer evidence where available. Signal-only success is insufficient. Retain unproven definitions for testing; promote them individually.

5. **Cut the real-date surprise schedule.** `visitor/visitor_night.gd::due()`: replace `_today()` eligibility with the saved in-game Christmas evening. Preserve explicit test overrides and interrupted-visit retry.

**5. Four-agent packages**

One permanent owner per file, including tests. No agent edits another owner’s module to obtain a hook.

First finish the five repairs: A owns human fixes, dare gating and visitor scheduling; B owns ghost cleanup; C owns visibility; D verifies the first-hour baseline and photographic paths.

Then **A builds the shared foundation alone, one three-hour package**:

- New `goat/stories/boot.gd`, `story_book.gd`, `invitations.gd`.
- Own the registration in `goat/boot.gd` and schema in `sim/save.gd`; keep `Save.VERSION = 1`.
- Freeze three APIs: register an available invitation, record an outcome/method, read a saved habit.
- Persist stable IDs and bounded data, never nodes or instance IDs. Empty keeper data means a clean life.

After that, work side by side:

| Agent | Exclusive files | Ordered packages, each 2–3 hours |
|---|---|---|
| A: spine | Story foundation; `sim/{sim,wishes,wish_list,diary,save}.gd`; `ui/{hud,first_day,pages}.gd`; dares and visitor schedule | Invitation integration → lasting habits/calendar → Christmas closure → archive/second life |
| B: audiences | `social/blame.gd`; replay incident files; visitor guest/counting files; ghost repair | #1 → #3 → #5 |
| C: neighbours | Visibility; window-rival files; garden duel and duck files | #2 → #6 theft/routes → #6 recovery/interruptions |
| D: domestic plans | Favourite-nest adapter; photograph/double files; chicken/rules files | #4 → #7 setup → #7 payoff → #8 preparation → #8 routes → #8 adaptation |

Each owns separate `t_story_<owner>.gd` tests. Cross-module hooks are requested from the owner and supplied in that owner’s next package.

Acceptance is behavioural: real inputs, a visible payoff, a second solution, save/reload, interruption twice, and no leftover claims, drivers or camera overrides. New dormant features have processing disabled; wake through signals or existing invitation checks. Measure the integrated first hour with all modules enabled—isolated green tests cannot establish that the jokes actually meet.