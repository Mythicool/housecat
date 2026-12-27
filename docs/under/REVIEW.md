# The Under: faults found by reading the code, 27 December 2026

Three reviewers read the finished version of 26 December (`build/final26/ship/game`, commit 37480dc): line numbers are from there. A fourth is still trying to disprove them: until its verdict stands below a finding, check the path through the code yourself.
Repairs may only touch files of The Under. Whoever repairs one writes `DONE <commit or date>` behind its title.

## life1 · Closing the program soon after the title appears can freeze it for good, because the main thread and the builder of the hall wait for each other.

`src/under/under.gd:89` · loses progress or breaks the game · sure 95 of 100

- **Steps**: Start the program. Two seconds after the title appears the hall is built in the background, in every room and also on the title page (way_in.gd:17 and 114-120). Choose "Leave the game" or close the window in the next seconds, for example because it was the wrong Housecat.exe. It happens while the job runs that scatters 110 small lost things in the dust (shell_floor.gd:110 and 119-130). I estimate one to two seconds for this job. It takes longer when pictures come slowly, as on the first start.
- **Happens**: ui.gd:212-214 ends the game and the tree is taken apart. Under._exit_tree then sleeps in WorkerThreadPool.wait_for_task_completion(_job) (under.gd:88-89). The job calls Giant.into, which reads each mesh back with surface_get_arrays (giant.gd:153, also used by overlook.gd:208). In Godot 4.7.2 a worker thread sends this request to the main thread and waits for the answer (mesh_get_surface uses push_and_ret). The main thread sleeps and never answers. The full-screen picture stays, and only the Task Manager ends the program. The life was saved before. The old game had the same freeze: commit e6002e0 repaired it in prop_shards.gd:59-69. I proved this by reading the code and the engine source. I did not run it.
- **Should**: The program ends within about a second at any moment.
- **Repair**: Use the loop of prop_shards.gd:66-69 in under.gd:89: while not WorkerThreadPool.is_task_completed(_job), call RenderingServer.force_sync() and OS.delay_msec(1). Only then call wait_for_task_completion. Add a test that starts build() and closes after random times. No test closes the game while the hall is being built.

## life3 · The pictures and pet-camera films of the old life are not taken over, and the copied life forgets them at its first save.

`src/under/start.gd:29` · loses progress or breaks the game · sure 95 of 100

- **Steps**: Play the normal Housecat until the notes (Tab) have the tab "Pictures", or until the pet cameras have films. Start Housecat The Under for the first time and choose "Go on as ...". On this computer the folder Housecat holds two film pictures, and Housecat The Under has no life yet. So the first real start can meet it.
- **Happens**: inherit_life copies only life.json (start.gd:26-31) and settings.cfg (32-35). The life knows only file names. The pictures lie in user://album/ (album.gd:45) and user://replay/ (pet_cams.gd:177). In the new folder they are missing. Album.unpack drops each entry (album.gd:182), and PetCams.unpack drops each film (pet_cams.gd:557-558). Sim.wake_up saves at once (sim.gd:103) and writes the empty lists. The tab is gone (pages.gd:219), and copying the files by hand later does not help.
- **Should**: The copied life shows the same pictures and films as before.
- **Repair**: In inherit_life, before the rename in line 31: make the folders album and replay in the target and copy their files with DirAccess.copy_absolute. A picture that cannot be copied must not stop the import. Add one picture to _migration in tests/t_under_tour.gd:51.

## life2 · Whoever leaves the game through the pause page in the hall loses the keepsake in the mouth.

`src/under/under.gd:111` · loses progress or breaks the game · sure 90 of 100

- **Steps**: Take a keepsake in the hall with F, for example the gold ring. Press Esc and choose "Leave the game" ("Save this life and quit."). The game runs in full screen, so this is the usual way to quit. Closing the window from the taskbar does the same, because the loss of focus pauses the game first (ui.gd:219).
- **Happens**: Spells sends "quit" only while the state is playing (spells.gd:15-23). In the pause Under.leave(&"quit") never runs (under.gd:21 and 79), so the signal left does not come. lost.gd:135-137 does not write "home". Sim.leave then saves a life without the keepsake (ui.gd:204-209, sim.gd:114-130). At the next start it lies in the hall again (lost.gd:100-105). With Alt+F4 while playing it is kept, so the result depends on the way of quitting. The same gap exists after a crash that follows an autosave. It also exists when the window is closed while the cat slides out of the sofa (under.gd:293-297 returns without left).
- **Should**: A keepsake in the mouth comes home with every way of quitting, as it does with Alt+F4 while playing.
- **Repair**: In pack(): var d := _kept.duplicate(true). If World.cat.holding is a valid Prop with the meta "lost", call d.get_or_add("lost", {}).get_or_add(String(p.get_meta(&"lost")), "home"). Then return d. get_or_add never overwrites "found".

## life4 · Started from source, as the README describes, The Under plays in the life of the normal game, and the normal game then deletes its progress.

`src/under/start.gd:10` · loses progress or breaks the game · sure 85 of 100

