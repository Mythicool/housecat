# The nonsense layer: who to ask for what

Each folder registers boot steps; calls, interactions, keys and events start its effects. Others find nullable `me`/`now` references, child fields or named stage nodes; paths below are relative to `game/src/goat/`. `Bus.spells_end(why)` (`../core/bus.gd:1`) requests temporary cleanup, with exceptions listed below; it does not unload the parts.

## tricks: Scores runs, keeps records, sets dares and slows great moments
- Ask: `Tricks.me` (`tricks/tricks.gd:1`), null when absent. Send `Bus.trick.emit(id, words, points, pos)` to score a completed trick; `best_in(room)` reads its record.
- Ask: `me.run` (`tricks/run.gd:1`): `finish()` banks now; `clear()` discards now. `me.slow` (`tricks/slow.gd:1`): `stop()` restores normal time.
- Hear: `run.added(item, grew)`, `run.ended(bill)`, `Bus.run_banked(points, list, room)`; `innocent.done(points, seen)` (`tricks/innocent.gd:1`), `records.broken(room, points, before)` (`tricks/records.gd:1`), `dares.won(id, words)` (`tricks/dares.gd:1`).
- State: `me.run.is_on()`, `items`, `left`, `points()`; `me.innocent.is_time()`; `me.slow.on`; `me.today`.
- Ends: Calm paws bank the run after grace. Title clears it. Leaving `playing` stops slow motion; spells cleanup does not discard every run.
- Holds: Slow motion and audio playback speed; innocent washing uses the groom key.

## toys: Launchers, rides, slippery paws, cloth and elastic yarn
- Ask: Nullable `Toaster.now` (`toys/toaster.gd:1`): `push()` starts the timer; `pop()` fires. `Cucumber.now` (`toys/cucumber.gd:1`) watches ordinary cucumber props; surprise starts automatically.
- Ask: `SwivelChair.now` (`toys/swivel_chair.gd:1`): `mount(cat, push)` boards; `swat(at, impulse)` spins. `Sled.all` (`toys/sled.gd:1`) and `SaladBowl.all` (`toys/salad_bowl.gd:1`): `mount(cat)` boards.
- Ask: `RugSurf.all` (`toys/rug_surf.gd:1`): `surf(cat, v)` starts surfing; `smooth()` straightens folds. `LampSwing.all[room]` (`toys/lamp_swing.gd:1`): `push(v)` swings; `put_right()` repairs.
- Ask: Nullable `SoapSlide.now` (`toys/soap.gd:1`): `slick(seconds)` makes paws slippery; `dry()` restores them. Nullable `TableCloth.now` (`toys/cloth_trick.gd:1`): `lay()` resets; `to_head()` blinds Robin; `off_head()` releases Robin.
- Ask: `Bungee` (`toys/bungee.gd:1`): `can_tie(cat)` finds an anchor; `tie(cat, where)` creates the line; nullable `now.snap(why)` breaks it.
- Hear: `Bungee.ended(why)`; `Bus.trick`: `toaster` “Toaster”, `cucumber` “CUCUMBER”, `ride` “Office carousel”, `chair` “Swivel chair”, `sled`, `bowl` “Liquid”/“Rolled out”, `rug` “Carpet surfer…”/“Carpet ramp”, `lamp`, `soap`, `tablecloth` “Magician”, `lights_out` “Lights out”, `bungee`. Mischief: `tablecloth`.
- State: Toaster `left`; chair, sled, bowl and lamp `rider`; rug `riding`; soap `left`; cloth `state`; `Bungee.now` exists only while tied.
- Ends: Jump leaves rides; walls can eject riders. `World.cat.get_off(v, by)` (`../cat/cat.gd:1`) leaves externally. Spells cleanup dries paws, breaks yarn and removes cloth from Robin; title resets lamp and rug.
- Holds: Cat ride mode; cucumber appearance and attention; slippery movement; Robin’s `lights_out` scene. Yarn keeps its ball in the mouth.

