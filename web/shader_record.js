// A new life and a walk, for the list of shaders that the page prepares. Called by tools/shaders_web.sh with web/shader_spy.js before it.
await send("Page.addScriptToEvaluateOnNewDocument", {source: RECORD});
await reload(); const ok = await until('document.querySelector(".click") !== null', 250); log("STUBBED ready:", ok);
if (ok) {
  await stats(); await click(640, 360); await sleep(5000); await key("Enter"); await sleep(1500); await key("Enter");      // title, a new life, wake up
  log("STUBBED life:", await until("document.body.dataset.state === 'playing'", 60)); await sleep(3000); await click(640, 360);
  for (let i = 0; i < 8; i++) { await key("KeyW", 2500); await move(350, 0); await key("Space", 100); await sleep(900); if (i % 3 === 2) { await key("KeyX"); await sleep(1500); } }
  await fps(6); log("STUBBED walked");
}