- **Steps**: Start game/under.tscn with Godot (README, "Running from source") and bring keepsakes home. Then start the normal Housecat.exe and play. Start the place from source again.
- **Happens**: The project in game/ is called "Housecat", so user://life.json is the life of the normal game. start.gd:10 does nothing in a source run, and Save.file changes only in tests (sim.gd:52). The normal game writes only the parts it knows (sim.gd:140-143), so more.under is gone after its first save. "A new life" from source also replaces the normal life and deletes its pictures (album.gd:184-187, pet_cams.gd:561-565). tools/under/export.sh:4-5 names this danger and avoids it only for the built program.
- **Should**: A source run keeps its life and its pictures in a folder of its own, like the built program.
- **Repair**: In start.gd call World.read_args() always. When it is no test and the folder has another name, set the project setting application/config/name to "Housecat The Under" and make that folder before the import. Godot reads this name at every access to user://. I have not tried it. A changed Save.file alone is not enough, because the pictures share the folder. Add one warning sentence to docs/under/README.md.

## home1 · Going down through the sofa while the night visitor works costs the page of the diary: that day is never told and never counted.

`src/under/away.gd:20` · loses progress or breaks the game · sure 82 of 100

- **Steps**: Night of the visitor (third night of a life, every tenth night after it, and each real 24 to 26 December). It is later than half past ten and he works in the living room. The cat crawls below the sofa and into the crack, and comes home later.
- **Happens**: away.gd:20 sends spells_end("under"). visitor_night.gd:1385 calls go_away("under"): he is gone, the presents lie there, and his night counts as done. But visitor_night.gd:1376 writes the diary only for late, others, morning and sleep. The usual page at half past ten was put off, because keeps_diary() was true (sim.gd:204, visitor_night.gd:1401). The fallback in visitor_night.gd:161-163 is not reached, because due() is false for a night that is done (lines 151 and 159). So Sim._evening() (sim.gd:229-239) never runs for this day. The player does not see the page with the line about the man in the fireplace, stats.days misses one day, and mischief.new_day() is not called, so the points of two days land on the next page.
- **Should**: The diary of that evening opens, at the latest after the return, as it does when he leaves by himself.
- **Repair**: In away.gd go(), before line 20: var v := VisitorNight.now, and if v and v.is_on(): _undo.append(func() -> void: if is_instance_valid(v) and v.night >= 0: v._write_diary()). It is the first undo, so it runs last, when the house is awake again. The other way is one more condition in way_in.gd:156, so that the way does not begin while he is there.

## life5 · Two running copies of The Under overwrite each other: closing the older one replaces the newer life.

`src/under/start.gd:9` · loses progress or breaks the game · sure 70 of 100

- **Steps**: Leave the game open in the background. It pauses when it loses the focus. Start it a second time, go on, play for an hour and quit. Then close the first copy.
- **Happens**: Each copy holds its whole life in memory, and start.gd does not look for another copy. Sim.leave of the first copy writes its old state over life.json (sim.gd:114-130, save.gd:22-51). The newer life remains only as life_before.json, and the next start saves at once and removes it (sim.gd:103, save.gd:48-51). Then the hour is lost. The normal game has the same trait. A copy that still shows the title writes nothing.
- **Should**: The second start says that the game already runs, and ends.
- **Repair**: In start.gd, but not in tests: keep a TCPServer that listens on one fixed port of 127.0.0.1. When listen() fails, show OS.alert and quit before super().

## life7 · On the first start the copied volume settings are shown but not heard.

`src/under/start.gd:16` · clearly visible or audible · sure 95 of 100

- **Steps**: Turn the music or the master volume down or off in Housecat. Start The Under for the first time.
- **Happens**: Sfx is an autoload. It has set the volumes before the copy, from the defaults (sfx.gd:75, space.gd:178-179). Cfg._ready() in start.gd:16 reads the copied file but sends no signal (cfg.gd:19-25). The volumes are taken again only after Cfg.changed with "audio/" (sfx.gd:76-77). So the whole first session plays with master 0.9 and music 0.7, while the settings page shows the old values.
- **Should**: The copied volumes are heard from the start.
- **Repair**: After start.gd:16 add Cfg.changed.emit("audio/master"). One signal sets all volumes.

## home2 · A wish that comes true in the hall is never told, and at home the note still asks for it.

`src/under/away.gd:208` · clearly visible or audible · sure 91 of 100

- **Steps**: The note shows for example "Be a problem worth 60 points" or "Show a mug the floor". The cat goes down, does it in the hall (a mug from the porcelain cliffs, a run of tricks), and goes home with the bellows.
- **Happens**: wishes.gd:108-112 marks the wish as done and sends Bus.wish_done. sim.gd:242-255 counts it. The only message for the player is hud.gd:381-410 (tick, red line, the sound ui_wish, "A big plan is done"). away.gd:208 has disconnected exactly this listener, and nothing makes up for it on the way back. After the return away.gd:209 gives _note_time its old value. So hud.gd:416 keeps the old note for up to 45 seconds: it still asks for the wish that is done, without a tick. Then it changes to the next wish without a word.
- **Should**: At home the player sees and hears that the wish came true, and the note shows an open wish.
- **Repair**: In _screen(), before line 208: collect [id, words] of Bus.wish_done in a list while the cat is away. Its undo is put in first, so it runs last: it disconnects the collector, calls hud._news.append(["A wish came true", words]) for each entry, and sets hud._note_time = 100.0 when the list is not empty. Then _next_wish takes an open wish in the next picture.

## home3 · The house remembers a mug or a vase that fell in the hall: next morning a strange mended mug stands on the coffee table, or a vase wears a scarf for nothing.

`src/under/away.gd:163` · clearly visible or audible · sure 90 of 100

