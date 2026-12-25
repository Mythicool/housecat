// Looks at the porch in Chrome and measures there: day, trench, snow in the fur, ball, evening, roof.      TAG=porch WIDE=300 LINES_MAX=120 bash tools/browser.sh --args="--auto=t_page" --time=290 < web/porch.js      pictures: shots/porch/
await until("page bench", 230); await sleep(1500);
const step = async (what, code, wait = 900) => { const a = await gd(code); if (a) log(what + ":", a); await sleep(wait); await shot(what); };
await step("1_door", `World.clock.set_time(12.5)
if World.light.has_method("settle"): await World.light.settle(60)
Porch.now.door.leaf.place(0.34)
World.cat.teleport(Vector3(-3.7, 0.02, 4.0), 0.0)
World.cat.yaw = PI
t.look(Vector3(-4.6, 0.45, 2.6), Vector3(-3.6, 0.55, 6.5), 62.0)`, 2500);
await step("2_porch", `World.cat.teleport(Vector3(-3.4, -0.05, 6.0), PI)
t.look(Vector3(-2.9, 0.75, 5.5), Vector3(-4.6, 0.05, 8.2), 66.0)`, 2000); await fps(4);
await step("3_house", `t.look(Vector3(-5.2, 0.55, 8.5), Vector3(-3.6, 0.6, 4.6), 66.0)`, 1500); await fps(4);
await step("4_trench", `t.game_view()
World.cam.yaw = 0.0
t.hold("forward")
await t.secs(1.6)
t.release("forward")`, 600);
await step("5_coat", `Porch.now.cat_in.coat = 0.8
var c = World.cat.global_position
t.look(c + Vector3(0.55, 0.28, 0.35), c + Vector3(0, 0.12, 0), 45.0)`, 1200);
await step("6_ball", `World.cat.teleport(Vector3(-3.7, 0.88, 8.25), 0.0)
t.game_view()
await t.secs(0.3)
Porch.now.ball.start(World.cat)
t.hold("forward")
await t.secs(1.0)`, 200); await shot("7_ball"); await sleep(700); await shot("8_ball");
await step("9_end", `t.release("forward")
await t.secs(1.5)
t.say("%.1f m, ends with %s, rooms %s" % [Porch.now.ball.gone, Porch.now.ball.why, Porch.now.ball.rooms.keys()])`, 500);
await step("10_evening", `World.clock.set_time(18.5)
World.cat.teleport(Vector3(-3.4, -0.05, 6.4), PI)
t.look(Vector3(-2.7, 0.7, 7.6), Vector3(-5.2, 0.7, 5.4), 66.0)`, 3500);
await step("11_roof", `World.clock.set_time(12.5)
t.look(Vector3(-4.0, 0.9, 8.6), Vector3(-4.3, 1.5, 5.2), 70.0)
Porch.now.roof.drop()
await t.secs(1.7)`, 100);
await stats(); log("RESULT ok");