## charms: Lost bells unlock six powers and combinations
- Ask: `Charms.me` (`charms/charms.gd:1`), null when absent; powers need a cat. `take_bell(id)` collects a bell; `unlocked()` lists powers; `wear(ids)` selects unlocked powers; `use()` activates the selection; `end_all(why)` stops effects.
- Ask: `me.all[id]` (`charms/charm.gd:1`): `use(options)` activates that power; `end(why)` releases its hooks. IDs: `thunder`, `static`, `toast`, `dot`, `heavy`, `rubber`.
- Hear: `Bus.secret_found` with `bell_…`; `Bus.charm_changed(id, on)`; `Bus.trick` kind `charm`, with effect-specific words; thunder also sends `Bus.cat_meowed` kind `thunder`.
- State: `me.worn`, `me.found`, `me.is_on()`; each `all[id].on`, `left`, `rest`.
- Ends: Duration, replacement, changing worn powers or `end_all(why)`; every spells cleanup calls it.
- Holds: `cat.look`, heavy `cat.weight` and `cat.pace_by`, toast `float_on`, static prop claims, camera kicks and Robin scenes.

## secrets: Orders, chicken, speakers, catnip, balloons, council and Mum
- Ask: `Secrets.me` (`secrets/secrets.gd:1`), null when absent. `Secrets.find(id, pos)` records discovery; `me.count()` reads discovery totals.
- Ask: Nullable `OrderShop.now` (`secrets/shop.gd:1`): `order(what, at)` queues goods; `arrive(at)` delivers the next parcel. `OrderGoods.now` (`secrets/goods.gd:1`): `unpack_here(what, at)` releases goods; `tidy()` removes surplus.
- Ask: Nullable `RoastChicken.now` (`secrets/chicken.gd:1`): `cook(where)` places dinner; `pull()` extracts it; `eaten()` removes the bird. Nullable `TalkingCan.now` (`secrets/talking_can.gd:1`): `can_of(prop)` finds a speaker; `hear(can)` starts a chain; `say(can, id)` speaks an order; `quiet()` stops effects.
- Ask: Nullable `Catnip.now` (`secrets/catnip.gd:1`): `begin()` starts weightlessness; `stop(early)` restores things. `OrderGoods.now.bunches` contain balloon groups (`secrets/balloon_bunch.gd:1`): `hang(cat)` lifts; `burst()` pops one; `end()` removes the group.
- Ask: Nullable `Council.now` (`secrets/council.gd:1`): `gifts()` checks offerings; `convene()` starts with five gifts. Nullable `MumCalls.now` (`secrets/mum.gd:1`): `ring(phone)` calls; `pick_up()` answers.
- Hear: `Bus.secret_found`; tricks `order` “Express delivery”, `confetti` “Surprise party”, `foam` “Into the foam”, `chicken` “Dinner for one”, `can` “It understood you”, `catnip` “You were there”, `council` “The council of cats”, `mum` conversation outcomes. Mischief: `order`, `chicken`.
- State: Shop `coming`, `parcels`; chicken `stage`, `held`; speakers `is_on()`; catnip `is_on()`, `things`; balloons `is_held()`; council `is_on()`, `crowned`; Mum `state`, `answers`.
- Ends: Dropping dinner ends its carry chase. Speakers, catnip, council and Mum hear spells cleanup. Council has no public stop; cleanup breaks the ceremony. Balloon release ends lifting.
- Holds: Prop claims; chicken pace; catnip appearance; balloon, catnip and council `float_on`; light moods and lamp darkness; Robin scenes; council scoring bonus.