- **Steps**: In the hall push one of the three mugs or one of the five vases (cliffs/pieces.gd:19-27) from its shelf. Go home and play until the next morning.
- **Happens**: _modules() only stops the processing of the modules (_stop, line 163). Their connections to Bus stay. props.gd:176 sends Bus.prop_fell with by_cat, and house_memory.gd:63-68 writes today["mug"] or today["vase"], because _mine() (line 72) does not ask for the place. In the morning house_memory.gd:108-119 and 155-170 look for this mug, do not find it (the things of the hall are not in Props.all then), and make a new red, blue or cream mug with putty on the coffee table. For a vase the best vase of the house gets a scarf (171-186). If Robin's own mug had fallen on the same day, the entry is overwritten and that one is not mended. The memory is saved too. Same cause, but rarer: during the four minutes of the household staff Robin thanks for things that broke in the hall (house_staff.gd:190-193), and a film of the pet camera that is younger than 25 seconds gets the words of a run from the hall (pet_cams.gd:458-463).
- **Should**: Robin knows nothing of the hall (away.gd:97). What falls there leaves no trace in the house.
- **Repair**: In _modules(), after the loop: if HouseMemory.me: _suspend(HouseMemory.me, [Bus.prop_fell]). In the same way HouseStaff.now with Bus.prop_broke, and PetCams.me with Bus.run_banked.

## stalls3 · While the hall is built beside the game, the living room stops many times for 50 to 120 ms, and for up to 760 ms when the shaders are new.

`src/under/under.gd:170` · clearly visible or audible · sure 90 of 100

- **Steps**: Start the program and walk around in the house. The build begins 2 seconds after play starts (way_in.gd:114-120) and lasts about 20 seconds.
- **Happens**: breath() can rest only between two pieces, and some pieces are far longer than the 5 ms of docs/under/CONTRACTS.md:34. Longest pieces in repeat.log / steady.log: shell 91 / 99 ms, lost 117 / 135, sneeze 75 / 113, bunnies 51 / 71, spire 47 / 31, cliffs 47 / 78, storm 42 / 75, air 24 / 42. shots/gd_r1_smooth.log counts 34 stops above 45 ms during the build. The longest was 761 ms, in the dunes, whose shaders had just been changed.
CAUSES IN THE CODE. Shaders are read and translated on the main core: sneeze/drift.gd:54 and :72 (both in one piece), bunnies/looks.gd:38, air.gd:91, air_motes.gd:42, shell_floor.gd:60, shell_walls.gd:44, overlook.gd:166 and :257, cliffs/case.gd:276, cliffs/marble.gd:72, spire/pile.gd:81 and :87, storm/bits.gd:52, storm/column.gd:21 and :37, storm/keys.gd:84, storm/nozzle.gd:36. The aged copies of the house shaders are translated there too (close.gd:70-71).
bunnies/slipper.gd:16 makes an exact body: giant.gd:188 reads the mesh back from the card and sorts all triangles. The herd of 14 follows without a breath. parts/lost.gd:89-93 makes the places, a light and a form in one piece. The records and the dunes already use another core for reading (vinyl/looks.gd:331-338, dunes/wool.gd:92-99).
- **Should**: No piece on the main core is longer than about 5 ms, and shaders are read on another core.
- **Repair**: In build() before line 170: call Close.need_cracks(), then for each .gdshader of res://shaders/under/ (ResourceLoader.list_directory, as in line 130) and the four beside the scripts (above/veil, above/tear, cliffs/marble, spire/leaves): await aside(func() -> void: var s := load(path) as Shader; s.get_rid(); _read.append(s)). The member _read keeps them alive. In Giant.prepare do the same get_rid() in aside for Close.aged(shader) before giant.gd:49. Add one breath after slipper.gd:16 and after lost.gd:89 and :91.
MEASURE ALONE: t_under_ways --only=smooth prints the longest picture, the waits and the longest pieces. To get the exact line, add for one run in _account(): if spent > 20000: print(_now_builds, " ", spent / 1000.0, get_stack()).

## life6 · The robot vacuum swallows the gold ring and the last puzzle piece when they lie on the floor at home.

`src/under/lost/relics.gd:69` · clearly visible or audible · sure 85 of 100

- **Steps**: Bring the ring or the puzzle piece up and drop it on a bare floor. Or load a life in which it still waits at the edge of the rug. Wait until eleven o'clock, or step on the button of the robot.
- **Happens**: Both are ordinary loose things of the kinds coin and button (relics.gd:6 and 69). Both kinds are in RobotVac.SNACKS (robot_vac.gd:27), and _eat removes and frees them (robot_vac.gd:1138-1144). The robot cleans the living room every day for 24 seconds. Its goal there is about one metre from the waiting places (robot_vac.gd:29 and 134, lost.gd:63). The state stays "home", so lost.gd:101 does not put the thing back into the hall either. It exists nowhere until the program starts again, and nothing tells the player.
- **Should**: A keepsake cannot disappear.
- **Repair**: In Relics.make after line 70: if p.kind is &"coin" or &"button", set p.kind = &"keepsake". Looks, weight and shape are already set by then, and I found no code that needs the old kind afterwards. The robot then does not eat it. The prompt says "Drop the keepsake" instead of "Drop the coin".

## stalls2 · Every material is prepared for a picture without edge smoothing, but the game draws with 2x smoothing, so it is finished only at its first sight and the picture waits.

`src/under/start.gd:17` · clearly visible or audible · sure 85 of 100

