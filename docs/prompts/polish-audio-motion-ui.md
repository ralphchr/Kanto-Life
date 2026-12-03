# Prompt: polish pass (sound effects, music, shadows, clouds, natural walking, main UI)

Paste everything below the line into Claude Code, Antigravity or any coding agent opened in the Kanto Life repo.
It has six workstreams with **separate file ownership**, so they can run as parallel subagents. Every workstream ends with evidence
(screenshots, measurements) that you must look at before you say it is done.

---

You are polishing **Kanto Life**, a Godot 4.6.2 game set on a Filipino neighborhood street (a "kanto"). All art and audio are **generated in code**
(no recordings, no downloaded assets). The street, characters, activity screens, sounds and title flow exist and work. This pass makes the
game **feel good**: better sound and music, believable shadows and clouds, natural walking, and a polished main UI.
No gameplay rules, no C++, no new features beyond what is listed.

## What is weak today (found by reading the code)

- **Walking.** `game/scripts/hub/player.gd`: `speed = 5.0` world units per second, the velocity changes instantly (no acceleration or stopping ease), and the
  4-frame walk cycle plays at a fixed `WALK_FPS = 8`. A character is about 1.57 units tall (`KID_HEIGHT 44 px x PIXEL_SIZE 1/28`), so 5 units/s is about three body heights
  per second: a sprint, not a walk. The feet slide because the animation speed is not tied to ground speed. NPCs walk at 1.6, 1.3 and 1.9, so the player looks hurried next to them.
- **Shadows.** One `DirectionalLight3D` with default shadow settings; sprite shadows come from `BlockKit.add_shadow` (a blob), merged street meshes keep shadow buckets in `street_merger.gd`, and
  cloud shadows are cheap meshes in `ambient_life.gd`. Shadow direction, length and softness do not change over the day, night has no shadows from the poste lights, and the shadow quality
  settings are untuned (check for acne, peter-panning, or blocky edges).
- **Clouds.** `TitleArt.clouds()` builds them from ellipse blobs (`_cloud_blob`), reused by `story_art.gd`. They read as soft blobs, not clouds: no flat bottoms, no layered puffs, no light on top
  and shade underneath. The hub itself has almost no sky: only moving cloud-shadow meshes.
- **Sound.** `game/scripts/audio/sfx_bank.gd` (497 lines, 68 ids), `music_synth.gd` (7 tracks of 16 to 20 seconds built from a small set of chords) and `sound_bank.gd`. The previous agent's own
  admission: it could not listen. Likely weak spots: `amb_day` (filtered noise, not chatter), `amb_videoke` (a muffled synth line), `amb_night` dog barks and `bunot_sayang` (saw waves standing in for a dog and a trombone),
  `store_bag`, `bunot_shuffle` and `bunot_unfold` (all noise bursts, probably alike), piercing whistles, uneven loudness between sounds, short repetitive music, no footsteps, no mixing buses or ducking.
  Generation times: `amb_videoke` took 332 ms, `story_sting_ending` 362 ms.
- **Main UI.** `hud.gd` (49 lines), `pause_menu.gd` (56), `title.gd` (330), `kanto_theme.gd` (309), `transition_fx.gd`, `title_flow.gd`. Functional and themed, but static: numbers jump instead of counting, no hover or press
  juice, no keyboard or controller focus polish, no feedback when pesos or pogs change, no settings, nothing animates on the title beyond the backdrop.

## Read first

`CLAUDE.md`, `docs/BRIEF.md` (sections 2 to 4 and 12), `docs/ASSETS.md`, `docs/assets/audio.md`, `docs/assets/ui-kit.md`, then the files in your workstream. Reference for feel: the owner's earlier game at
`C:\Users\Ralph\Documents\Laro, Pogs!` (read only, for ideas).

## Hard rules (all workstreams)

