# All old tests on the HP, first round (25 December 2026, 07:46 to 08:30)

State: `26e705e` with the first part of H6b. 64 parts green, 52 not. Played without a window by `tools/hp.sh` from the list `tools/desk_all.txt`.
Parts `pairs1` to `pairs10` failed only because the test did not know the snowman ("snowman holds ..."). `bfcc1b3` repairs that, play them again before you believe a line of them.
A part that needs pictures (`replay4`, `frame*`, `coat`, `shadows`, `kit`) proves nothing without a window: play it with `WIN=1`.

Play one again, 20 seconds: `TREE=HEAD bash tools/hp.sh <<< "x 420 <arguments>"`. Each one again three times before you repair: some fail by chance.

- **goat2** `--auto=t_goat --mind --only=walls,claim,end,mood,voice,scenes`
  no RESULT  [exit -1 after 34 s]
  - SCRIPT ERROR: Invalid access to property or key 'to' on a base object of type 'Dictionary'.  at: _part_walls (res://tests/t_goat.gd:407)
- **props1** `--auto=t_props --mods=core,gen,house,props,cat --only=calm,fall,push,play`
  RESULT BAD, 13 passed, 1 failed  [exit 1 after 38 s]
  - FAIL  woken up, everything stays where it is, 1 kinds do not (farthest 0.00 m)
- **toys2** `--auto=t_toys --mods=core,gen,house,props,cat,human,sim,goat --mind --only=toaster`
  RESULT BAD, 11 passed, 1 failed  [exit 1 after 57 s]
  - FAIL  with the stick it lands up there: 29 of 36
- **toys4** `--auto=t_toys --mods=core,gen,house,props,cat,human,sim,goat --mind --only=chair,sled,bowl,robin,gift --rides=5`
  RESULT BAD, 46 passed, 1 failed  [exit 1 after 86 s]
  - FAIL  it lies still, the right way up (0.86)
- **toys6** `--auto=t_toys2 --mods=core,gen,house,props,cat,human,sim,goat --mind --only=robin`
  RESULT BAD, 6 passed, 1 failed  [exit 1 after 57 s]
  - FAIL  and comes down when it is over
- **bite1** `--auto=t_bite --mods=core,gen,house,props,cat,human,goat --mind --only=drag,tow,throw,open,hang,paper,sock`
  RESULT BAD, 30 passed, 2 failed  [exit 1 after 65 s]
  - FAIL  towed 1.8 m through [&"kitchen"], gap at most 0.09 m, free by []
  - FAIL  the paper says it: {  }
- **bite2** `--auto=t_bite --mods=core,gen,house,props,cat,human,goat --mind --only=lift,air,rally,cloth,cape,bungee,seams,calm`
  RESULT BAD, 47 passed, 1 failed  [exit 1 after 62 s]
  - FAIL  tied to a post: tight by 0.2 m, the cat goes back with 3.1 m/s (shot)
- **charms1** `--auto=t_charms --mind --only=bells,reach,wear,meow`
  RESULT BAD, 41 passed, 1 failed  [exit 1 after 63 s]
  - FAIL  television: found with the keys, cat at (-1.46, 0.0, -0.66), bell at (-1.34, 0.5, -0.64)
- **charms2** `--auto=t_charms --mind --only=static,toast,dot,heavy,rubber`
  RESULT BAD, 47 passed, 1 failed  [exit 1 after 67 s]
  - FAIL  limp it bowls balls away: 1 of 8
- **charms3** `--auto=t_charms --mind --only=pairs,seams,save`
  RESULT BAD, 44 passed, 1 failed  [exit 1 after 165 s]
  - FAIL  Wrecking ball (heavy+rubber): ["Forty kilograms", "Pinball", "Pinball", "Pinball", "Wrecking ball"] ["face { &\"can\": { \"pupil\": 1.0 } }"]
- **secret2** `--auto=t_secrets --mods=core,gen,house,props,cat,human,sim,goat --mind --only=catnip,council,save`
  RESULT BAD, 31 passed, 1 failed  [exit 1 after 70 s]
  - FAIL  round 0: off it goes
- **secret3** `--auto=t_secrets --mods=core,gen,house,props,cat,human,sim,goat --mind --only=deliver,theft,stop`
  no RESULT  [exit -1 after 70 s]
  - SCRIPT ERROR: Cannot call method 'get_instance_id' on a previously freed instance.  at: _deliver (res://tests/t_secrets.gd:632)
- **secret5** `--auto=t_secrets --mods=core,gen,house,props,cat,human,sim,goat --mind --only=chicken,can`
  RESULT BAD, 30 passed, 3 failed  [exit 1 after 68 s]
  - FAIL  a meow, and it listens
  - FAIL  they answer each other: ["blah blah blah."]
  - FAIL  pushed down it says: Running you a bath.
- **run2** `--auto=t_run --mods=core,gen,house,props,cat,sim,goat,ui --ui --slow --only=slow,save,long,calm,real,places,ends`
  RESULT BAD, 36 passed, 2 failed  [exit 1 after 43 s]
  - FAIL  words that grow stay on the paper: 3 rows, 259 of 194 wide
  - FAIL  from the fridge without bones: splat, at (-2.226928, 1.79849, -2.979259)
- **slap1** `--auto=t_slapstick --mind --only=fall,windmill,skate,reasons,shins --fps=0`
  RESULT BAD, 19 passed, 2 failed  [exit 1 after 55 s]
  - FAIL  on its belly at 1.8 m/s against the shins: [], the cat at (-3.0, 0.0, -0.08)
  - FAIL  twice in a minute, that was a dare
- **mind3** `--auto=t_mind --mind --only=scenes --list=look_up,check,broke,scold,wipe,put_back,stare,spared,no --fps=0`
  RESULT BAD, 14 passed, 2 failed  [exit 1 after 63 s]
  - FAIL  the cat let it be, and Robin is grateful: { &"notice": 1 }
  - FAIL  no ends by itself
- **pairs1** only Gerald, see above
- **pairs2** only Gerald, see above
- **pairs3** only Gerald, see above
- **pairs4** only Gerald, see above
- **pairs5** only Gerald, see above
- **pairs6** only Gerald, see above
- **pairs7** only Gerald, see above
- **pairs8** only Gerald, see above
- **pairs9** only Gerald, see above
- **pairs10** only Gerald, see above
- **gym3** `--auto=t_gym --mods=core,cat --standin --only=ways,view,gone`
  RESULT BAD, the time is over (400 s)  [exit -1 after 400 s]
- **rooms** `--auto=t_rooms --mods=core,gen,house --rooms=bedroom,office,bath,hall,utility --only=places`
  RESULT ok, 1 passed, 0 failed  [exit 0 after 16 s]
  - SCRIPT ERROR: Assertion failed: Bath mesh in doorway: @MeshInstance3D@1655  at: check_geometry (res://src/house/furniture/bath_parts.gd:76)
- **human** `--auto=t_human --mods=core,gen`
  RESULT BAD, 12 passed, 1 failed  [exit 1 after 14 s]
  - FAIL  8 values of the face and the breath can be seen, not: lids 0.00000, brow_up 0.00000, brow_in 0.00000, smile 0.00000, pucker 0.00000, part 0.00000, pupil 0.00000, gaze 0.00000, breath
- **hmotion1** `--auto=t_human_motion --mods=core,gen,cat --mind --only=walk,styles,square,turn,orders`
  RESULT BAD, the time is over (360 s)  [exit -1 after 360 s]
- **hmotion2** `--auto=t_human_motion --mods=core,gen,cat --mind --only=bed,sit,lie,reach,plays,rest,cat`
  RESULT BAD, the time is over (360 s)  [exit -1 after 360 s]
- **hway1** `--auto=t_human_way --mods=core,gen,house,props,cat,human --mind --only=map,trip,doors --fps=0`
  RESULT BAD, 10 passed, 6 failed  [exit 1 after 130 s]
  - FAIL  a way takes less than 3 ms, and never more than 5 ms in one tick
  - FAIL  stands right at wardrobe
  - FAIL  stands right at bed
  - FAIL  stands right at bookcase
  - FAIL  stands right at window
  - FAIL  comes to fridge (stands at (-2.991461, 0.0, -2.839479), state -1, speed 0.00)
- **hway2** `--auto=t_human_way --mods=core,gen,house,props,cat,human --mind --only=leaves,mug,cat,arm,sees,sleep --fps=0`
  RESULT BAD, 22 passed, 6 failed  [exit 1 after 179 s]
  - FAIL  opens and shuts 9 doors and drawers of furniture, not ["BedroomDrawer0", "BedroomDrawer1"]
  - FAIL  Robin walks round a cat that lies in the way (0.65 m)
  - FAIL  steps over a cat in a narrow opening, the feet pass -0.01 m beside it
  - FAIL  waits for a cat that sits there, then steps over it
  - FAIL  gives up when the cat lies too broad
  - FAIL  the arm stays below the cat: 0.841 m
- **coat** `--auto=t_cat_looks --only=card`
  RESULT BAD, 4 passed, 4 failed  [exit 1 after 31 s]
  - FAIL  morning sun, living room: the coat has 0.00 of the brightness of the card and stays gray (0.00)
  - FAIL  shade at noon, kitchen: the coat has 0.00 of the brightness of the card
  - FAIL  lamps in the evening, living room: the coat has 0.00 of the brightness of the card
  - FAIL  night at the refrigerator: the coat has 0.00 of the brightness of the card
- **motion** `--auto=t_motion --mods=core,cat --film=none --trace=stand`
  RESULT BAD, the time is over (300 s)  [exit -1 after 300 s]
- **sound** `--auto=t_sound --mods=core,gen,audio --faults`
  RESULT BAD, the time is over (240 s)  [exit -1 after 240 s]
- **days** `--auto=t_days --ui --mind --only=mid,old --life=a_days --fps=0`
  RESULT BAD, 7 passed, 43 failed  [exit 1 after 73 s]
  - FAIL  left in the middle of limp and opened again ["left: snowman holds snow_head", "left: snowman holds hat", "left: snowman holds carrot"]
  - FAIL  left in the middle of thrown and opened again ["left: snowman holds snow_head", "left: snowman holds hat", "left: snowman holds carrot"]
  - FAIL  left in the middle of chair and opened again ["left: snowman holds snow_head", "left: snowman holds hat", "left: snowman holds carrot"]
  - FAIL  left in the middle of sled and opened again ["left: snowman holds snow_head", "left: snowman holds hat", "left: snowman holds carrot"]
  - FAIL  left in the middle of bowl and opened again ["left: snowman holds snow_head", "left: snowman holds hat", "left: snowman holds carrot"]
  - FAIL  left in the middle of lamp and opened again ["left: snowman holds snow_head", "left: snowman holds hat", "left: snowman holds carrot"]
  - FAIL  left in the middle of rodeo and opened again ["left: snowman holds snow_head", "left: snowman holds hat", "left: snowman holds carrot"]
- **wild2** `--auto=t_wild --ui --mind --slow --only=sled,bowl,cucumber,rodeo,great`
  RESULT BAD, 6 passed, 1 failed  [exit 1 after 66 s]
  - FAIL  a good run: [219]
- **visit9** `--auto=t_visitor --mods=core,gen,house,props,cat,human,sim,goat --mind --only=hide,morning`
  RESULT BAD, 9 passed, 1 failed  [exit 1 after 78 s]
  - FAIL  Robin gets up
- **gadg2** `--auto=t_gadgets --mods=core,gen,house,props,cat,goat,sim --only=label,wrap`
  RESULT BAD, 18 passed, 1 failed  [exit 1 after 33 s]
  - FAIL  48 bubbles (47, by the cat 1, by Robin 0)
- **gadg3** `--auto=t_gadgets --ui --mind --only=robin,first,save`
  RESULT BAD, 18 passed, 4 failed  [exit 1 after 95 s]
  - FAIL  a full bag stands on the counter
  - FAIL  with a bread that is too long for it
  - FAIL  Robin takes it by themselves (7.45 h)
  - FAIL  and lets it fall (7.45 h, day 1)
  - SCRIPT ERROR: Invalid access to property or key 'global_position' on a base object of type 'Nil'.  at: _first (res://tests/t_gadgets.gd:440)
- **gadg4** `--auto=t_gadgets --ui --mind --only=chaos`
  RESULT BAD, 10 passed, 8 failed  [exit 1 after 46 s]
  - FAIL  bag, thrown
  - FAIL  bag, sleeps
  - FAIL  bag, sled
  - FAIL  bag, washes
  - FAIL  label, spell
  - FAIL  label, sleeps
  - FAIL  label, sled
- **social1** `--auto=t_social --mods=core,gen,house,props,cat,human,sim,goat --mind --only=hands,edges,miss,slip`
  RESULT BAD, 15 passed, 1 failed  [exit 1 after 119 s]
  - FAIL  bedside, edge at (3.4, 0.56, -0.31): 2 of 2 caught, robin at (6.1, 0.0, 0.1)
- **social2** `--auto=t_social --mods=core,gen,house,props,cat,human,sim,goat --mind --only=memory,no,robot`
  RESULT ok, 14 passed, 0 failed  [exit 0 after 40 s]
  - SCRIPT ERROR: Invalid call. Nonexistent function '_no (via call)' in base 'Node (t_social.gd)'.  at: go (res://tests/t_social.gd:42)
- **social3** `--auto=t_social --mods=core,gen,house,props,cat,human,sim,goat --mind --only=photo,save,broken`
  RESULT BAD, 3 passed, 5 failed  [exit 1 after 90 s]
  - FAIL  sit: the telephone stands there: [@RigidBody3D@3736:<RigidBody3D#788764043557>, [X: (-0.371392, 0.0, -0.928476), Y: (0.928476, 0.0, -0.371392), Z: (0.0, 1.0, 0.0), O: (-0.524744, 0.575, -0.360104)]]
  - FAIL  run: what is on it
  - FAIL  fall: the telephone stands there: [@RigidBody3D@3736:<RigidBody3D#788764043557>, [X: (-0.371392, 0.0, -0.928476), Y: (0.928476, 0.0, -0.371392), Z: (0.0, 1.0, 0.0), O: (-0.524744, 0.575, -0.360104)]]
  - FAIL  away: the telephone stands there: [@RigidBody3D@3736:<RigidBody3D#788764043557>, [X: (-0.371392, 0.0, -0.928476), Y: (0.928476, 0.0, -0.371392), Z: (0.0, 1.0, 0.0), O: (-0.524744, 0.575, -0.360104)]]
  - FAIL  0 hang in the hall
  - SCRIPT ERROR: Invalid call. Nonexistent function '_save (via call)' in base 'Node (t_social.gd)'.  at: go (res://tests/t_social.gd:42)
- **replay1** `--auto=t_replay --mods=core,gen,house,props,cat,human,sim,goat --ui --only=cameras,moments,nose`
  no RESULT  [exit -1 after 33 s]
- **replay2** `--auto=t_replay --mods=core,gen,house,props,cat,human,sim,goat --ui --only=save,seams,tv`
  no RESULT  [exit -1 after 36 s]
  - FAIL  save fixture has two recorded JPEG-backed films
- **replay3** `--auto=t_replay --ui --mind --only=evening`
  RESULT BAD, 9 passed, 1 failed  [exit 1 after 33 s]
  - FAIL  playback fixture: 0.8 moment produced a textured film
- **replay4** `--auto=t_replay --ui --mind --only=off`
  RESULT BAD, 9 passed, 1 failed  [exit 1 after 22 s]
  - FAIL  playback fixture: 0.8 moment produced a textured film
- **replay5** `--auto=t_replay --ui --only=diary,album`
  no RESULT  [exit -1 after 35 s]
  - FAIL  diary fixture has a real film
- **replay6** `--auto=t_replay --ui --mind --only=again,back`
  no RESULT  [exit -1 after 45 s]
- **office2** `--auto=t_office --mind --only=robin,call,mute`
  RESULT BAD, 39 passed, 1 failed  [exit 1 after 42 s]
  - FAIL  lens classifies yaw 3.14 as behind; measured tail