- **Steps**: First start of the program, or first start after a new graphics driver. Walk to anything that was not in the picture yet: crown, records, dunes, steam, storm, the eye above.
- **Happens**: When a thing enters the scene, even hidden, the engine makes its graphics program in advance. It does that for only one level of edge smoothing, the project setting rendering/anti_aliasing/quality/msaa_3d (engine, render_forward_clustered.cpp, _update_global_pipeline_data_requirements_from_project). project.godot has no such line, so it prepares for 'off'. src/house/quality.gd:22 sets the window to 2x at the start (called in src/house/light.gd:148). So the prepared programs never fit. At the first sight the main core makes the right one and waits for it (render_forward_clustered.cpp:522). build/joint26/results/gd_joined2.log:71 shows it: two programs prepared and two made while drawing in the same sample.
The old game hides this. Its boot steps draw their effects once before the camera behind the loading picture (charms.gd:67-84, ghosts.gd:103-119, hours.gd:44). The Under has no such step. Its hidden event things (steam puff, storm dust, keys, nozzle, eye, fingers, tear) are in the scene during the build. They would be ready if the level were right.
SIZE. shots/gd_under_all_cost.log hides one picture of about 150 ms in the first look at the crown. shots/gd_du_smooth.log has 322 ms among the first pictures in the hall. With programs already stored on the disk it is much shorter.
- **Should**: The engine prepares for the same smoothing as the window, so a first sight costs nothing.
- **Repair**: In start.gd before line 18, after the settings are read:
var level: Dictionary = Quality.LEVELS[clampi(int(Cfg.v("video/quality")), 0, 3)]
var part: float = Cfg.v("video/render_scale")
if part <= 0.0: part = level.scale
ProjectSettings.set_setting("rendering/anti_aliasing/quality/msaa_3d", Viewport.MSAA_2X if part < 0.99 else int(level.msaa))
The mirror, call and photo pictures copy the level of the window, so nothing else changes.
MEASURE ALONE: in _cost_views print Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) right before look() and after the 20 pictures. It must not grow. Also list picture times from the very picture of look() on. Compare without a build: override.cfg beside the test exe with [rendering] and anti_aliasing/quality/msaa_3d=1, and rename the stored programs of the TEST profile before each run.

## stalls5 · A thing that was lost in this session is drawn only in the moment in which it falls from the sky, so the picture stops at every drop.

`src/under/lost/heap.gd:207` · clearly visible or audible · sure 85 of 100

- **Steps**: Lose a mug, a china figure or a book in the house, then go through the sofa in the same session. Watch the catch below the knothole. Or arrive with an old heap of up to 40 things.
- **Happens**: heap.build (104-106) prepares only what was already waiting when the hall was built. Everything lost later is new. _drop (207) calls Giant.loose, and giant.gd:225 look() does all of it in one tick on the main core. PropLooks.of draws the small form, _draw draws it again, _grown makes it large, and Close.of may translate a new aged shader. Mugs, figures and spoons also read their mesh back from the card and compare all points in 42 directions (src/props/prop_looks.gd:152-166). cliffs/pieces.gd:78 notes up to 50 ms for one china figure. I estimate 30 to 110 ms per drop, for up to five drops about five seconds apart.
The old heap has the same fault: tick (241) calls _stack_one once per tick, and most of these ticks come right after the eyes open. _options (52-59) always adds a colour, so the key mostly differs from the form that the house has drawn, and the form is drawn anew.
- **Should**: The forms are made while the eyes are shut.
- **Repair**: At the end of wake(), which runs behind shut eyes: for item: Dictionary in _more: var o := _options(item); Giant.look(StringName(item.kind), _times(item, o), o). Then: var t := Time.get_ticks_msec(); while _stack < _lost.size() and Time.get_ticks_msec() - t < 400: _stack_one(). The part 'lost' is in work by the session of T9, so give it to that session.
MEASURE ALONE: in a live bench take Time.get_ticks_usec() before and after heap._drop({"kind": "figure", "title": "china hen", "color": "e4dbcc", "broken": false}) and around one heap._stack_one() with a new item.

## stalls6 · The first time the fur gets dusty, 24,000 points of lint are built within one picture.

`src/under/sneeze/lint.gd:26` · clearly visible or audible · sure 85 of 100

- **Steps**: Roll in a drift, or dive into one, until the coat is about one third dusty. It happens once per program start, in the middle of play.
- **Happens**: face.gd:66 calls lint.show(b, coat) in each picture. When the coat passes 0.30 for the first time, lint.gd:26 calls _make (32-50). It builds 15 meshes with 36 balls of 5 layers each. That is 24,300 points with three script calls each and about 121,000 calls of add_index (53-80), all on the main core. Line 61 also asks a fresh ball for its points 15 times. Each time the engine reads three buffers back from the card and waits for it, 45 waits in all. I estimate 50 to 90 ms on this processor.
- **Should**: The lint is made while the eyes are shut, and only shown when the coat is dusty.
- **Repair**: In src/under/parts/sneeze.gd at the end of wake(): var b := Face._body(); if b: face.lint.show(b, 0.31); face.lint.show(b, 0.0). At 0.31 it is built but still invisible.
MEASURE ALONE: in a fresh live bench: var t := Time.get_ticks_usec(); part.face.lint.show(part.Face._body(), 0.5); print(Time.get_ticks_usec() - t). Only the first call counts.

## home4 · Robin gasps and applauds right after the return, for a run that the cat made in the hall.

`src/under/away.gd:113` · clearly visible or audible · sure 83 of 100