## hours: Can sounds bend space; clocks summon three in the morning
- Ask: `Hours.me` (`hours/hours.gd:1`), null without this part’s cat and props. `me.can` (`hours/open_can.gd:1`): `opened(can, who)` offers travel; `takes(key)` checks eligibility; `go()` starts travel; `stop()` cancels.
- Ask: `me.three` (`hours/three.gd:1`): `start(reason)` starts false night; `stop(why)` restores the hour’s effects.
- Hear: `can.arrived(can, from)`; tricks `quantum` “Quantum appetite”, `gallop` “Herd of horses”.
- State: Can `left > 0` offers travel; `going >= 0` means travelling. Three `on`, `left`.
- Ends: Both hear every spells cleanup. False night also ends for bath, vet, guest, plumber and baking events.
- Holds: Can appearance, attention, visibility and camera yaw; false night light moods, clock faces, Robin’s clothes and clumsiness; Robin scenes.

## social: Robin catches things, remembers trouble, blames the robot and photographs
- Ask: `Social.me` (`social/social.gd:1`), null when absent. Feature references are null when their boot requirements fail.
- Ask: `TwoHands.me` (`social/two_hands.gd:1`): `takes(prop)` offers Robin a catch. `Blame.me` (`social/blame.gd:1`): `takes(finding)` offers robot blame. Both request Robin scenes.
- Ask: `Photograph.me` (`social/photograph.gd:1`): `set_up(at)` starts a ten-second photo countdown. `HouseMemory.me` (`social/house_memory.gd:1`): `clear()` removes yesterday’s countermeasures.
- Hear: `Photograph.taken(what)`; tricks `caught` “Helpful human”, `both_hands` “Both occupied”, `capacity` “Capacity exceeded”, `mind_changed` “Changed my mind”, `blame` “It was like that”, `photo`, `no` “No means yes”, `putty` “Unstuck”, `scarf` “Dressed for it”, `childproof`.
- State: Catcher `on`, `caught`, `missed`; blame `witnessed`, Robin’s scene ID; photograph `left`, `last`; memory `today`, `stands`, `things`.
- Ends: Scene interruption releases catches and robot blame. Photo countdown survives Robin leaving; a missing phone cancels it. Morning replaces countermeasures. No public folder-wide stop.
- Holds: Robin scenes, hands and gaze; robot movement during blame; fixed photo phone and separate camera; putty, scarf and drawer tape.

## gadgets: A blind bag, oversized bread, sticky labels and popping wrap
- Ask: `Gadgets.me` (`gadgets/gadgets.gd:1`), null when absent. Each feature’s `now` is null when skipped.
- Ask: `PaperBag.now` (`gadgets/paper_bag.gd:1`): `bring(at)` drops a bag; `wear()` starts the charge; `strip(v)` removes it; `tear(v)` bursts it.
- Ask: `Baguette.now` (`gadgets/baguette.gd:1`): `pack_in(bag)` packs bread; `falls_out(bag)` releases it. `Labels.now` (`gadgets/label.gd:1`): `stick(kind, host, on, side)` attaches; `pass_on(sticker, host)` transfers; `mine()` finds the cat’s label.
- Ask: `BubbleWrap.now` (`gadgets/bubble_wrap.gd:1`): `lay(at)` places a sheet; `pop(cell)` bursts one; `storm(at, radius)` bursts nearby bubbles; `take_away()` removes it.
- Hear: Tricks `bag` “Paper torpedo”, `baguette` “It does not fit”/“Shin high”, `label` “Not mine”, `fragile` “Handle with care”, `pop` “One more”, `pop_all` “All of them”. Mischief: `bag`.
- State: Bag `on`, `time`, `dents`, `ruff`; bread `bread.carried`, `swing`; labels `list`, `of(host)`; wrap `laid`, `bits`, `left()`.
- Ends: Use, flop, timeout, tearing or `strip(v)` ends the bag. Grooming removes labels; spells stop chasing and tongue trouble, but only bath/vet removes attached cat labels.
- Holds: Bag prop claim, `cat.driver`, pace and appearance; packed bread claim; labels pace and chase driver; Robin scenes.