- **Another agent may be running the pixel-art upgrade** (`docs/prompts/pixel-art-upgrade.md`, branch `b/art-upgrade`). Do **not** touch its files: `pixel_sprites.gd`, `character_look.gd`, `pixel_shade.gd`,
  `pixel_textures.gd`, `pog_faces.gd`, `store_art.gd`, `bunot_art.gd`, `patintero_art.gd`, `character_gallery.*`. This prompt owns `kanto_theme.gd` (the art pass may only retune its ramps), and the
  lighting, shadow, cloud, walking, audio and UI files listed below. Merge `origin/main` into your branch often.
- **Keep public APIs working:** `SfxSynth.play/make/ids`, `SoundBank.play_sfx/play_music/stop_music`, every existing sound id (you may add ids, never remove or rename), `MusicSynth.ids/is_loop/render`,
  `KantoTheme.apply/build/font/box` and its type variations, the HUD's `update_summary` and signal `album_pressed`, the pause menu's `open`/`close`, `TransitionFx` signals, the title's signals,
  `HubPlayer` bounds, spot ids and signals, and every screen's signals and display methods. Frame sizes, animation names and `PIXEL_SIZE` stay.
- **Deterministic and fast.** Seeded RNG only. Everything generated is cached. Hub start time must not grow by more than 0.3 s; report the numbers before and after. Audio generation per sound stays
  under 300 ms (and the whole bank lazy). Frame time in the hub must not get worse.
- No new gameplay features, no saving, nothing from BRIEF section 12. Do not edit `src/`, `tests/`, `docs/BRIEF.md` or rebuild the C++ DLL. `project.godot` is off limits except that you may propose
  display/stretch settings to Ralph in your report instead of editing it.
- GDScript is statically typed (`var x: int`, typed signatures).
- **Git:** work on branch `b/polish` (one branch per workstream if you run them in parallel: `b/polish-audio`, `b/polish-world`, `b/polish-ui`; never a name starting with `claude/` or named after an AI tool).
  Small commits with plain messages. **No `Co-Authored-By` lines, no "Generated with" lines, no mention of any AI tool.** Do not push, open PRs or merge unless Ralph tells you to.
- You cannot hear audio and you can only see still frames. So **measure** what you can, say plainly what you could not judge, and leave Ralph a short listening/playtest checklist (see the end).

## Workstream 0: baseline (do this first, before changing anything)

Record, and keep in `docs/assets/polish-baseline.md` (a short table plus a few small PNGs is fine):
1. **Walking:** the player's ground speed in units/s and in body heights/s, the walk FPS, the stride (distance covered per walk cycle), and the same for each NPC.
2. **Frame time and hub start time** (use `Time.get_ticks_msec()` around scene load, and `Performance.get_monitor(Performance.TIME_PROCESS)` or frame deltas over 300 frames).
3. **Audio table** for every sfx id and every music file: duration, peak, RMS (in dBFS), spectral centroid, generation time in ms. Extend the existing measuring approach (a SceneTree script that
   loads each `AudioStreamWAV` and reads its samples). Mark sounds whose RMS differs from their category average by more than 4 dB.
4. **Screenshots** at 1280x720, rendering on (not headless), day and night: the hub, the title, the pause menu, the HUD with a changed peso count, the intro scene. For the hub at night set
   `hub.process_mode = Node.PROCESS_MODE_DISABLED`, then `DayLighting.apply_time_of_day(0.92)` and `StreetDressing.set_sunset_or_night(true)`.

How to screenshot (Godot console exe `C:\Users\Ralph\Downloads\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe`): a SceneTree script that instantiates the scene, awaits about 25 frames, does
`await RenderingServer.frame_post_draw`, then `get_viewport().get_texture().get_image().save_png("<abs path>")`; run `<godot> --path game --resolution 1280x720 --script <abs path>`. Run
`<godot> --headless --path game --import` once after adding new scripts.