- **Steps**: Robin watches the cat run below the sofa, and the cat goes straight into the crack. In the hall it makes a run of 150 points or more (from 400 points on Robin claps, from 1000 on both arms go up). Then it goes home.
- **Happens**: Line 113 only sets senses.seen to false. senses.unseen_for keeps its value, because the mind stands still in the hall (mind_senses.gd:48). From the edge of the sofa to go() it is only about 1 to 1.5 seconds. The end of the run sends Bus.run_banked (run.gd:188). mind_slapstick.gd:185 lets it pass, because unseen_for is not above 2.5. Line 187 asks for the scene "stunt" for 3 seconds of the time of the mind (mind.gd:161-166), and this time does not go on in the hall. So the first ticks at home start the scene (mind.gd:169-178): a gasp, applause or a photo, and the love of Robin rises (mind_slapstick.gd:196).
- **Should**: Robin has seen nothing of the hall and does not react to it.
- **Repair**: After line 113: _set_value(senses, &"unseen_for", 60.0). The undo list gives the old value back.

## home5 · What runs out of broken jars is never cleared away: buttons hang in the air above the pan, and buttons, shells, soil and honey of earlier visits still lie in the hall.

`src/under/cliffs/pieces.gd:142` · clearly visible or audible · sure 80 of 100

- **Steps**: Push the jar of buttons from the lowest book above the south pan. It breaks in the pan, and the pan swings. Go home and come again: the jar stands there whole, and its old buttons are still there too. Push it again for a second heap. The same with the jars of shells and honey and with the plant pot.
- **Happens**: props.gd:190 and 201-207 pour the contents. spills.gd:23 and grains.gd:73-98 and 129-146 lay the heap at the height that the pan has at this moment, fixed in the world below World.props. Then the blow swings the pan by up to 0.75 m (scale.gd:21, 246-262, 209-221), and it comes to rest at another height, because _crooked is new after each throw. The buttons do not move with it: they hang above the pan or lie below its floor. Buttons, shells and soil have a life of 0 (grains.gd:12, 17, 18), so they never go. Honey needs 900 seconds. tidy() (142-147) only puts new pieces on the shelves. _sweep() (178-185) only takes shards. Nothing in src/under removes the group "mess", and Robin does not sweep there. So each jar and each visit adds a heap.
- **Should**: The hall starts clean on each visit, as the comment above tidy() says. What lies in a pan moves with it.
- **Repair**: At the end of tidy(): queue_free() every Node3D of the groups &"mess" and &"shard" whose place lies inside BOX of the hall. For the pans: when Bus.spilled reports a place within a pan, reparent the new heap or puddle to that pan (scale.gd, _pans[i]).

## stalls4 · The 110 small lost things on the floor are read back from the graphics card one after the other, and the picture waits at each of them.

`src/under/giant.gd:153` · clearly visible or audible · sure 72 of 100

- **Steps**: Same time: the first seconds of the build (part 'shell'), while the player walks in the living room.
- **Happens**: shell_floor.gd:110 makes the mesh 'LostInTheDust' on another core. _scatter (119-130) calls Giant.into for 110 things: 34 buttons, 30 coins and 46 others. Each time giant.gd:153 asks the finished mesh for its points. The engine keeps no copy, so it fetches three buffers from the card (engine, mesh_storage.cpp:641-668). A request of another core is carried out by the main core (server_wrap_mt_common.h:228-240). Each fetch first waits until the card has finished all its pictures (rendering_device.cpp, buffer_get_data, then _flush_and_stall_for_all_frames).
That is at least 330 waits within a short time. Main core and card can no longer work side by side. The bites list does not show it, because aside() books this time as waiting. The builder measured on the HP without a window, where nothing is drawn, so he could not see it.
shots/gd_r1_smooth.log has eight stops of 46 to 123 ms in the part 'shell'. How many of them come from here is not measured.
- **Should**: Each of the ten forms is read at most once, or never.
- **Repair**: class Look gets: var arrays: Array = []. In into(), instead of line 153: if l.arrays.size() <= s: l.arrays.append(l.mesh.surface_get_arrays(s)) and then var a: Array = l.arrays[s]. The rest of the function stays.
MEASURE ALONE: live bench with the house in the picture: var l := Giant.look(&"button", 6.0, {"dust": 0.95, "grime": 0.8}); var t := Time.get_ticks_usec(); for i in 34: l.mesh.surface_get_arrays(0); print((Time.get_ticks_usec() - t) / 34). This is the price of one button. Then t_under_ways --only=smooth before and after. It must run on this computer, the HP without a window shows nothing.

## stalls1 · The engine stops the picture for about 80 to 160 ms each time it stores its grown collection of graphics programs on the disk.

`src/under/start.gd:17` · clearly visible or audible · sure 65 of 100