## visitor: The chimney visitor works quietly and leaves presents
- Ask: `VisitorNight.now` (`visitor/visitor_night.gd:1`), null without cat, props, house or fireplace. `begin(from)` starts the night; `tug(hard)` pulls a boot; `bang(how, at)` adds disturbance; `go_away(why)` removes him.
- Hear: `beat` during the visit; tricks `boots` “Chimney service”/“Pop”, `cap` “Cap thief”/“One of your own”, `sack` “Passenger”/“Not a train”, `list` “All the names”, `shh` disturbance and gift words.
- State: `is_on()`, `stage`, `he`, `noise`, `alarm`, `searching`, `jokes.thief`; `he` is null when nobody is present.
- Ends: `go_away(why)`, morning, lateness, council or power cut. Pause and carried cleanup keep the visit; sleep during `sky` or `stuck` wakes the cat instead.
- Holds: Robin’s night/morning scenes, light mood and lamps, falling prop claims, cat attention and camera framing.

## replay: Pet cameras save films; great runs can play again
- Ask: `PetCams.me` (`replay/pet_cams.gd:1`), null when skipped. `record(seconds)` wakes recording; `keep_film(weight, at, words)` requests a saved moment; `reel()` orders films.
- Ask: `Album.me` (`replay/album.gd:1`): `add(image, words, day)` saves a photograph; `of_the_day(day)` finds one. `FilmNight.me` (`replay/film_night.gd:1`) requests its evening scene automatically.
- Ask: `OnceMore.me` (`replay/once_more.gd:1`), null when skipped. `play()` shows the offered clip; `stop()` returns control.
- Hear: `PetCams.kept(film)`, `FilmNight.over(how)`, `OnceMore.closed`; tricks `selfie` “Selfie”, `evidence` “Evidence”, `in_the_way` “In the picture”, `no_evidence` “Nothing to see here”.
- State: Cameras `rolling`, `films`; evening Robin scene `film_night`, `seen_tonight`; replay `offered`, `on`.
- Ends: Any key or `OnceMore.stop()` ends replay. Playback pauses the world. Title, sleep and quit cleanup stop television films; leaving the scene also ends the evening.
- Holds: Separate recording views; replay’s current camera, paused tree, visible-room view and borrowed body meshes; Robin’s evening scene.

## office: Copies of the cat, video calls and a promotion
- Ask: `Office.me` (`office/office.gd:1`), null when absent. Nullable `Copier.now` (`office/copier.gd:1`): `press()` starts copying; `stop()` cancels queued sheets; `tidy()` removes sheets.
- Ask: Nullable `VideoCall.now` (`office/video_call.gd:1`): `ring()` offers a call; `join(by_cat)` connects; `press(button_index)` operates controls; `leave(why)` disconnects. `CatBoss.me` (`office/boss.gd:1`): `is_boss()` reads promotion.
- Hear: Copier `copied(copy)`, `stormed`; call `began(by_cat)`, `ended(why)`, `pressed(button)`, `noticed(what)`. Tricks `copy`, `queue` “Paper jam”, `call` “Hostile takeover”, `mute` “You are on mute”, `promoted` “Promotion”. Mischief: `copy`, `copies`, `call`, `call_share`, `call_voice`.
- State: Copier `storm`, `made`, `last`, `sheets`; call `on`, `ringing`, `muted`, `sharing`, `view.what`; boss `boss`.
- Ends: Copier `stop()`; call `leave(why)`, hangup or timeout. Call cleanup disconnects for bath, vet, title and quit; pause does not disconnect it.
- Holds: Call appearance hook, screen viewport, voices and Robin scenes; copy sheets remain ordinary props.