## Workstream 1: natural walking (files: `player.gd`, `npc_patrol.gd`, `ambient_kid.gd`, `street_camera.gd`, new `footsteps.gd`)

Goal: walking looks and feels like a kid walking down a street.
- **Speed:** pick a walk speed so the character covers about 1.1 to 1.4 body heights per second (about 1.8 to 2.2 units/s for the 1.57 unit kid), and make the street feel the right size. Crossing the whole street
  (about 36 units) should take roughly 15 to 20 seconds. Set NPC speeds relative to it (a slower stroller, a quicker one), still on fixed routes.
- **Acceleration:** ease in over about 0.1 s and ease out over about 0.08 s (`move_toward`), no instant velocity jumps. Diagonals are normalized (check). No sliding when you stop: the idle pose starts as soon as speed is near zero.
- **Stride-synced animation:** drive the walk animation speed from actual ground speed (`speed_scale = ground_speed / reference_speed`) so the feet never skate. Compute the stride length of the 4-frame cycle and pick the
  speed so that one cycle matches a believable stride. Add a tiny vertical bob (about 1 px, on the footfall frames) and a slightly slower first step from standstill.
- **Facing and turning:** switching direction should not pop; keep the facing stable for diagonal input (prefer the last pressed axis), and add a short idle-to-walk blend.
- **Camera follow:** the follow smoothing in `street_camera.gd` should lead slightly in the walking direction, never lag behind noticeably, and not jitter on pixel boundaries (snap the camera to the pixel grid at rest so the
  pixel art does not shimmer).
