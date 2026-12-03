# Antigravity prompt: street polish (trees, barks, ambient life, night, performance)

Paste everything below the line into Antigravity. It works in its own git worktree, so it will not clash
with other work in the main folder.

---

You are helping Ralph (Member B, Windows) on **Kanto Life**, a Godot 4.6.2 game about a Filipino neighborhood street (a "kanto").
The hub street was just rebuilt in a textured-block pixel style (it now looks like a real kanto). Your job is the **polish pass**:
trees, NPC speech bubbles, ambient life, night ambience, and performance. You work in your own git worktree.

## Where you work

- Worktree: `C:\Users\Ralph\Documents\Kanto-Life-street` (branch `b/street-polish`). Work only here.
  Do **not** open or edit `C:\Users\Ralph\Documents\Kanto Life`.
- **First step:** bring in the new street: `git merge --no-edit b/look-overhaul` (that branch lives in the same repository).
  If it has no `game/scripts/hub/street_props.gd` yet, stop and tell Ralph.
- Godot project: `game/` inside the worktree. Godot 4.6.2 console exe:
  `C:\Users\Ralph\Downloads\Godot_v4.6.2-stable_win64.exe\Godot_v4.6.2-stable_win64_console.exe`
- The C++ library is not in a fresh worktree: copy `libkanto_life.windows.template_debug.x86_64.dll` and `kanto_life.gdextension` from
  `C:\Users\Ralph\Documents\Kanto Life\game\bin\` into `game\bin\` here (git ignores the dll). **Never rebuild C++** and never edit `src/`.
- Then run once to build Godot's cache: `<godot> --headless --path game --import`

## Read first

`CLAUDE.md`, `docs/BRIEF.md` (section 3 "The kanto", section 4 "Clock"), and the street code you will extend, all in `game/scripts/hub/`:
`street_dressing.gd` (orchestrator, `set_sunset_or_night(lights_on)`), `street_buildings.gd`, `street_props.gd`, `street_kit.gd`
(shared materials, seed 1998, night registry), `street_camera.gd`, `ambient_kid.gd`, `npc_patrol.gd`, `day_lighting.gd`, `player.gd`;
the art helpers `game/scripts/art/block_kit.gd`, `pixel_textures.gd`, `pixel_sprites.gd`, `pixel_font.gd`;
and the sound helpers in `game/scripts/audio/` (`sfx_synth.gd`, and `sound_bank.gd` plus the ambient ids `amb_day`, `amb_night`,
`amb_videoke` if they exist; see `docs/assets/audio.md`).

## Files you may edit or create

- Edit: `game/scripts/hub/street_*.gd`, `ambient_kid.gd`, `npc_patrol.gd`, `day_lighting.gd`, and `player.gd` (sprite height only)
- Create (new files only): `game/scripts/hub/ambient_*.gd`, `speech_bubble.gd`, `ambient_audio.gd`, extra art helpers in `game/scripts/art/`
- **Do not touch**: `game/scripts/hub/hub.gd`, `game/scenes/hub/hub.tscn`, anything in `game/scripts/ui/`, `game/scenes/ui/`,
  `game/scripts/pogs/`, `game/scenes/pogs/`, `src/`, `tests/`, `docs/`.
  If you need a new node in the hub, create it in code from `street_dressing.gd` instead of editing the scene.

## What to build (in this order)

1. **Trees and foliage.** The trees and the foliage wall are chunky Minecraft-style leaf cubes. Replace them with proper tropical trees
   (coconut palm, mango, banana, a bamboo clump) built from crossed billboard planes or small blocks with pixel textures, in the same palette.
   Keep it cheap: reuse meshes and materials.
2. **Speech bubbles.** NPCs (`npc_id` `buboy`, `tisoy`, `ineng`) and the tambay show a one-line bark in a billboard bubble when the player is within
   about 3 units, hidden otherwise. Natural Taglish, short, varied, each NPC with its own lines. Example: "Uy, panalo ka kanina ah!", "Laro tayo mamaya!",
   "Ang init today, grabe." Logic in `speech_bubble.gd`, attached from `npc_patrol.gd`.
3. **Ambient life.** Make the aso and pusa move (sleep, stretch, short fixed walks, tail flick) and give the piko/teks kids a small loop of animation if they are not
   animated yet. Fixed routes only, no pathfinding. Add a few birds on the wires and a drifting cloud shadow if cheap.
4. **Night ambience.** At night: moths or fireflies around the poste lights, more lit windows, and positional audio: a looping, quiet `amb_videoke`
   from the videoke house, `amb_night` crickets as a global loop, `amb_day` during the day (use `SoundBank` or `SfxSynth` per `docs/assets/audio.md`).
   Silent or swapped on the day/night change driven by `day_lighting.gd` `apply_time_of_day(t)`. If the audio files or ids do not exist yet, skip the audio
   and say so.
5. **Performance.** The street is about 600 small meshes. Merge static boxes that share a material into a few meshes (MultiMesh or a merged ArrayMesh)
   without changing how it looks. Measure before and after with `Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)` and report the numbers.
6. **Camera sprite fix-up.** `StreetCamera` currently re-heights and shadows the player and NPC sprites after startup (a deferred `BlockKit.stand_up` call)
   because `player.gd` and `npc_patrol.gd` place them for the old camera. Do the proper fix in those two scripts and remove the hack. Also let the parked
   jeepney fade to about 40% opacity when the player or an NPC walks behind it, so it never hides them.

## Rules

- GDScript must be statically typed (`var x: int`, typed function signatures). Visuals and audio only: **no game state in GDScript**.
- Steady frame rate: reuse materials, modest node counts, no per-frame allocation.
- Do not add anything BRIEF section 12 lists as out of scope. Do not change gameplay.
- **Git:** commit on `b/street-polish` in small commits as you go. Commit messages are plain text and describe the change only:
  no `Co-Authored-By` lines, no "Generated with" lines, no mention of any AI tool. **Do not push, merge, or open a PR.** Ralph does that.
  Do not name any branch after an AI tool.

## Verify before you say you are done

- `<godot> --headless --path game --quit-after 60` prints no script errors.
- Take screenshots with rendering ON (not headless). Write a small SceneTree script that loads `res://scenes/hub/hub.tscn`, adds it to the root,
  places the player at several x positions (about -14, -6, 3, 10, 16), waits about 25 frames, calls `await RenderingServer.frame_post_draw`, then saves
  `root.get_viewport().get_texture().get_image().save_png("<abs path>.png")`, and run
  `<godot> --path game --resolution 1280x720 --script <abs path to that script>`.
  Capture afternoon and night. For night, set `hub.process_mode = Node.PROCESS_MODE_DISABLED` first (hub.gd re-applies the lighting every frame otherwise),
  then call `DayLighting.apply_time_of_day(0.92)` and `StreetDressing.set_sunset_or_night(true)`.
  Put the player next to an NPC to see its speech bubble. Read every screenshot.
- Do at least three look, fix, re-screenshot rounds. Fix anything that looks wrong (floating props, z-fighting, props overlapping the road, bubbles clipped or backwards).

## Report back (short and honest)

List the commits, what you changed for each numbered item, the draw-call numbers before and after, what you checked and how, and anything you could not check.