## roll: Exercise-ball rides, toilet trouble, flooding, showers and a plunger
- Ask: Nullable `YogaBall.now` (`roll/yoga_ball.gd:1`): `hop_on(cat)` jumps aboard; `mount(cat)` boards; `prick(at)` punctures; `jet()` starts flight; `fill()` restores.
- Ask: Nullable `ToiletJoke.now` (`roll/toilet.gd:1`): `flush(by)` starts water; `clog()` starts rumbling; `blast()` starts the geyser; `calm()` stops trouble.
- Ask: Nullable `BathFlood.now` (`roll/flood.gd:1`): `pour(from, by_cat)` floods; `drain(seconds)` drains; `dry()` clears immediately. `ShowerBox.now` (`roll/shower.gd:1`): `cold(seconds)` makes Robin peek.
- Ask: Nullable `Plunger.now` (`roll/plunger.gd:1`): `take()` claims it; `hold_at(pos)` moves it; `put_down(pos)` releases it; `let_go(push)` unsticks it.
- Hear: Tricks `circus` “Circus … m”, `jet` “Out of breath”, `ricochet`, `flush` “Hypnosis”, `cold` “Who is that”, `geyser` “Fountain”, `plunger` “It stays”. Flood mischief is `spilled`; it does not emit `Bus.spilled`.
- State: Ball `rider`, `state`, `size`, `flat`; toilet `state`; flood `level`, `is_wet(pos)`; shower `inside`, `on`; plunger `stuck`, `prop.claimed_by`.
- Ends: Jump leaves the ball; spells end its jet and toilet rumble/blast. `calm()`, `fill()` and `dry()` reset externally. Flood drains independently; shower follows Robin’s shower scene.
- Holds: Ride mode, ball/toilet appearance, geyser `float_on`, plunger claim, Robin’s shower/plunging/pumping scenes.

## porch: Snow remembers tracks and turns cats into moles and snowballs
- Ask: `Porch.now` (`porch/porch.gd:1`), null when skipped. `is_out(pos)` checks outside; `rail()` gives a perch; `reset()` restores the porch.
- Ask: `now.door` (`porch/porch_door.gd:1`): `ask(cat)` calls Robin; `open(metres, by)` opens; `shut_now()` closes. `now.field` (`porch/snow_field.gd:1`): `deep_at(pos)` reads depth; `press(pos, radius, height)` tramples; `fill(share)` replenishes.
- Ask: `now.ball` (`porch/snow_ball.gd:1`): `start(cat)` starts rolling; `burst(why)` ejects dramatically; `end(why)` releases quietly. `now.mole` (`porch/snow_mole.gd:1`): `dive()` starts entry; `breach(cat)` leaps out; `stop()` releases.
- Ask: `now.cat_in` (`porch/snow_cat.gd:1`): `shake()` scatters snow; `dry()` clears wetness. `now.roof` (`porch/roof_fall.gd:1`): `drop(why, by_cat)` releases snow. `now.robin` (`porch/porch_robin.gd:1`): `clear()` requests shovelling.
- Ask: `now.snowman` (`porch/snowman.gd:1`): `steal(cat)` takes the carrot; `lose_head(way)` detaches the head; `smash(way)` destroys him. `now.ice` (`porch/icicles.gd:1`): `strike(ice, hard)` plays one; `all_down()` drops gutter ice.
- Hear: Tricks `doorstep`, `snow_dive` “Head first”, `wet_shake` “For everyone”, `snowball`, `snow_tour`, `snow_collect`, `snow_strike` “Strike”, `snow_shark`, `snow_dolphin`, `ski_jump`, `snow_sled`, `porch_roof`, `avalanche`, `cat_hole`, `gerald_head`, `got_nose`, `gerald_gone`, `nose_gift`, `gerald`, `ice_play`, `jingle`, `knife_thrower`. Mischief: `spilled`.
- State: Ball `on`, `rider`; mole `on`; snow `coat`, `deep`, `dive`, `busy()`; roof `hangs`; Robin `on`; snowman `stands`, `has_head()`, `has_nose()`.
- Ends: Jump, walls or explicit ball/mole stops end rides. Title calls `reset()`. Overnight restoration happens while the porch sleeps; snow and ice damage are not one temporary spell.
- Holds: Ride mode, snow pace, snowball and snowman prop claims, camera snow clearance, Robin’s door/shovelling scenes.