- **Footsteps:** new `footsteps.gd`: emits a step on the two footfall frames of the cycle. Sound depends on the surface under the player (road, sidewalk, grass edge; use the player's z position and the known street layout),
  with small random pitch and volume variation. Ids for the sound workstream: `step_road`, `step_sidewalk`, `step_grass` (two or three variants each).
- **Evidence:** a numbers table before and after, a 20-frame strip screenshot of the walk cycle, and a short scripted run that moves the player for 3 seconds and logs position over time (verify smooth acceleration and the exact top speed).

## Workstream 2: shadows (files: `day_lighting.gd`, `block_kit.gd` shadow helper (only `add_shadow`), `street_camera.gd` (shadow part), `street_merger.gd`, `ambient_life.gd` (cloud shadows), hub lighting nodes)

Goal: shadows that look intentional, change through the day, and ground every character and prop.
- **Sun shadows:** tune the directional light: shadow map size, split/blend, bias and normal bias, max distance, and soft filtering so there is no acne, peter-panning, or blocky edges at the pitched camera angle.
  Pixel-art friendly: hard-ish edges with a slight soften, not photographic blur.
- **Time of day:** the light direction and shadow length follow `time_of_day` (long soft shadows at 3 PM, long and warm-tinted at sunset, none from the sun at night). The shadow color is not black: a cool purple-blue tint
  (set the light's `shadow_color` or ambient so shadows pick up sky color). Interpolate smoothly, never pop.
- **Night shadows:** the poste lights (and the lit windows if cheap) cast soft local shadows from the characters at night; the sprite blob shadows lengthen away from the nearest lamp.
- **Sprite shadows:** `BlockKit.add_shadow` blobs get the right size and offset for each sprite's feet, follow the sun direction, squash and stretch slightly with the walk cycle, and fade at night except near lamps.
  Characters standing behind props must not get a shadow drawn through walls.
- **Ambient occlusion:** a cheap contact-darkening under the buildings' bases, under the jeepney and tricycle, along the curb, and beneath benches and the shed roof. Baked into the ground texture decals or small
  dark quads is fine.
- **Cloud shadows** (`ambient_life.gd`): soft, large, slow, with edges shaped like the new clouds from Workstream 3, moving with the same wind direction as the clouds, fading at dusk.
- **Evidence:** before and after screenshots at 3 PM, sunset and night for the same camera position, a close-up on one character and one prop, and the performance numbers.

## Workstream 3: cloud shapes and sky (files: `title_art.gd` clouds only, new `cloud_kit.gd`, `story_art.gd` clouds only, `day_lighting.gd` sky part, hub sky nodes)

Goal: clouds that look like clouds, in pixel-art style, shared by the title, story scenes and the hub sky.
- New `game/scripts/art/cloud_kit.gd` (`class_name CloudKit`): generates cloud sprites from **layered puff clusters**: a flat-ish bottom, 3 to 7 overlapping round puffs on top at different sizes, a lit top edge
  (warm in the evening) and a shaded underside (cool purple), dithered transitions between 3 to 4 tones, and a few wispy streaks. Provide variants: fair-weather cumulus, long stratus streaks, small scattered cirrus,
  and sunset-lit clouds with a glowing rim. Seeded, cached, tileable horizontally for scrolling layers.
- Replace `TitleArt.clouds()` and the story clouds with `CloudKit` output (keep the old function names working). Keep the sizes and the scrolling layer behavior.
- **Hub sky:** make the sky visible and alive in the hub: a gradient sky that follows the time of day (afternoon blue to sunset orange and pink to night blue-purple with stars and a moon), plus 2 or 3 parallax cloud layers
  with different speeds behind the buildings (a camera-attached backdrop quad or a `Sky` with a pixel texture; choose what works with the pitched camera and the fixed camera angle). Night: stars twinkle slowly, clouds are dim silhouettes lit by the moon.
- **Evidence:** a cloud sheet screenshot (every variant, day and sunset), the title and an intro scene before and after, and the hub at 3 PM, sunset and night.

## Workstream 4: sound effects and ambience (files: `sfx_synth.gd`, `sfx_bank.gd`, new `sfx_voices.gd`, `docs/assets/audio.md`)

Goal: every sound is distinct, pleasant, correctly loud, and sounds like what it is.
- **Build better voices instead of raw oscillators + noise.** Create reusable building blocks in `sfx_voices.gd`: an FM or additive bell and tonal "ding", Karplus-Strong plucks, band-passed noise with a proper
  envelope, formant-like vowel filters (for chatter murmurs, a crowd "oooh", a sing-along), a filtered saw with vibrato for brass-like tones, resonant body (modal) synthesis for wood, metal and plastic hits, short convolution-style
  reverb tails (small room for the store, outdoor slap for the street), stereo is optional (mono is fine).
- **Fix the known weak sounds first:** `amb_day` (layered: far-off murmur using formant noise, a tricycle or jeepney pass-by, birds with chirp contours, a distant radio, wind), `amb_night` (crickets with real chirp rhythm,
  an occasional dog bark with a proper body, far-off videoke bleed), `amb_videoke` (a muffled karaoke-style melody with a vocal-like formant lead and a crowd clap, band-limited as if through a wall),
  `bunot_sayang` (a recognizable "wah-wah" trombone fall), the whistles (softer, with a pea rattle, not piercing), and make `store_bag`, `bunot_shuffle`, `bunot_unfold`, `pila_shuffle` clearly different from each other
  (paper crinkle vs plastic rustle vs fabric shuffle: different spectra and envelopes). Replace any other sound the baseline marks as weak.
- **Footsteps and movement:** `step_road`, `step_sidewalk`, `step_grass` (3 variants each). Add small cloth rustle, a door creak for Bahay, a tricycle pass-by, a jeepney horn, a ball bounce,
  a chalk scratch, a coin-pile, a bottle-cap pop, a pog "tink" (distinct per rarity: common dull, uncommon brighter, rare shimmering, legendary a bell chord), a slammer thud variant per slammer type (bigat deep, gilid snappy).
- **Loudness and mix targets:** UI sounds about -18 dBFS RMS, gameplay one-shots about -16, big stingers about -14, ambience about -26, music about -20. Normalize every id to its category target (peak under -1 dBFS,
  no clipping) and fix the outliers from the baseline. Every non-looping sound fades in and out over at least 1 ms (no clicks); every loop has a click-free seam (and ideally a crossfaded one).
- **Variation:** sounds that repeat a lot (steps, clicks, coin, flip) get 3 to 4 variants chosen at random, with small pitch and volume jitter, never the same twice in a row. Add `SoundBank.play_sfx_varied(id, parent)` if useful.
- **Distinctness test:** a script that renders every sound and computes a spectral fingerprint (a coarse 16-band spectrum plus the envelope shape); flag any two sounds in different categories that are too similar, and fix them.
- **Evidence:** a new table with the same columns as the baseline (before and after), the list of the sounds you redesigned with a one-line reason each, and WAV previews written to the scratchpad (`audio_preview/<id>.wav`) so Ralph can open them.

## Workstream 5: music (files: `music_synth.gd`, `sound_bank.gd`, `tools/bake_music.gd`, `assets/audio/music/*.wav`, `docs/assets/audio.md`)

Goal: music with warmth, variety and a Filipino neighborhood character, that does not get tiring.
- **Instrumentation:** a rondalla-like plucked strings section (bandurria and guitar plucks with Karplus-Strong), a soft ukulele-style strum, marimba or kalimba, a warm bass, light shaker and woodblock, a bell, an airy pad,
  a simple "kulintang-flavored" gong accent for festive moments. Add gentle chorus and a little room reverb. Avoid harsh square waves except as an intentional 8-bit accent.
- **Composition (hand-written patterns, not random):** each loop is **32 to 64 bars of a song form** (for example A, A', B, A with a short bridge) so it takes 60 to 120 seconds before repeating, with real melodies, call-and-response
  between instruments, passing chords and a walking bass, tempo and key chosen per place. Seeded humanization (tiny timing and velocity variation).
  - `bgm_hub_day`: relaxed, sunny, major key, 92 to 104 bpm, swing feel. `bgm_hub_night`: same melody family, slower, softer, minor-tinged, with a muted bell and a pad.
  - `bgm_store`: jaunty and cute (kalimba and pizzicato). `bgm_minigame`: upbeat and a little cheeky (for Bunot-Bunot and Patintero). `bgm_pogs`: tense but fun, with a ticking rhythm that rises with a bridge.
  - `bgm_story_intro`: hopeful (a rising motif that resolves). `bgm_story_ending`: warm fiesta finale (a celebratory build with a full band and a short fireworks-like flourish).
  - Add `bgm_title` (a catchy main-menu theme built from the hub melody). Do **not** add pieces for features that are out of scope (BRIEF section 12).
- **Adaptive layers:** the hub day and night tracks share tempo and key so `SoundBank` can **crossfade** between them (2 to 4 seconds) as the day turns to night, instead of cutting. Add `SoundBank.crossfade_music(id, parent, seconds)`.
  Add short **ducking** (music down 6 dB for 0.4 s) helpers for story captions and big stingers.
- **Format and size:** 22050 or 32000 Hz mono is fine; keep the total of `assets/audio/music` under 12 MB (use OGG Vorbis via the Godot importer only if you can generate it with the tools available; otherwise keep WAV and report the size).
  Loops must be seamless (verify the seam numerically and with an overlap-crossfade at the loop point). Update `bake_music.gd`, run it, and commit the baked files and their `.import` files.
- **Evidence:** a table of each track (length, bpm, key, bars, seam error, RMS), the section map of each loop (a comment block per track), WAV previews, and a spectrogram image per track if you can render one cheaply.

## Workstream 6: main UI (files: `kanto_theme.gd`, `hud.gd` + `hud.tscn`, `pause_menu.gd` + `pause_menu.tscn`, `title.gd` + `title.tscn` (visual parts), `transition_fx.gd`, `kit/*`, `pixel_icons.gd`)

Goal: the menus and HUD feel as crafted as the street. Keep the cream, brown, orange and teal identity and the Jersey 10 font.
- **HUD:** compact and legible at 1280x720 and 1152x648 (and scaling cleanly at 1920x1080). Numbers **count up or down** with a short tween when pesos, pogs or the album change, with a brief
  colored pulse (green for gain, red for loss) and a small floating "+P5" or "-P12". The clock shows a **sun-and-moon arc** or a day-progress bar with a marker, tinted by the phase. An album progress bar with a star that fills.
  The interact prompt is a key cap plus the place name with a gentle bob; it pops in and out, and it never overlaps the HUD.
- **Pause menu:** a proper panel with Resume, **Settings** (Master, Music and SFX/Ambient volume sliders using the kit slider, a "Show controls" toggle), Controls and Quit (with a confirm dialog). Create real audio buses in code at startup
  (`AudioServer.add_bus` for Music, SFX, Ambient, UI, routed to Master) and route `SoundBank` and `SfxSynth` players to them; the sliders change bus volume (in dB, with a mute at zero). Remember settings in a small
  `user://settings.cfg` (ConfigFile). This is the one allowed bit of persistence; it is settings, not game saves.
- **Title screen:** button hover and focus animations (a sliding arrow, a subtle scale or color shift, a pixel sparkle), logo shine that sweeps every few seconds, a gentle bob on the tagline, the backdrop's
  parallax responding slightly to the mouse, and an idle "press any key" feel. Full keyboard and gamepad navigation with a visible focus ring, wrap-around focus, and Enter/Space/E to select.
- **Everywhere:** a consistent **press feedback** (a 2 px push and a click sound), hover sounds only on the first frame of a hover, disabled buttons clearly disabled, focus never lost after a click, tooltips that appear after 0.4 s,
  4 px spacing grid, no text clipped at 1152x648, and a **UI scale** that respects a stretch mode. If you need display or stretch settings in `project.godot`, write the exact lines in your report instead of editing it.
- **Transitions:** keep the four kinds, make them feel snappier (180 to 350 ms total for in-game, 500 to 700 ms for scene changes), and let the splash text slide in with an ease.
- **Toasts:** a small toast for "Nakuha mo: Rare pog!" style messages using the kit's toast, queued so two never overlap.
- **Evidence:** screenshots of the HUD in four states (normal, gaining, losing, night), the pause menu with Settings open, the title with a focused button, and the controls panel at 1152x648 and 1920x1080;
  a scripted keyboard-only run through the title and pause menu showing focus moves and activations work (log the focused control at each step).

## Verification for every workstream (do this before you report)

- `<godot> --headless --path game --import`, then `<godot> --headless --path game --quit-after 60` prints no `SCRIPT ERROR` or `Parse Error`; load the main scene and every screen and gallery you touched.
- `./bin/tests.exe` still prints 0 failed.
- The scripted real-input checks that exist (`Esc` pause, album, Pogs close) still behave: Esc pauses and resumes, Esc inside the album or Pogs closes only that overlay, leaving Pogs leaves the hub free and the player can walk.
- **Do at least three look or measure, list what is wrong, fix, re-check rounds** per workstream. Revert any change that makes things worse.
- Report performance before and after (hub start time, frame time, audio generation time).

## Report back (short and honest)

Per workstream: the commits, what you changed, the before and after numbers, what you verified and how, what you could **not** verify (you cannot hear, and still frames cannot show motion), and anything you are unhappy with.
End with a **listening and playtest checklist for Ralph**, in the order to check: (1) walk the street at normal pace and judge speed and footsteps, (2) listen to `bgm_hub_day` then `bgm_hub_night` and the crossfade at sunset,
(3) the ambience loops, (4) the store, Bunot-Bunot and Patintero sound sets via `audio_gallery.tscn`, (5) shadows at 3 PM, sunset and night, (6) the title and pause menu with keyboard only.
Do not claim something sounds or looks good unless you measured or looked at it.