- **Steps**: Start the finished program and look at new things for the first time: the records, the east, the dunes. The stop can come seconds after the first look, also with a still camera. It returns with new sights until the collection stops growing.
- **Happens**: WHAT THE LOG SHOWS. _cost_views (tests/t_under_tour.gd:157-172) waits 20 pictures, saves a picture, and perf (tests/bench.gd:155) waits 20 more. Only then does it measure 4 seconds. So neither the camera jump nor the saving of the picture is inside 'longest'. The saved pictures lie 4.51 to 4.59 s apart, so the thrown-away pictures hid no long one in this run. The three stops came 0.35 to 4 s after the jump.
PATH. A new thing is first drawn with a general graphics program. Other cores then make a faster special program for it. After each new program the engine compares the size of its collection (engine 4.7.2, rendering_device.cpp:8617-8658). When it grew by 3 MB, a helper locks the graphics device, copies the whole collection and computes a checksum (rendering_device.cpp:8661-8680, rendering_device_driver_vulkan.cpp:5348-5365). The main core needs the same lock in every picture, for example in screen_prepare_for_drawing and uniform_set_create, so the picture stands still. The collection of this program grew from 50 MB at 16:36 to 106 MB at 16:48, which is about 16 such copies. Copying and checking 50 to 100 MB on this processor fits the size of the three stops (my estimate).
HONEST LIMITS. The path is certain, the link to exactly these three pictures is inferred. No log has a save and picture times side by side. retest.ps1 read 1,745 files during all six views and may have made the stops longer, but three of the six views had no stop. The house shows the same kind of stop before the hall is built (shots/gd_r1_smooth.log 'before': 52, 161, 91 ms). A player will feel it.
- **Should**: The collection is written when the program ends, so no picture waits for it.
- **Repair**: In start.gd before line 18 (await super()): ProjectSettings.set_setting("rendering/rendering_device/pipeline_cache/save_chunk_size_mb", 4096.0). The engine reads this value anew after each program and always stores at the end. Price: after a crash the newest programs are made again.
MEASURE ALONE: run the cost views once with the engine switch --verbose. Look whether 'Updated PSO cache' stands between 'shot vinyl' and 'speed vinyl', and the same for dunes and east. Then compare without a new build: put an override.cfg beside the test exe with [rendering] and rendering_device/pipeline_cache/save_chunk_size_mb=4096.0. To repeat a real first look, rename only the stored pipelines file in the 'vulkan' folder of the TEST profile. Remove override.cfg afterwards.

## home6 · The pause menu lies behind the shut eyes: Esc or a change of the window during a trip leaves a black screen.

`src/under/travel.gd:27` · small · sure 87 of 100

- **Steps**: Press Esc, or switch to another window, in the half second in which it is dark on the way in or on the way out.
- **Happens**: travel.gd:27 puts the lids on layer 40. The interface with the pause menu is on layer 10 (ui/ui.gd:25). The pause stops the trip (travel.gd:93). It also stops the tween of the lids, because they hang below way_in, which is PAUSABLE (way_in.gd:56). So the lids stay shut over the menu as long as the pause lasts. The player sees only black, while the invisible menu still takes keys and clicks, also on "Leave the game".
- **Should**: The pause menu can be seen at every moment.
- **Repair**: Line 27: _screen.layer = 9. Or hide the layer while the game rests: Bus.state_changed.connect(func(s: StringName) -> void: _screen.visible = s != &"paused"). While there: in stop() (line 86) kill eyes._tween before half(0.0). Otherwise a trip that the vet or the bath day breaks off just while the lids close would stay black. That is extremely rare.

## life8 · If the old life cannot be read or copied at the first start, the import can be blocked for ever, without a word.

`src/under/start.gd:27` · small · sure 80 of 100

- **Steps**: Case A: Housecat was interrupted while saving, so only life_new.json or life_before.json is whole. Or one part of its life does not fit this version. Housecat itself still opens such a life. Case B: the disk is full or the power fails during the copy. Then start The Under for the first time.
- **Happens**: Case A: inherit_life tries only life.json (start.gd:26-27), but Save.read also uses the two other files and mend (save.gd:55-62). The title offers only "A new life". After its first save lines 24-25 never import again. Case B: lines 29-30 return and leave the half file life_new.json behind. At the next start line 25 finds it and stops. The title then says "Could not read your save. It is still on disk." (pages.gd:40-43).
- **Should**: The import takes what Housecat itself would load, and a failed copy is tried again at the next start.
- **Repair**: Try the three files in the order of Save, then Save.mend. Copy to a name that Save does not know, for example life_import.tmp. Delete it after a failure and rename it at the end.

## stalls7 · Each of the five fields of coins is read back from the graphics card in the moment in which it is hung into the hall.

`src/under/vinyl/coins.gd:98` · small · sure 78 of 100

- **Steps**: The build of the records (part 'vinyl'), while the player is in the living room.
- **Happens**: _many sets the whole buffer first (line 91) and then adds the node (line 98). project.godot:44 switches on the smoothing of movement between two physics ticks. When such a node enters the scene, the engine wants its own copy of the buffer (engine, multimesh_instance_3d.cpp:45-67, storage/mesh_storage.cpp multimesh_set_physics_interpolated). There is none, so it reads the buffer back and waits for the card (mesh_storage.cpp _multimesh_get_buffer). I estimate 10 to 25 ms each, five times. shots/gd_r1_smooth.log has two stops of 65 and 106 ms in the part 'vinyl', but their cause is not proven.
- **Should**: The buffer goes to the card once and is never read back.
- **Repair**: Before line 98: i.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF. _process already gives smoothed places, so the coins still move softly. For the loose field also before line 91: if title.begins_with("Loose"): m.set_instance_transform(0, Transform3D.IDENTITY). This makes the copy early. Without it the wait would only move to the first loose coin in play. The part 'vinyl' is in work by session R1.
MEASURE ALONE: take Time.get_ticks_usec() before and after line 98, on this computer with a window.

## stalls8 · The two warm-ups for the sneeze cloud and for the falling dust lie 20 m behind the lens and are normally never drawn.

`src/under/sneeze/cloud.gd:23` · small · sure 75 of 100