## doors: Under-door views, one long paw and Robin’s door service
- Ask: Nullable `PawSearch.now` (`doors/paw_search.gd:1`): `search(door)` starts searching; `back()` retracts; `tip()` locates the paw. `DoorView.now` (`doors/door_view.gd:1`): `lead(door, lane, way, ahead)` keeps the cutaway active.
- Ask: Nullable `DoorService.now` (`doors/door_service.gd:1`): `door_at(pos)` finds a shut inner door; `call_robin(door)` requests opening.
- Hear: `Bus.cat_did` kind `feel`; tricks `long_arm` “How long IS this arm”, `one_paw` “Room search”/“It got Robin”, `paw_shake` “Pleased to meet you”, `butler` “Just looking”, `shoe` “Nobody needs a shoe”, `how` “How?!”.
- State: Paw `on`, `far`, `hooked`; view `much`; service `stage` is escalation, not activity. Robin scene `door_service` means serving now.
- Ends: Letting go or `back()` retracts. Spells cleanup stops the paw action immediately. Door service ends through its Robin scene; no public service-stop call.
- Holds: Paw `cat.driver`, cat action, hooked prop claim, camera guide and both rooms’ visibility; Robin’s service/handshake scenes.

## visitors: A plumber and a reluctant guest come through the front door
- Ask: `Visits.now` (`visitors/visits.gd:1`), null without cat, props or house. `begin(kind, from)` starts `plumber` or `guest`; `leave()` requests departure; `go_away(why)` removes immediately.
- Hear: `beat`; tricks `assistant` “The wrong tool”, `right_tool` “The RIGHT tool”, `wrench` “Union break”, `belly` “Bonk”, `golden` “The golden tap”, `lap` “Chosen”, `fur` “Black trousers”, `timing` “Perfect timing”, `present` “For the guest”. Mischief: `flood`.
- State: `is_on()`, `who()`, `stage`, `he`, `job`, `stay_left`; plumber `job.phase`, `under`; guest `job.sits`, `on_lap`.
- Ends: Visit timeout, `leave()`, `go_away(why)`, title or midnight. This part does not subscribe to spells cleanup.
- Holds: Robin’s greeting/goodbye/tea scenes, speech filter, visitor witness scoring, visitor hands and temporary tools; plumber briefly changes cat appearance.

## rival: Maple contests windows; the neighbourhood sings; second cats are reusable
- Ask: `WindowDuel.now` (`rival/window_duel.gd:1`), null when boot dependencies fail. `may_come()` checks availability; `visit(window)` starts arrival; `end()` removes Maple; `shooed()` applies Robin’s clap.
- Ask: Nullable `Choir.now` (`rival/choir.gd:1`): `start(window)` starts singing; `end()` stops; `is_on()` reads activity.
- Ask: `SecondCat` (`rival/second_cat.gd:1`): `make(parent, look, seen, casts)` borrows a body; `go(path, pace)` walks; `jump_to(pos)` jumps; `apply_pose(snapshot)` puppets; `release()` returns it.
- Hear: Second-cat `arrived`, `landed(at)`, `stepped(at, strength)`; tricks `high_five` “High five through glass”, `occupied`, `duel` “Property line”, `truce` “Peace talks”, `avalanche` “Snow from above”, `choir` “Conductor”/“Voice in the choir”.
- State: Duel `is_on()`, `phase`, `mine`, `theirs`; choir `stage`, `is_on()`; second cat `is_on`, `is_puppet`.
- Ends: Duel `end()`, leaving windows or going outside; choir timeout, leaving the sill or snowball. Both survive pause cleanup and end on other cleanup reasons.
- Holds: Duel appearance, attention and camera guide; Robin’s shoo/choir scenes; choir neighbour lights. Second cats never replace `World.cat`.

