# Codex (GPT-6-Astra): plan of the browser version, 2026-12-24 20:03

Check each finding against the code before you repair it, and prove the repair with a check that was red before.

Use the Windows bake for fixed generated data. Live speech, music, navigation work, and camera readbacks need separate browser paths.

I changed nothing and started nothing. Concurrent edits added `World.web`, `WebPack`, and `BounceWeb` during this review. References below were reread; they describe that changing working tree. Paths are relative to `game/`.

**1. Compatibility audit**

“Stall” means work blocks the browser’s single thread. WorkerThreadPool normally executes these tasks synchronously without workers; it does not inherently wait forever. [Engine implementation](https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/core/object/worker_thread_pool.cpp)

| Place | Purpose and present consequence | Smallest replacement |
|---|---|---|
| `project.godot:50` | Forward+ selection; unsuitable for web | Add `.web="gl_compatibility"` override |
| `export_presets.cfg:51` | Export inclusion; raw bake files risk omission | Explicit inclusion; verify exported contents |
| `src/gen/tex_baker.gd:46` | New texture loader; missing files produce plain materials | Validate complete pack before boot |
| `src/gen/tex_baker.gd:88` | Texture reduction discards custom mips; wrong distant roughness | Preserve remaining baked mip chain |
| `src/gen/web_pack.gd:48` | Ordinary mip generation replaces specialized filtering | Load saved mips |
| `src/gen/sdf_mesher.gd:38` | Compute meshing; missing pack reaches null-device errors | Required baked arrays; never regenerate online |
| `src/gen/sdf_mesher.gd:58` | Mesh simplification worker; stall | Bake simplified meshes |
| `src/cat/cat_body_fur.gd:34` | Compute fur volumes; null-device error | Load baked RGBA8 volumes |
| `src/cat/cat_body_fur.gd:109` | Private packed mesh representation; cross-renderer risk (guess) | Test first; use public mesh arrays if necessary |
| `src/cat/cat_body_make.gd:37` | Cached actor assembly workers; stalls | Load incrementally |
| `src/human/human_make.gd:83` | Human creation workers; stalls, compute on misses | Bake every outfit and hair |
| `src/goat/visitor/visitor_make.gd:57` | Visitor creation workers; same risk | Bake every visitor |
| `src/gen/kit.gd:65` | CPU furniture construction; stalls | Bake static geometry, retain gameplay nodes |
| `src/house/rooms/kitchen.gd:28` | Room workers; stalls | Cached geometry or frame-budgeted construction |
| `src/house/rooms/hall.gd:28` | Room workers; stalls | Same |
| `src/house/rooms/office.gd:27` | Room workers; stalls | Same |
| `src/house/room_shadows.gd:66` | Shadow mesh splitting; stalls | Bake results |
| `src/human/human.gd:312` | Runtime navigation rebuild; stall | Incremental work with time budget |
| `src/props/prop_shards.gd:45` | Fracture worker; stall | Prebaked variants or incremental cutting |
| `src/house/bounce.gd:41` | Compute GI; safely returns without RD | Baked lighting |
| `src/house/bounce.gd:62` | RD reflection array; unavailable | Ordinary texture array |
| `src/house/bounce.gd:66` | RD probe volumes; unavailable | Ordinary `ImageTexture3D` |
| `src/house/bounce.gd:243` | Exposure measurement returns zero | CPU probe lookup |
| `src/house/bounce_web.gd:73` | 288×64×272 field exceeds WebGL’s guaranteed 256³ dimension | Halve dimensions or check device limit |
| `src/house/bounce_web.gd:86` | Unsupported HDR 2D target; signed/bright GI values clip | Encode values or blend on CPU |
| `src/house/quality.gd:19` | FSR2 unavailable | Bilinear scaling |
| `src/house/quality.gd:24` | Debanding unavailable | Disable |
| `src/house/quality.gd:29` | SSR unavailable; missing reflections | Baked room reflections |
| `src/house/quality.gd:30` | Volumetric fog unavailable; missing atmosphere | Ordinary depth/height fog |
| `src/house/light.gd:310` | Omni lights; excess lights disappear/flicker | Limit overlap; split large room meshes |
| `src/house/light.gd:328` | Spot lights; same per-mesh limit | Limit overlap |
| `src/props/claw_marks.gd:20` | Decals disappear | Surface-aligned textured quads |
| `src/audio/synth.gd:26` | Compute synthesis returns false | Load finished sounds |
| `src/audio/sfx.gd:76` | Explicit Thread cannot start | Main-thread bank loader |
| `src/audio/boot.gd:5` | Waits for failed sound thread forever | Success/error completion states |
| `src/audio/sfx.gd:91` | Even cached bank requires working Synth | Separate loading from synthesis |
| `src/audio/bank.gd:49` | Sound recipe workers; stall | Skip recipes online |
| `src/audio/voice.gd:29` | Live speech queues unavailable synthesis; silence | Baked utterances; retain subtitles |
| `src/audio/band.gd:59` | Live music buffer requires RD | Disable live music initially |
| `src/audio/music.gd:50` | Music initialization never completes | Skip this module online initially |
| `src/audio/space.gd:131` | Sample playback ignores bus effects | Conservative gains; omit effects |
| `src/audio/sfx.gd:421` | Random loop seek incompatible with IMA | Start forward loops at zero |
| `src/goat/replay/pet_eye.gd:118` | RD readback returns false; no saved film | Occasional small `get_image()` readback |
| `src/goat/social/photograph.gd:251` | Supported readback, but stalls | Small, explicit snapshots |
| `src/goat/office/cat_copy.gd:110` | Supported readback, but stalls | Throttle and reduce resolution |
| `src/goat/replay/album.gd:59` | GPU image retrieval can stall | Retain CPU snapshot |
| `src/house/furniture/kitchen_parts.gd:368` | Label viewport readback during construction | Bake labels |
| `shaders/props/puddle.gdshader:39` | Vulkan depth reconstruction; wrong intersections | Compatibility: `z*2.0-1.0` |
| `shaders/goat/flood.gdshader:72` | Same depth error | Same |
| `shaders/house/living_rug.gdshader:75` | Vulkan depth output; wrong occlusion | Compatibility: depth `*0.5+0.5` |
| `shaders/cat/fur.gdshader:55` | NaN vertex hiding; portability risk (guess) | Finite collapse/discard |
| `shaders/cat/hair.gdshader:44` | Same | Same |
| `shaders/cat/extras.gdshader:28` | Same | Same |
| `shaders/human/hair.gdshader:56` | Same | Same |
| `shaders/human/glass.gdshader:12` | Same | Same |
| `shaders/human/extras.gdshader:25` | Same | Same |
| `shaders/goat/soot_cloud.gdshader:27` | Same | Same |
| `shaders/human/hair.gdshader:2` | Alpha coverage needs browser verification (guess) | Existing scissor fallback |
| `shaders/house/surface.gdshaderinc:22` | Explicit linearization risks darker Compatibility tint | Renderer-specific colour conversion |
| `shaders/props/grain.gdshader:36` | Same | Same |
| `src/gen/web_pack.gd:18` | Desktop-relative fallback unavailable online | Packaged `res://web_pack/` only |
| `src/gen/web_bake.gd:12` | Static argument check risks early initialization (guess) | Evaluate after `World.read_args()` |

