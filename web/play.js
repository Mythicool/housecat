// A real first visit with everything drawn: how long until the click, title, a new life with Enter, walk, jump, push, pictures per second.     TAG=play LINES_MAX=120 bash tools/browser.sh --time=600 < web/play.js      pictures: shots/play/
const t = Date.now(); await until("state === 'click'", 480); log("READY after", Math.round((Date.now() - t) / 1000), "s", JSON.stringify(await ev("({t: housecat.times, w: window.warm && [warm.all, warm.done, warm.failed, warm.seconds]})")));
await click(w / 2, h / 2); await sleep(4500); await shot("1_title"); await fps(4);
await key("Enter"); await sleep(1500); await shot("2_name"); await key("Enter"); await until("document.body.dataset.state === 'playing'", 30); await sleep(3500); await click(w / 2, h / 2); await shot("3_begin");
await fps(6); await raw("keyDown", "KeyW"); await fps(3); await raw("keyUp", "KeyW"); await shot("4_walk"); for (let i = 0; i < 12; i++) { await move(40, 0); await sleep(30); } await sleep(600); await shot("5_turned");
await raw("keyDown", "KeyW"); await sleep(400); await key("Space"); await sleep(350); await shot("6_jump"); await sleep(1200); await raw("keyUp", "KeyW"); await key("KeyX"); await sleep(1500); await shot("7_flop"); await fps(6); await stats();
await ev("unlock()"); await sleep(1500); await shot("8_pause"); log("RESULT ok");