## ghosts: Invisible wall hunts, spare lives and one disobedient reflection
- Ask: `Ghosts.me` (`ghosts/ghosts.gd:1`), null without cat or props. `stop()` stops all three effects.
- Ask: `me.walls` (`ghosts/wall_hunt.gd:1`): `bare_wall()` finds a start; `begin(ring, pos)` starts hunting; `finish()` records the result; `stop()` cancels.
- Ask: `me.lives` (`ghosts/nine_lives.gd:1`): `can()` checks eligibility; `begin()` starts replacement; `stop()` completes cleanup. `me.mirror` (`ghosts/mirror_cat.gd:1`): `begin()` starts reflection; `stop()` restores it.
- Hear: Wall `began`, `caught(count)`, `ended(count)`; lives `changed(from, to)`; tricks `greeble` hunt words, `greeble_air` “Out of thin air”, `greeble_all` “All of the nothing”, `believe` “Two bits”, `life` “Spare cat”, `met` “Met yourself”, `mirror` “Judged by yourself”.
- State: Walls `on`, `left`, `count`; lives `stage`, `spares`, `used`; mirror `stage`, `over`. Lives/mirror `on` enables automatic triggers, not current activity.
- Ends: Hunt timeout or fifteen catches; explicit stops; every cleanup except pause. Leaving the mirror’s position ends its scene.
- Holds: Hunt appearance, attention, pace and kept-lit lamps; lives lock, driver and camera; mirror camera guide/layers; Robin’s disbelief/glasses scenes.

## deed: Cheek marks confer ownership; Robin follows the house law
- Ask: `Deed.me` (`deed/deed.gd:1`), null without cat or house. `take(id, path)` registers ownership; `owns(id)` checks it; `owner_of(station)` checks furniture rights; `let_go()` stops rubbing; `clear()` clears ownership.
- Ask: `HouseStaff.now` (`deed/house_staff.gd:1`): `begin()` starts service; `off()` restores Robin. `HouseLaw.now` (`deed/house_law.gd:1`) handles station use automatically.
- Hear: `taken(id, first)`, `Bus.cute` kind `rub`; tricks `deed` “Mine now”, `evict` “Eviction notice”, `staff` “Household staff”.
- State: `me.mine`, `me.cheek.on`, `me.big()`; staff `left > 0`; Robin’s current scene shows the law’s response.
- Ends: Key release, invalid target or `let_go()` stops rubbing. Spells stop rubbing but preserve deeds. Morning clears deeds; staff ends on title, quit, vet, bath, morning or `off()`.
- Holds: `cat.driver` and rub action; Robin’s station-use hook, scene replacements, speech filter and service gait.

## hunt: A field mouse rewards quiet stalking and real paw contact
- Ask: `World.stage.get_node_or_null("GardenHunt")` (`hunt/garden_hunt.gd:1`); absent without cat, porch or house. Entering its garden bounds starts it; no public start or stop.
- Hear: `Bus.trick` kind `field_mouse`: “Mouse pounce” or “Velvet paws”. It listens for pounce contact, paw contact and nearby meows.
- State: `active`, `phase`, `mouse`, `catches`, `escapes`.
- Ends: Leaving its bounds hides it. Non-pause spells cleanup hides it; staying in bounds lets it wake again. Pause only releases attention.
- Holds: `cat.look("field_mouse", …)` and unoccupied cat attention.

## duel: Two garden neighbours contest the east lawn
- Ask: `World.stage.get_node_or_null("GardenDuel")` (`duel/garden_duel.gd:1`); absent without cat, porch or house. Enter the lawn and meow near the rival; no public start or stop.
- Hear: `Bus.trick` kind `garden_duel`, “King of the snow”.
- State: `phase`, `rival`, `watcher`, `mine`, `theirs`, `wins`, `losses`; `IDLE` alone does not mean the neighbours are absent.
- Ends: Walking away, losing listening control, riding, floating or being carried retires the contest. Every spells cleanup removes neighbours; remaining outside can wake them again.
- Holds: Unoccupied cat attention, two second-cat bodies and the contest cue; movement and camera remain player-controlled.