Screen textures are supported: `shaders/house/frosted.gdshader:5`, `shaders/ui/veil.gdshader:3`, `sense.gdshader:3`, `catnip.gdshader:3`, and `shaders/goat/shock.gdshader:4`. Keep them, but budget copies and blur.

No `hint_normal_roughness_texture`, `FogMaterial`, `FogVolume`, or `OS.execute` was found. Ordinary fur volumes at `src/cat/cat_body_fur.gd:26` are supported. Global sampler3D uniforms are not themselves forbidden. Build-directory writes belong exclusively to the desktop bake; normal saves remain under `user://`.

Check **linked** shader limits: `shaders/human/cloth.gdshader:11` has six material samplers plus three current web-GI samplers, before engine reservations. Pack cloth textures into arrays if necessary. `shaders/cat/fur.gdshader:22` expands to 11 custom varyings, 30 components, plus engine varyings. Neither is a proven overflow; browser linking is the deciding test. The 96-vector GI weight array is not itself excessive.

Compatibility defaults to eight omni and eight spot lights per mesh. SSAO, glow, and tonemapping are supported in the 4.7 documentation; disable expensive effects initially for speed. [Renderer limits](https://docs.godotengine.org/en/4.7/tutorials/rendering/renderers.html)

**2. Bake contract and download**

Bake from an isolated source snapshot using windowed Windows Forward+, `-- --bake_web`; not `--headless`. Wait for generation and completed rendering before readback. Enumerate later-spawned content, not merely objects present at startup.

Use a versioned manifest containing dimensions, formats, mip levels, material names, sample metadata, and required entries. Missing entries must produce a clear error, never trigger browser compute. Generated files remain ignored by git.

Download allowances, all **guesses**:

| Files | Format | MB |
|---|---|---:|
| Engine and shell | WASM/JS, HTTP compression | 20 |
| `tex_*` | Mostly 512²; compressed RGBA8 mip data | 22 |
| Actors, furniture, shadows, shards | ZSTD packed mesh arrays | 24 |
| `fur_strands`, `fur_tufts` | RGBA8 volumes and mips | 3 |
| Lighting/reflections | Encoded probe arrays/images | 3 |
| Sound bank | IMA ADPCM plus metadata | 12 |
| Labels, manifest, scripts | Images/data | 2 |

Total target: **86 MB**. Reject exports exceeding 90 MB total or 100 MB for any delivered file.

For existing PCM sounds, wrap bytes in WAV data and call GDScript `AudioStreamWAV.load_from_buffer()` with `force/max_rate=true`, `force/max_rate_hz=22050`, `force/mono=true`, `compress/mode=1`. Save the resulting resource/data, not `save_to_wav()`; that cannot save IMA. Preserve loudness and halve sample-based loop positions.

111 MB ÷ 2 for rate ÷ 4 for ADPCM ≈ **13.9 MB** before reducing variants. Keep two common variants and one rare variant, preserving every sound name. Change the strict variant-count check at `src/audio/bank.gd:125`. [WAV options](https://docs.godotengine.org/en/4.7/classes/class_resourceimporterwav.html)

**3. Cheapest lighting**

Start with six probe snapshots across the day on the existing 82×7×15 grid. Preserve room boundaries. Blend decoded coefficients on CPU once per game minute, spreading work across frames.

Use ordinary RGBA8 `ImageTexture3D` resources with affine signed-coefficient encoding. Keep `shaders/house/gi.gdshaderinc` and `gi_core.gdshaderinc`; bind `gi_r`, `gi_g`, `gi_b`, add `web_gi_scale` and `web_gi_bias`, retain `gi_on` and sky uniforms.

Use vertex/material AO and small baked room reflections initially. Add separate lamp contributions when switches change. Exposure reads CPU coefficients. Moving furniture and doors will not update indirect lighting. Dark-room quantization quality is a **guess** until compared visually.

**4. First start**

The expensive parts are download, WASM startup, mesh expansion, CPU furniture, texture uploads, sound decoding, and shader compilation.

Show HTML progress before Godot loads. Budget construction inside jobs, not just between `src/main.gd:49` steps. Prewarm representative materials; `src/ui/loading.gd:90`’s three frames are insufficient assurance.

Target 30 seconds download plus 25 seconds initialization on a specified connection/PC (**guess**); 60 seconds cannot be guaranteed on arbitrary connections. Avoid duplicate CPU/GPU copies. Measure decoded audio memory. Verify WASM’s maximum is at most 32,768 pages—2 GiB—and target substantially less peak usage.

**5. Browser behaviour**

Use one click to capture the pointer and unlock sound. Recapture only after another click following Esc.

Remap Ctrl sneak to avoid Ctrl+W; provide alternatives to Tab and F-keys. Keep Esc for pause/pointer release. Preserve gamepad mappings, test connection after a button press, and handle disconnects.

Save periodically to IndexedDB-backed `user://`, not only on closing. Check persistence and show save failure. Resize canvas/UI, cap internal resolution, pause and release held inputs when hidden; require explicit resume. Serve HTTPS with correct WASM MIME and compression. Sample playback avoids streaming overhead but loses effects. [Web requirements](https://docs.godotengine.org/en/4.7/tutorials/export/exporting_for_web.html)

**6. One commit per step**

1. **A:** Browser proof: actual skinned fur, custom attributes, sampler/varying limits, and signed GI storage. Resolve these risks first.
2. **A:** Freeze manifest contract; complete required bake/load paths, flat lighting, reduced fur. Deliver a controllable cat.
3. **B:** Load compressed sound bank without Thread/Synth; remove audio boot deadlock.
4. **A:** Fix depth, decals, colour handling, light overlap, and quality settings.
5. **B:** Click gate, browser-safe controls, resize, visibility, persistence, gamepad handling.
6. **A:** Add baked lighting and reflections.
7. **A:** Remove construction stalls; **B, separate commit:** throttle camera readbacks.
8. **A:** Export size/memory checks; **B, separate commit:** Chrome/Edge cold-start and save/reload acceptance checks.

After step 1, A owns `gen`, `cat`, `human`, `house`, shaders, project/export settings; B owns `audio`, controls, UI, browser shell, and replay/photo scripts. Agree manifest APIs first so parallel work does not edit the same files.