- **Steps**: Go through the sofa, walk east and sneeze for the first time. Or wait for the first dust that falls when the house above makes steps.
- **Happens**: Both warm-ups should make the card finish its program before the event. They are placed at the cat (cloud.gd:23, parts/above.gd:97). under.gd:333 wakes the parts first, and only line 334 moves the cat into the hall. So both lie at the crack in the house, near x = -1.2. The first lens stands near x = 20 and looks east. Things outside the picture are not drawn, so no program is finished. The cloud is gone after 4.6 s and the dust after 9.5 s. The first real sneeze then pays for it.
- **Should**: Both are drawn once in the three dark pictures of way_in.gd:246-248.
- **Repair**: With the right smoothing level in start.gd (second finding) the engine prepares both without being drawn, and this needs no change. Without it: place them at Under.HERE + Vector3(3, 0, 0) instead of at the cat.
MEASURE ALONE: print Performance.PIPELINE_COMPILATIONS_DRAW and the picture times one second before and after the first sneeze of a program start.

## stalls10 · On the way home the eyes open before the first slow pictures of the house are over.

`src/under/way_out.gd:235` · small · sure 60 of 100

- **Steps**: Jump on the bellows and slide out from under the sofa.
- **Happens**: slide_out() places the cat and opens the eyes in the same tick (228-235). The way in waits three pictures behind shut eyes, because the first ones take long (way_in.gd:246-250). The way out has no such wait. shots/gd_du_smooth.log measured 68 and 56 ms among the first pictures at home. The start of the opening hides a part of it, so the slide jerks only a little.
- **Should**: The first three pictures of the house are drawn behind shut eyes, as on the way in.
- **Repair**: Before line 235: for i in 3: await get_tree().process_frame and in the loop if not travel.on: return.
MEASURE ALONE: t_under_ways --only=smooth lists the first pictures at home. Compare their longest one with the time at which the eyes open.

## stalls9 · A strong sneeze across a drift works through up to 57,000 cells of dust in a single tick.

`src/under/sneeze/drift.gd:187` · small · sure 55 of 100

- **Steps**: Fill the nose, stand 1 to 4 m before a drift, look at it and sneeze.
- **Happens**: parts/sneeze.gd:211 calls blow() for all drifts in one tick. blow (187-193) walks along the breath in steps of 0.35 m, up to 20 steps. Each step calls press() (151-168), a script loop over up to 88 x 88 cells with a square root for each. I counted the cells with the real sizes of the six drifts. A full nose (7 m reach) gives 13,000 cells from close by and 45,000 to 57,000 from 3 to 4 m. I estimate 6 to 28 ms in one tick on this processor. The cloud, the sweeping and the sound start in the same tick. The test part 'cost' of t_under_sneeze prints this script time, but I found no log with it.
- **Should**: The heap changes just as much, but the work takes a few milliseconds.
- **Repair**: Larger steps where the breath is wide: replace d += 0.35 by d += maxf(0.35, radius * 0.6). Look once at the furrow afterwards.
MEASURE ALONE: live bench or HP: var t := Time.get_ticks_usec(); part.drifts[0].blow(from, way, 7.0); print(Time.get_ticks_usec() - t), with from 3 m before the drift and 0.7 m high.

## Looked at and fine