## Shared hooks and who takes them

| Hook | Parts that take it | What happens when two want it |
|---|---|---|
| `cat.look` (`../cat/cat.gd:1`) | toys, charms, secrets, hours, gadgets, visitor, office, roll, rival, ghosts, hunt, visitors | Each owner has a key; each face value takes the maximum. Same key replaces itself. |
| `cat.attention` | toys, charms, secrets, hours, gadgets, visitor, roll, rival, ghosts, hunt, duel | One slot. Assignments replace it; hunt and duel only acquire an empty slot. |
| `cat.pace_by` | charms, secrets/chicken, gadgets, porch, ghosts | Factors multiply. Setting an owner’s factor to one removes it. |
| `cat.weight` | charms/heavy | One number. Heavy resets it to normal mass; no ownership combiner. |
| `cat.driver` | gadgets/bag and labels, doors/paw, ghosts/lives, deed | One callable. Later assignment wins; several starts reject an occupied driver. |
| `float_on` (`../cat/cat_float.gd:1`) | charms/toast, secrets/catnip, balloons and council, roll/geyser | New float ends the old owner first; carried cats reject it. |
| Cat ride mode | toys, roll/ball, porch/ball and mole | One ride at a time; mode changes release the previous ride. |
| Prop claims (`../props/prop.gd:1`) | charms/static, secrets, gadgets/bag and bread, visitor, roll/plunger, porch, doors/paw | First owner wins. Other claimants fail; the owner restores saved physics on release. |
| Camera guide/current camera | doors, rival, ghosts; replay selects another camera | Guide is one callable, with local save/restore. Replay replaces the current camera while paused. |
| Camera kicks/framing | toys, charms, hours, gadgets, visitor, roll, porch, deed | Requests share the camera; there is no part-level reservation. |
| Slow motion | tricks | Requests use `Bus.moment`; an active moment or cooldown rejects another. Replay changes its own playback rate. |
| Light moods (`../house/light.gd:1`) | secrets, hours, visitor | Different IDs multiply; the same ID updates its mood. Spells cleanup clears moods. |
| Lamp overrides | secrets/council, visitor, ghosts/walls | Separate override mechanisms; no common reservation. Council makes the chimney visitor leave. |
| Robin scenes (`../human/mind.gd:1`) | toys, charms, secrets, hours, social, gadgets, visitor, replay, office, roll, porch, doors, visitors, rival, ghosts, deed | One scene. Higher priority preempts; others wait until their request expires. |
| Robin scene/speech hooks | social, visitors, deed | Hooks are individual slots or named entries. Replacement and restoration are handled locally. |

## Pairs that cannot happen together today

- Window arrival while garden rivals exist: `rival/window_duel.gd:117`; going outside removes window Maple through `rival/window_duel.gd:243`.
- Automatic choir start during a window contest, break or race: `rival/choir.gd:85`.
- Automatic mirror start during a wall hunt: `ghosts/mirror_cat.gd:65`.
- Automatic mirror start while spare lives are changing or spare cats remain: `ghosts/mirror_cat.gd:65`.
- Automatic spare-life replacement during the mirror scene: `ghosts/nine_lives.gd:58`.
- Cheek rubbing while innocent washing is offered: `deed/deed.gd:130`.
- Cheek rubbing while another driver owns movement: `deed/deed.gd:130`.
- Label paw-kicking while the paper bag is worn: `gadgets/label.gd:299`.
- False three o’clock during bath, vet, guest, plumber or baking: `hours/three.gd:98`, with the blocked events at `hours/three.gd:13`.
- Chimney visitor continuing during council or power cut: `visitor/visitor_night.gd:245`.