- life: Autosave while the cat is in the hall or on the way: the life is valid JSON, more.under passes Save.valid, and the cat wakes up in its bed at the next start.
- life: Closing the window with Alt+F4 while playing in the hall, on the way down or in the flight up: the cat is home before the life is saved, and a keepsake in the mouth is kept.
- life: Things of the house that were left in the hall go home. Saved places in the hall (duck, pet camera, bones, gift, cap) are brought back by Props._find_lost.
- life: Keepsakes and heap entries are not doubled by saving, loading or a second visit. _restore frees the old things first, and pending things move to the heap once.
- life: A delivered keepsake cannot be picked up again while it waits for Robin (home.gd:104-110).
- life: The council, the plumber, the paw search and Robin's chase neither remove nor double a keepsake. A sock in the robot vacuum comes out again.
- life: "A new life" after an old one in the same run cannot be reached, because no page leads back to the title. begin_life() would reset The Under completely through unpack({}).
- life: A life of the normal game without "under" opens. The Under registers its keeper before the ui begins.
- life: Half-written or broken life files: Save.write and Save.read keep one whole copy, and mend leaves out only the bad part.
- life: Sound cache: its name changes with each recipe, engine version and synthesizer file, also in the export. It is written under another name first, and its head, sizes and numbers are checked.
- life: The sound cache of 36.6 MB is below its limit of 40 MiB, so the second start really uses it. An unfinished or silent take is made again.
- life: Without a sound thread or a graphics card for sounds the hall is silent and nothing hangs. The sound thread and the saver thread need no answer from the main thread at quit.
- life: The texture jobs of the hall (close.gd:103) are never waited for by a sleeping main thread while playing.
- life: First start without a folder Housecat, with an empty one, or with Housecat open: no error, the last whole life is read, and the original is never changed.
- life: The copied video settings, such as full screen, are applied on the first start, because the loading page reads them after the import.
- life: macOS: the user folder ends with the same name and has the same neighbour, so the import works alike. Closing arrives as the same close request.
- life: Under.aside has one job variable, but all callers wait for each other, so no job is forgotten.
- life: The options of heap things (side, edition, picture, text, size and others) survive JSON.
- life: Tests in the finished program never touch life.json or settings.cfg and skip the import. An override.cfg left by an interrupted play.sh is undone by main.gd for a person.
- life: export.sh keeps the old program until the new one is whole, stops when a part is missing, and gives the program its own name and folder.
- home: All of this was checked by reading the frozen version only. No game and no test was started.
- home: Undo list of away.gd: it runs backwards, each entry once, and guards freed objects. _suspend() connects every listener again exactly once.
- home: light_bones, rubber, slick, weight, driver, attention and the meta taste are given back on every way home. One leftover inside the hall only: a sling off the metronome in the last moment before the rain can leave light_bones at 0.60 instead of 0.35 until the cat goes home (metronome/rider.gd:261, storm/cat_air.gd:311).
- home: Bellows in the middle of the storm, a sneeze, a nap in the sun, a ride on metronome, record or scale, warm air, or with bunnies on the cat: every part ends in its sleep(), volumes and motion come back.
- home: The direct return (quit, title, vet, bath day) is over within one call, also during a trip. A trip that was broken off does not go on (_trip). Entering while the return still runs is refused.
- home: Closing the window in the hall: quit is sent before the save. Autosave and leaving from the pause menu in the hall write a valid life that opens in the house.
- home: The pause menu has no way to the title, to a new life or to another life, so the life cannot change in the hall.
- home: There is no photo mode. Album and notes are pages over the resting game. A pause during the storm ends the float, and the wind takes the cat again at once.
- home: Clock, needs, day director and the ticking of the wishes stand still. Hour, day, hunger, patience, love, findings and the loudest noise that Robin remembers are the same afterwards. Vet and bath day cannot begin in the hall.
- home: Robin hears nothing of the hall and cannot pick up the cat in the crack.
- home: Time scale: the slow motion belongs to World.main, counts in real time and ends by itself.
- home: Things in the mouth in both directions, a thing too big for the crack, relics, the heap, replaced porcelain, and house things left in the hall all end where they belong.
- home: While the cat is in the house the things of the hall are not in Props.all, so Robin, the robot, the television and the memory do not find them. Robot and Robin also do not go for heaps in the hall, they only look close by.
- home: Static fur, label, bag, cloth, bungee, catnip, toilet, ball, window duel, choir, council, garden hunt and duel, 3 a.m., mum, talking can and tin cans end by spells_end. Meows and falls in the hall do not start them, because each asks for a place in the house.
- home: Nine lives cannot begin in the hall and ends at the entry. "Again?" forgets its film at both ends.
- home: Camera: field of view, guide, view through the eyes and the paw print come back.
- home: Light: sun, moon, exposure, fog, bounce light and all global shader values come back, and nothing of the house writes them while the cat is away.
- home: Sound: Ambience.on, Music.on and the reverbs of the far buses come back. The links of the sound part are cut in sleep().
- home: Sense key: the marks of the house are swapped out and put back whole. The colours belong to the interface and are not freed.
- home: Steps, eye, fingers, keys, storm, bridge, springs, scale, marble, records, coins, bunnies, dust and organ start anew on each visit.
- home: A run in the hall is written under the name Under, not as a record of the garden. The run of the house is closed before the cat goes in.
- home: Rooms out of view: after house.visible off and on their furniture is drawn again until each room was seen once more (visible_rooms.gd, meta room_culled). The picture is right. It costs only drawing time, and the occluder of the walls rejects most of it. The cost was not measured.
- home: energy_burst is full after a visit of half a minute: this looks intended (under.gd:337).
- stalls: 'logic 60 to 97 ms' is no script time. The engine writes TIME_PROCESS once per second, as the LONGEST whole round of the main core in that second, with drawing and waiting. perf averages this value. Its first value still contains the saving of the picture. So 60 to 97 ms fits 9 ms per picture. 'a picture X ms' in t_under_all is the same kind of number.
- stalls: Effect of the test: saving the picture and jumping the camera lie outside 'longest', because perf throws away 20 pictures first. They would hide a slow first look, not cause one.
- stalls: Busy computer: retest.ps1 read files during all six views, also during the three without a stop. It can make a stop longer but does not explain the three alone.
- stalls: crossing.log holds no speed numbers. It proves only the 48 checks.
- stalls: Saving the game is not the cause: the same kind of stop appears in runs without the module that saves.
- stalls: Preparing textures: they are translated on other cores and drawn on the card, at most about 8 million pixels per picture. Nothing is read back.
- stalls: First loose coin: I expected a wait for the card there. With the smoothing switched on it does not come, because the engine writes into its own copy.
- stalls: Bunnies and storm bits have the smoothing off, the fluff of the drifts has a copy from the start. None of them is read back from the card.
- stalls: Sounds, the trio, the record and the spoken lines are made in other threads, and files are written by a thread of their own.
- stalls: Breaking china: the old game cuts the pieces in the background as soon as the thing is made.
- stalls: Storm: 14 rays per tick. Only the test start 'up' does everything at once. Its fog program is already made during the build.
- stalls: No mass wake-up of bodies: the flock looks at 12 things per tick, the platters spread their questions over several ticks.
- stalls: Loops over all things of the house (away.gd, things.gd) run only at the switch behind shut eyes. put_away during the build takes below 1 ms.
- stalls: air.gd does little work per picture, and changes of the fog size happen behind shut eyes.
- stalls: The drift picture is sent to the card at most every second tick.
- stalls: The 202 and 269 ms 'longest piece' of the part 'above' contain waited pictures. It is not one long piece of script.
- stalls: Way in: three pictures behind shut eyes hide the slow first pictures of the hall.
- stalls: Setting the smoothing level at run time works: the engine reads project settings again after a change, and all smaller 3D pictures copy the level of the window.
